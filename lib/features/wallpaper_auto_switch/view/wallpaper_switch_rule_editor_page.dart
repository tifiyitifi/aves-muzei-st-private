import 'dart:async';

import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_labels.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_auto_switch_service.dart';
import 'package:aves/features/wallpaper_auto_switch/view/widgets/wallpaper_switch_condition_editor.dart';
import 'package:aves/features/wallpaper_auto_switch/view/widgets/wallpaper_switch_conditions_help.dart';
import 'package:aves/features/wallpaper_auto_switch/view/wallpaper_switch_labels.dart';
import 'package:aves/features/wallpaper_lock/model/wallpaper_lock_kind.dart';
import 'package:aves/features/wallpaper_lock/services/wallpaper_lock_service.dart';
import 'package:aves/features/wallpaper_lock/view/wallpaper_lock_prompt.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Edits one automatic group switch: where it goes and what must be true.
///
/// Saving never decides whether the rule acts: [WallpaperSwitchRule.enabled] is
/// its own switch, so a rule can be stored, reviewed and left parked.
class WallpaperSwitchRuleEditorPage extends StatefulWidget {
  static const routeName = '/wallpaper_auto_switch/rule';

  /// The rule being edited; null starts a new one.
  final WallpaperSwitchRule? rule;

  /// Pre-selects the target when the page is opened from a group's own action.
  final String? presetTargetGroupId;

  const new({super.key, this.rule, this.presetTargetGroupId});

  @override
  State<WallpaperSwitchRuleEditorPage> createState() => _WallpaperSwitchRuleEditorPageState();
}

class _WallpaperSwitchRuleEditorPageState extends State<WallpaperSwitchRuleEditorPage> {
  late final TextEditingController _name = TextEditingController(text: widget.rule?.name ?? '');
  late List<WallpaperSwitchCondition> _conditions = [...?widget.rule?.conditions];
  late WallpaperSwitchLockPolicy _lockPolicy = widget.rule?.lockPolicy ?? WallpaperSwitchLockPolicy.respect;
  late int _lockAuthorizedGeneration = widget.rule?.lockAuthorizedGeneration ?? 0;
  late bool _enabled = widget.rule?.enabled ?? true;
  late bool _wifiAccessNotice = widget.rule?.wifiAccessNotice ?? true;
  late String? _targetGroupId = widget.rule?.targetGroupId ?? widget.presetTargetGroupId;

  List<WallpaperGroup>? _groups;
  bool _saving = false;
  int _sequence = 0;

  /// The PIN generation of the moment the page was opened.
  ///
  /// Comparing it with the rule's stored generation is what distinguishes 「the
  /// PIN this rule was authorized with」 from 「the PIN changed since」.
  int? _pinGeneration;

  bool get _isNew => widget.rule == null;

  @override
  void initState() {
    super.initState();
    unawaited(_loadGroups());
    unawaited(_loadPinGeneration());
  }

  Future<void> _loadPinGeneration() async {
    try {
      final generation = await wallpaperLockService.pinGeneration();
      if (mounted) setState(() => _pinGeneration = generation);
    } catch (_) {
      // A failed read leaves the authorization hint hidden.
    }
  }

