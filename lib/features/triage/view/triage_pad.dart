import 'dart:async';

import 'package:aves/features/triage/log.dart';
import 'package:aves/features/triage/model/triage_action.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/model/triage_session.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/features/triage/services/triage_action_runner.dart';
import 'package:aves/features/triage/services/triage_pad_service.dart';
import 'package:aves/features/triage/services/triage_undo_service.dart';
import 'package:aves/features/triage/view/triage_action_labels.dart';
import 'package:aves/features/triage/view/triage_history_sheet.dart';
import 'package:aves/features/triage/view/triage_settings_page.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/action_mixins/feedback.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/viewer/controls/notifications.dart';
import 'package:material_ui/material_ui.dart';

/// The one-tap sorting surface shown above the viewer.
///
/// Every successful action advances to the next page. A move/delete may already
/// have shifted the page through `EntryMovedNotification`; the pad checks whether
/// the current entry is still the one it started with before advancing, so it
/// never skips the file behind the one just sorted.
class TriagePad extends StatefulWidget {
  final TriageSession session;
  final AvesEntry entry;
  final CollectionLens? collection;
  final VoidCallback onExit;

  const new({
    super.key,
    required this.session,
    required this.entry,
    required this.collection,
    required this.onExit,
  });

  @override
  State<TriagePad> createState() => _TriagePadState();
}

class _TriagePadState extends State<TriagePad> with FeedbackMixin {
  static const TriageActionRunner _runner = TriageActionRunner();
  static const TriageUndoService _undoer = TriageUndoService();

