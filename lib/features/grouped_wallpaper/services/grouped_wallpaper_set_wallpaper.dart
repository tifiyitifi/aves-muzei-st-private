import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_state.dart';
import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Whether the viewer or history may offer "set as current wallpaper".
///
/// The action only makes sense while a group is playing: without one the engine
/// has no range to add the photo to. A disabled wallpaper keeps its last frame,
/// so it is not a target either.
bool canSetGroupedWallpaper(AvesEntry entry) {
  if (!entry.isImage || entry.trashed) return false;
  return wallpaperEngineLink.isPlaying && !wallpaperGroupController.current.isNone;
}

/// Shows [entry] as the current grouped wallpaper.
///
/// The photo is added to the group as a one-entry source when it is not already
/// part of it, then the engine treats it exactly as a forward step that happened
/// to pick it. [surface] is ignored when the playing group has no separate lock
/// range, because its lock screen draws the home wallpaper.
Future<bool> setGroupedWallpaperFromEntry(
  BuildContext context,
  AvesEntry entry, {
  WallpaperSurface surface = WallpaperSurface.home,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  void report(String message) => messenger.showSnackBar(SnackBar(content: Text(message)));

  final group = wallpaperGroupController.current;
  if (!wallpaperEngineLink.isPlaying || group.isNone) {
    report(l10n.groupedWallpaperSetUnavailable);
    return false;
  }
  final pool = await wallpaperGroupController.groupPool(group.id);
  if (pool.locked) {
    report(l10n.groupedWallpaperSetLocked);
    return false;
  }
  final target = surface.isLock && group.separateLockRange ? WallpaperSurface.lock : WallpaperSurface.home;
  try {
    final inRange = target.isLock ? await wallpaperEngineLink.containsLockEntry(entry.id) : await wallpaperEngineLink.containsEntry(entry.id);
    if (!inRange) {
      await wallpaperGroupController.ensureEntrySource(
        groupId: group.id,
        entryId: entry.id,
        surface: target,
        label: l10n.visibleRangeTemporaryAction,
      );
    }
    final result = target.isLock ? await wallpaperEngineLink.showLockEntry(entry.id) : await wallpaperEngineLink.showEntry(entry.id);
    final done = result == GroupedWallpaperSyncResult.baked || result == GroupedWallpaperSyncResult.unchanged;
    report(done ? l10n.groupedWallpaperSetDone : l10n.groupedWallpaperSetUnavailable);
    return done;
  } catch (error, stack) {
    groupedWallpaperLog.e('failed to set entry=${entry.id} as wallpaper surface=${target.name}', error, stack);
    report(l10n.groupedWallpaperSetUnavailable);
    return false;
  }
}
