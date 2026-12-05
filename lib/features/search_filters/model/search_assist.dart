import 'package:aves/features/search_filters/model/cleanup_tag_filter.dart';
import 'package:aves/features/search_filters/model/range_assist_filter.dart';
import 'package:aves/features/search_filters/model/relative_time_filter.dart';
import 'package:aves/features/search_filters/model/time_to_now.dart';
import 'package:aves/features/search_filters/model/wallpaper_usage_filter.dart';
import 'package:aves/locale/aves_locale.dart';
import 'package:aves/model/filters/container/set_or.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/path.dart';
import 'package:aves/model/filters/query.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// One removable condition of the search assist.
enum AssistField { path, takenDate, size, dimension, contentId, recent, extension, wallpaperUsage, cleanupTag }

/// Whether a path condition keeps only that directory or hides it.
enum PathAssistMode {
  include,
  exclude;

  static PathAssistMode parse(String? value) => value == exclude.name ? exclude : include;
}

/// A directory condition: the entries under [path], or everything but them.
@immutable
class PathAssist extends Equatable {
  final String path;
  final PathAssistMode mode;

  const new({required this.path, this.mode = PathAssistMode.include});

  CollectionFilter toFilter() => PathFilter(path, reversed: mode == PathAssistMode.exclude);

  @override
  List<Object?> get props => [path, mode];
}

/// A numeric range; a null bound is open, and each present bound may be
/// inclusive (`≥`/`≤`) or exclusive (`>`/`<`).
@immutable
class AssistIntRange extends Equatable {
  final int? min;
  final int? max;
  final bool minInclusive;
  final bool maxInclusive;

  const new({
    this.min,
    this.max,
    this.minInclusive = true,
    this.maxInclusive = true,
  });

  bool get isEmpty => min == null && max == null;

  /// Equal bounds with an exclusive side, or a lower bound above the upper,
  /// select nothing and must never be applied.
  bool get isContradictory {
    final min = this.min;
    final max = this.max;
    if (min == null || max == null) return false;
    if (min > max) return true;
    return min == max && !(minInclusive && maxInclusive);
  }

  RangeAssistFilter? toFilter(AssistRangeField field) => isEmpty
      ? null
      : RangeAssistFilter(
          field,
          min: min,
          max: max,
          minInclusive: minInclusive,
          maxInclusive: maxInclusive,
        );

  @override
  List<Object?> get props => [min, max, minInclusive, maxInclusive];
}

/// Width and height ranges of the displayed size (rotation included).
@immutable
class AssistDimension extends Equatable {
  final AssistIntRange width;
  final AssistIntRange height;

  const new({this.width = const AssistIntRange(), this.height = const AssistIntRange()});

  bool get isEmpty => width.isEmpty && height.isEmpty;

  @override
  List<Object?> get props => [width, height];
}

/// "The last N hours/days" condition.
@immutable
class AssistRecent extends Equatable {
  final int amount;
  final RelativeTimeUnit unit;

  const new({required this.amount, required this.unit});

  RelativeTimeFilter toFilter() => RelativeTimeFilter(TimeToNow(amount: amount, unit: unit));

  @override
  List<Object?> get props => [amount, unit];
}

/// "Shown as the grouped wallpaper" condition.
///
/// [entryIds] is the snapshot resolved when the sheet confirms: the search
/// assist is synchronous, so it cannot query the history table at apply time.
/// [groupIds] and [surfaces] are kept for display and for the serialized filter.
@immutable
class WallpaperUsageAssist extends Equatable {
  final List<int> entryIds;
  final Set<String> groupIds;
  final Set<WallpaperUsageSurface> surfaces;

  const new({
    required this.entryIds,
    this.groupIds = const {},
    this.surfaces = const {WallpaperUsageSurface.home, WallpaperUsageSurface.lock},
  });

  WallpaperUsageFilter toFilter() => WallpaperUsageFilter(
    entryIds,
    groupIds: groupIds,
    surfaces: surfaces,
  );

