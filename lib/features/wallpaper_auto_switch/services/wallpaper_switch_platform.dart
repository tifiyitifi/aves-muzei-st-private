import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_bridge.dart';
import 'package:aves/services/common/channel.dart';
import 'package:flutter/services.dart';

/// Channel to the grouped wallpaper's native service.
///
/// The same channel the engine uses; this file only owns the two calls the
/// scheduler needs, so the feature does not have to widen the engine's platform
/// interface (and every fake that implements it).
const AvesMethodChannel _channel = AvesMethodChannel(GroupedWallpaperBridge.channelName);

/// Channel to this feature's own platform seam.
const String wallpaperAutoSwitchChannelName = 'deckers.thibault/aves/wallpaper_auto_switch';

const AvesMethodChannel _identityChannel = AvesMethodChannel(wallpaperAutoSwitchChannelName);

/// The device-local fingerprint of the connected saved network, or null.
///
/// Null means "unknown": no Wi-Fi, a missing permission, or a platform that does
/// not expose the saved-configuration id. The matcher treats it as no identity,
/// so a hidden-network rule fails closed instead of guessing.
Future<String?> readWallpaperWifiFingerprint() async {
  try {
    final result = await _identityChannel.invokeMethod<Object?>('wifiIdentity');
    if (result is! Map) return null;
    final fingerprint = result['fingerprint'];
    return fingerprint is String && fingerprint.isNotEmpty ? fingerprint : null;
  } on MissingPluginException {
    // Desktop hosts and tests have no identity channel: no identity, no guess.
    return null;
  } on PlatformException {
    return null;
  }
}

/// Opens the system location settings page, where the toggle that unredacts the
/// connected Wi-Fi name lives.
///
/// False means the page could not be opened (desktop host, missing plugin or a
/// platform that refused the intent); the caller keeps the explanatory text.
Future<bool> openWallpaperLocationSettings() async {
  try {
    final opened = await _identityChannel.invokeMethod<bool>('openLocationSettings');
    return opened == true;
  } on MissingPluginException {
    return false;
  } on PlatformException {
    return false;
  }
}

/// Schedules the next background evaluation with the native worker.
///
/// [nextAtMillis] is a wall-clock instant; null means "no clock boundary".
/// [watchNetwork] tells the service whether a connectivity change is worth a
/// wake-up at all, so an install with only clock conditions never wakes on a
/// network change.
///
/// [arm] is false when the call comes from the headless worker's own evaluation:
/// replacing the unique work there would cancel the run that is asking. The
/// worker arms the stored value itself once the run is done.
Future<void> scheduleWallpaperAutoSwitch({int? nextAtMillis, required bool watchNetwork, bool arm = true}) async {
  try {
    await _channel.invokeMethod<void>('scheduleAutoSwitch', {
      'nextAt': nextAtMillis,
      'watchNetwork': watchNetwork,
      'arm': arm,
    });
  } on MissingPluginException {
    // Desktop hosts and tests have no wallpaper service: the feature is inert.
  } on PlatformException {
    // The service re-arms on the next start; a transient channel failure must not
    // fail the caller's evaluation.
  }
}

/// Posts or clears the Wi-Fi access notice that asks for the location permission.
///
/// The native side owns the cause (permission or location services), the
/// one-shot-per-Wi-Fi-connection notification, the action and the dismissal
/// state. This call only reports whether a named Wi-Fi rule is currently unable
/// to read the connected network, so a transient platform failure never affects
/// the evaluation decision.
Future<void> updateWallpaperWifiAccessNotice({required bool blocked}) async {
  try {
    await _identityChannel.invokeMethod<void>('updateWifiAccessNotice', {'blocked': blocked});
  } on MissingPluginException {
    // Desktop hosts and tests have no identity channel.
  } on PlatformException {
    // A missing notification permission or a busy channel must not break a switch.
  }
}
