import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_bridge.dart';
import 'package:aves/services/common/channel.dart';
import 'package:flutter/services.dart';

/// Channel to the grouped wallpaper's native service.
///
/// The same channel the engine uses; this file only owns the two calls the
/// scheduler needs, so the feature does not have to widen the engine's platform
/// interface (and every fake that implements it).
const AvesMethodChannel _channel = AvesMethodChannel(GroupedWallpaperBridge.channelName);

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
