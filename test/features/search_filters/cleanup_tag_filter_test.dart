import 'package:aves/features/search_filters/model/cleanup_tag_filter.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:flutter_test/flutter_test.dart';

/// A cleanup tag is a snapshot of the entries a sink still records: the filter
/// tests a plain set and compiles to `e.id IN (...)`, exactly like a media set.
void main() {
  test('only the recorded entries match', () {
    final filter = CleanupTagFilter(const [1, 2], sinkId: 'share', sinkName: 'Share copy');

    expect(filter.positiveTest(_entry(1)), isTrue);
    expect(filter.positiveTest(_entry(3)), isFalse);
  });

  test('a reversed filter keeps the other entries', () {
    final filter = CleanupTagFilter(const [1, 2], sinkId: 'share', sinkName: 'Share copy', reversed: true);

    expect(filter.test(_entry(1)), isFalse);
    expect(filter.test(_entry(3)), isTrue);
  });

  test('an empty snapshot matches nothing', () {
    final filter = CleanupTagFilter(const [], sinkId: 'share', sinkName: 'Share copy');

    expect(filter.positiveTest(_entry(1)), isFalse);
  });

  test('the ids are sorted and deduplicated', () {
    final filter = CleanupTagFilter(const [3, 1, 3], sinkId: 'share', sinkName: 'Share copy');

    expect(filter.entryIds, [1, 3]);
  });

  test('JSON round-trips the snapshot and its sink', () {
    final filter = CleanupTagFilter(const [2, 1], sinkId: 'wallpaper', sinkName: 'Wallpaper copy', reversed: true);

    final decoded = CollectionFilter.fromJson(filter.toJsonString()) as CleanupTagFilter;

    expect(decoded.entryIds, [1, 2]);
    expect(decoded.sinkId, 'wallpaper');
    expect(decoded.sinkName, 'Wallpaper copy');
    expect(decoded.reversed, isTrue);
  });

  test('the key distinguishes sinks and ids', () {
    final a = CleanupTagFilter(const [1], sinkId: 'share', sinkName: 'Share copy');
    final b = CleanupTagFilter(const [1], sinkId: 'wallpaper', sinkName: 'Wallpaper copy');

    expect(a.key, isNot(b.key));
  });
}

AvesEntry _entry(int id) => AvesEntry(
      id: id,
      uri: 'content://media/$id',
      path: '/storage/emulated/0/DCIM/$id.jpg',
      contentId: id,
      pageId: null,
      mimeType: 'image/jpeg',
      width: 10,
      height: 20,
      rotationDegrees: 0,
      sizeBytes: 5,
      sourceTitle: '$id.jpg',
      dateAddedSecs: 1,
      dateModifiedMillis: 2,
      sourceDateTakenMillis: 3,
      durationMillis: 0,
      trashed: false,
      origin: EntryOrigins.mediaStoreContent,
    );