  @override
  List<Object?> get props => [entryIds, groupIds, surfaces];
}

/// "Files a batch sink still records" condition.
///
/// [entryIds] is the snapshot resolved when the sheet confirms, for the same
/// reason the wallpaper usage condition is a snapshot: applying the assist is
/// synchronous. [sinkId] and [sinkName] are display-only.
@immutable
class CleanupTagAssist extends Equatable {
  final List<int> entryIds;
  final String sinkId;
  final String sinkName;

  const new({required this.entryIds, required this.sinkId, required this.sinkName});

  CleanupTagFilter toFilter() => CleanupTagFilter(entryIds, sinkId: sinkId, sinkName: sinkName);

  @override
  List<Object?> get props => [entryIds, sinkId, sinkName];
}

/// The whole assist state: the conditions the user added on the search page.
///
/// It is a plain value so the sheets can hand a new copy back, a chip can drop
/// one field, and the delegate only has to turn it into filters once.
@immutable
class SearchAssist extends Equatable {
  final PathAssist? path;
  final AssistIntRange? takenDate;
  final AssistIntRange? size;
  final AssistDimension? dimension;
  final AssistIntRange? contentId;
  final AssistRecent? recent;
  final WallpaperUsageAssist? wallpaperUsage;
  final CleanupTagAssist? cleanupTag;

  /// Lowercase extensions without the dot, OR-ed together.
  final Set<String> extensions;

  const new({
    this.path,
    this.takenDate,
    this.size,
    this.dimension,
    this.contentId,
    this.recent,
    this.wallpaperUsage,
    this.cleanupTag,
    this.extensions = const {},
  });

  static const empty = SearchAssist();

  bool get isEmpty =>
      path == null &&
      takenDate == null &&
      size == null &&
      (dimension?.isEmpty ?? true) &&
      contentId == null &&
      recent == null &&
      wallpaperUsage == null &&
      cleanupTag == null &&
      extensions.isEmpty;

  bool get isNotEmpty => !isEmpty;

  /// Whether the "other" sheet holds anything (everything except path and the
  /// wallpaper usage condition, which has its own entry point).
  bool get hasOther =>
      takenDate != null || size != null || !(dimension?.isEmpty ?? true) || contentId != null || recent != null || extensions.isNotEmpty;

  /// The filters this state stands for, AND-ed by the collection.
  ///
  /// [calendar] only reaches the extension conditions: they are expressed with
  /// the app's own `EXT` query so the existing query compiler (and its tests)
  /// keep owning extension matching.
  Set<CollectionFilter> toFilters({ACalendar calendar = ACalendar.gregorian}) {
    final result = <CollectionFilter>{};

    final path = this.path;
    if (path != null) result.add(path.toFilter());

    final takenDate = this.takenDate;
    final dateFilter = takenDate?.toFilter(AssistRangeField.takenDate);
    if (dateFilter != null) result.add(dateFilter);

    final size = this.size;
    final sizeFilter = size?.toFilter(AssistRangeField.size);
    if (sizeFilter != null) result.add(sizeFilter);

    final dimension = this.dimension;
    if (dimension != null) {
      final width = dimension.width.toFilter(AssistRangeField.width);
      if (width != null) result.add(width);
      final height = dimension.height.toFilter(AssistRangeField.height);
      if (height != null) result.add(height);
    }

    final contentId = this.contentId;
    final idFilter = contentId?.toFilter(AssistRangeField.contentId);
    if (idFilter != null) result.add(idFilter);

    final recent = this.recent;
    if (recent != null) result.add(recent.toFilter());

    final wallpaperUsage = this.wallpaperUsage;
    if (wallpaperUsage != null) result.add(wallpaperUsage.toFilter());

    final cleanupTag = this.cleanupTag;
    if (cleanupTag != null) result.add(cleanupTag.toFilter());

    if (extensions.isNotEmpty) {
      final byExtension = {
        for (final extension in extensions) QueryFilter('${QueryFilter.keyContentExtension}=$extension', calendar),
      };
      result.add(byExtension.length == 1 ? byExtension.first : SetOrFilter(byExtension));
    }

    return result;
  }

