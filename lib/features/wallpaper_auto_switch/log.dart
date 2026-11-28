import 'package:aves/features/logging/log.dart';

/// Log channel owned by the automatic group switch feature.
const String wallpaperAutoSwitchLogKey = 'log.wallpaper_auto_switch';

/// Channels this feature owns, opened in debug builds by `Log.init`.
const List<String> wallpaperAutoSwitchDebugLogKeys = [wallpaperAutoSwitchLogKey];

const AreaKeyLog wallpaperAutoSwitchLog = AreaKeyLog(wallpaperAutoSwitchLogKey);
