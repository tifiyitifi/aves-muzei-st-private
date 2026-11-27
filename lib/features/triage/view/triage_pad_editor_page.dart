import 'dart:async';
import 'dart:math' as math;

import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/view/batch_preset_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/triage/log.dart';
import 'package:aves/features/triage/model/triage_layout.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/services/triage_pad_service.dart';
import 'package:aves/features/triage/view/triage_labels.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Binds one batch preset to each slot of a wheel and edits its shape.
///
/// The page never edits a preset's chain: it opens the batch preset editor, so
/// the same chain is configured in one place and reused by both batch and
/// sorting.
class TriagePadEditorPage extends StatefulWidget {
  static const routeName = '/settings/triage/pad';

  final TriagePad? pad;

  const new({super.key, this.pad});

  @override
  State<TriagePadEditorPage> createState() => _TriagePadEditorPageState();
}

class _TriagePadEditorPageState extends State<TriagePadEditorPage> {
  static const _service = TriagePadService();
  static const _presets = BatchPresetService();

  late final TextEditingController _name = TextEditingController(text: widget.pad?.name ?? '');
  late TriagePadLayout _layout = widget.pad?.layout ?? const TriagePadLayout();
  late List<String> _slots = List<String>.from(widget.pad?.slots ?? TriagePad.defaultSeedPresetIds);
  List<BatchProfile> _profiles = const [];
  bool _saving = false;

