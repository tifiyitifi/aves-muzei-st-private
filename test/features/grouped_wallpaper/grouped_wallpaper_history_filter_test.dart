import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_filter.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const bothSurfaces = {WallpaperSurface.home, WallpaperSurface.lock};

  test('the initial scope is the current group on both surfaces', () {
    final filter = GroupedWallpaperHistoryFilter.initial(
      currentGroupId: 'group.2',
      availableGroupIds: const ['group.1', 'group.2'],
    );

    expect(filter.groupIds, {'group.2'});
    expect(filter.surfaces, bothSurfaces);
    expect(filter.mode, GroupedWallpaperHistoryGroupMode.single);
    expect(filter.showsSurfaceBadge, isTrue);
    expect(filter.canApply, isTrue);
  });

  test('a missing current group falls back to all groups on both surfaces', () {
    final filter = GroupedWallpaperHistoryFilter.initial(
      currentGroupId: 'group.deleted',
      availableGroupIds: const ['group.1', 'group.2'],
    );

    expect(filter.groupIds, isNull);
    expect(filter.isAllGroups, isTrue);
    expect(filter.surfaces, bothSurfaces);
  });

  test('single mode replaces the group and multiple mode keeps several', () {
    final single = GroupedWallpaperHistoryFilter(
      groupIds: const {'a'},
      surfaces: bothSurfaces,
    );
    expect(
      single.toggleGroup('b', availableGroupIds: ['a', 'b', 'c']).groupIds,
      {'b'},
    );

    final multiple = single.withMode(GroupedWallpaperHistoryGroupMode.multiple, orderedGroupIds: ['a', 'b', 'c']);
    expect(multiple.toggleGroup('b', availableGroupIds: ['a', 'b', 'c']).groupIds, {'a', 'b'});
    expect(multiple.toggleGroup('a', availableGroupIds: ['a', 'b', 'c']).groupIds, isEmpty);
  });

  test('unchecking from all groups expands to the remaining existing groups', () {
    final filter = GroupedWallpaperHistoryFilter(
      groupIds: null,
      surfaces: bothSurfaces,
      mode: GroupedWallpaperHistoryGroupMode.multiple,
    );

    final next = filter.toggleGroup('b', availableGroupIds: ['a', 'b', 'c']);

    expect(next.groupIds, {'a', 'c'});
    expect(next.canApply, isTrue);
  });

  test('multiple mode keeps an explicit all-groups selection instead of becoming all', () {
    final filter = GroupedWallpaperHistoryFilter(
      groupIds: const {'a', 'b'},
      surfaces: bothSurfaces,
      mode: GroupedWallpaperHistoryGroupMode.multiple,
    );

    final next = filter.toggleGroup('c', availableGroupIds: ['a', 'b', 'c']);

    expect(next.groupIds, {'a', 'b', 'c'});
    expect(next.isAllGroups, isFalse);
  });

  test('all groups in multiple mode toggles between every group and none', () {
    final all = GroupedWallpaperHistoryFilter(
      groupIds: null,
      surfaces: bothSurfaces,
      mode: GroupedWallpaperHistoryGroupMode.multiple,
    );
    final none = all.toggleAllGroups();
    expect(none.groupIds, isEmpty);
    expect(none.canApply, isFalse);

    final backToAll = none.toggleAllGroups();
    expect(backToAll.groupIds, isNull);
    expect(backToAll.canApply, isTrue);
  });

  test('switching from multiple to single keeps the preferred selected group', () {
    final filter = GroupedWallpaperHistoryFilter(
      groupIds: const {'a', 'b', 'c'},
      surfaces: bothSurfaces,
      mode: GroupedWallpaperHistoryGroupMode.multiple,
    );

    final preferred = filter.withMode(
      GroupedWallpaperHistoryGroupMode.single,
      orderedGroupIds: ['a', 'b', 'c'],
      preferredGroupId: 'b',
    );
    expect(preferred.groupIds, {'b'});
    expect(preferred.mode, GroupedWallpaperHistoryGroupMode.single);

    final first = filter.withMode(
      GroupedWallpaperHistoryGroupMode.single,
      orderedGroupIds: ['a', 'b', 'c'],
      preferredGroupId: 'missing',
    );
    expect(first.groupIds, {'a'});
  });

  test('an empty multiple selection becomes all groups in single mode', () {
    final filter = GroupedWallpaperHistoryFilter(
      groupIds: const {},
      surfaces: bothSurfaces,
      mode: GroupedWallpaperHistoryGroupMode.multiple,
    );

    final single = filter.withMode(GroupedWallpaperHistoryGroupMode.single, orderedGroupIds: ['a']);

    expect(single.groupIds, isNull);
    expect(single.canApply, isTrue);
  });

  test('both surfaces are selected by default and the last surface cannot be cleared', () {
    final filter = GroupedWallpaperHistoryFilter(
      groupIds: null,
      surfaces: bothSurfaces,
    );

    final homeOnly = filter.toggleSurface(WallpaperSurface.lock);
    expect(homeOnly.surfaces, {WallpaperSurface.home});
    expect(homeOnly.toggleSurface(WallpaperSurface.home).surfaces, {WallpaperSurface.home});

    final backToBoth = homeOnly.toggleSurface(WallpaperSurface.lock);
    expect(backToBoth.surfaces, bothSurfaces);
  });

  test('an empty group selection cannot be applied', () {
    final filter = GroupedWallpaperHistoryFilter(
      groupIds: const {},
      surfaces: bothSurfaces,
      mode: GroupedWallpaperHistoryGroupMode.multiple,
    );

    expect(filter.canApply, isFalse);
  });

  test('the surface badge shows only when both surfaces are selected', () {
    final filter = GroupedWallpaperHistoryFilter(
      groupIds: null,
      surfaces: bothSurfaces,
    );

    expect(filter.showsSurfaceBadge, isTrue);
    expect(filter.toggleSurface(WallpaperSurface.lock).showsSurfaceBadge, isFalse);
    expect(filter.toggleSurface(WallpaperSurface.home).showsSurfaceBadge, isFalse);
  });
}
