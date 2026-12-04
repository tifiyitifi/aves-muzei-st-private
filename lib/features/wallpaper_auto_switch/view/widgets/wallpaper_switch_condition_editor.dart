import 'dart:async';

import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_switch_network.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_wifi_access.dart';
import 'package:aves/features/wallpaper_auto_switch/view/widgets/wallpaper_wifi_rationale_dialog.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/theme/format.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// A fresh condition of [kind] with sensible defaults.
WallpaperSwitchCondition newWallpaperSwitchCondition(WallpaperSwitchConditionKind kind, {required String id, required DateTime now}) => switch (kind) {
  WallpaperSwitchConditionKind.network => WallpaperSwitchCondition.network(id: id, transport: WallpaperNetworkTransport.wifi),
  WallpaperSwitchConditionKind.timeOfDay => WallpaperSwitchCondition.timeOfDay(id: id, startMinute: 8 * 60, endMinute: 10 * 60),
  WallpaperSwitchConditionKind.weekday => WallpaperSwitchCondition.weekday(id: id, days: workdayNumbers),
  WallpaperSwitchConditionKind.dateRange => WallpaperSwitchCondition.dateRange(id: id, from: now, to: now),
};

/// The kind picker shown by 「Add a condition」.
Future<WallpaperSwitchConditionKind?> showWallpaperSwitchConditionKindPicker(BuildContext context) {
  final l10n = context.l10n;
  return showDialog<WallpaperSwitchConditionKind>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.wallpaperAutoSwitchConditionPick),
      children: [
        for (final kind in WallpaperSwitchConditionKind.values)
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(kind),
            child: Row(
              children: [
                Icon(wallpaperSwitchConditionIcon(kind)),
                const SizedBox(width: 16),
                Text(wallpaperSwitchConditionKindLabel(context, kind)),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Edits one condition; returns the updated value or null when cancelled.
Future<WallpaperSwitchCondition?> showWallpaperSwitchConditionEditor(
  BuildContext context,
  WallpaperSwitchCondition condition, {
  WallpaperWifiAccessGateway? wifiAccess,
  WallpaperNetworkReader? network,
}) {
  return showDialog<WallpaperSwitchCondition>(
    context: context,
    builder: (context) => _WallpaperSwitchConditionDialog(condition: condition, wifiAccess: wifiAccess, network: network),
  );
}

/// Asks for the label of a network whose name the platform hides.
///
/// Two hidden networks would otherwise produce identical chips, so the label is
/// what lets the user tell their rules apart.
Future<String?> showWallpaperNetworkLabelDialog(BuildContext context, {required String initial}) {
  final l10n = context.l10n;
  var label = initial;
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.wallpaperAutoSwitchConditionIdentityTitle),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.wallpaperAutoSwitchConditionIdentityLabel),
        onChanged: (value) => label = value,
        onFieldSubmitted: (value) => Navigator.of(context).pop(value),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        TextButton(onPressed: () => Navigator.of(context).pop(label), child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    ),
  );
}

IconData wallpaperSwitchConditionIcon(WallpaperSwitchConditionKind kind) => switch (kind) {
  WallpaperSwitchConditionKind.network => Icons.wifi,
  WallpaperSwitchConditionKind.timeOfDay => Icons.schedule,
  WallpaperSwitchConditionKind.weekday => Icons.today,
  WallpaperSwitchConditionKind.dateRange => Icons.date_range,
};

String wallpaperSwitchConditionKindLabel(BuildContext context, WallpaperSwitchConditionKind kind) {
  final l10n = context.l10n;
  return switch (kind) {
    WallpaperSwitchConditionKind.network => l10n.wallpaperAutoSwitchConditionNetwork,
    WallpaperSwitchConditionKind.timeOfDay => l10n.wallpaperAutoSwitchConditionTime,
    WallpaperSwitchConditionKind.weekday => l10n.wallpaperAutoSwitchConditionWeekday,
    WallpaperSwitchConditionKind.dateRange => l10n.wallpaperAutoSwitchConditionDate,
  };
}

