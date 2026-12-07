import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_engine.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_state.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';

/// Makes [groupId] the wallpaper's group and bakes its frame.
///
/// The same engine pair the group page's 「set as wallpaper」 action uses, so a
/// triggered switch and a manual one cannot drift apart. The current flag is
/// written through [WallpaperGroupController.applyCurrent] rather than the
/// page's draft: an automatic switch must not be swallowed by an open draft,
/// and only that one flag is written so unsaved edits stay unsaved.
///
/// Returns false when the group no longer exists or is disabled, and when the
/// engine could not bake the new group (the saved current group is then put
/// back, so the next evaluation does not mistake the target for already
/// showing). The caller must not record the edge on false, or a failed switch
/// would never be retried.
Future<bool> applyWallpaperGroupSwitch(String groupId) async {
  await wallpaperGroupController.init();
  final previousId = wallpaperGroupController.current.id;
  if (!await wallpaperGroupController.applyCurrent(groupId)) return false;
  await groupedWallpaperEngine.attach();
  final result = await groupedWallpaperEngine.prepare();
  final applied = switch (result) {
    GroupedWallpaperSyncResult.baked || GroupedWallpaperSyncResult.unchanged || GroupedWallpaperSyncResult.empty => true,
    GroupedWallpaperSyncResult.disabled || GroupedWallpaperSyncResult.notActive || GroupedWallpaperSyncResult.failed => false,
  };
  if (!applied && previousId != wallpaperGroupNoneId) {
    // The engine kept the previous frame: restore the saved current group so a
    // retry is not short-circuited as "already current".
    await wallpaperGroupController.applyCurrent(previousId);
  }
  return applied;
}
