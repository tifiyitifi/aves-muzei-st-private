import 'dart:async';
import 'dart:math' as math;

import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/view/batch_preset_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/triage/log.dart';
import 'package:aves/features/triage/model/triage_fan.dart';
import 'package:aves/features/triage/model/triage_layout.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/services/triage_pad_service.dart';
import 'package:aves/features/triage/view/triage_labels.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Binds one batch preset to each slot of a wheel, edits its shape, and holds
/// the session settings that rarely change.
///
/// This is the first page the wheel opens: there is no intermediate settings
/// list, and a slot is rebound from an inline dropdown. The page never edits a
/// preset's chain: it opens the batch preset editor, so the same chain is
/// configured in one place and reused by both batch and triage.
class TriagePadEditorPage extends StatefulWidget {
  static const routeName = '/settings/triage/pad';

  final TriagePad? pad;
  final bool createNew;

  const new({super.key, this.pad}) : createNew = false;

  const new create({super.key}) : pad = null, createNew = true;

  @override
  State<TriagePadEditorPage> createState() => _TriagePadEditorPageState();
}

class _TriagePadEditorPageState extends State<TriagePadEditorPage> {
  static const _service = TriagePadService();
  static const _presets = BatchPresetService();
  static const _createSentinel = '__create__';
  static const _undoValues = [20, 50, 100, 200];

  late final TextEditingController _name;
  late TriagePadLayout _layout;
  late List<String> _slots;
  late List<bool> _advance;
  String? _padId;

  List<BatchProfile> _profiles = const [];
  bool _loading = true;
  bool _saving = false;
  int _undoLimit = TriagePadService.defaultUndoLimit;

  bool get _isNew => _padId == null;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _layout = const TriagePadLayout();
    _slots = List<String>.filled(_layout.slotCount, '');
    _advance = List<bool>.filled(_layout.slotCount, true);
    final pad = widget.pad;
    if (pad != null) {
      _applyPad(pad);
      _loading = false;
    } else if (widget.createNew) {
      _loading = false;
    } else {
      unawaited(_loadDefaultPad());
    }
    unawaited(_loadPresets());
    unawaited(_loadUndoLimit());
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _applyPad(TriagePad pad) {
    _padId = pad.id;
    _name.text = pad.name;
    _layout = pad.layout;
    _slots = List<String>.from(pad.slots);
    _advance = List<bool>.from(pad.advanceFlags);
  }

  Future<void> _loadDefaultPad() async {
    try {
      final pad = await _service.defaultPad();
      if (!mounted) return;
      setState(() {
        _applyPad(pad);
        _loading = false;
      });
    } catch (error, stack) {
      triageLog.w('failed to load the triage pad', error, stack);
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadPresets() async {
    try {
      final profiles = await _presets.profiles();
      if (!mounted) return;
      setState(() => _profiles = profiles);
    } catch (error, stack) {
      triageLog.w('failed to load batch presets', error, stack);
    }
  }

  Future<void> _loadUndoLimit() async {
    try {
      final undoLimit = await _service.undoLimit();
      if (!mounted) return;
      setState(() => _undoLimit = _normalizedUndoLimit(undoLimit));
    } catch (error, stack) {
      triageLog.w('failed to load the triage session settings', error, stack);
    }
  }

  int _normalizedUndoLimit(int value) => _undoValues.reduce((a, b) => (a - value).abs() <= (b - value).abs() ? a : b);

  BatchProfile? _profileOf(String id) => _profiles.firstWhereOrNull((profile) => profile.id == id);

  void _resize(TriagePadLayout next) {
    final draft = TriagePad(id: _padId ?? 'draft', layout: _layout, slots: _slots, advance: _advance).copyWith(layout: next);
    setState(() {
      _layout = draft.layout;
      _slots = List<String>.from(draft.slots);
      _advance = List<bool>.from(draft.advanceFlags);
    });
  }

  void _resetPlacements() {
    setState(() => _layout = _layout.resetPlacements());
  }

  Future<void> _onSlotChanged(int index, String? value) async {
    if (value == null) return;
    if (value == _createSentinel) {
      await _createPreset(index);
      return;
    }
    setState(() => _slots[index] = value);
  }

  Future<void> _createPreset(int index) async {
    final before = _profiles.map((profile) => profile.id).toSet();
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        settings: const RouteSettings(name: BatchPresetEditorPage.routeName),
        builder: (_) => const BatchPresetEditorPage(kind: BatchProfileKind.triage),
      ),
    );
    if (created != true || !mounted) return;
    await _loadPresets();
    if (!mounted) return;
    final newest = _profiles.where((profile) => !before.contains(profile.id)).sortedBy((profile) => profile.createdAt).lastOrNull;
    if (newest != null) setState(() => _slots[index] = newest.id);
  }

