import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/wallpaper_lock/services/wallpaper_lock_service.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/model/visible_range_pin.dart';
import 'package:aves/features/visible_range/services/visible_range_target_source.dart';

/// Exposes the wallpaper groups' condition pools to the visible-range feature.
///
/// A group is one pin target, not one per surface: a pinned condition belongs to
/// the group's pool. On an existing group it starts unmarked, so the group page is
/// where the user says whether Home, Lock or both should use it. A group created
/// by the save sheet is instead off the rotation and marked by the pin's normal
/// injection mode, because nothing is playing it yet.
///
/// The groups are loaded lazily here: assigning the source at startup must not
/// wait for the bundled asset, and every entry point (`pinTargets`, write-back,
/// the group page) initializes the same memoized future anyway.
class WallpaperGroupTargetSource implements VisibleRangeTargetSource {
  final WallpaperGroupController controller;

  /// The lock is probed at write time, not captured at construction: the sheet
  /// stays open across a PIN prompt, and the probe is injectable so a host test
  /// can refuse a create without touching the app-wide lock service.
  final bool Function() lockProbe;

  new(this.controller, {bool Function()? lockProbe}) : lockProbe = lockProbe ?? _defaultLockProbe;

  static bool _defaultLockProbe() => wallpaperLockService.groupSwitchLocked;

  @override
  bool get targetsAreDraft => controller.draftActive;

  @override
  Future<List<VisibleRangePinTarget>> loadPinTargets() async {
    await controller.init();
    final targets = <VisibleRangePinTarget>[];
    for (final group in controller.groups) {
      final pool = await controller.groupPool(group.id);
      targets.add(
        VisibleRangePinTarget(
          id: wallpaperGroupRangeId(group.id),
          rangeId: wallpaperGroupRangeId(group.id),
          kind: VisibleRangePinTargetKind.wallpaperGroup,
          number: group.number,
          name: group.name,
          // A locked pool refuses writes unless its frozen permissions allow
          // editing, the same rule the range page applies.
          locked: pool.locked && !pool.permissions.edit,
        ),
      );
    }
    return targets;
  }

  @override
  Future<VisibleRangePinTarget?> createDataGroup(VisibleRangeNewGroup group, VisibleRange pool) async {
    if (lockProbe()) return null;
    await controller.init();
    final created = await controller.createDataGroup(name: group.name, pool: pool);
    if (created == null) return null;
    final rangeId = wallpaperGroupRangeId(created.id);
    return VisibleRangePinTarget(
      id: rangeId,
      rangeId: rangeId,
      kind: VisibleRangePinTargetKind.wallpaperGroup,
      number: created.number,
      name: created.name,
    );
  }

  @override
  Future<VisibleRange?> loadRange(String rangeId) async {
    await controller.init();
    return controller.loadPoolByRangeId(rangeId);
  }

  @override
  Future<void> saveRange(VisibleRange range) async {
    await controller.init();
    await controller.savePoolByRangeId(range);
  }
}

/// The source the composition root registers on `visibleRangeController`.
final WallpaperGroupTargetSource wallpaperGroupTargetSource = WallpaperGroupTargetSource(wallpaperGroupController);
