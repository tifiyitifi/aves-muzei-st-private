import 'package:aves/model/filters/filters.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

/// One surface a wallpaper usage record belongs to.
///
/// The filter carries its own copy instead of importing the wallpaper engine's
/// enum: the condition is a search concept and serializes on its own.
enum WallpaperUsageSurface {
  home,
  lock;

  static WallpaperUsageSurface parse(String? value) => value == lock.name ? lock : home;

  bool get isLock => this == lock;
}

/// Entries that were shown as the grouped wallpaper.
///
/// The history is a snapshot: [entryIds] is resolved when the assist condition
/// is applied, so the filter can test an entry synchronously and compile to the
/// same `e.id IN (...)` as an explicit media set. [groupIds] and [surfaces] keep
/// the criteria only for display; changing the history never mutates a filter
/// that is already in the query.
class WallpaperUsageFilter extends CollectionFilter {
  static const type = 'wallpaper_usage';

  /// Sorted, deduplicated catalog ids.
  final List<int> entryIds;

  /// Sorted, deduplicated wallpaper group ids. Empty means "every group".
  final List<String> groupIds;

  /// The recorded surfaces, sorted by declaration order.
  final List<WallpaperUsageSurface> surfaces;

  late final Set<int> _lookup;
  late final EntryPredicate _test;

  @override
  List<Object?> get props => [entryIds, groupIds, surfaces, reversed];

  new(
    Iterable<int> entryIds, {
    Iterable<String> groupIds = const [],
    Iterable<WallpaperUsageSurface> surfaces = WallpaperUsageSurface.values,
    super.reversed = false,
  }) : entryIds = List.unmodifiable(entryIds.toSet().toList()..sort()),
       groupIds = List.unmodifiable(groupIds.toSet().toList()..sort()),
       surfaces = List.unmodifiable(
         WallpaperUsageSurface.values.where((surface) => surfaces.contains(surface)),
       ) {
    _lookup = this.entryIds.toSet();
    _test = (entry) => _lookup.contains(entry.id);
  }

  factory fromMap(Map<String, Object?> json) {
    final rawIds = json['entryIds'];
    final ids = rawIds is List ? rawIds.whereType<num>().map((value) => value.toInt()) : const <int>[];
    final rawGroups = json['groupIds'];
    final groups = rawGroups is List ? rawGroups.whereType<String>() : const <String>[];
    final rawSurfaces = json['surfaces'];
    final surfaces = rawSurfaces is List
        ? rawSurfaces.whereType<String>().map(WallpaperUsageSurface.parse).toList()
        : WallpaperUsageSurface.values;
    return WallpaperUsageFilter(
      ids,
      groupIds: groups,
      surfaces: surfaces,
      reversed: json['reversed'] as bool? ?? false,
    );
  }

  @override
  Map<String, Object?> toJsonMap() => {
    'type': type,
    'entryIds': entryIds,
    'groupIds': groupIds,
    'surfaces': [for (final surface in surfaces) surface.name],
    if (reversed) 'reversed': reversed,
  };

  @override
  EntryPredicate get positiveTest => _test;

  @override
  bool get exclusiveProp => false;

  @override
  String get universalLabel => type;

  @override
  String getLabel(BuildContext context) => context.l10n.wallpaperUsageFilterLabel(
    groupIds.isEmpty ? context.l10n.wallpaperUsageFilterAllGroups : context.l10n.wallpaperUsageFilterGroupCount(groupIds.length),
    _surfaceLabel(context),
  );

  String _surfaceLabel(BuildContext context) {
    final l10n = context.l10n;
    final hasHome = surfaces.contains(WallpaperUsageSurface.home);
    final hasLock = surfaces.contains(WallpaperUsageSurface.lock);
    if (hasHome && hasLock) return l10n.wallpaperUsageFilterBothSurfaces;
    if (hasLock) return l10n.wallpaperUsageFilterLock;
    return l10n.wallpaperUsageFilterHome;
  }

  @override
  Widget? iconBuilder(BuildContext context, double size, {bool allowGenericIcon = true}) => Icon(AIcons.history, size: size);

  @override
  String get category => type;

  // Exact content, not a digest: filter fingerprints dedupe pinned rules.
  @override
  String get key => '$type-$reversed-${groupIds.join(',')}-${surfaces.map((surface) => surface.name).join(',')}-${entryIds.join(',')}';
}