  bool get _isNew => widget.pad == null;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPresets());
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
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

  BatchProfile? _profileOf(String id) => _profiles.firstWhereOrNull((profile) => profile.id == id);

  void _resize(TriagePadLayout next) {
    setState(() {
      _layout = next;
      final resized = List<String>.filled(next.slotCount, '');
      for (var index = 0; index < resized.length && index < _slots.length; index++) {
        resized[index] = _slots[index];
      }
      _slots = resized;
    });
  }

  Future<void> _pickPreset(int index) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (context) => _PresetPicker(
        profiles: _profiles,
        currentId: _slots[index],
      ),
    );
    if (selected == null || !mounted) return;
    if (selected == _PresetPicker.create) {
      await _createPreset(index);
      return;
    }
    setState(() => _slots[index] = selected);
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
    final newest = _profiles
        .where((profile) => !before.contains(profile.id))
        .sortedBy((profile) => profile.createdAt)
        .lastOrNull;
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
      id: widget.pad?.id ?? TriagePad.newId(),
      name: _name.text.trim(),
      layout: _layout,
      slots: List.unmodifiable(_slots),
    );
    try {
      await _service.savePad(pad);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error, stack) {
      triageLog.w('failed to save the sorting pad', error, stack);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.genericFailureFeedback)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AvesScaffold(
      appBar: AppBar(
        title: Text(_isNew ? l10n.triageSettingsNewPad : l10n.triageSettingsEditPad),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => unawaited(_save()),
            child: Text(l10n.saveTooltip),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _name,
              decoration: InputDecoration(labelText: l10n.triageSettingsPadName, border: const OutlineInputBorder()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(l10n.triageSettingsLayoutSection, style: theme.textTheme.titleMedium),
          ),
          _TriagePadPreview(layout: _layout, slots: _slots, profiles: _profiles),
          _buildStepper(
            title: l10n.triageSettingsRings,
            value: _layout.rings,
            min: TriagePadLayout.minRings,
            max: TriagePadLayout.maxRings,
            onChanged: (value) => _resize(_layout.copyWith(rings: value)),
          ),
          _buildStepper(
            title: l10n.triageSettingsSlotsPerRing,
            value: _layout.slotsPerRing,
            min: TriagePadLayout.minSlotsPerRing,
            max: TriagePadLayout.maxSlotsPerRing,
            onChanged: (value) => _resize(_layout.copyWith(slotsPerRing: value)),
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
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(l10n.triageSettingsPresetsSection, style: theme.textTheme.titleMedium),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(l10n.triageSettingsPresetsHint, style: theme.textTheme.bodySmall),
          ),
          for (var index = 0; index < _slots.length; index++) _buildSlotTile(context, index),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: OutlinedButton.icon(
              onPressed: () => _pickPreset(_slots.indexWhere((slot) => slot.isEmpty).clamp(0, _slots.length - 1)),
              icon: const Icon(AIcons.add),
              label: Text(l10n.triageSettingsBindPreset),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSlotTile(BuildContext context, int index) {
    final l10n = context.l10n;
    final id = _slots[index];
    final profile = _profileOf(id);
    final missing = id.isNotEmpty && profile == null;
    return ListTile(
      leading: Icon(profile == null ? AIcons.add : triagePresetIcon(profile)),
      title: Text(l10n.triageSlotTitle(index + 1)),
      subtitle: Text(
        missing
            ? l10n.triageSettingsPresetMissingDescription
            : profile == null
            ? l10n.triageSettingsEmptySlot
            : triagePresetDescription(context, profile),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (profile != null)
            IconButton(
              tooltip: l10n.triageSettingsEditPad,
              icon: const Icon(AIcons.settings),
              onPressed: () => unawaited(_editPreset(profile)),
            ),
          IconButton(
            tooltip: l10n.triageSettingsBindPreset,
            icon: const Icon(AIcons.edit),
            onPressed: () => unawaited(_pickPreset(index)),
          ),
        ],
      ),
      onTap: () => unawaited(_pickPreset(index)),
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
    final hub = Offset(size.width - 44, size.height - 32);
    final radius = layout.size.diameter / 2 * .8;
    canvas.drawCircle(hub, 15, Paint()..color = hubColor);
    const base = 225 * 3.1415926 / 180;
    final count = layout.slotsPerRing;
    final step = count <= 1 ? 0.0 : layout.arcSpanRad / (count - 1);
    final ringStep = layout.size.diameter * .85;
    for (var ring = 0; ring < layout.rings; ring++) {
      for (var index = 0; index < count; index++) {
        final slotIndex = ring * count + index;
        if (slotIndex >= slots.length) continue;
        final angle = base + (index - (count - 1) / 2) * step;
        final distance = 40 + ring * ringStep;
        final centre = hub + Offset(math.cos(angle), math.sin(angle)) * distance;
        canvas.drawCircle(centre, radius, Paint()..color = dotColor);
        final profile = profiles.firstWhereOrNull((profile) => profile.id == slots[slotIndex]);
        if (profile != null) {
          final label = profile.name.isEmpty ? '•' : (profile.name.length > 2 ? profile.name.substring(0, 2) : profile.name);
          final painter = TextPainter(
            text: TextSpan(text: label, style: textStyle.copyWith(color: hubColor)),
            textDirection: TextDirection.ltr,
          )..layout();
          painter.paint(canvas, centre - Offset(painter.width / 2, painter.height / 2));
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WheelPreviewPainter oldDelegate) =>
      oldDelegate.layout != layout || oldDelegate.slots != slots || oldDelegate.profiles != profiles;
}

class _PresetPicker extends StatelessWidget {
  static const String create = '__create__';

  final List<BatchProfile> profiles;
  final String currentId;

  const new({required this.profiles, required this.currentId});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            leading: const Icon(AIcons.add),
            title: Text(l10n.triageSettingsNewPreset),
            onTap: () => Navigator.of(context).pop(create),
          ),
          ListTile(
            leading: const Icon(AIcons.remove),
            title: Text(l10n.triageSettingsNoPreset),
            selected: currentId.isEmpty,
            onTap: () => Navigator.of(context).pop(''),
          ),
          const Divider(height: 1),
          for (final profile in profiles)
            ListTile(
              leading: Icon(triagePresetIcon(profile)),
              title: Text(batchPresetDisplayName(context, profile)),
              subtitle: Text(triagePresetDescription(context, profile), maxLines: 1, overflow: TextOverflow.ellipsis),
              selected: profile.id == currentId,
              trailing: profile.id == currentId ? const Icon(AIcons.checked) : null,
              onTap: () => Navigator.of(context).pop(profile.id),
            ),
        ],
      ),
    );
  }
}
