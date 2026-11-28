import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_engine.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:collection/collection.dart';

/// Makes [groupId] the wallpaper's group and bakes its frame.
///
/// The same pair the group page's 「set as wallpaper」 action uses, so a
/// triggered switch and a manual one cannot drift apart. The controller write
/// carries `markDirty: false`: a switch is not a range edit, and the page must
/// not start asking to save a draft the user did not make.
///
/// Returns false when the group no longer exists or is disabled, which is the
/// caller's signal that the rule is stale rather than that the bake failed.
Future<bool> applyWallpaperGroupSwitch(String groupId) async {
  await wallpaperGroupController.init();
  final group = wallpaperGroupController.groups.where((group) => group.id == groupId && group.enabled).firstOrNull;
  if (group == null) return false;
  await wallpaperGroupController.selectCurrent(groupId, markDirty: false);
  // `attach` is a no-op when the engine already follows a page or a refill.
  await groupedWallpaperEngine.attach();
  await groupedWallpaperEngine.prepare();
  return true;
}