  Future<void> _editPreset(BatchProfile profile) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        settings: const RouteSettings(name: BatchPresetEditorPage.routeName),
        builder: (_) => BatchPresetEditorPage(kind: profile.kind, profile: profile),
      ),
    );
    if (mounted) await _loadPresets();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final pad = TriagePad(
      id: _padId ?? TriagePad.newId(),
      name: _name.text.trim(),
      layout: _layout,
      slots: List<String>.unmodifiable(_slots),
      advance: List<bool>.unmodifiable(_advance),
    );
    try {
      await _service.savePad(pad);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error, stack) {
      triageLog.w('failed to save the triage pad', error, stack);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.genericFailureFeedback)));
    }
  }

  Future<void> _setUndoLimit(int value) async {
    setState(() => _undoLimit = value);
    await _service.setUndoLimit(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AvesScaffold(
      appBar: AppBar(
        title: Text(
          _loading
              ? l10n.settingsTriagePageTitle
              : _isNew
              ? l10n.triageSettingsNewPad
              : l10n.triageSettingsEditPad,
        ),
        actions: [
          TextButton(
            onPressed: _saving || _loading ? null : () => unawaited(_save()),
            child: Text(l10n.saveTooltip),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    controller: _name,
                    decoration: InputDecoration(labelText: l10n.triageSettingsPadName, border: const OutlineInputBorder()),
                  ),
                ),
                _buildSectionHeader(context, l10n.triageSettingsLayoutSection),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(l10n.triageSettingsPadHint, style: theme.textTheme.bodySmall),
                ),
                _TriagePadPreview(layout: _layout, slots: _slots, profiles: _profiles),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Text(l10n.triageSettingsDragHint, style: theme.textTheme.bodySmall)),
                      if (_layout.placements.any((placement) => placement != null)) TextButton(onPressed: _resetPlacements, child: Text(l10n.triageSettingsResetPositions)),
                    ],
                  ),
                ),
                _buildStepper(
                  title: l10n.triageSettingsRings,
                  value: _layout.rings,
                  min: TriagePadLayout.minRings,
                  max: TriagePadLayout.maxRings,
                  onChanged: (value) => _resize(_layout.withRings(value)),
                ),
                for (var ring = 0; ring < _layout.rings; ring++)
                  _buildStepper(
                    title: l10n.triageSettingsRing(ring + 1),
                    value: _layout.ringSlots[ring],
                    min: TriagePadLayout.minSlotsPerRing,
                    max: TriagePadLayout.maxSlotsPerRing,
                    onChanged: (value) => _resize(_layout.withRingSlots(ring, value)),
                  ),
                ListTile(
                  title: Text(l10n.triageSettingsArcSpan),
                  subtitle: Slider(
                    value: _layout.arcSpanDeg,
                    min: TriagePadLayout.minArcSpan,
                    max: TriagePadLayout.maxArcSpan,
                    divisions: 6,
                    label: l10n.triageSettingsArcSpanValue(_layout.arcSpanDeg.round()),
                    onChanged: (value) => setState(() => _layout = _layout.copyWith(arcSpanDeg: value)),
                  ),
                  trailing: Text(l10n.triageSettingsArcSpanValue(_layout.arcSpanDeg.round())),
                ),
                ListTile(
                  title: Text(l10n.triageSettingsButtonSize),
                  trailing: DropdownButton<TriageButtonSize>(
                    value: _layout.size,
                    items: [
                      DropdownMenuItem(value: TriageButtonSize.compact, child: Text(l10n.triageSettingsSizeCompact)),
                      DropdownMenuItem(value: TriageButtonSize.regular, child: Text(l10n.triageSettingsSizeRegular)),
                      DropdownMenuItem(value: TriageButtonSize.large, child: Text(l10n.triageSettingsSizeLarge)),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _layout = _layout.copyWith(size: value));
                    },
                  ),
                ),
                if (_isDense(context)) _buildDenseHint(context),
                _buildSectionHeader(context, l10n.triageSettingsPresetsSection),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(l10n.triageSettingsPresetsHint, style: theme.textTheme.bodySmall),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Text(l10n.triageSettingsAdvanceHint, style: theme.textTheme.bodySmall),
                ),
                for (var ring = 0; ring < _layout.rings; ring++) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 4),
                    child: Text(l10n.triageSettingsRing(ring + 1), style: theme.textTheme.labelLarge),
                  ),
                  for (var index = 0; index < _layout.ringSlots[ring]; index++) _buildSlotTile(context, _layout.ringOffsets[ring] + index),
                ],
                const SizedBox(height: 24),
                // The divider is the contract: above it the draft is saved with
                // the Save button, below it every change is persisted immediately.
                const Divider(height: 1, thickness: 1),
                _buildSectionHeader(context, l10n.triageSettingsSessionSection),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(l10n.triageSettingsSessionHint, style: theme.textTheme.bodySmall),
                ),
                ListTile(
                  leading: const Icon(AIcons.discard),
                  title: Text(l10n.triageSettingsUndoLimit),
                  subtitle: Text(l10n.triageSettingsUndoLimitDescription),
                  trailing: DropdownButton<int>(
                    value: _undoLimit,
                    items: _undoValues
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(l10n.triageSettingsUndoLimitValue(value)),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value != null) unawaited(_setUndoLimit(value));
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(l10n.triageSettingsAnchorHint, style: theme.textTheme.bodySmall),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  /// A rough fit check against the shortest side of this device, shown next to
  /// the layout controls. The wheel still never overlaps; this only warns that
  /// the buttons would be small.
  bool _isDense(BuildContext context) {
    final media = MediaQuery.sizeOf(context);
    final plan = TriageFanPlan.fit(
      ringSlots: _layout.ringSlots,
      buttonDiameter: _layout.size.diameter,
      arcSpanDeg: _layout.arcSpanDeg,
      hubRadius: 30,
      availableRadius: media.shortestSide * .58,
    );
    return plan.diameter < 44;
  }

  Widget _buildDenseHint(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, size: 18, color: theme.colorScheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              context.l10n.triageSettingsDenseButtons,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlotTile(BuildContext context, int index) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final id = _slots[index];
    final profile = _profileOf(id);
    final missing = id.isNotEmpty && profile == null;
    final value = profile != null ? profile.id : (id.isEmpty ? '' : null);
    final advances = index < _advance.length ? _advance[index] : true;
    return ListTile(
      contentPadding: const EdgeInsetsDirectional.fromSTEB(16, 0, 8, 0),
      title: Text(l10n.triageSlotTitle(index + 1)),
      subtitle: Text(
        missing
            ? l10n.triageSettingsPresetMissingDescription
            : profile == null
            ? l10n.triageSettingsEmptySlot
            : '${advances ? l10n.triageSlotAdvances : l10n.triageSlotStays} · ${triagePresetDescription(context, profile)}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 120,
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              hint: Text(missing ? l10n.triageSettingsPresetMissing : l10n.triageSettingsNoPreset, overflow: TextOverflow.ellipsis),
              items: [
                DropdownMenuItem(
                  value: '',
                  child: Text(l10n.triageSettingsEmptySlot, overflow: TextOverflow.ellipsis),
                ),
                for (final candidate in _profiles)
                  DropdownMenuItem(
                    value: candidate.id,
                    child: Text(batchPresetDisplayName(context, candidate), overflow: TextOverflow.ellipsis),
                  ),
                DropdownMenuItem(
                  value: _createSentinel,
                  child: Text(l10n.triageSettingsNewPreset, overflow: TextOverflow.ellipsis),
                ),
              ],
              onChanged: (value) => unawaited(_onSlotChanged(index, value)),
            ),
          ),
          if (profile != null) ...[
            IconButton(
              tooltip: advances ? l10n.triageSlotAdvanceOn : l10n.triageSlotAdvanceOff,
              visualDensity: VisualDensity.compact,
              color: advances ? null : theme.colorScheme.primary,
              icon: Icon(advances ? AIcons.nextFrame : AIcons.pause),
              onPressed: () => setState(() => _advance[index] = !advances),
            ),
            IconButton(
              tooltip: l10n.settingsTriagePageTitle,
              visualDensity: VisualDensity.compact,
              icon: const Icon(AIcons.settings),
              onPressed: () => unawaited(_editPreset(profile)),
            ),
          ] else ...[
            const SizedBox(width: 40),
            const SizedBox(width: 40),
          ],
        ],
      ),
    );
  }

  Widget _buildStepper({
    required String title,
    required int value,
    required int min,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    return ListTile(
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(AIcons.remove),
            onPressed: value > min ? () => onChanged(value - 1) : null,
          ),
          Text('$value'),
          IconButton(
            icon: const Icon(AIcons.add),
            onPressed: value < max ? () => onChanged(value + 1) : null,
          ),
        ],
      ),
    );
  }
}

