import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// What a switch rule can look at.
///
/// A condition is a plain value with a kind and a JSON-safe settings map, the
/// same shape `BatchAction` uses for its tools: adding a kind means adding an
/// enum value, a matcher branch and an editor row, never a new storage column.
enum WallpaperSwitchConditionKind {
  network,
  timeOfDay,
  weekday,
  dateRange;

  static WallpaperSwitchConditionKind? tryParse(Object? value) {
    for (final kind in values) {
      if (kind.name == value) return kind;
    }
    return null;
  }
}

/// The connection a [WallpaperSwitchConditionKind.network] condition asks for.
///
/// [other] and [none] are read from the device but never stored: a rule can ask
/// for Wi-Fi or mobile data, and everything else simply does not match.
enum WallpaperNetworkTransport {
  wifi,
  mobile,
  other,
  none;

  bool get isConnected => this != none;
}

/// The instant being tested plus the connectivity facts it needs.
///
/// Passed to the matchers instead of reading the clock or the radio inside them,
/// so every branch is a host test.
@immutable
class WallpaperSwitchMoment extends Equatable {
  final DateTime now;
  final WallpaperNetworkTransport transport;

  /// The current Wi-Fi name, when the platform let the app read it.
  ///
  /// Null with [wifiNameReadable] false is "unknown", not "no name": a rule that
  /// names a network must not match when the answer is unknown, because matching
  /// on a guess would move the wallpaper on someone else's network.
  final String? wifiSsid;
  final bool wifiNameReadable;

  /// The device-local identity of the connected saved network, when the platform
  /// exposes it.
  ///
  /// This is what lets a hidden network (no readable name) be matched at all. It
  /// is a salted hash, so it only means something on the device that captured it.
  final String? wifiFingerprint;

  const new({
    required this.now,
    required this.transport,
    this.wifiSsid,
    this.wifiNameReadable = false,
    this.wifiFingerprint,
  });

  bool get isWifi => transport == WallpaperNetworkTransport.wifi;

  @override
  List<Object?> get props => [now, transport, wifiSsid, wifiNameReadable, wifiFingerprint];
}

/// A saved Wi-Fi network the platform will not name, matched by its identity.
///
/// The fingerprint is opaque to the app; the label exists because the user
/// cannot see the name, and two hidden networks would otherwise look identical
/// in the rule.
@immutable
class WallpaperNetworkIdentity extends Equatable {
  final String fingerprint;

  /// User text; empty falls back to the localized 「Hidden Wi-Fi」.
  final String label;

  const new({required this.fingerprint, this.label = ''});

  Map<String, Object?> toJson() => {'fingerprint': fingerprint, if (label.isNotEmpty) 'label': label};

  static WallpaperNetworkIdentity? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final fingerprint = raw['fingerprint'];
    if (fingerprint is! String || fingerprint.trim().isEmpty) return null;
    final label = raw['label'];
    return WallpaperNetworkIdentity(
      fingerprint: fingerprint.trim(),
      label: label is String ? label.trim() : '',
    );
  }

  @override
  List<Object?> get props => [fingerprint, label];
}

/// One condition inside a switch rule.
///
/// [settings] is the same plain map the rule stores, so serialization needs no
/// per-kind codec. Unknown keys survive a round trip, which keeps a rule written
/// by a newer build readable by an older one.
@immutable
class WallpaperSwitchCondition extends Equatable {
  /// Stable id of the row, used by the editor's list.
  final String id;
  final WallpaperSwitchConditionKind kind;

  /// Whether the rule requires this condition right now.
  ///
  /// A parked condition keeps its values: the user can drop "weekday" for a
  /// while without retyping it, exactly like a parked batch action.
  final bool enabled;
  final Map<String, Object?> settings;

  const new({
    required this.id,
    required this.kind,
    this.enabled = true,
    this.settings = const {},
  });

  static WallpaperSwitchCondition network({
    required String id,
    required WallpaperNetworkTransport transport,
    Iterable<String> ssids = const [],
    Iterable<WallpaperNetworkIdentity> identities = const [],
    bool enabled = true,
  }) => WallpaperSwitchCondition(
    id: id,
    kind: WallpaperSwitchConditionKind.network,
    enabled: enabled,
    // Keep the saved networks whichever transport is selected: the editor
    // rebuilds the condition on every radio change, and dropping them here made
    // a round trip through "mobile data" turn a named network into "any Wi-Fi".
    settings: {
      'transport': transport.name,
      if (ssids.isNotEmpty) 'ssids': [for (final ssid in ssids) ssid.trim()].where((ssid) => ssid.isNotEmpty).toList(),
      if (identities.isNotEmpty) 'identities': [for (final identity in identities) identity.toJson()],
    },
  );

