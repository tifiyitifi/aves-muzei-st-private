import 'package:aves/features/search_filters/model/wallpaper_usage_filter.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:flutter_test/flutter_test.dart';

/// The snapshot filter the "wallpaper usage" assist condition produces.
void main() {
  AvesEntry entry(int id) => AvesEntry(
        id: id,
        uri: 'content://$id',
        path: '/album/$id.jpg',
        contentId: 100 + id,
        pageId: null,
        sourceMimeType: 'image/jpeg',
        width: 10,
        height: 20,
        sourceRotationDegrees: 0,
        sizeBytes: 5,
        sourceTitle: 'title$id',
        dateAddedSecs: 1,
        dateModifiedMillis: 2,
        sourceDateTakenMillis: 0,
        durationMillis: 0,
        trashed: false,
        origin: EntryOrigins.mediaStoreContent,
      );

  test('only the recorded entries match', () {
    final filter = WallpaperUsageFilter(const [1, 3]);
    expect(filter.positiveTest(entry(1)), isTrue);
    expect(filter.positiveTest(entry(3)), isTrue);
    expect(filter.positiveTest(entry(2)), isFalse);
  });

  test('a reversed filter keeps the other entries', () {
    final filter = WallpaperUsageFilter(const [1], reversed: true);
    expect(filter.test(entry(1)), isFalse);
    expect(filter.test(entry(2)), isTrue);
  });

  test('an empty snapshot matches nothing', () {
    final filter = WallpaperUsageFilter(const []);
    expect(filter.positiveTest(entry(1)), isFalse);
  });

  test('the ids are sorted and deduplicated', () {
    final filter = WallpaperUsageFilter(const [9, 3, 9, 1]);
    expect(filter.entryIds, [1, 3, 9]);
  });

  test('JSON round-trips the snapshot and its display criteria', () {
    final filter = WallpaperUsageFilter(
      const [2, 1],
      groupIds: const ['group.2', 'group.1'],
      surfaces: const [WallpaperUsageSurface.lock],
      reversed: true,
    );
    final restored = CollectionFilter.fromJson(filter.toJsonMap()) as WallpaperUsageFilter;
    expect(restored.entryIds, filter.entryIds);
    expect(restored.groupIds, filter.groupIds);
    expect(restored.surfaces, filter.surfaces);
    expect(restored.reversed, isTrue);
  });

  test('an unknown stored surface falls back to home', () {
    final restored = WallpaperUsageFilter.fromMap(const {
      'type': WallpaperUsageFilter.type,
      'entryIds': [1],
      'groupIds': ['g'],
      'surfaces': ['elsewhere'],
    });
    expect(restored.surfaces, [WallpaperUsageSurface.home]);
  });

  test('the key distinguishes groups, surfaces and ids', () {
    final base = WallpaperUsageFilter(const [1], groupIds: const ['a'], surfaces: const [WallpaperUsageSurface.home]);
    expect(base.key, isNot(WallpaperUsageFilter(const [1], groupIds: const ['b'], surfaces: const [WallpaperUsageSurface.home]).key));
    expect(base.key, isNot(WallpaperUsageFilter(const [1], groupIds: const ['a'], surfaces: const [WallpaperUsageSurface.lock]).key));
    expect(base.key, isNot(WallpaperUsageFilter(const [2], groupIds: const ['a'], surfaces: const [WallpaperUsageSurface.home]).key));
  });
}
