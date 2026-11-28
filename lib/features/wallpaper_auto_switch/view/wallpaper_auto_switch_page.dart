import 'dart:async';

import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_labels.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_decision.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_auto_switch_service.dart';
import 'package:aves/features/wallpaper_auto_switch/view/wallpaper_switch_labels.dart';
import 'package:aves/features/wallpaper_auto_switch/view/wallpaper_switch_rule_editor_page.dart';
import 'package:aves/features/wallpaper_auto_switch/view/widgets/wallpaper_switch_condition_editor.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The automatic group switch: one master switch and the ordered rule list.
///
/// The page is the feature's only editor surface. It shows which rules match now
/// and why a match is not applied, so 「it did not switch」 has an answer without
/// reading logs.
class WallpaperAutoSwitchPage extends StatefulWidget {
  static const routeName = '/wallpaper_auto_switch';

  /// Optional injected service for tests; production uses the process singleton.
  final WallpaperAutoSwitchService? service;

  const new({super.key, this.service});

  @override
  State<WallpaperAutoSwitchPage> createState() => _WallpaperAutoSwitchPageState();
}

class _WallpaperAutoSwitchPageState extends State<WallpaperAutoSwitchPage> {
  WallpaperAutoSwitchService get _service => widget.service ?? wallpaperAutoSwitchService;