class _WallpaperSwitchConditionDialog extends StatefulWidget {
  final WallpaperSwitchCondition condition;
  final WallpaperWifiAccessGateway? wifiAccess;
  final WallpaperNetworkReader? network;

  const new({required this.condition, this.wifiAccess, this.network});

  @override
  State<_WallpaperSwitchConditionDialog> createState() => _WallpaperSwitchConditionDialogState();
}

class _WallpaperSwitchConditionDialogState extends State<_WallpaperSwitchConditionDialog> with WidgetsBindingObserver {
  late WallpaperSwitchCondition _condition = widget.condition;
  late final TextEditingController _ssidController = TextEditingController();
  bool _readingWifi = false;
  bool _checkingWifi = false;
  bool _wifiPermanentlyDenied = false;
  WallpaperWifiAccessState? _wifiAccessState;
  WallpaperWifiReadFailure? _wifiFailure;
  String? _currentSsid;
  String? _currentFingerprint;

  WallpaperWifiAccessGateway get _wifiAccess => widget.wifiAccess ?? wallpaperWifiAccess;

  WallpaperNetworkReader get _network => widget.network ?? const PlatformWallpaperNetworkReader();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_wantsWifi) unawaited(_refreshWifi());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ssidController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // A permission dialog and the app settings page both send the app away:
    // re-reading on return is what turns a granted permission into a name
    // without making the user reopen the condition.
    if (state == .resumed && _wantsWifi) unawaited(_refreshWifi());
  }

  bool get _wantsWifi => _condition.kind == WallpaperSwitchConditionKind.network && (_draft.networkTransport ?? WallpaperNetworkTransport.wifi) == WallpaperNetworkTransport.wifi;

  WallpaperSwitchCondition get _draft => _condition;

  bool get _isValid {
    switch (_draft.kind) {
      case WallpaperSwitchConditionKind.network:
        return _draft.networkTransport != null;
      case WallpaperSwitchConditionKind.timeOfDay:
        final start = _draft.startMinute;
        final end = _draft.endMinute;
        return start != null && end != null && start != end;
      case WallpaperSwitchConditionKind.weekday:
        return _draft.weekdays.isNotEmpty;
      case WallpaperSwitchConditionKind.dateRange:
        final from = parseSwitchDate(_draft.dateFrom);
        final to = parseSwitchDate(_draft.dateTo);
        return from != null && to != null && !to.isBefore(from);
    }
  }

  void _set(WallpaperSwitchCondition next) => setState(() => _condition = next);

  void _addSsid(String raw) {
    final name = raw.trim();
    if (name.isEmpty) return;
    final ssids = [..._draft.networkSsids];
    if (!ssids.contains(name)) ssids.add(name);
    _set(
      WallpaperSwitchCondition.network(
        id: _draft.id,
        transport: _draft.networkTransport ?? WallpaperNetworkTransport.wifi,
        ssids: ssids,
        identities: _draft.networkIdentities,
        enabled: _draft.enabled,
      ),
    );
    _ssidController.clear();
  }

  void _removeSsid(String name) {
    final ssids = [
      for (final ssid in _draft.networkSsids)
        if (ssid != name) ssid,
    ];
    _set(
      WallpaperSwitchCondition.network(
        id: _draft.id,
        transport: _draft.networkTransport ?? WallpaperNetworkTransport.wifi,
        ssids: ssids,
        identities: _draft.networkIdentities,
        enabled: _draft.enabled,
      ),
    );
  }

  /// Adds or relabels the saved network whose name the platform hides.
  void _addIdentity(String fingerprint, String label) {
    final identities = [
      for (final identity in _draft.networkIdentities)
        if (identity.fingerprint != fingerprint) identity,
      WallpaperNetworkIdentity(fingerprint: fingerprint, label: label.trim()),
    ];
    _set(
      WallpaperSwitchCondition.network(
        id: _draft.id,
        transport: _draft.networkTransport ?? WallpaperNetworkTransport.wifi,
        ssids: _draft.networkSsids,
        identities: identities,
        enabled: _draft.enabled,
      ),
    );
  }

  void _removeIdentity(String fingerprint) {
    final identities = [
      for (final identity in _draft.networkIdentities)
        if (identity.fingerprint != fingerprint) identity,
    ];
    _set(
      WallpaperSwitchCondition.network(
        id: _draft.id,
        transport: _draft.networkTransport ?? WallpaperNetworkTransport.wifi,
        ssids: _draft.networkSsids,
        identities: identities,
        enabled: _draft.enabled,
      ),
    );
  }

  /// Re-reads the permission, the network and the name without changing the draft.
  Future<void> _refreshWifi() async {
    if (_checkingWifi) return;
    _checkingWifi = true;
    try {
      final access = _effectiveWifiAccess(await _wifiAccess.read());
      final snapshot = await _network.read();
      final onWifi = snapshot.transport == WallpaperNetworkTransport.wifi;
      final name = onWifi ? snapshot.ssid : null;
      final failure = classifyWallpaperWifiReadFailure(onWifi: onWifi, state: access, name: name);
      if (!mounted) return;
      setState(() {
        _wifiAccessState = access;
        _currentSsid = failure == null ? name : null;
        _currentFingerprint = onWifi ? snapshot.wifiFingerprint : null;
        _wifiFailure = failure;
      });
    } catch (_) {
      // A failed read means the old value no longer describes the connected
      // network; keeping it would let "use this network" capture a stranger.
      if (mounted) {
        setState(() {
          _wifiFailure = WallpaperWifiReadFailure.hidden;
          _currentSsid = null;
          _currentFingerprint = null;
        });
      }
    } finally {
      _checkingWifi = false;
    }
  }

  /// Keeps a permanent denial visible after a status check.
  ///
  /// Android reports `denied` for both "never asked" and "permanently denied";
  /// only a request says which one it was. Once a request proved the platform
  /// will not ask again, a later status read must not turn the action back into
  /// a button that cannot show a dialog.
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

  /// Opens the system location settings after the user asked for the name.
  Future<void> _openLocationSettings() async {
    await _wifiAccess.openLocationSettings();
  }

  /// Reads the connected network's name, asking for the permission it needs.
  ///
  /// Android redacts the name without precise location and location services on
  /// every release; Android 13+ also needs nearby Wi-Fi devices on some OEM
  /// builds. The app only reads Wi-Fi information, never a location fix. A
  /// platform that will not ask again is sent to the app settings, where the
  /// permission lives.
  Future<void> _useCurrentWifi() async {
    if (_readingWifi) return;
    setState(() {
      _readingWifi = true;
      _wifiFailure = null;
    });
    try {
      var access = await _wifiAccess.read();
      if (access.access != WallpaperWifiAccess.granted) {
        // The system prompt cannot explain why the name is location sensitive;
        // the request is introduced by the feature's own dialog.
        if (!mounted) return;
        if (!await showWallpaperWifiPermissionRationale(context)) return;
        access = await _wifiAccess.request();
        if (access.access == WallpaperWifiAccess.permanentlyDenied) {
          // Android stops showing the dialog after a permanent denial; the app
          // settings page is the only place left.
          _wifiPermanentlyDenied = true;
          await _wifiAccess.openSettings();
          if (mounted) {
            setState(() {
              _wifiAccessState = access;
              _wifiFailure = WallpaperWifiReadFailure.permission;
            });
          }
          return;
        }
      }
      final snapshot = await _network.read();
      final onWifi = snapshot.transport == WallpaperNetworkTransport.wifi;
      final name = onWifi ? snapshot.ssid : null;
      final fingerprint = onWifi ? snapshot.wifiFingerprint : null;
      final failure = classifyWallpaperWifiReadFailure(onWifi: onWifi, state: access, name: name);
      if (!mounted) return;
      setState(() {
        _wifiAccessState = access;
        _currentSsid = failure == null ? name : null;
        _currentFingerprint = fingerprint;
        _wifiFailure = failure;
      });
      if (failure == null && name != null) {
        _addSsid(name);
      } else if (failure == WallpaperWifiReadFailure.hidden && fingerprint != null) {
        await _captureHiddenNetwork(fingerprint);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _wifiFailure = WallpaperWifiReadFailure.hidden;
          _currentSsid = null;
          _currentFingerprint = null;
        });
      }
    } finally {
      if (mounted) setState(() => _readingWifi = false);
    }
  }

  /// Adds the connected hidden network, asking for the label its name cannot give.
  Future<void> _captureHiddenNetwork(String fingerprint) async {
    if (!mounted) return;
    final label = await showWallpaperNetworkLabelDialog(context, initial: context.l10n.wallpaperAutoSwitchConditionIdentityFallback);
    if (!mounted || label == null) return;
    _addIdentity(fingerprint, label);
  }

  /// The status row's action: ask, or open the settings when asking is pointless.
  Future<void> _fixWifiAccess() async {
    if (_readingWifi) return;
    setState(() => _readingWifi = true);
    try {
      final state = _wifiAccessState;
      if (state?.access == WallpaperWifiAccess.permanentlyDenied) {
        await _wifiAccess.openSettings();
        return;
      }
      if (!mounted) return;
      if (!await showWallpaperWifiPermissionRationale(context)) return;
      final requested = await _wifiAccess.request();
      if (requested.access == WallpaperWifiAccess.permanentlyDenied) {
        _wifiPermanentlyDenied = true;
        await _wifiAccess.openSettings();
      }
      if (mounted) setState(() => _wifiAccessState = requested);
      await _refreshWifi();
    } finally {
      if (mounted) setState(() => _readingWifi = false);
    }
  }

  Future<void> _pickTime({required bool start}) async {
    final minute = (start ? _draft.startMinute : _draft.endMinute) ?? 0;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
    );
    if (picked == null) return;
    final value = picked.hour * 60 + picked.minute;
    _set(
      WallpaperSwitchCondition.timeOfDay(
        id: _draft.id,
        startMinute: start ? value : (_draft.startMinute ?? 0),
        endMinute: start ? (_draft.endMinute ?? 0) : value,
        enabled: _draft.enabled,
      ),
    );
  }

  Future<void> _pickDate({required bool from}) async {
    final current = parseSwitchDate(from ? _draft.dateFrom : _draft.dateTo) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    final start = parseSwitchDate(_draft.dateFrom) ?? picked;
    final end = parseSwitchDate(_draft.dateTo) ?? picked;
    _set(
      WallpaperSwitchCondition.dateRange(
        id: _draft.id,
        from: from ? picked : start,
        to: from ? end : picked,
        enabled: _draft.enabled,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(wallpaperSwitchConditionKindLabel(context, _draft.kind)),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _buildBody(context),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        TextButton(
          onPressed: _isValid ? () => Navigator.of(context).pop(_draft) : null,
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    );
  }

  /// Says what stands between the user and the connected name, and offers the
  /// one action that can remove it.
  Widget _buildWifiStatus(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final state = _wifiAccessState;
    if (state == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.wallpaperAutoSwitchConditionWifiChecking, style: theme.textTheme.bodySmall)),
          ],
        ),
      );
    }
    // A readable name wins over a missing permission: some OEM builds expose it
    // with precise location even when the nearby permission is still denied.
    final name = _currentSsid;
    if (name != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(l10n.wallpaperAutoSwitchConditionWifiCurrent(name), style: theme.textTheme.bodySmall),
      );
    }
    if (state.access == WallpaperWifiAccess.permanentlyDenied) {
      return _statusRow(
        context,
        icon: Icons.lock_outline,
        text: l10n.wallpaperAutoSwitchConditionWifiPermissionOff,
        action: l10n.wallpaperAutoSwitchConditionWifiOpenSettings,
        onAction: () => unawaited(_fixWifiAccess()),
      );
    }
    if (state.access != WallpaperWifiAccess.granted) {
      return _statusRow(
        context,
        icon: Icons.wifi_find,
        text: l10n.wallpaperAutoSwitchConditionWifiPermissionNeeded,
        action: l10n.wallpaperAutoSwitchConditionWifiPermissionGrant,
        onAction: () => unawaited(_fixWifiAccess()),
      );
    }
    final failure = _wifiFailure;
    if (failure == WallpaperWifiReadFailure.notOnWifi) {
      return _statusRow(context, icon: Icons.wifi_off, text: l10n.wallpaperAutoSwitchConditionWifiNotConnected);
    }
    if (!state.canReadName) {
      return _statusRow(
        context,
        icon: Icons.location_off,
        text: l10n.wallpaperAutoSwitchConditionWifiLocationOff,
        action: l10n.wallpaperAutoSwitchConditionWifiOpenLocation,
        onAction: () => unawaited(_openLocationSettings()),
      );
    }
    final fingerprint = _currentFingerprint;
    if (fingerprint == null) {
      return _statusRow(context, icon: Icons.visibility_off, text: l10n.wallpaperAutoSwitchConditionIdentityUnavailable);
    }
    if (_draft.networkIdentities.any((identity) => identity.fingerprint == fingerprint)) {
      return _statusRow(context, icon: Icons.check_circle_outline, text: l10n.wallpaperAutoSwitchConditionIdentityAdded);
    }
    return _statusRow(
      context,
      icon: Icons.visibility_off,
      text: l10n.wallpaperAutoSwitchConditionSsidHidden,
      action: l10n.wallpaperAutoSwitchConditionIdentityUse,
      onAction: () => unawaited(_captureHiddenNetwork(fingerprint)),
    );
  }

  Widget _statusRow(BuildContext context, {required IconData icon, required String text, String? action, VoidCallback? onAction}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: theme.textTheme.bodySmall)),
          if (action != null && onAction != null) TextButton(onPressed: onAction, child: Text(action)),
        ],
      ),
    );
  }

  List<Widget> _buildBody(BuildContext context) {
    final l10n = context.l10n;
    switch (_draft.kind) {
      case WallpaperSwitchConditionKind.network:
        final transport = _draft.networkTransport ?? WallpaperNetworkTransport.wifi;
        final ssids = _draft.networkSsids;
        final identities = _draft.networkIdentities;
        return [
          RadioGroup<WallpaperNetworkTransport>(
            groupValue: transport,
            onChanged: (value) {
              if (value == null) return;
              _set(
                WallpaperSwitchCondition.network(
                  id: _draft.id,
                  transport: value,
                  ssids: ssids,
                  identities: identities,
                  enabled: _draft.enabled,
                ),
              );
              if (value == WallpaperNetworkTransport.wifi) unawaited(_refreshWifi());
            },
            child: Column(
              children: [
                RadioListTile<WallpaperNetworkTransport>(
                  value: WallpaperNetworkTransport.wifi,
                  title: Text(l10n.wallpaperAutoSwitchConditionNetworkWifi),
                ),
                RadioListTile<WallpaperNetworkTransport>(
                  value: WallpaperNetworkTransport.mobile,
                  title: Text(l10n.wallpaperAutoSwitchConditionNetworkMobile),
                ),
              ],
            ),
          ),
          if (transport == WallpaperNetworkTransport.wifi) ...[
            const Divider(),
            Text(l10n.wallpaperAutoSwitchConditionSsids, style: Theme.of(context).textTheme.titleSmall),
            if (ssids.isEmpty && identities.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(l10n.wallpaperAutoSwitchConditionSsidEmpty, style: Theme.of(context).textTheme.bodySmall),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final ssid in ssids)
                      InputChip(
                        label: Text(ssid),
                        onDeleted: () => _removeSsid(ssid),
                      ),
                    for (final identity in identities)
                      InputChip(
                        avatar: const Icon(Icons.wifi_lock, size: 18),
                        label: Text(identity.label.isEmpty ? l10n.wallpaperAutoSwitchConditionIdentityFallback : identity.label),
                        onDeleted: () => _removeIdentity(identity.fingerprint),
                      ),
                  ],
                ),
              ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ssidController,
                    decoration: InputDecoration(labelText: l10n.wallpaperAutoSwitchConditionSsidAdd, isDense: true),
                    onSubmitted: _addSsid,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add),
                  tooltip: l10n.wallpaperAutoSwitchConditionSsidAdd,
                  onPressed: () => _addSsid(_ssidController.text),
                ),
              ],
            ),
            TextButton.icon(
              onPressed: _readingWifi ? null : () => unawaited(_useCurrentWifi()),
              icon: const Icon(Icons.wifi_find),
              label: Text(l10n.wallpaperAutoSwitchConditionSsidCurrent),
            ),
            _buildWifiStatus(context),
          ],
        ];
      case WallpaperSwitchConditionKind.timeOfDay:
        final start = _draft.startMinute ?? 0;
        final end = _draft.endMinute ?? 0;
        return [
          ListTile(
            title: Text(l10n.wallpaperAutoSwitchConditionTimeStart),
            subtitle: Text(formatTime(DateTime(2000, 1, 1).add(Duration(minutes: start)), settings.avesLocale, MediaQuery.alwaysUse24HourFormatOf(context))),
            onTap: () => unawaited(_pickTime(start: true)),
          ),
          ListTile(
            title: Text(l10n.wallpaperAutoSwitchConditionTimeEnd),
            subtitle: Text(formatTime(DateTime(2000, 1, 1).add(Duration(minutes: end)), settings.avesLocale, MediaQuery.alwaysUse24HourFormatOf(context))),
            onTap: () => unawaited(_pickTime(start: false)),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(start == end ? l10n.wallpaperAutoSwitchConditionIncomplete : l10n.wallpaperAutoSwitchConditionTimeHint, style: Theme.of(context).textTheme.bodySmall),
          ),
        ];
      case WallpaperSwitchConditionKind.weekday:
        final days = _draft.weekdays;
        final narrow = MaterialLocalizations.of(context).narrowWeekdays;
        return [
          Wrap(
            spacing: 8,
            children: [
              for (var day = 1; day <= 7; day++)
                FilterChip(
                  label: Text(narrow[day % 7]),
                  selected: days.contains(day),
                  onSelected: (selected) {
                    final next = {...days};
                    if (selected) {
                      next.add(day);
                    } else {
                      next.remove(day);
                    }
                    _set(WallpaperSwitchCondition.weekday(id: _draft.id, days: next, enabled: _draft.enabled));
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _set(WallpaperSwitchCondition.weekday(id: _draft.id, days: workdayNumbers, enabled: _draft.enabled)),
                child: Text(l10n.wallpaperAutoSwitchWorkdays),
              ),
              OutlinedButton(
                onPressed: () => _set(WallpaperSwitchCondition.weekday(id: _draft.id, days: weekendNumbers, enabled: _draft.enabled)),
                child: Text(l10n.wallpaperAutoSwitchWeekend),
              ),
            ],
          ),
        ];
      case WallpaperSwitchConditionKind.dateRange:
        final from = parseSwitchDate(_draft.dateFrom);
        final to = parseSwitchDate(_draft.dateTo);
        final localizations = MaterialLocalizations.of(context);
        return [
          ListTile(
            title: Text(l10n.wallpaperAutoSwitchConditionDateFrom),
            subtitle: Text(from == null ? '-' : localizations.formatMediumDate(from)),
            onTap: () => unawaited(_pickDate(from: true)),
          ),
          ListTile(
            title: Text(l10n.wallpaperAutoSwitchConditionDateTo),
            subtitle: Text(to == null ? '-' : localizations.formatMediumDate(to)),
            onTap: () => unawaited(_pickDate(from: false)),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(l10n.wallpaperAutoSwitchConditionDateHint, style: Theme.of(context).textTheme.bodySmall),
          ),
        ];
    }
  }
}
