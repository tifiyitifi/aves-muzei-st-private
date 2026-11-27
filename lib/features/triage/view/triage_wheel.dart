import 'dart:async';
import 'dart:math' as math;

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/triage/log.dart';
import 'package:aves/features/triage/model/triage_session.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/features/triage/services/triage_pad_service.dart';
import 'package:aves/features/triage/services/triage_preset_runner.dart';
import 'package:aves/features/triage/services/triage_undo_service.dart';
import 'package:aves/features/triage/view/triage_history_sheet.dart';
import 'package:aves/features/triage/view/triage_labels.dart';
import 'package:aves/features/triage/view/triage_settings_page.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/action_mixins/feedback.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/viewer/controls/notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The floating sorting wheel.
///
/// A draggable hub sits where the thumb already is; tapping it fans the preset
/// buttons out on a half arc toward the screen centre. Session controls (keep,
/// next, undo, menu) stay next to the hub and never occupy a preset slot.
class TriageWheel extends StatefulWidget {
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
  State<TriageWheel> createState() => _TriageWheelState();
}

class _TriageWheelState extends State<TriageWheel> with FeedbackMixin {
  static const TriagePresetRunner _runner = TriagePresetRunner();
  static const TriageUndoService _undoer = TriageUndoService();
  static const TriagePadService _pads = TriagePadService();
  static const _hubDiameter = 60.0;

  Map<String, BatchProfile> _presets = const {};
  Offset? _dragAnchor;

  TriageSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPresets());
  }

  Future<void> _loadPresets() async {
    try {
      final profiles = await const BatchPresetService().profiles();
      if (!mounted) return;
      setState(() => _presets = {for (final profile in profiles) profile.id: profile});
    } catch (error, stack) {
      triageLog.w('failed to load the sorting presets', error, stack);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final binEnabled = context.select<Settings, bool>((settings) => settings.enableBin);
    final layout = session.pad.layout;
    final anchor = _dragAnchor ?? Offset(layout.anchorX, layout.anchorY);
    final hub = _clampHub(anchor, size, padding);
    return LayoutBuilder(
      builder: (context, constraints) {
        return ListenableBuilder(
          listenable: session,
          builder: (context, child) {
            final children = <Widget>[
              ..._buildFan(context, hub, size, padding, binEnabled),
              ..._buildControls(context, padding),
              _buildHub(context, hub, size, padding),
            ];
            return Stack(children: children);
          },
        );
      },
    );
  }

  Offset _clampHub(Offset anchor, Size size, EdgeInsets padding) {
    // Leave room for the menu button that hangs off the hub's corner, otherwise
    // a hub snapped to an edge would draw its menu half off screen.
    final minX = padding.left + _hubDiameter / 2 + 44;
    final maxX = size.width - padding.right - _hubDiameter / 2 - 44;
    final minY = padding.top + _hubDiameter / 2 + 44;
    final maxY = size.height - padding.bottom - _hubDiameter / 2 - 44;
    return Offset(
      (anchor.dx * size.width).clamp(minX, math.max(minX, maxX)),
      (anchor.dy * size.height).clamp(minY, math.max(minY, maxY)),
    );
  }

  List<Widget> _buildFan(BuildContext context, Offset hub, Size size, EdgeInsets padding, bool binEnabled) {
    if (!session.expanded) return const [];
    final layout = session.pad.layout;
    final diameter = layout.size.diameter;
    final centre = Offset(size.width / 2, size.height / 2);
    final base = math.atan2(centre.dy - hub.dy, centre.dx - hub.dx);
    final count = layout.slotsPerRing;
    final step = count <= 1 ? 0.0 : layout.arcSpanRad / (count - 1);
    final widgets = <Widget>[];
    for (var ring = 0; ring < layout.rings; ring++) {
      for (var index = 0; index < count; index++) {
        final slotIndex = ring * count + index;
        if (slotIndex >= session.pad.slots.length) continue;
        final presetId = session.pad.slots[slotIndex];
        final preset = presetId.isEmpty ? null : _presets[presetId];
        final angle = base + (index - (count - 1) / 2) * step;
        final desired = _hubDiameter / 2 + diameter / 2 + 22 + ring * (diameter + 14);
        final maxRadius = _maxRadius(hub, angle, size, padding, diameter / 2 + 10);
        final minRadius = _hubDiameter / 2 + diameter / 2 + 8;
        final radius = desired.clamp(minRadius, math.max(minRadius, maxRadius)).toDouble();
        final buttonCentre = hub + Offset(math.cos(angle), math.sin(angle)) * radius;
        final binBlocked = preset != null && !binEnabled && preset.actions.any((action) => action.enabled && action.kind == BatchToolKind.fileTrash);
        final unconfigured = preset != null && preset.actions.any((action) => action.enabled && !action.isConfigured);
        final unavailable = binBlocked || unconfigured;
        widgets.add(
          Positioned(
            left: buttonCentre.dx - diameter / 2,
            top: buttonCentre.dy - diameter / 2,
            width: diameter,
            height: diameter,
            child: _buildPresetButton(context, preset, unavailable, binBlocked: binBlocked),
          ),
        );
      }
    }
    return widgets;
  }

  double _maxRadius(Offset hub, double angle, Size size, EdgeInsets padding, double margin) {
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    final maxX = cos > 0 ? (size.width - padding.right - margin - hub.dx) / cos : (padding.left + margin - hub.dx) / cos;
    final maxY = sin > 0 ? (size.height - padding.bottom - margin - hub.dy) / sin : (padding.top + margin - hub.dy) / sin;
    return math.max(0.0, math.min(maxX, maxY));
  }

  Widget _buildPresetButton(BuildContext context, BatchProfile? preset, bool unavailable, {required bool binBlocked}) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final enabled = !session.busy && preset != null && !unavailable;
    final label = preset == null ? l10n.triageSettingsEmptySlot : triagePresetLabel(context, preset);
    final count = preset == null ? 0 : session.countForPreset(preset.id);
    return Tooltip(
      message: preset == null
          ? l10n.triageSettingsNoPreset
          : binBlocked
          ? l10n.triageWheelTrashUnavailable
          : unavailable
          ? l10n.batchEditorActionUnconfigured
          : triagePresetDescription(context, preset),
      child: Material(
        color: enabled ? theme.colorScheme.secondaryContainer : theme.colorScheme.surfaceContainerHighest.withValues(alpha: .7),
        shape: const CircleBorder(),
        elevation: enabled ? 3 : 0,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          // An empty or unavailable slot is a configuration shortcut, not a
          // dead button: tapping it opens the page where it can be fixed.
          onTap: session.busy
              ? null
              : preset == null || unavailable
              ? _openSettings
              : () => unawaited(_apply(preset)),
          onLongPress: _openSettings,
          child: Stack(
            children: [
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        preset == null ? AIcons.add : triagePresetIcon(preset),
                        size: 22,
                        color: enabled ? theme.colorScheme.onSecondaryContainer : theme.disabledColor,
                      ),
                      const SizedBox(height: 2),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 9,
                            height: 1.05,
                            color: enabled ? theme.colorScheme.onSecondaryContainer : theme.disabledColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (count > 0)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(color: theme.colorScheme.primary, borderRadius: BorderRadius.circular(8)),
                    child: Text('$count', style: theme.textTheme.labelSmall?.copyWith(fontSize: 9, color: theme.colorScheme.onPrimary)),
                  ),
                ),
              if (unavailable)
                Center(child: Icon(Icons.block, size: 14, color: theme.colorScheme.error)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHub(BuildContext context, Offset hub, Size size, EdgeInsets padding) {
    final theme = Theme.of(context);
    return Positioned(
      left: hub.dx - _hubDiameter / 2,
      top: hub.dy - _hubDiameter / 2,
      width: _hubDiameter,
      height: _hubDiameter,
      child: GestureDetector(
        onPanStart: (_) => setState(() => _dragAnchor = Offset(hub.dx / size.width, hub.dy / size.height)),
        onPanUpdate: (details) {
          final current = _dragAnchor ?? Offset(hub.dx / size.width, hub.dy / size.height);
          final dx = (current.dx + details.delta.dx / size.width).clamp(.06, .94);
          final dy = (current.dy + details.delta.dy / size.height).clamp(.06, .94);
          setState(() => _dragAnchor = Offset(dx, dy));
        },
        onPanEnd: (_) => unawaited(_finishDrag(size, padding)),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: theme.colorScheme.primary,
              shape: const CircleBorder(),
              elevation: 8,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => session.setExpanded(!session.expanded),
                child: Center(
                  child: session.busy
                      ? SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: theme.colorScheme.onPrimary),
                        )
                      : Icon(session.expanded ? Icons.close : AIcons.sort, color: theme.colorScheme.onPrimary, size: 28),
                ),
              ),
            ),
            Positioned(
              right: -8,
              top: -8,
              child: _buildMenu(context, theme),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenu(BuildContext context, ThemeData theme) {
    return SizedBox(
      width: 30,
      height: 30,
      child: PopupMenuButton<_WheelMenu>(
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
        padding: EdgeInsets.zero,
        iconSize: 18,
        onSelected: (value) {
          switch (value) {
            case .history:
              unawaited(showTriageHistory(context: context, session: session, onUndo: (step) => unawaited(_undo(step))));
            case .settings:
              _openSettings();
            case .exit:
              unawaited(_confirmExit());
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(value: _WheelMenu.history, child: Text(context.l10n.triageHistoryTitle)),
          PopupMenuItem(value: _WheelMenu.settings, child: Text(context.l10n.settingsTriagePageTitle)),
          PopupMenuItem(value: _WheelMenu.exit, child: Text(context.l10n.triageExit)),
        ],
        child: Material(
          color: theme.colorScheme.surface,
          shape: const CircleBorder(),
          elevation: 3,
          child: Icon(Icons.more_vert, size: 16, color: theme.colorScheme.onSurface),
        ),
      ),
    );
  }

  List<Widget> _buildControls(BuildContext context, EdgeInsets padding) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final controls = <(IconData, String, bool, VoidCallback?)>[
      (triageUndoIcon(session.undoableCount), l10n.triageUndo, session.lastApplied?.isUndoable == true && !session.busy, () => unawaited(_undoLast())),
      (AIcons.checked, l10n.triageKept, !session.busy, _keep),
      if (!session.autoAdvance) (Icons.skip_next, l10n.triageNext, !session.busy, _next),
    ];
    // Session controls live in one bottom-centre pill, not around the hub: the
    // fan can reach any angle, but the bottom centre is always free, always
    // thumb-reachable, and cannot collide with a preset button.
    return [
      Positioned(
        left: 0,
        right: 0,
        bottom: padding.bottom + 12,
        child: Center(
          child: Material(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(26),
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (icon, label, enabled, onPressed) in controls)
                    IconButton(
                      tooltip: label,
                      iconSize: 20,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(icon, color: enabled ? theme.colorScheme.onSurface : theme.disabledColor),
                      onPressed: enabled ? onPressed : null,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ];
  }

  Future<void> _finishDrag(Size size, EdgeInsets padding) async {
    final anchor = _dragAnchor;
    if (anchor == null) return;
    final hub = _clampHub(anchor, size, padding);
    // Snap only when the hub is near a corner, so a deliberate mid-edge position
    // is preserved.
    var x = hub.dx / size.width;
    var y = hub.dy / size.height;
    const snapDistance = 110.0;
    if (hub.dx < padding.left + snapDistance) {
      x = .06;
    } else if (hub.dx > size.width - padding.right - snapDistance) {
      x = .94;
    }
    if (hub.dy < padding.top + snapDistance) {
      y = .10;
    } else if (hub.dy > size.height - padding.bottom - snapDistance) {
      y = .88;
    }
    final next = session.pad.copyWith(layout: session.pad.layout.copyWith(anchorX: x, anchorY: y));
    setState(() => _dragAnchor = null);
    session.updatePad(next);
    try {
      await _pads.savePad(next);
    } catch (error, stack) {
      triageLog.w('failed to save the wheel position', error, stack);
    }
  }

  Future<void> _apply(BatchProfile? preset) async {
    if (preset == null) {
      _openSettings();
      return;
    }
    if (session.busy) return;
    final entry = widget.entry;
    if (entry.trashed) return;

    final beforeUri = entry.uri;
    session.setBusy(true);
    TriageApplyResult result;
    try {
      result = await _runner.apply(context: context, entry: entry, preset: preset);
    } catch (error, stack) {
      triageLog.w('failed to apply preset ${preset.id}', error, stack);
      result = const TriageApplyResult.failure();
    }
    if (!mounted) return;

    if (!result.success) {
      session.setBusy(false);
      showFeedback(context, FeedbackType.warn, result.message == 'permission' ? context.l10n.triageActionFailed : context.l10n.triagePresetFailed);
      return;
    }
    if (result.noop) {
      session.recordNoop(preset.id);
      session.setBusy(false);
      if (session.autoAdvance) _advance();
      return;
    }
    final step = result.step;
    if (step != null) {
      session.record(step);
      if (!step.isUndoable) showFeedback(context, FeedbackType.warn, context.l10n.triageActionNonUndoableWarning);
    } else {
      session.recordNoop(preset.id);
    }
    if (result.entryMayBeRemoved) {
      await _advanceIfStill(beforeUri);
      if (mounted) session.setBusy(false);
    } else {
      session.setBusy(false);
      if (session.autoAdvance) _advance();
    }
  }

  Future<void> _advanceIfStill(String uri) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    if (widget.entry.uri == uri && session.autoAdvance) _advance();
  }

  void _advance() => const ShowNextEntryNotification(animate: true).dispatch(context);

  void _keep() {
    session.markKept();
    if (session.autoAdvance) _advance();
  }

  void _next() {
    session.markSkipped();
    _advance();
  }

  Future<void> _undoLast() async {
    final step = session.lastApplied;
    if (step == null || !step.isUndoable) return;
    await _undo(step);
  }

  Future<void> _undo(TriageStep step) async {
    if (session.busy) return;
    session.setBusy(true);
    TriageUndoResult result;
    try {
      result = await _undoer.undo(context: context, step: step, collection: widget.collection);
    } catch (error, stack) {
      triageLog.w('failed to undo ${step.presetId}', error, stack);
      result = const TriageUndoResult.failure();
    }
    if (!mounted) return;
    session.setBusy(false);
    if (result.success) {
      session.markUndone(step);
      showFeedback(context, FeedbackType.info, context.l10n.triageUndoSuccess);
    } else {
      showFeedback(context, FeedbackType.warn, context.l10n.triageUndoFailure);
    }
  }

  void _openSettings() {
    unawaited(_openSettingsAndReload());
  }

  Future<void> _openSettingsAndReload() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: TriageSettingsPage.routeName),
        builder: (_) => const TriageSettingsPage(),
      ),
    );
    if (!mounted) return;
    await _loadPresets();
    try {
      final pad = await _pads.defaultPad();
      final autoAdvance = await _pads.autoAdvance();
      if (mounted) {
        session.updatePad(pad);
        session.setAutoAdvance(autoAdvance);
      }
    } catch (error, stack) {
      triageLog.w('failed to reload the sorting pad', error, stack);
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
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.triageStay)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.triageExit)),
        ],
      ),
    );
    if (confirmed == true && mounted) widget.onExit();
  }
}

enum _WheelMenu { history, settings, exit }

IconData triageUndoIcon(int count) => AIcons.discard;
