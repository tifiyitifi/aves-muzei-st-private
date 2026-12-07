import 'package:aves/features/collection_paging/query/collection_filter_sql.dart';
import 'package:aves/features/grouped_wallpaper/data/default_groups.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_media_set.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/filters/container/set_and.dart';
import 'package:aves/model/filters/container/set_or.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/model/filters/path.dart';
import 'package:aves/services/common/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The wallpaper media set: images only, narrowed by the group's range, and
/// empty when the range fails closed.
void main() {
  setUpAll(() {
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  VisibleRange range({Set<CollectionFilter> baseFilters = const {}, List<VisibleRangeRule> rules = const []}) => VisibleRange.legacy(
        id: 'g.range',
        scope: VisibleRangeScope.wallpaper,
        ownerId: 'g',
        baseFilters: baseFilters,
        rules: rules,
      );

  test('a group without a range keeps no image', () {
    final filter = wallpaperMediaSetFilter(null);
    expect(filter, isA<SetAndFilter>());
    expect((filter as SetAndFilter).innerFilters, containsAll({MimeFilter.image, wallpaperDenyAllFilter()}));
  });

  test('an unrestricted base keeps no image instead of defaulting to everything', () {
    final filter = wallpaperMediaSetFilter(range());
    expect(filter, isA<SetAndFilter>());
    expect((filter as SetAndFilter).innerFilters, containsAll({MimeFilter.image, wallpaperDenyAllFilter()}));
  });

  test('a restriction cannot stand in for a missing base source', () {
    // Restrictions and supplements only narrow or widen what a base allows, so
    // a pool that keeps them but no source has no material at all.
    final filter = wallpaperMediaSetFilter(
      range(
        rules: [
          VisibleRangeRule(id: 'r1', rangeId: 'g.range', kind: VisibleRangeRuleKind.restriction, filters: {PathFilter('/pictures')}),
          VisibleRangeRule(id: 'r2', rangeId: 'g.range', kind: VisibleRangeRuleKind.supplement, filters: {PathFilter('/movies')}),
        ],
      ),
    );

    expect(filter, isA<SetAndFilter>());
    expect((filter as SetAndFilter).innerFilters, containsAll({MimeFilter.image, wallpaperDenyAllFilter()}));
  });

  test('a parked source is switched off, not unrestricted', () {
    final parked = range(baseFilters: {PathFilter('/pictures')}).parkSources();

    expect(parked.sourceFilter, isNull);
    expect(wallpaperGroupResultFilter(parked), wallpaperDenyAllFilter());
  });

  test('group 0 narrows nothing while a source-less group matches nothing', () {
    expect(wallpaperGroupResultFilter(null), isNull);
    expect(wallpaperGroupResultFilter(range()), wallpaperDenyAllFilter());
    expect(wallpaperGroupResultFilter(range(baseFilters: {PathFilter('/pictures')})), PathFilter('/pictures'));
  });

  test('only the internal deny-all filter is recognised as matching nothing', () {
    expect(isWallpaperDenyAllFilter(wallpaperDenyAllFilter()), isTrue);
    expect(isWallpaperDenyAllFilter(MimeFilter.image), isFalse);
    expect(isWallpaperDenyAllFilter(PathFilter('/pictures')), isFalse);
  });

  test('a range narrows the images to its result', () {
    final filter = wallpaperMediaSetFilter(range(baseFilters: {PathFilter('/pictures')}));

    expect(filter, isA<SetAndFilter>());
    final members = (filter as SetAndFilter).innerFilters;
    expect(members, containsAll({MimeFilter.image, PathFilter('/pictures')}));
  });

  test('a fail-closed range keeps no image at all', () {
    final closed = range(baseFilters: {wallpaperDenyAllFilter()});
    final filter = wallpaperMediaSetFilter(closed);

    expect(closed.isRestricted(), isTrue);
    expect(filter, isA<SetAndFilter>());
    expect((filter as SetAndFilter).innerFilters, containsAll({MimeFilter.image, wallpaperDenyAllFilter()}));
    // The deny-all base is a container with no member: nothing matches it in
    // memory, and the paged path compiles it to a false predicate.
    expect(wallpaperDenyAllFilter(), isA<SetOrFilter>());
    expect(filterTestFragment(wallpaperDenyAllFilter())?.sql, '0 = 1');
  });

  test('an active restriction is applied to the media set', () {
    final filter = wallpaperMediaSetFilter(
      range(
        baseFilters: {PathFilter('/pictures')},
        rules: [
          VisibleRangeRule(id: 'r1', rangeId: 'g.range', kind: VisibleRangeRuleKind.restriction, filters: {MimeFilter.image, PathFilter('/pictures/holiday')}),
        ],
      ),
    );

    expect(filter, isA<SetAndFilter>());
    expect((filter as SetAndFilter).innerFilters, contains(MimeFilter.image));
  });
}
