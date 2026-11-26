import 'package:aves/features/visible_range/model/entry_set_filter.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:flutter_test/flutter_test.dart';

AvesEntry makeEntry(int id) => AvesEntry(
      id: id,
      uri: 'content://$id',
      path: '/a/$id',
      contentId: id,
      pageId: null,
      sourceMimeType: 'image/jpeg',
      width: 100,
      height: 100,
      sourceRotationDegrees: 0,
      sizeBytes: 10,
      sourceTitle: 'title$id',
      dateAddedSecs: 1,
      dateModifiedMillis: 0,
      sourceDateTakenMillis: 0,
      durationMillis: 0,
      trashed: false,
      origin: EntryOrigins.mediaStoreContent,
    );

/// An explicit media set is a normal filter: self-contained, reversible and
/// safe to round-trip through the range's JSON column.
void main() {
  test('round-trips sorted and deduplicated ids', () {
    final filter = EntrySetFilter(const [3, 1, 3, 2]);
    expect(filter.ids, [1, 2, 3]);

    final decoded = CollectionFilter.fromJson(filter.toJsonMap());
    expect(decoded, isA<EntrySetFilter>());
    expect(decoded, filter);
    expect((decoded! as EntrySetFilter).ids, [1, 2, 3]);
  });

  test('matches exactly the entries in the set', () {
    final filter = EntrySetFilter(const {2, 4});
    expect(filter.test(makeEntry(2)), isTrue);
    expect(filter.test(makeEntry(4)), isTrue);
    expect(filter.test(makeEntry(3)), isFalse);
  });

  test('an empty set matches nothing and its reverse matches everything', () {
    final empty = EntrySetFilter(const <int>[]);
    expect(empty.test(makeEntry(1)), isFalse);
    expect(empty.reverse().test(makeEntry(1)), isTrue);
  });

  test('a reversed set keeps the complement', () {
    final reversed = EntrySetFilter(const {2}).reverse();
    expect(reversed.test(makeEntry(1)), isTrue);
    expect(reversed.test(makeEntry(2)), isFalse);
  });

  test('equal sets have the same key and different sets do not', () {
    final a = EntrySetFilter(const {3, 1, 2});
    final b = EntrySetFilter(const [1, 2, 3]);
    final c = EntrySetFilter(const [1, 2, 4]);
    expect(a.key, b.key);
    expect(a.key, isNot(c.key));
    expect(a.props, b.props);
    expect(a.props, isNot(c.props));
  });
}
