import 'dart:async';
import 'dart:math' as math;

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/triage/log.dart';
import 'package:aves/features/triage/model/triage_fan.dart';
import 'package:aves/features/triage/model/triage_session.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/features/triage/services/triage_pad_service.dart';
import 'package:aves/features/triage/services/triage_preset_runner.dart';
import 'package:aves/features/triage/services/triage_undo_service.dart';
import 'package:aves/features/triage/view/triage_history_sheet.dart';
import 'package:aves/features/triage/view/triage_labels.dart';
import 'package:aves/features/triage/view/triage_pad_editor_page.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/action_mixins/feedback.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/viewer/controls/notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The floating triage wheel.
///
/// A draggable hub sits where the thumb already is; tapping it fans the preset
/// buttons out on a half arc toward the screen centre. The session controls sit
/// below the hub, on the other side of the fan: settings, history and exit.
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
  static const double _hubDiameter = 60;
  static const double _controlSize = 44;
  static const double _controlGap = 8;

  /// Height the session controls need under (or over) the hub.
  static const double _controlExtent = 10 + _controlSize + 8;

  /// Height of the bottom pill, reserved so the hub never drags into it.
  static const double _pillExtent = 40 + 12;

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
      triageLog.w('failed to load the triage presets', error, stack);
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
              ..._buildPill(context, padding),
              ..._buildSessionControls(context, hub, size),
              _buildHub(context, hub, size, padding),
            ];
            return Stack(children: children);
          },
        );
      },
    );
  }

  Offset _clampHub(Offset anchor, Size size, EdgeInsets padding) {
    // The hub lives in the lower half: the fan has to point up, away from the
    // controls and the bottom pill, or a fan aimed at the screen centre would
    // sweep into them from the upper half.
    final minX = padding.left + _hubDiameter / 2 + 24;
    final maxX = size.width - padding.right - _hubDiameter / 2 - 24;
    final minY = math.max(padding.top + _hubDiameter / 2 + _controlExtent, size.height * .52);
    final maxY = size.height - padding.bottom - _hubDiameter / 2 - _controlExtent - _pillExtent;
    return Offset(
      (anchor.dx * size.width).clamp(minX, math.max(minX, maxX)),
      (anchor.dy * size.height).clamp(minY, math.max(minY, maxY)),
    );
  }

  List<Widget> _buildFan(BuildContext context, Offset hub, Size size, EdgeInsets padding, bool binEnabled) {
    if (!session.expanded) return const [];
    final layout = session.pad.layout;
    final centre = Offset(size.width / 2, size.height / 2);
    final base = math.atan2(centre.dy - hub.dy, centre.dx - hub.dx);
    final plan = TriageFanPlan.fit(
      ringSlots: layout.ringSlots,
      buttonDiameter: layout.size.diameter,
      arcSpanDeg: layout.arcSpanDeg,
      hubRadius: _hubDiameter / 2,
      availableRadius: _availableRadius(hub, base, layout.arcSpanRad, size, padding),
    );
    final diameter = plan.diameter;
    final widgets = <Widget>[];
    for (var ring = 0; ring < layout.rings; ring++) {
      final count = layout.ringSlots[ring];
      for (var index = 0; index < count; index++) {
        final slotIndex = layout.ringOffsets[ring] + index;
        if (slotIndex >= session.pad.slots.length) continue;
        final presetId = session.pad.slots[slotIndex];
        final preset = presetId.isEmpty ? null : _presets[presetId];
        final buttonCentre = plan.centreAt(hub: hub, baseAngleRad: base, ring: ring, index: index, count: count);
        final binBlocked = preset != null && !binEnabled && preset.actions.any((action) => action.enabled && action.kind == BatchToolKind.fileTrash);
        final unconfigured = preset != null && preset.actions.any((action) => action.enabled && !action.isConfigured);
        final unavailable = binBlocked || unconfigured;
        widgets.add(
          Positioned(
            left: buttonCentre.dx - diameter / 2,
            top: buttonCentre.dy - diameter / 2,
            width: diameter,
            height: diameter,
            child: _buildPresetButton(context, preset, unavailable, binBlocked: binBlocked, diameter: diameter),
          ),
        );
      }
    }
    return widgets;
  }

  /// The smallest safe radius along the fan's sweep.
  ///
  /// The fan is fitted as a whole, so the wheel never clamps one button inward
  /// while its neighbour stays put: that is what makes buttons overlap.
  double _availableRadius(Offset hub, double baseAngle, double spanRad, Size size, EdgeInsets padding) {
    var min = double.infinity;
    const samples = 12;
    for (var index = 0; index <= samples; index++) {
      final angle = baseAngle - spanRad / 2 + spanRad * index / samples;
      final distance = _maxRadius(hub, angle, size, padding);
      if (distance < min) min = distance;
    }
    return min.isFinite ? min : size.longestSide;
  }

  double _maxRadius(Offset hub, double angle, Size size, EdgeInsets padding) {
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    var radius = double.infinity;
    if (cos.abs() > 1e-6) {
      radius = math.min(radius, cos > 0 ? (size.width - padding.right - hub.dx) / cos : (padding.left - hub.dx) / cos);
    }
    if (sin.abs() > 1e-6) {
      radius = math.min(radius, sin > 0 ? (size.height - padding.bottom - hub.dy) / sin : (padding.top - hub.dy) / sin);
    }
    return math.max(0.0, radius);
  }

  Widget _buildPresetButton(BuildContext context, BatchProfile? preset, bool unavailable, {required bool binBlocked, required double diameter}) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final enabled = !session.busy && preset != null && !unavailable;
    final label = preset == null ? l10n.triageSettingsEmptySlot : triagePresetLabel(context, preset);
    final count = preset == null ? 0 : session.countForPreset(preset.id);
    final iconSize = math.min(22.0, diameter * .42);
    final fontSize = (diameter * .15).clamp(7.0, 10.0);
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
                  padding: EdgeInsets.all(diameter * .1),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        preset == null ? AIcons.add : triagePresetIcon(preset),
                        size: iconSize,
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
                            fontSize: fontSize,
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
        child: Material(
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
      ),
    );
  }

  /// Settings, history and exit, in a row under the hub and away from the fan.
  List<Widget> _buildSessionControls(BuildContext context, Offset hub, Size size) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final towardsCentre = hub.dx <= size.width / 2 ? 1.0 : -1.0;
    final top = hub.dy + _hubDiameter / 2 + 10;
    final controls = <(IconData, String, VoidCallback?, int)>[
      (AIcons.settings, l10n.triageWheelSettings, session.busy ? null : _openSettings, 0),
      (AIcons.history, l10n.triageHistoryTitle, session.busy ? null : () => unawaited(_openHistory()), session.undoPlan.length),
      (Icons.logout, l10n.triageExit, session.busy ? null : () => unawaited(_confirmExit()), 0),
    ];
    return [
      for (var index = 0; index < controls.length; index++)
        Positioned(
          left: hub.dx + towardsCentre * index * (_controlSize + _controlGap) - _controlSize / 2,
          top: top,
          width: _controlSize,
          height: _controlSize,
          child: _buildControlButton(context, theme: theme, icon: controls[index].$1, tooltip: controls[index].$2, onTap: controls[index].$3, count: controls[index].$4),
        ),
    ];
  }

  Widget _buildControlButton(
    BuildContext context, {
    required ThemeData theme,
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
    required int count,
  }) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: theme.colorScheme.surface,
        shape: const CircleBorder(),
        elevation: enabled ? 3 : 0,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Center(child: Icon(icon, size: 20, color: enabled ? theme.colorScheme.onSurface : theme.disabledColor)),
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
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildPill(BuildContext context, EdgeInsets padding) {
    final theme = Theme.of(context);
    final l10n = context.l10n;
    final controls = <(IconData, String, bool, VoidCallback?)>[
      (triageUndoIcon(session.undoableCount), l10n.triageUndo, session.lastApplied?.isUndoable == true && !session.busy, () => unawaited(_undoLast())),
      (AIcons.checked, l10n.triageKept, !session.busy, _keep),
      if (!session.autoAdvance) (Icons.skip_next, l10n.triageNext, !session.busy, _next),
    ];
    // The pill is the one-tap path through the queue: keep, skip and the quick
    // undo. The history sheet takes the same undo further back, several steps at
    // a time.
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
    // Snap horizontally only when the hub is near a side, so a deliberate
    // mid-edge position is preserved; the vertical band is already the thumb's.
    var x = hub.dx / size.width;
    const snapDistance = 110.0;
    if (hub.dx < padding.left + snapDistance) {
      x = .06;
    } else if (hub.dx > size.width - padding.right - snapDistance) {
      x = .94;
    }
    final y = hub.dy / size.height;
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

  Future<void> _openHistory() async {
    final target = await showTriageHistory(context: context, session: session);
    if (target == null || !mounted) return;
    await _undoThrough(target);
  }

  Future<void> _undoLast() async {
    final step = session.lastApplied;
    if (step == null || !step.isUndoable) return;
    await _undoThrough(step);
  }

  /// Walks the inverse plan backwards from the newest step down to [target].
  ///
  /// One failure stops the walk: the remaining steps are still applied, so the
  /// journal stays consistent and the user can retry or forget the blocker.
  Future<void> _undoThrough(TriageStep target) async {
    if (session.busy) return;
    final plan = session.undoPlanTo(target);
    if (plan.isEmpty) return;
    session.setBusy(true);
    var undone = 0;
    var failed = false;
    for (final step in plan) {
      TriageUndoResult result;
      try {
        result = await _undoer.undo(context: context, step: step, collection: widget.collection);
      } catch (error, stack) {
        triageLog.w('failed to undo ${step.presetId}', error, stack);
        result = const TriageUndoResult.failure();
      }
      if (!mounted) return;
      if (!result.success) {
        failed = true;
        break;
      }
      session.markUndone(step);
      undone++;
    }
    if (!mounted) return;
    session.setBusy(false);
    if (failed) {
      showFeedback(context, FeedbackType.warn, context.l10n.triageUndoFailure);
    } else if (undone > 1) {
      showFeedback(context, FeedbackType.info, context.l10n.triageUndoMany(undone));
    } else {
      showFeedback(context, FeedbackType.info, context.l10n.triageUndoSuccess);
    }
  }

  void _openSettings() {
    unawaited(_openSettingsAndReload());
  }

  Future<void> _openSettingsAndReload() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: TriagePadEditorPage.routeName),
        builder: (_) => const TriagePadEditorPage(),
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
      triageLog.w('failed to reload the triage pad', error, stack);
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

IconData triageUndoIcon(int count) => AIcons.discard;