/// A compact schematic of the wheel: hub, rings and the first action icon.
class _TriagePadPreview extends StatelessWidget {
  final TriagePadLayout layout;
  final List<String> slots;
  final List<BatchProfile> profiles;

  const new({required this.layout, required this.slots, required this.profiles});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: AspectRatio(
        aspectRatio: 1.4,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .4),
            borderRadius: BorderRadius.circular(16),
          ),
          child: CustomPaint(
            painter: _WheelPreviewPainter(
              layout: layout,
              slots: slots,
              profiles: profiles,
              hubColor: theme.colorScheme.primary,
              dotColor: theme.colorScheme.secondaryContainer,
              textStyle: theme.textTheme.labelSmall ?? const TextStyle(fontSize: 9),
            ),
          ),
        ),
      ),
    );
  }
}

class _WheelPreviewPainter extends CustomPainter {
  final TriagePadLayout layout;
  final List<String> slots;
  final List<BatchProfile> profiles;
  final Color hubColor;
  final Color dotColor;
  final TextStyle textStyle;

  const new({
    required this.layout,
    required this.slots,
    required this.profiles,
    required this.hubColor,
    required this.dotColor,
    required this.textStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final hub = Offset(size.width - 34, size.height - 22);
    final base = math.atan2(size.height / 2 - hub.dy, size.width / 2 - hub.dx);
    const previewHubRadius = 30.0;
    final available = math.min(hub.dx, hub.dy);
    final plan = TriageFanPlan.fit(
      ringSlots: layout.ringSlots,
      buttonDiameter: layout.size.diameter * .55,
      arcSpanDeg: layout.arcSpanDeg,
      hubRadius: previewHubRadius,
      availableRadius: available,
    );
    final centres = TriageFanGeometry.resolve(
      plan: plan,
      layout: layout,
      hub: hub,
      baseAngleRad: base,
      hubRadius: previewHubRadius,
      availableRadius: available,
    );
    canvas.drawCircle(hub, 10, Paint()..color = hubColor);
    final radius = plan.diameter / 2;
    for (var slot = 0; slot < centres.length && slot < slots.length; slot++) {
      final centre = centres[slot];
      canvas.drawCircle(centre, radius, Paint()..color = dotColor);
      final profile = profiles.firstWhereOrNull((profile) => profile.id == slots[slot]);
      if (profile != null) {
        final label = profile.name.isEmpty ? '•' : (profile.name.length > 2 ? profile.name.substring(0, 2) : profile.name);
        final painter = TextPainter(
          text: TextSpan(
            text: label,
            style: textStyle.copyWith(color: hubColor),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        painter.paint(canvas, centre - Offset(painter.width / 2, painter.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WheelPreviewPainter oldDelegate) => oldDelegate.layout != layout || oldDelegate.slots != slots || oldDelegate.profiles != profiles;
}
