import 'dart:async';

import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_labels.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_decision.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_auto_switch_service.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_wifi_access.dart';
import 'package:aves/features/wallpaper_auto_switch/view/wallpaper_switch_labels.dart';
import 'package:aves/features/wallpaper_auto_switch/view/wallpaper_switch_rule_editor_page.dart';
import 'package:aves/features/wallpaper_auto_switch/view/widgets/wallpaper_switch_condition_editor.dart';
import 'package:aves/features/wallpaper_auto_switch/view/widgets/wallpaper_wifi_rationale_dialog.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';

/// The automatic group switch: one master switch and the ordered rule list.
///
/// The page is the feature's only editor surface. It shows which rules match now
/// and why a match is not applied, so 「it did not switch」 has an answer without
/// reading logs.
class WallpaperAutoSwitchPage extends StatefulWidget {
  static const routeName = '/wallpaper_auto_switch';

  /// Cold-start route the permission notice opens: run the Wi-Fi access fix
  /// after the page loads instead of making the user tap the banner again.
  static const fixWifiRouteName = '/wallpaper_auto_switch/fix_wifi';

  /// Optional injected service for tests; production uses the process singleton.
  final WallpaperAutoSwitchService? service;

  /// Whether opening the page should immediately start the Wi-Fi access flow.
  final bool fixWifiOnOpen;

  const new({super.key, this.service, this.fixWifiOnOpen = false});

  @override
  State<WallpaperAutoSwitchPage> createState() => _WallpaperAutoSwitchPageState();
}

class _WallpaperAutoSwitchPageState extends State<WallpaperAutoSwitchPage> with WidgetsBindingObserver {
  WallpaperAutoSwitchService get _service => widget.service ?? wallpaperAutoSwitchService;