  TriageSession get session => widget.session;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface.withValues(alpha: .94),
      elevation: 8,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: session,
          builder: (context, child) {
            final canUndo = session.lastApplied?.isUndoable ?? false;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 4, 0),
                  child: Row(
                    children: [
                      const Icon(AIcons.sort, size: 18),
                      const SizedBox(width: 8),
                      Text(l10n.triagePadTitle, style: theme.textTheme.titleSmall),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.triagePadCounts(session.appliedCount, session.kept, session.skipped),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      if (session.busy)
                        const Padding(
                          padding: EdgeInsetsDirectional.only(end: 8),
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      IconButton(
                        tooltip: l10n.triageUndo,
                        icon: triageUndoIcon(session.undoableCount),
                        onPressed: canUndo && !session.busy ? _undoLast : null,
                      ),
                      PopupMenuButton<_PadMenu>(
                        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                        enabled: !session.busy,
                        onSelected: (action) {
                          switch (action) {
                            case .history:
                              unawaited(
                                showTriageHistory(
                                  context: context,
                                  session: session,
                                  onUndo: (step) => unawaited(_undo(step)),
                                ),
                              );
                            case .settings:
                              _openSettings();
                            case .exit:
                              unawaited(_confirmExit());
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(value: _PadMenu.history, child: Text(l10n.triageHistoryTitle)),
                          PopupMenuItem(value: _PadMenu.settings, child: Text(l10n.settingsTriagePageTitle)),
                          PopupMenuItem(value: _PadMenu.exit, child: Text(l10n.triageExit)),
                        ],
                      ),
                    ],
                  ),
                ),
                if (session.busy) const LinearProgressIndicator(minHeight: 2),
                _buildButtons(context),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildButtons(BuildContext context) {
    final buttons = session.pad.buttons;
    if (buttons.isEmpty) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Row(
          children: [
            Expanded(child: Text(context.l10n.triagePadNoButtons)),
            TextButton(
              onPressed: _openSettings,
              child: Text(context.l10n.triagePadConfigure),
            ),
          ],
        ),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: Row(
        children: [
          ...buttons.map((button) => _buildActionButton(context, button)),
          _buildActionButton(
            context,
            TriageButton(id: '_skip', action: TriageAction.skip()),
            fixedCount: session.skipped,
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, TriageButton button, {int? fixedCount}) {
    final theme = Theme.of(context);
    final count = fixedCount ?? session.countFor(button.action);
    final enabled = !session.busy;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: SizedBox(
        width: 104,
        height: 76,
        child: Material(
          color: theme.colorScheme.secondaryContainer.withValues(alpha: enabled ? 1 : .5),
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? () => unawaited(_apply(button)) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(triageActionIcon(button.action), size: 24, color: theme.colorScheme.onSecondaryContainer),
                  const SizedBox(height: 4),
                  Text(
                    triageButtonLabel(context, button),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSecondaryContainer),
                  ),
                  if (count > 0)
                    Text(
                      '$count',
                      style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSecondaryContainer.withValues(alpha: .7)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _apply(TriageButton button) async {
    if (session.busy) return;
    final entry = widget.entry;
    if (entry.trashed) return;

    final action = button.action;
    if (action.kind == TriageActionKind.keep) {
      session.markKept(button);
      _advance();
      return;
    }
    if (action.kind == TriageActionKind.skip) {
      session.markSkipped(button);
      _advance();
      return;
    }

    final beforeUri = entry.uri;
    session.setBusy(true);
    TriageApplyResult result;
    try {
      result = await _runner.apply(
        context: context,
        entry: entry,
        action: action,
        collection: widget.collection,
      );
    } catch (error, stack) {
      triageLog.w('failed to apply ${action.kind.name}', error, stack);
      result = const TriageApplyResult.failure();
    }
    if (!mounted) return;

    if (!result.success) {
      session.setBusy(false);
      showFeedback(context, FeedbackType.warn, result.message ?? context.l10n.triageActionFailed);
      return;
    }
    if (result.noop) {
      session.recordNoop(button);
      session.setBusy(false);
      _advance();
      return;
    }
    final step = result.step;
    if (step != null) {
      session.record(step, button);
    } else {
      session.recordNoop(button);
    }
    if (result.entryMayBeRemoved) {
      // Stay busy while the viewer decides whether the page shifted, so a
      // second tap cannot apply another action to the same entry.
      await _advanceIfStill(beforeUri);
      if (mounted) session.setBusy(false);
    } else {
      session.setBusy(false);
      _advance();
    }
  }

  Future<void> _advanceIfStill(String uri) async {
    // The viewer removes a moved entry through its own notification. Wait for a
    // frame plus the source refresh before deciding the page did not shift.
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    if (widget.entry.uri == uri) _advance();
  }

  void _advance() {
    const ShowNextEntryNotification(animate: true).dispatch(context);
  }

  Future<void> _undoLast() async {
    final step = session.lastApplied;
    if (step == null) return;
    await _undo(step);
  }

  Future<void> _undo(TriageStep step) async {
    if (session.busy) return;
    session.setBusy(true);
    TriageUndoResult result;
    try {
      result = await _undoer.undo(
        context: context,
        step: step,
        collection: widget.collection,
      );
    } catch (error, stack) {
      triageLog.w('failed to undo ${step.action.kind.name}', error, stack);
      result = const TriageUndoResult.failure();
    } finally {
      if (mounted) session.setBusy(false);
    }
    if (!mounted) return;
    if (result.success) {
      session.markUndone(step);
      showFeedback(context, FeedbackType.info, context.l10n.triageUndoSuccess);
    } else {
      showFeedback(context, FeedbackType.warn, context.l10n.triageUndoFailure);
    }
  }

  Future<void> _confirmExit() async {
    final l10n = context.l10n;
    if (!session.hasDecisions) {
      widget.onExit();
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.triageExitTitle),
        content: Text(l10n.triageExitBody(session.appliedCount, session.kept, session.skipped)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.triageStay),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.triageExit),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) widget.onExit();
  }

  void _openSettings() {
    unawaited(_openSettingsAndReload());
  }  Future<void> _openSettingsAndReload() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: TriageSettingsPage.routeName),
        builder: (_) => const TriageSettingsPage(),
      ),
    );
    if (!mounted) return;
    try {
      final pad = await const TriagePadService().defaultPad();
      if (mounted) session.updatePad(pad);
    } catch (error, stack) {
      triageLog.w('failed to reload the sorting pad', error, stack);
    }
  }
}

enum _PadMenu { history, settings, exit }

