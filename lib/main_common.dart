import 'dart:async';
import 'dart:isolate';

import 'package:aves/app_flavor.dart';
import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/browse_only/log.dart';
import 'package:aves/features/collection_paging/engine/collection_paging_prefs.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_engine.dart';
import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/live_wallpaper_refill/log.dart';
import 'package:aves/features/live_wallpaper_refill/refill_entry.dart';
import 'package:aves/features/logging/log.dart';
import 'package:aves/features/logging/log_keys.dart';
import 'package:aves/features/media_ops/engine/media_op_prefs.dart';
import 'package:aves/features/muzei_wallpaper/log.dart';
import 'package:aves/features/nav_drawer/log.dart';
import 'package:aves/features/refra_edit/log.dart';
import 'package:aves/features/session_restore/log.dart';
import 'package:aves/features/triage/log.dart';
import 'package:aves/features/visible_range/log.dart';
import 'package:aves/features/wallpaper_auto_advance/log.dart';
import 'package:aves/features/wallpaper_auto_switch/log.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_auto_switch_service.dart';
import 'package:aves/features/wallpaper_lock/log.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/aves_app.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:leak_tracker/leak_tracker.dart';
import 'package:material_ui/material_ui.dart';

void mainCommon(AppFlavor flavor, {Map<String, Object?>? debugIntentData}) {
  debugProfilePlatformChannels = false;

  Log.init(
    debugChannels: [
      ...batchOpsDebugLogKeys,
      ...browseOnlyDebugLogKeys,
      ...collectionPagingDebugLogKeys,
      ...mediaOpDebugLogKeys,
      ...muzeiWallpaperDebugLogKeys,
      ...navDrawerDebugLogKeys,
      ...visibleRangeDebugLogKeys,
      ...groupedWallpaperDebugLogKeys,
      ...wallpaperAutoAdvanceDebugLogKeys,
      ...wallpaperAutoSwitchDebugLogKeys,
      ...liveWallpaperRefillDebugLogKeys,
      ...wallpaperLockDebugLogKeys,
      ...refraEditDebugLogKeys,
      ...sessionRestoreDebugLogKeys,
      ...triageDebugLogKeys,
    ],
  );
  const appLog = AreaKeyLog(LogKeys.app);
  appLog.i('app start flavor=${flavor.name}');

  // HttpClient.enableTimelineLogging = true; // enable network traffic logging
  // debugPrintGestureArenaDiagnostics = true;
  // debugPrintRecognizerCallbacksTrace = true;
  // debugPrintResamplingMargin = true;

  EquatableConfig.stringify = true;
  initPlatformServices();

  Isolate.current.addErrorListener(
    RawReceivePort((pair) {
      final errorAndStacktrace = pair as List;
      final error = errorAndStacktrace[0] as String;
      final stackTraceString = errorAndStacktrace[1] as String?;
      final stackTrace = stackTraceString != null ? StackTrace.fromString(stackTraceString) : null;
      reportService.recordError(error, stackTrace);
    }).sendPort,
  );

  // Errors during the widget build phase will show by default:
  // - in debug mode: error on red background
  // - in profile/release mode: plain grey background
  // This can be modified via `ErrorWidget.builder`
  // ErrorWidget.builder = (details) => ErrorWidget(details.exception);
  // cf https://docs.flutter.dev/testing/errors

  LeakTracking.start();
  FlutterMemoryAllocations.instance.addListener(
    (event) => LeakTracking.dispatchObjectEvent(event.toMap()),
  );
  runApp(AvesApp(flavor: flavor, debugIntentData: debugIntentData));
  // The callback handle is part of the AOT snapshot, so it changes with every
  // build: refresh it on each launch, not just when the wallpaper page is
  // opened, or a background refill after an update would fail.
  // The share-copy switches gate action visibility, so load them before the
  // first collection menu is built rather than on the first batch run.
  unawaited(batchSettings.ensureLoaded());
  unawaited(registerLiveWallpaperRefillCallback());
  // The grouped wallpaper service asks for a frame when it starts, so the engine
  // has to be listening even if the wallpaper page is never opened. The request
  // is what refreshes a stale frame after a reboot or a process restart, and it
  // runs without the `isActive` guard because the picker may not have committed
  // the switch yet.
  unawaited(groupedWallpaperEngine.attach());
  // The rules are global and must act without the wallpaper page ever being
  // opened: loading them here also re-arms the next clock boundary on every
  // start, because the native schedule is best effort and this corrects it. It
  // waits for the first frame so the group defaults can resolve their storage.
  WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(wallpaperAutoSwitchService.start()));
}
