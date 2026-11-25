import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// What kind of range a pin target writes into.
enum VisibleRangePinTargetKind {
  /// One mutually exclusive gallery group.
  galleryGroup,

  /// The gallery's scope-wide outside pool, one target per role.
  outside,

  /// One wallpaper group's shared condition pool.
  wallpaperGroup,
}

/// One place the current filters can be pinned to.
///
/// [id] is the selection key: it is unique even when two targets (the outside
/// restriction and the outside supplement) write the same pool. [rangeId] is the
/// range the write lands on. [number] is the badge shown in the target grid: the
/// group number for a group, `0` for the outside pool.
@immutable
class VisibleRangePinTarget extends Equatable {
  final String id;
  final String rangeId;
  final VisibleRangePinTargetKind kind;

  /// The outside role this target writes, or null for a group.
  final VisibleRangeRuleKind? role;
  final int number;

  /// Group name; a value starting with `@` is an ARB key.
  final String name;

  /// The target refuses edits, so the grid greys it out.
  final bool locked;

  const new({
    required this.id,
    required this.rangeId,
    required this.kind,
    this.role,
    required this.number,
    this.name = '',
    this.locked = false,
  });

  bool get isGallery => kind != VisibleRangePinTargetKind.wallpaperGroup;

  bool get isOutside => kind == VisibleRangePinTargetKind.outside;

  bool get isWallpaperGroup => kind == VisibleRangePinTargetKind.wallpaperGroup;

  VisibleRangePinTarget copyWith({bool? locked}) => VisibleRangePinTarget(
    id: id,
    rangeId: rangeId,
    kind: kind,
    role: role,
    number: number,
    name: name,
    locked: locked ?? this.locked,
  );

  @override
  List<Object?> get props => [id, rangeId, kind, role, number, name, locked];
}

/// Which family of group the save sheet creates as data only.
///
/// Neither kind becomes current or enabled: a group staged in the save sheet is
/// a place to put conditions, not a browsing choice the confirmation switches to.
enum VisibleRangeNewGroupKind {
  gallery,
  wallpaper,
}

/// A group staged in the save sheet and created together with its first pin.
///
/// The name is deliberately separate from the pinned condition's name: one names
/// the condition written into the group, the other names the group itself.
@immutable
class VisibleRangeNewGroup extends Equatable {
  final VisibleRangeNewGroupKind kind;
  final String name;

  const new({
    required this.kind,
    required this.name,
  });

  @override
  List<Object?> get props => [kind, name];
}

/// What the pin sheet asks for: one filter set, one name/description, and the
/// cross product of the chosen targets and roles.
@immutable
class VisibleRangePinRequest extends Equatable {
  final Set<CollectionFilter> filters;
  final String name;
  final String description;

  /// Target ids, not range ids: the outside pool is two targets.
  final Set<String> targetIds;
  final VisibleRangeInjectionMode injection;

  /// Forces every condition into one role instead of the automatic split.
  ///
  /// The forced roles are an explicit semantic change, so equivalence with the
  /// media set is only guaranteed for the automatic split.
  final VisibleRangeRuleKind? forcedRole;

  /// Whether a non-empty group keeps its conditions (append) or replaces them.
  final VisibleRangePinWriteMode writeMode;

  /// Groups staged in the sheet, created with their first pin on confirm.
  ///
  /// They are not in [targetIds]: a staged group has no id until the write, so
  /// the controller resolves it separately instead of trying to load its range.
  final List<VisibleRangeNewGroup> newGroups;

  const new({
    required this.filters,
    required this.name,
    required this.description,
    required this.targetIds,
    this.injection = VisibleRangeInjectionMode.auto,
    this.forcedRole,
    this.writeMode = VisibleRangePinWriteMode.append,
    this.newGroups = const [],
  });

  bool get isEmpty => filters.isEmpty || (targetIds.isEmpty && newGroups.isEmpty);

  @override
  List<Object?> get props => [filters, name, description, targetIds, injection, forcedRole, writeMode, newGroups];
}

/// Outcome of a pin: how many targets took the filters, how many were skipped
/// because they were locked or no longer registered, how many groups were created
/// by this confirmation, and how many remembered targets the same confirmation
/// wrote the filters back to.
@immutable
class VisibleRangePinResult extends Equatable {
  final int pinned;
  final int skipped;
  final int created;
  final int written;
  final int writeSkipped;

  const new({
    required this.pinned,
    required this.skipped,
    this.created = 0,
    this.written = 0,
    this.writeSkipped = 0,
  });

  bool get hasPinned => pinned > 0;

  bool get hasWritten => written > 0;

  @override
  List<Object?> get props => [pinned, skipped, created, written, writeSkipped];
}