  List<WallpaperGroup> _groups = const [];
  WallpaperWifiAccessState? _wifiAccess;
  bool _applying = false;
  bool _fixingWifi = false;
  bool _wifiPermanentlyDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_initialLoad());
  }

  Future<void> _initialLoad() async {
    await _load();
    if (widget.fixWifiOnOpen && mounted) {
      await _fixWifiAccess();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Returning from the permission dialog or the app settings page is the
    // moment the banner can disappear; re-evaluating here saves a manual retry.
    if (state == .resumed && _wifiUnreadable) unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await _service.init();
      await wallpaperGroupController.init();
    } catch (_) {
      // The page still renders the stored rules; group names fall back below.
    }
    final wifiAccess = await wallpaperWifiAccess.read();
    if (!mounted) return;
    setState(() {
      _groups = wallpaperGroupController.groups;
      _wifiAccess = _effectiveWifiAccess(wifiAccess);
    });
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
    final targetName = rule == null ? null : _groupName(rule.targetGroupId);
    final message = rule == null || decision.skip != null
        ? l10n.wallpaperAutoSwitchNothingApplied
        : decision.alreadyCurrent
        ? l10n.wallpaperAutoSwitchAlreadyShowing(targetName!)
        : l10n.wallpaperAutoSwitchApplied(targetName!);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Whether a rule that names a Wi-Fi cannot be judged right now.
  ///
  /// A condition that stores the connected network's identity is judgeable even
  /// though the name is hidden, so it must not raise the banner.
  bool get _wifiUnreadable {
    final moment = _service.preview?.moment;
    if (moment == null) return false;
    return wallpaperSwitchWifiAccessBlocked(rules: _service.rules, moment: moment);
  }

  /// Keeps a permanent denial visible after a status check.
  ///
  /// Android reports `denied` for both "never asked" and "permanently denied";
  /// only a request says which one it was. Without this, the banner would turn
  /// back into a "Grant permission" button that cannot show a dialog.
  WallpaperWifiAccessState _effectiveWifiAccess(WallpaperWifiAccessState access) {
    if (access.access == WallpaperWifiAccess.granted) {
      _wifiPermanentlyDenied = false;
      return access;
    }
    if (_wifiPermanentlyDenied) {
      return WallpaperWifiAccessState(
        access: WallpaperWifiAccess.permanentlyDenied,
        locationServicesEnabled: access.locationServicesEnabled,
      );
    }
    return access;
  }

  /// Requests the Wi-Fi permission, opens the system location settings when the
  /// granted read is only blocked by that switch, or opens the app settings when
  /// the platform will not show the dialog again.
  Future<void> _fixWifiAccess() async {
    if (_fixingWifi) return;
    setState(() => _fixingWifi = true);
    try {
      final state = _wifiAccess;
      if (state == null) return;
      if (state.access == WallpaperWifiAccess.granted && state.canReadName) return;
      if (state.access == WallpaperWifiAccess.permanentlyDenied) {
        await wallpaperWifiAccess.openSettings();
        return;
      }
      if (state.access == WallpaperWifiAccess.granted && !state.canReadName) {
        await wallpaperWifiAccess.openLocationSettings();
        return;
      }
      if (!await showWallpaperWifiPermissionRationale(context)) return;
      final requested = await wallpaperWifiAccess.request();
      if (requested.access == WallpaperWifiAccess.permanentlyDenied) {
        _wifiPermanentlyDenied = true;
        await wallpaperWifiAccess.openSettings();
      }
      if (mounted) await _load();
    } finally {
      if (mounted) setState(() => _fixingWifi = false);
    }
  }

  String? _ruleHint(WallpaperSwitchRule rule, String targetName) {
    final l10n = context.l10n;
    final decision = _service.preview?.decision;
    if (decision != null && decision.rule?.id == rule.id && decision.alreadyCurrent) {
      return l10n.wallpaperAutoSwitchAlreadyShowing(targetName);
    }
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
            final wifiAccess = _wifiAccess;
            final wifiAction = wifiAccess?.access == WallpaperWifiAccess.permanentlyDenied
                ? l10n.wallpaperAutoSwitchConditionWifiOpenSettings
                : wifiAccess != null && wifiAccess.access == WallpaperWifiAccess.granted
                ? wifiAccess.canReadName
                      ? null
                      : l10n.wallpaperAutoSwitchConditionWifiOpenLocation
                : wifiAccess == null
                ? null
                : l10n.wallpaperAutoSwitchConditionWifiPermissionGrant;
            final wifiText = wifiAccess != null && wifiAccess.access == WallpaperWifiAccess.granted && !wifiAccess.canReadName
                ? l10n.wallpaperAutoSwitchConditionWifiLocationOff
                : l10n.wallpaperAutoSwitchWifiUnreadable;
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
                  _Banner(
                    icon: Icons.wifi_off,
                    text: wifiText,
                    action: wifiAction,
                    onAction: wifiAction == null ? null : () => unawaited(_fixWifiAccess()),
                  ),
                SwitchListTile(
                  secondary: const Icon(AIcons.autoAdvance),
                  title: Text(l10n.wallpaperAutoSwitchMaster),
                  subtitle: Text(l10n.wallpaperAutoSwitchMasterHint),
                  value: _service.masterEnabled,
                  onChanged: (value) => unawaited(_setMaster(value)),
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
                      final hint = _ruleHint(rule, targetName);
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

  /// The feature posts a Wi-Fi permission notice, so ask for notifications when
  /// it is switched on instead of discovering a missing grant only in the field.
  Future<void> _setMaster(bool enabled) async {
    if (enabled) {
      try {
        if (await Permission.notification.status != PermissionStatus.granted) {
          await Permission.notification.request();
        }
      } catch (_) {
        // A refused notification permission must not block enabling the rules.
      }
    }
    await _service.setMaster(enabled);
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

  /// The one action that can remove the cause, when there is one.
  final String? action;
  final VoidCallback? onAction;

  const new({required this.icon, required this.text, this.action, this.onAction});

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
          if (action != null && onAction != null) TextButton(onPressed: onAction, child: Text(action!)),
        ],
      ),
    );
  }
}