  Future<void> _loadGroups() async {
    try {
      await wallpaperGroupController.init();
    } catch (_) {
      // A failed load leaves the target picker empty; saving is refused.
    }
    if (!mounted) return;
    setState(() {
      _groups = wallpaperGroupController.groups;
      _targetGroupId ??= _groups?.where((group) => group.enabled).firstOrNull?.id;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _nextConditionId() => 'c.${DateTime.now().microsecondsSinceEpoch}.${_sequence++}';

  WallpaperGroup? get _targetGroup => _groups?.where((group) => group.id == _targetGroupId).firstOrNull;

  Future<void> _pickTarget() async {
    final groups = _groups;
    if (groups == null) return;
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(context.l10n.wallpaperAutoSwitchTargetPick),
        children: [
          for (final group in groups)
            SimpleDialogOption(
              onPressed: group.enabled ? () => Navigator.of(context).pop(group.id) : null,
              child: Row(
                children: [
                  Icon(group.id == _targetGroupId ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      wallpaperGroupName(context, group),
                      style: group.enabled ? null : TextStyle(color: Theme.of(context).disabledColor),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    if (selected != null) setState(() => _targetGroupId = selected);
  }

  Future<void> _addCondition() async {
    final kind = await showWallpaperSwitchConditionKindPicker(context);
    if (kind == null || !mounted) return;
    final condition = newWallpaperSwitchCondition(kind, id: _nextConditionId(), now: DateTime.now());
    final edited = await showWallpaperSwitchConditionEditor(context, condition);
    if (edited == null || !mounted) return;
    setState(() => _conditions = [..._conditions, edited]);
  }

  Future<void> _editCondition(int index) async {
    final edited = await showWallpaperSwitchConditionEditor(context, _conditions[index]);
    if (edited == null || !mounted) return;
    setState(() => _conditions[index] = edited);
  }

  void _reorderCondition(int oldIndex, int newIndex) {
    setState(() {
      final condition = _conditions.removeAt(oldIndex);
      _conditions.insert(newIndex, condition);
    });
  }

  /// Switches a rule to 「ignore the lock」, proving the PIN once.
  ///
  /// The stored value is the lock's PIN generation, never the PIN: changing the
  /// PIN later bumps the generation, which withdraws this rule's standing
  /// authorization and makes the rule fail like a [WallpaperSwitchLockPolicy.respect]
  /// one until the user proves the new PIN.
  Future<void> _selectLockPolicy(WallpaperSwitchLockPolicy policy) async {
    if (policy == WallpaperSwitchLockPolicy.respect) {
      setState(() => _lockPolicy = policy);
      return;
    }
    final generation = _pinGeneration ?? await wallpaperLockService.pinGeneration();
    if (!mounted) return;
    if (_lockPolicy == WallpaperSwitchLockPolicy.ignore && _lockAuthorizedGeneration == generation) return;
    final authorized = await confirmWallpaperPin(context, WallpaperLockKind.groupSwitch);
    if (!mounted) return;
    if (!authorized) return;
    setState(() {
      _pinGeneration = generation;
      _lockPolicy = WallpaperSwitchLockPolicy.ignore;
      _lockAuthorizedGeneration = generation;
    });
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final target = _targetGroup;
    if (target == null || !target.enabled) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.wallpaperAutoSwitchNeedTarget)));
      return;
    }
    if (!_conditions.any((condition) => condition.enabled)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.wallpaperAutoSwitchNeedCondition)));
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now();
    final existing = widget.rule;
    final rule = WallpaperSwitchRule(
      id: existing?.id ?? 'rule.${now.microsecondsSinceEpoch}',
      name: _name.text.trim(),
      targetGroupId: target.id,
      conditions: _conditions,
      lockPolicy: _lockPolicy,
      lockAuthorizedGeneration: _lockPolicy == WallpaperSwitchLockPolicy.ignore ? _lockAuthorizedGeneration : 0,
      enabled: _enabled,
      wifiAccessNotice: _wifiAccessNotice,
      position: existing?.position ?? 0,
      createdAt: existing?.createdAt ?? now.millisecondsSinceEpoch,
      updatedAt: now.millisecondsSinceEpoch,
    );
    try {
      await wallpaperAutoSwitchService.saveRule(rule);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.genericFailureFeedback)));
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  Future<void> _delete() async {
    final rule = widget.rule;
    if (rule == null) return;
    final l10n = context.l10n;
    final target = _targetGroup;
    final name = wallpaperSwitchRuleSummary(context, rule, target == null ? l10n.wallpaperAutoSwitchTargetMissing : wallpaperGroupName(context, target));
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.wallpaperAutoSwitchDeleteTitle),
        content: Text(l10n.wallpaperAutoSwitchDeleteBody(name)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.deleteButtonLabel)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await wallpaperAutoSwitchService.deleteRule(rule.id);
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final target = _targetGroup;
    return AvesScaffold(
      appBar: AppBar(
        title: Text(_isNew ? l10n.wallpaperAutoSwitchEditorNew : l10n.wallpaperAutoSwitchEditorEdit),
        actions: [
          if (!_isNew)
            IconButton(
              icon: const Icon(AIcons.delete),
              tooltip: l10n.deleteButtonLabel,
              onPressed: _saving ? null : () => unawaited(_delete()),
            ),
          TextButton(
            onPressed: _saving ? null : () => unawaited(_save()),
            child: Text(l10n.saveTooltip),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _name,
                decoration: InputDecoration(
                  labelText: l10n.wallpaperAutoSwitchNameLabel,
                  helperText: l10n.wallpaperAutoSwitchNameHint,
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.wallpaper),
              title: Text(l10n.wallpaperAutoSwitchTargetLabel),
              subtitle: Text(target == null ? l10n.wallpaperAutoSwitchTargetMissing : wallpaperGroupName(context, target)),
              trailing: const Icon(AIcons.next),
              onTap: () => unawaited(_pickTarget()),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
              child: Row(
                children: [
                  Expanded(child: Text(l10n.wallpaperAutoSwitchConditionsSection, style: theme.textTheme.titleMedium)),
                  TextButton.icon(
                    onPressed: () => unawaited(showWallpaperSwitchConditionsHelp(context)),
                    icon: const Icon(Icons.info_outline, size: 18),
                    label: Text(l10n.wallpaperAutoSwitchConditionsHelp),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(l10n.wallpaperAutoSwitchConditionsHint, style: theme.textTheme.bodySmall),
            ),
            if (_conditions.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(l10n.wallpaperAutoSwitchNoConditions, style: theme.textTheme.bodySmall),
              )
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: true,
                itemCount: _conditions.length,
                onReorderItem: _reorderCondition,
                itemBuilder: (context, index) {
                  final condition = _conditions[index];
                  final incomplete = condition.enabled && !conditionMatchesAnything(condition);
                  return ListTile(
                    key: ValueKey(condition.id),
                    leading: Icon(wallpaperSwitchConditionIcon(condition.kind)),
                    title: Text(wallpaperSwitchConditionKindLabel(context, condition.kind)),
                    subtitle: Text(
                      incomplete ? l10n.wallpaperAutoSwitchConditionIncomplete : wallpaperSwitchConditionLabel(context, condition),
                      style: incomplete ? TextStyle(color: theme.colorScheme.error) : null,
                    ),
                    trailing: Switch(
                      value: condition.enabled,
                      onChanged: (value) => setState(() => _conditions[index] = condition.copyWith(enabled: value)),
                    ),
                    onTap: () => unawaited(_editCondition(index)),
                  );
                },
              ),
            ListTile(
              leading: const Icon(AIcons.add),
              title: Text(l10n.wallpaperAutoSwitchConditionAdd),
              onTap: () => unawaited(_addCondition()),
            ),
            if (_conditions.any((condition) => condition.enabled && condition.namesWifiNetwork))
              SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: Text(l10n.wallpaperAutoSwitchWifiAccessNotice),
                subtitle: Text(l10n.wallpaperAutoSwitchWifiAccessNoticeHint),
                value: _wifiAccessNotice,
                onChanged: (value) => setState(() => _wifiAccessNotice = value),
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(l10n.wallpaperAutoSwitchLockSection, style: theme.textTheme.titleMedium),
            ),
            RadioGroup<WallpaperSwitchLockPolicy>(
              groupValue: _lockPolicy,
              onChanged: (policy) {
                if (policy != null) unawaited(_selectLockPolicy(policy));
              },
              child: Column(
                children: [
                  RadioListTile<WallpaperSwitchLockPolicy>(
                    value: WallpaperSwitchLockPolicy.respect,
                    title: Text(l10n.wallpaperAutoSwitchLockRespect),
                    subtitle: Text(l10n.wallpaperAutoSwitchLockRespectHint),
                  ),
                  RadioListTile<WallpaperSwitchLockPolicy>(
                    value: WallpaperSwitchLockPolicy.ignore,
                    title: Text(l10n.wallpaperAutoSwitchLockIgnore),
                    subtitle: Text(l10n.wallpaperAutoSwitchLockIgnoreHint),
                  ),
                ],
              ),
            ),
            if (_lockPolicy == WallpaperSwitchLockPolicy.ignore)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    Icon(_pinGeneration != null && _pinGeneration == _lockAuthorizedGeneration ? AIcons.locked : AIcons.unlocked, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _pinGeneration != null && _pinGeneration == _lockAuthorizedGeneration ? l10n.wallpaperAutoSwitchLockAuthorized : l10n.wallpaperAutoSwitchLockStale,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(),
            SwitchListTile(
              secondary: const Icon(AIcons.checked),
              title: Text(l10n.wallpaperAutoSwitchRuleEnabled),
              subtitle: Text(l10n.wallpaperAutoSwitchRuleEnabledHint),
              value: _enabled,
              onChanged: (value) => setState(() => _enabled = value),
            ),
          ],
        ),
      ),
    );
  }
}

/// Whether [condition] can ever match, used for the editor's inline warning.
///
/// Kept local to the editor: the matcher already fails closed, and the editor is
/// the only place that wants to say so before the rule is saved.
bool conditionMatchesAnything(WallpaperSwitchCondition condition) => switch (condition.kind) {
  WallpaperSwitchConditionKind.network => condition.networkTransport != null,
  WallpaperSwitchConditionKind.timeOfDay => condition.startMinute != null && condition.endMinute != null && condition.startMinute != condition.endMinute,
  WallpaperSwitchConditionKind.weekday => condition.weekdays.isNotEmpty,
  WallpaperSwitchConditionKind.dateRange => switch ((parseSwitchDate(condition.dateFrom), parseSwitchDate(condition.dateTo))) {
    (final from?, final to?) => !to.isBefore(from),
    _ => false,
  },
};