  SearchAssist withPath(PathAssist? value) => SearchAssist(
        path: value,
        takenDate: takenDate,
        size: size,
        dimension: dimension,
        contentId: contentId,
        recent: recent,
        wallpaperUsage: wallpaperUsage,
        cleanupTag: cleanupTag,
        extensions: extensions,
      );

  SearchAssist withTakenDate(AssistIntRange? value) => SearchAssist(
        path: path,
        takenDate: value,
        size: size,
        dimension: dimension,
        contentId: contentId,
        recent: recent,
        wallpaperUsage: wallpaperUsage,
        cleanupTag: cleanupTag,
        extensions: extensions,
      );

  SearchAssist withSize(AssistIntRange? value) => SearchAssist(
        path: path,
        takenDate: takenDate,
        size: value,
        dimension: dimension,
        contentId: contentId,
        recent: recent,
        wallpaperUsage: wallpaperUsage,
        cleanupTag: cleanupTag,
        extensions: extensions,
      );

  SearchAssist withDimension(AssistDimension? value) => SearchAssist(
        path: path,
        takenDate: takenDate,
        size: size,
        dimension: value,
        contentId: contentId,
        recent: recent,
        wallpaperUsage: wallpaperUsage,
        cleanupTag: cleanupTag,
        extensions: extensions,
      );

  SearchAssist withContentId(AssistIntRange? value) => SearchAssist(
        path: path,
        takenDate: takenDate,
        size: size,
        dimension: dimension,
        contentId: value,
        recent: recent,
        wallpaperUsage: wallpaperUsage,
        cleanupTag: cleanupTag,
        extensions: extensions,
      );

  SearchAssist withRecent(AssistRecent? value) => SearchAssist(
        path: path,
        takenDate: takenDate,
        size: size,
        dimension: dimension,
        contentId: contentId,
        recent: value,
        wallpaperUsage: wallpaperUsage,
        cleanupTag: cleanupTag,
        extensions: extensions,
      );

  SearchAssist withWallpaperUsage(WallpaperUsageAssist? value) => SearchAssist(
        path: path,
        takenDate: takenDate,
        size: size,
        dimension: dimension,
        contentId: contentId,
        recent: recent,
        wallpaperUsage: value,
        cleanupTag: cleanupTag,
        extensions: extensions,
      );

  SearchAssist withExtensions(Set<String> value) => SearchAssist(
        path: path,
        takenDate: takenDate,
        size: size,
        dimension: dimension,
        contentId: contentId,
        recent: recent,
        wallpaperUsage: wallpaperUsage,
        cleanupTag: cleanupTag,
        extensions: {for (final extension in value) extension.toLowerCase().replaceFirst('.', '')},
      );

  SearchAssist withCleanupTag(CleanupTagAssist? value) => SearchAssist(
        path: path,
        takenDate: takenDate,
        size: size,
        dimension: dimension,
        contentId: contentId,
        recent: recent,
        wallpaperUsage: wallpaperUsage,
        cleanupTag: value,
        extensions: extensions,
      );

  /// Drops everything the "other" sheet owns, keeping the conditions that have
  /// their own chips.
  SearchAssist clearOther() => SearchAssist(path: path, wallpaperUsage: wallpaperUsage, cleanupTag: cleanupTag);

  SearchAssist without(AssistField field) => switch (field) {
        AssistField.path => withPath(null),
        AssistField.takenDate => withTakenDate(null),
        AssistField.size => withSize(null),
        AssistField.dimension => withDimension(null),
        AssistField.contentId => withContentId(null),
        AssistField.recent => withRecent(null),
        AssistField.extension => withExtensions(const {}),
        AssistField.wallpaperUsage => withWallpaperUsage(null),
        AssistField.cleanupTag => withCleanupTag(null),
      };

  @override
  List<Object?> get props => [path, takenDate, size, dimension, contentId, recent, wallpaperUsage, cleanupTag, extensions];
}
