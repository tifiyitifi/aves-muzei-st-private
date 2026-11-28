import 'dart:async';

import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_switch_network.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/theme/format.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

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
Future<WallpaperSwitchCondition?> showWallpaperSwitchConditionEditor(BuildContext context, WallpaperSwitchCondition condition) {
  return showDialog<WallpaperSwitchCondition>(
    context: context,
    builder: (context) => _WallpaperSwitchConditionDialog(condition: condition),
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

  const new({required this.condition});

  @override
  State<_WallpaperSwitchConditionDialog> createState() => _WallpaperSwitchConditionDialogState();
}

class _WallpaperSwitchConditionDialogState extends State<_WallpaperSwitchConditionDialog> {
  late WallpaperSwitchCondition _condition = widget.condition;
  late final TextEditingController _ssidController = TextEditingController();
  bool _readingWifi = false;
  String? _wifiMessage;

  @override
  void dispose() {
    _ssidController.dispose();
    super.dispose();
  }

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
    _set(WallpaperSwitchCondition.network(id: _draft.id, transport: _draft.networkTransport ?? WallpaperNetworkTransport.wifi, ssids: ssids, enabled: _draft.enabled));
    _ssidController.clear();
  }

  void _removeSsid(String name) {
    final ssids = [
      for (final ssid in _draft.networkSsids)
        if (ssid != name) ssid,
    ];
    _set(WallpaperSwitchCondition.network(id: _draft.id, transport: _draft.networkTransport ?? WallpaperNetworkTransport.wifi, ssids: ssids, enabled: _draft.enabled));
  }

  /// Reads the connected network's name, asking for the permission it needs.
  ///
  /// Android 13+ uses the nearby-Wi-Fi permission and hides the name without it;
  /// older releases need fine location (and the system location switch). The
  /// app only reads the name, never the phone's location.
  Future<void> _useCurrentWifi() async {
    setState(() {
      _readingWifi = true;
      _wifiMessage = null;
    });
    try {
      final android = await DeviceInfoPlugin().androidInfo;
      final permission = android.version.sdkInt >= 33 ? Permission.nearbyWifiDevices : Permission.location;
      final status = await permission.request();
      if (!status.isGranted) {
        if (mounted) setState(() => _wifiMessage = context.l10n.wallpaperAutoSwitchConditionSsidUnavailable);
        return;
      }
      final name = await PlatformWallpaperNetworkReader.readWifiName();
      if (!mounted) return;
      if (name == null) {
        setState(() => _wifiMessage = context.l10n.wallpaperAutoSwitchConditionSsidUnavailable);
        return;
      }
      _addSsid(name);
    } catch (_) {
      if (mounted) setState(() => _wifiMessage = context.l10n.wallpaperAutoSwitchConditionSsidUnavailable);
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

  List<Widget> _buildBody(BuildContext context) {
    final l10n = context.l10n;
    switch (_draft.kind) {
      case WallpaperSwitchConditionKind.network:
        final transport = _draft.networkTransport ?? WallpaperNetworkTransport.wifi;
        final ssids = _draft.networkSsids;
        return [
          RadioGroup<WallpaperNetworkTransport>(
            groupValue: transport,
            onChanged: (value) {
              if (value == null) return;
              _set(WallpaperSwitchCondition.network(id: _draft.id, transport: value, ssids: ssids, enabled: _draft.enabled));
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
            if (ssids.isEmpty)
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
            Text(l10n.wallpaperAutoSwitchConditionWifiPermission, style: Theme.of(context).textTheme.bodySmall),
            if (_wifiMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(_wifiMessage!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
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
