import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// How the usage-history page picks groups when the user selects several.
enum GroupedWallpaperHistoryGroupMode {
  single,
  multiple,
}

/// The group and screen scope of the usage-history page.
///
/// [groupIds] is null for the aggregate "all groups" scope, which also keeps
/// rows a deleted group left behind. An explicit set narrows the page to those
/// groups; an empty set is the transient "nothing selected" state the content
/// sheet disables Apply for, never a request for every group.
@immutable
class GroupedWallpaperHistoryFilter extends Equatable {
  final Set<String>? groupIds;
  final Set<WallpaperSurface> surfaces;
  final GroupedWallpaperHistoryGroupMode mode;

  new({
    required Set<String>? groupIds,
    required Set<WallpaperSurface> surfaces,
    this.mode = GroupedWallpaperHistoryGroupMode.single,
  }) : groupIds = groupIds == null ? null : Set.unmodifiable(groupIds),
       surfaces = Set.unmodifiable(surfaces);

  /// The default scope: the current group when it still exists, otherwise every
  /// group, on both the home and the lock screen.
  factory initial({
    String? currentGroupId,
    required Iterable<String> availableGroupIds,
  }) {
    final available = availableGroupIds.toSet();
    final groupIds = currentGroupId != null && available.contains(currentGroupId) ? {currentGroupId} : null;
    return GroupedWallpaperHistoryFilter(
      groupIds: groupIds,
      surfaces: const {WallpaperSurface.home, WallpaperSurface.lock},
    );
  }

  bool get isAllGroups => groupIds == null;

  bool get hasGroupSelection => groupIds == null || groupIds!.isNotEmpty;

  bool get canApply => hasGroupSelection && surfaces.isNotEmpty;

  /// Mixed home/lock rows need a per-row mark to tell the same photo apart.
  bool get showsSurfaceBadge => surfaces.length > 1;

  GroupedWallpaperHistoryFilter copyWith({
    Set<String>? Function()? groupIds,
    Set<WallpaperSurface>? surfaces,
    GroupedWallpaperHistoryGroupMode? mode,
  }) {
    return GroupedWallpaperHistoryFilter(
      groupIds: groupIds == null ? this.groupIds : groupIds(),
      surfaces: surfaces ?? this.surfaces,
      mode: mode ?? this.mode,
    );
  }

  /// Selects one group in single mode or toggles it in multiple mode.
  ///
  /// Unchecking one group from All expands to every existing group minus that
  /// group: the deleted groups' rows belong to All only, so narrowing away from
  /// All drops them too.
  GroupedWallpaperHistoryFilter toggleGroup(String id, {required Iterable<String> availableGroupIds}) {
    if (mode == GroupedWallpaperHistoryGroupMode.single) {
      return copyWith(groupIds: () => {id});
    }
    final current = groupIds;
    if (current == null) {
      final next = availableGroupIds.toSet()..remove(id);
      return copyWith(groupIds: () => next);
    }
    final next = {...current};
    if (!next.remove(id)) next.add(id);
    return copyWith(groupIds: () => next);
  }

  /// Selects All in single mode, or toggles All/None in multiple mode.
  GroupedWallpaperHistoryFilter toggleAllGroups() {
    if (mode == GroupedWallpaperHistoryGroupMode.single) {
      return copyWith(groupIds: () => null);
    }
    return copyWith(groupIds: () => groupIds == null ? <String>{} : null);
  }

  /// Keeps only one selection when switching to single mode.
  ///
  /// The current group wins when it is still selected, otherwise the first
  /// selected group in display order. An empty multiple selection becomes All,
  /// so single mode always has a usable option.
  GroupedWallpaperHistoryFilter withMode(
    GroupedWallpaperHistoryGroupMode nextMode, {
    required List<String> orderedGroupIds,
    String? preferredGroupId,
  }) {
    if (nextMode == mode) return this;
    if (nextMode == GroupedWallpaperHistoryGroupMode.multiple) {
      return copyWith(mode: nextMode);
    }
    final current = groupIds;
    if (current == null) {
      return copyWith(mode: nextMode);
    }
    if (current.isEmpty) {
      return copyWith(groupIds: () => null, mode: nextMode);
    }
    final chosen = preferredGroupId != null && current.contains(preferredGroupId)
        ? preferredGroupId
        : orderedGroupIds.firstWhere(current.contains, orElse: () => current.first);
    return copyWith(groupIds: () => {chosen}, mode: nextMode);
  }

  /// Adds or removes a screen while keeping at least one selected.
  GroupedWallpaperHistoryFilter toggleSurface(WallpaperSurface surface) {
    final next = {...surfaces};
    if (next.contains(surface)) {
      if (next.length <= 1) return this;
      next.remove(surface);
    } else {
      next.add(surface);
    }
    return copyWith(surfaces: next);
  }

  @override
  List<Object?> get props => [groupIds, surfaces, mode];
}
