import 'dart:async';

import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_switch_platform.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:network_info_plus/network_info_plus.dart';

/// The connectivity facts read once per evaluation.
class WallpaperNetworkSnapshot {
  final WallpaperNetworkTransport transport;

  /// The current Wi-Fi name, unquoted, when the platform let the app read it.
  final String? ssid;

  /// Whether [ssid] is a real name rather than "not allowed" or "unknown".
  final bool ssidReadable;

  /// The device-local identity of the connected saved network, when exposed.
  ///
  /// Independent of [ssid]: a hidden network has no readable name but still has
  /// a saved configuration, which is what the switch matches on.
  final String? wifiFingerprint;

  const new({required this.transport, this.ssid, this.ssidReadable = false, this.wifiFingerprint});

  static const unknown = WallpaperNetworkSnapshot(transport: WallpaperNetworkTransport.other);

  WallpaperSwitchMoment toMoment(DateTime now) => WallpaperSwitchMoment(now: now, transport: transport, wifiSsid: ssid, wifiNameReadable: ssidReadable, wifiFingerprint: wifiFingerprint);
}

/// Reads the active connection, and reports when it may have changed.
///
/// A seam so the service can be tested without a radio: the fakes return a
/// fixed snapshot and a controller-driven stream.
abstract interface class WallpaperNetworkReader {
  Future<WallpaperNetworkSnapshot> read();

  /// Fires when the active network or transport may have changed.
  Stream<void> get changes;
}

/// Production reader built on the app's existing `connectivity_plus` and
/// `network_info_plus` dependencies.
class PlatformWallpaperNetworkReader implements WallpaperNetworkReader {
  static const String unknownSsid = '<unknown ssid>';

  const new();

  @override
  Future<WallpaperNetworkSnapshot> read() async {
    WallpaperNetworkTransport transport;
    try {
      transport = _transportOf(await Connectivity().checkConnectivity());
    } catch (_) {
      // A failing platform call is "unknown", which matches no rule that names a
      // transport; it must never read as mobile data.
      transport = WallpaperNetworkTransport.other;
    }
    if (transport != WallpaperNetworkTransport.wifi) {
      return WallpaperNetworkSnapshot(transport: transport);
    }
    final name = await readWifiName();
    // Read independently of the name: the identity is what a hidden network can
    // be matched on, and a readable name is not required for it to work.
    final fingerprint = await readWallpaperWifiFingerprint();
    return WallpaperNetworkSnapshot(transport: transport, ssid: name, ssidReadable: name != null, wifiFingerprint: fingerprint);
  }

  @override
  Stream<void> get changes => changesOf(Connectivity().onConnectivityChanged);

  /// Turns every connectivity update into a change signal.
  ///
  /// `connectivity_plus` already deduplicates its own list. Mapping the events
  /// to void used to be followed by `distinct()`, which compared null with null
  /// and dropped every update after the first; the in-app listener then stopped
  /// reacting to Wi-Fi changes until the process restarted.
  static Stream<void> changesOf(Stream<List<ConnectivityResult>> updates) => updates.map<void>((_) {});

  /// The current Wi-Fi name, or null when the platform hides it.
  ///
  /// Android redacts the name unless the app holds the nearby-Wi-Fi permission
  /// (13+) or fine location with location services on (12-), so a null answer is
  /// a normal outcome, not an error. The platform also wraps the name in double
  /// quotes, which no user types into the editor.
  static Future<String?> readWifiName() async {
    try {
      final name = await NetworkInfo().getWifiName();
      final normalized = normalizeSsid(name);
      return normalized.isEmpty ? null : normalized;
    } catch (_) {
      return null;
    }
  }

  static WallpaperNetworkTransport _transportOf(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi)) return WallpaperNetworkTransport.wifi;
    if (results.contains(ConnectivityResult.mobile)) return WallpaperNetworkTransport.mobile;
    if (results.isEmpty || results.contains(ConnectivityResult.none)) return WallpaperNetworkTransport.none;
    return WallpaperNetworkTransport.other;
  }

  /// Strips the platform's quoting and whitespace; empty means "no name".
  static String normalizeSsid(String? raw) {
    if (raw == null) return '';
    var value = raw.trim();
    if (value.length >= 2 && value.startsWith('"') && value.endsWith('"')) {
      value = value.substring(1, value.length - 1).trim();
    }
    if (value == unknownSsid) return '';
    return value;
  }
}

/// Formats the moment for a log line.
String describeSwitchMoment(WallpaperSwitchMoment moment) => '${moment.now.toIso8601String()} transport=${moment.transport.name} ssid=${moment.wifiNameReadable ? moment.wifiSsid : '<unreadable>'} identity=${moment.wifiFingerprint != null}';