  static WallpaperSwitchCondition timeOfDay({
    required String id,
    required int startMinute,
    required int endMinute,
    bool enabled = true,
  }) => WallpaperSwitchCondition(
    id: id,
    kind: WallpaperSwitchConditionKind.timeOfDay,
    enabled: enabled,
    settings: {'start': startMinute, 'end': endMinute},
  );

  static WallpaperSwitchCondition weekday({
    required String id,
    required Set<int> days,
    bool enabled = true,
  }) => WallpaperSwitchCondition(
    id: id,
    kind: WallpaperSwitchConditionKind.weekday,
    enabled: enabled,
    settings: {
      'days': [for (final day in days.toList()..sort()) day],
    },
  );

  static WallpaperSwitchCondition dateRange({
    required String id,
    required DateTime from,
    required DateTime to,
    bool enabled = true,
  }) => WallpaperSwitchCondition(
    id: id,
    kind: WallpaperSwitchConditionKind.dateRange,
    enabled: enabled,
    settings: {'from': formatSwitchDate(from), 'to': formatSwitchDate(to)},
  );

  /// The transport this condition asks for, or null when malformed.
  WallpaperNetworkTransport? get networkTransport {
    if (kind != WallpaperSwitchConditionKind.network) return null;
    final value = settings['transport'];
    for (final transport in WallpaperNetworkTransport.values) {
      if (transport.name == value && transport != WallpaperNetworkTransport.other && transport != WallpaperNetworkTransport.none) return transport;
    }
    return null;
  }

  /// The Wi-Fi names this condition accepts; empty means "any Wi-Fi".
  List<String> get networkSsids {
    if (kind != WallpaperSwitchConditionKind.network) return const [];
    final raw = settings['ssids'];
    if (raw is! List) return const [];
    return [
      for (final value in raw)
        if (value is String && value.trim().isNotEmpty) value.trim(),
    ];
  }

  /// The saved networks this condition accepts when the name is unreadable.
  ///
  /// Stored as opaque fingerprints, so a rule restored to another device simply
  /// never matches instead of naming a stranger's network.
  List<WallpaperNetworkIdentity> get networkIdentities {
    if (kind != WallpaperSwitchConditionKind.network) return const [];
    final raw = settings['identities'];
    if (raw is! List) return const [];
    final identities = <WallpaperNetworkIdentity>[];
    for (final value in raw) {
      final identity = WallpaperNetworkIdentity.tryFromJson(value);
      if (identity != null) identities.add(identity);
    }
    return identities;
  }

  /// Whether this condition names Wi-Fi networks or saved-network identities.
  ///
  /// Such a condition needs the platform to expose the connected network's name
  /// or identity, which is location-gated (decision 0009). "Any Wi-Fi" and
  /// mobile data do not.
  bool get namesWifiNetwork => kind == WallpaperSwitchConditionKind.network && networkTransport == WallpaperNetworkTransport.wifi && (networkSsids.isNotEmpty || networkIdentities.isNotEmpty);

  int? get startMinute => kind == WallpaperSwitchConditionKind.timeOfDay && settings['start'] is num ? (settings['start']! as num).toInt() : null;

  int? get endMinute => kind == WallpaperSwitchConditionKind.timeOfDay && settings['end'] is num ? (settings['end']! as num).toInt() : null;

  /// The accepted weekdays, 1 = Monday .. 7 = Sunday.
  Set<int> get weekdays {
    if (kind != WallpaperSwitchConditionKind.weekday) return const {};
    final raw = settings['days'];
    if (raw is! List) return const {};
    return {
      for (final value in raw)
        if (value is num && value >= 1 && value <= 7) value.toInt(),
    };
  }

  String? get dateFrom => kind == WallpaperSwitchConditionKind.dateRange && settings['from'] is String ? settings['from']! as String : null;

  String? get dateTo => kind == WallpaperSwitchConditionKind.dateRange && settings['to'] is String ? settings['to']! as String : null;