  List<WallpaperGroup> _groups = const [];
  bool _applying = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await _service.init();
      await wallpaperGroupController.init();
    } catch (_) {
      // The page still renders the stored rules; group names fall back below.
    }
    if (!mounted) return;
    setState(() => _groups = wallpaperGroupController.groups);
    // A fresh evaluation is what fills the preview the hints are drawn from.
    unawaited(_service.evaluate());
  }

  WallpaperGroup? _groupOf(String id) => _groups.where((group) => group.id == id).firstOrNull;

  String _groupName(String id) {
    final group = _groupOf(id);
    return group == null ? context.l10n.wallpaperAutoSwitchTargetMissing : wallpaperGroupName(context, group);
  }

  Future<void> _openEditor([WallpaperSwitchRule? rule, String? presetTargetGroupId]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        settings: const RouteSettings(name: WallpaperSwitchRuleEditorPage.routeName),
        builder: (_) => WallpaperSwitchRuleEditorPage(rule: rule, presetTargetGroupId: presetTargetGroupId),
      ),
    );
    if (changed == true && mounted) await _load();
  }

  Future<void> _applyNow() async {
    setState(() => _applying = true);
    final decision = await _service.applyNow();
    if (!mounted) return;
    setState(() => _applying = false);
    final l10n = context.l10n;
    final rule = decision.rule;
    final message = rule != null && decision.skip == null ? l10n.wallpaperAutoSwitchApplied(_groupName(rule.targetGroupId)) : l10n.wallpaperAutoSwitchNothingApplied;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Whether a rule that names a Wi-Fi cannot be judged right now.
  bool get _wifiUnreadable {
    final moment = _service.preview?.moment;
    if (moment == null || !moment.isWifi || moment.wifiNameReadable) return false;
    return _service.rules.any(
      (rule) => rule.enabled && rule.conditions.any((condition) => condition.enabled && condition.kind == WallpaperSwitchConditionKind.network && condition.networkSsids.isNotEmpty),
    );
  }

  String? _ruleHint(WallpaperSwitchRule rule) {
    final l10n = context.l10n;
    final decision = _service.preview?.decision;
    if (decision != null && decision.rule?.id == rule.id && decision.skip != null) {
      return switch (decision.skip!) {
        WallpaperSwitchSkip.targetMissing => l10n.wallpaperAutoSwitchTargetMissing,
        WallpaperSwitchSkip.targetDisabled => l10n.wallpaperAutoSwitchTargetDisabled,
        WallpaperSwitchSkip.groupLocked => l10n.wallpaperAutoSwitchBlockedLock,
        WallpaperSwitchSkip.lockAuthorizationStale => l10n.wallpaperAutoSwitchBlockedAuthorization,
        WallpaperSwitchSkip.pageDraft => l10n.wallpaperAutoSwitchBlockedDraft,
        WallpaperSwitchSkip.masterOff || WallpaperSwitchSkip.wallpaperDisabled || WallpaperSwitchSkip.noMatch || WallpaperSwitchSkip.edgeConsumed || WallpaperSwitchSkip.invalid => null,
      };
    }
    if (decision != null && decision.rule?.id == rule.id && decision.skip == null) return l10n.wallpaperAutoSwitchMatchedNow;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AvesScaffold(
      appBar: AppBar(
        title: Text(l10n.wallpaperAutoSwitchTitle),
        actions: [
          IconButton(
            icon: const Icon(AIcons.sync),
            tooltip: l10n.wallpaperAutoSwitchApplyNow,
            onPressed: _applying ? null : () => unawaited(_applyNow()),
          ),
          IconButton(
            icon: const Icon(AIcons.add),
            tooltip: l10n.wallpaperAutoSwitchAddRule,
            onPressed: () => unawaited(_openEditor(null, null)),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([_service, wallpaperGroupController]),
          builder: (context, _) {
            final groups = wallpaperGroupController.groups;
            if (groups.isNotEmpty && !listEquals(groups, _groups)) {
              // The controller can reload while this page is open (the wallpaper
              // page or a notification switch). Adopting it here keeps the names
              // and the target states current without another setState cycle.
              _groups = groups;
            }
            final rules = _service.rules;
            final boundary = _service.nextBoundary;
            final preview = _service.preview;
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Text(l10n.wallpaperAutoSwitchDescription, style: theme.textTheme.bodyMedium),
                ),
                if (preview != null && preview.wallpaperDisabled)
                  _Banner(icon: Icons.wallpaper, text: l10n.wallpaperAutoSwitchWallpaperOff)
                else if (_wifiUnreadable)
                  _Banner(icon: Icons.wifi_off, text: l10n.wallpaperAutoSwitchWifiUnreadable),
                SwitchListTile(
                  secondary: const Icon(AIcons.autoAdvance),
                  title: Text(l10n.wallpaperAutoSwitchMaster),
                  subtitle: Text(l10n.wallpaperAutoSwitchMasterHint),
                  value: _service.masterEnabled,
                  onChanged: (value) => unawaited(_service.setMaster(value)),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    boundary == null
                        ? l10n.wallpaperAutoSwitchNoBoundary
                        : l10n.wallpaperAutoSwitchNextBoundary(wallpaperSwitchInstantLabel(context, boundary)),
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(l10n.wallpaperAutoSwitchRulesSection, style: theme.textTheme.titleMedium),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                  child: Text(l10n.wallpaperAutoSwitchRuleCount(rules.length), style: theme.textTheme.bodySmall),
                ),
                if (rules.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(l10n.wallpaperAutoSwitchEmpty, style: theme.textTheme.bodySmall),
                  )
                else
                  ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: true,
                    itemCount: rules.length,
                    onReorderItem: (oldIndex, newIndex) => unawaited(_service.reorderRules(oldIndex, newIndex)),
                    itemBuilder: (context, index) {
                      final rule = rules[index];
                      final target = _groupOf(rule.targetGroupId);
                      final targetName = target == null ? l10n.wallpaperAutoSwitchTargetMissing : wallpaperGroupName(context, target);
                      final hint = _ruleHint(rule);
                      final summary = wallpaperSwitchRuleSummary(context, rule, targetName);
                      final lastAppliedAt = _service.state.lastAppliedAt;
                      final lastApplied = _service.state.lastAppliedRuleId == rule.id && lastAppliedAt != null;
                      return ListTile(
                        key: ValueKey(rule.id),
                        leading: Icon(_ruleIcon(rule)),
                        title: Text(wallpaperSwitchRuleLabel(context, rule, targetName)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(summary),
                            if (hint != null) Text(hint, style: TextStyle(color: theme.colorScheme.primary)),
                            if (lastApplied) Text(l10n.wallpaperAutoSwitchLastApplied(wallpaperSwitchInstantLabel(context, DateTime.fromMillisecondsSinceEpoch(lastAppliedAt))), style: theme.textTheme.bodySmall),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: Switch(
                          value: rule.enabled,
                          onChanged: (value) => unawaited(_service.setRuleEnabled(rule.id, value)),
                        ),
                        onTap: () => unawaited(_openEditor(rule, null)),
                      );
                    },
                  ),
                ListTile(
                  leading: const Icon(AIcons.add),
                  title: Text(l10n.wallpaperAutoSwitchAddRule),
                  onTap: () => unawaited(_openEditor(null, null)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static IconData _ruleIcon(WallpaperSwitchRule rule) {
    final condition = rule.conditions.where((condition) => condition.enabled).firstOrNull ?? rule.conditions.firstOrNull;
    return condition == null ? Icons.rule : wallpaperSwitchConditionIcon(condition.kind);
  }
}

/// A full-width explanation line above the switches.
class _Banner extends StatelessWidget {
  final IconData icon;
  final String text;

  const new({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.error),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error))),
        ],
      ),
    );
  }
}