  /// Whether this condition holds for [moment].
  ///
  /// A malformed condition never matches: an unreadable rule must not fire,
  /// which is the same direction the app takes for a corrupt stored range.
  bool matches(WallpaperSwitchMoment moment) {
    switch (kind) {
      case WallpaperSwitchConditionKind.network:
        final transport = networkTransport;
        if (transport == null) return false;
        if (transport != moment.transport) return false;
        if (transport != WallpaperNetworkTransport.wifi) return true;
        final ssids = networkSsids;
        final identities = networkIdentities;
        // 「Any Wi-Fi」 is the absence of both: a condition that names a saved
        // network must not match every network just because its name is hidden.
        if (ssids.isEmpty && identities.isEmpty) return true;
        if (moment.wifiNameReadable) {
          final ssid = moment.wifiSsid;
          if (ssid != null && ssids.contains(ssid)) return true;
        }
        final fingerprint = moment.wifiFingerprint;
        return fingerprint != null && identities.any((identity) => identity.fingerprint == fingerprint);
      case WallpaperSwitchConditionKind.timeOfDay:
        final start = startMinute;
        final end = endMinute;
        if (start == null || end == null || start < 0 || end < 0 || start >= minutesPerDay || end > minutesPerDay) return false;
        final now = moment.now.hour * 60 + moment.now.minute;
        // The interval includes its start and excludes its end, so consecutive
        // windows never both match the same minute. Start == end is an empty
        // window, not a whole day: the editor rejects it instead.
        if (start < end) return now >= start && now < end;
        if (start > end) return now >= start || now < end;
        return false;
      case WallpaperSwitchConditionKind.weekday:
        return weekdays.contains(moment.now.weekday);
      case WallpaperSwitchConditionKind.dateRange:
        final from = parseSwitchDate(dateFrom);
        final to = parseSwitchDate(dateTo);
        if (from == null || to == null) return false;
        final today = DateTime(moment.now.year, moment.now.month, moment.now.day);
        final start = DateTime(from.year, from.month, from.day);
        final end = DateTime(to.year, to.month, to.day);
        if (end.isBefore(start)) return false;
        return !today.isBefore(start) && !today.isAfter(end);
    }
  }

  WallpaperSwitchCondition copyWith({
    bool? enabled,
    Map<String, Object?>? settings,
  }) => WallpaperSwitchCondition(
    id: id,
    kind: kind,
    enabled: enabled ?? this.enabled,
    settings: settings ?? this.settings,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'enabled': enabled,
    'settings': settings,
  };

  static WallpaperSwitchCondition? tryFromJson(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.map((key, value) => MapEntry(key.toString(), value));
    final kind = WallpaperSwitchConditionKind.tryParse(map['kind']);
    if (kind == null) return null;
    final settings = map['settings'];
    return WallpaperSwitchCondition(
      id: map['id'] is String && (map['id']! as String).isNotEmpty ? map['id']! as String : 'condition',
      kind: kind,
      enabled: map['enabled'] != false,
      settings: settings is Map ? settings.map((key, value) => MapEntry(key.toString(), value)) : const {},
    );
  }

  @override
  List<Object?> get props => [id, kind, settings, enabled];
}

const int minutesPerDay = 24 * 60;

/// The accepted presets for the weekday condition, so the editor and the summary
/// spell 「workdays」 and 「weekends」 the same way.
const Set<int> workdayNumbers = {1, 2, 3, 4, 5};
const Set<int> weekendNumbers = {6, 7};

/// Formats a date as a stored `yyyy-MM-dd`, in local time.
String formatSwitchDate(DateTime date) => '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

/// Parses a stored `yyyy-MM-dd`, or null when the text is not that shape.
DateTime? parseSwitchDate(String? value) {
  if (value == null || value.length != 10) return null;
  final parts = value.split('-');
  if (parts.length != 3) return null;
  final year = int.tryParse(parts[0]);
  final month = int.tryParse(parts[1]);
  final day = int.tryParse(parts[2]);
  if (year == null || month == null || day == null) return null;
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final date = DateTime(year, month, day);
  // Rejects 2026-02-31, which DateTime would silently roll into March.
  if (date.year != year || date.month != month || date.day != day) return null;
  return date;
}

/// The minute of day of [date].
int minuteOfDay(DateTime date) => date.hour * 60 + date.minute;

/// A date-only instant, used by the date window and the next-boundary search.
DateTime dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);
