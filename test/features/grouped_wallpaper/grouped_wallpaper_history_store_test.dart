import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/grouped_wallpaper/db/grouped_wallpaper_history_store.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_limit.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// Persistence of the grouped wallpaper's usage history: the per-photo
/// de-duplication, the prune bound and the limit's "changing it deletes nothing"
/// rule.
void main() {
  setUpAll(ensureSqlite3Loaded);

  late AppDatabase db;
  late GroupedWallpaperHistoryStore store;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = GroupedWallpaperHistoryStore(db);
  });

  tearDown(() => db.close());

  Future<void> record(int entryId, {String groupId = 'group.1', int usedAt = 1, int limit = 200, WallpaperSurface surface = WallpaperSurface.home}) => store.record(
    entryId: entryId,
    groupId: groupId,
    groupName: '@wallpaperGroupDefaultDcim',
    groupNumber: 1,
    usedAt: usedAt,
    limit: limit,
    surface: surface,
  );

  test('records a shown photo with its group snapshot', () async {
    await record(7, usedAt: 100);

    final rows = await store.load();
    expect(rows, hasLength(1));
    expect(rows.single.entryId, 7);
    expect(rows.single.groupId, 'group.1');
    expect(rows.single.groupName, '@wallpaperGroupDefaultDcim');
    expect(rows.single.groupNumber, 1);
    expect(rows.single.usedAt, 100);
    expect(await store.count(), 1);
  });

  test('showing the same photo again only moves it to the front', () async {
    await record(7, usedAt: 100);
    await record(7, usedAt: 300);

    final rows = await store.load();
    expect(rows, hasLength(1));
    expect(rows.single.usedAt, 300);
  });

  test('the same photo in another group is a separate row', () async {
    await record(7, usedAt: 100);
    await record(7, groupId: 'group.2', usedAt: 200);

    expect(await store.count(), 2);
    expect((await store.load()).map((row) => row.groupId), ['group.2', 'group.1']);
  });

  test('the same photo on the lock surface is a separate row', () async {
    await record(7, usedAt: 100);
    await record(7, usedAt: 200, surface: WallpaperSurface.lock);

    expect(await store.count(), 2);
    expect(await store.count(surfaces: {WallpaperSurface.home}), 1);
    expect(await store.count(surfaces: {WallpaperSurface.lock}), 1);
    expect((await store.load(surfaces: {WallpaperSurface.lock})).single.usedAt, 200);
    expect((await store.load(surfaces: {WallpaperSurface.home})).single.usedAt, 100);

    // Re-showing the home photo updates only the home row.
    await record(7, usedAt: 300);
    expect((await store.load(surfaces: {WallpaperSurface.home})).single.usedAt, 300);
    expect((await store.load(surfaces: {WallpaperSurface.lock})).single.usedAt, 200);
  });

  test('a zero limit records nothing', () async {
    await record(7, limit: 0);

    expect(await store.count(), 0);
  });

  test('a write keeps only the newest rows of the limit', () async {
    for (var i = 0; i < 5; i++) {
      await record(i + 1, usedAt: 100 + i, limit: 3);
    }

    final rows = await store.load();
    expect(rows.map((row) => row.entryId), [5, 4, 3]);
  });

  test('load is newest first', () async {
    await record(1, usedAt: 100);
    await record(2, usedAt: 300);
    await record(3, usedAt: 200);

    expect((await store.load()).map((row) => row.entryId), [2, 3, 1]);
  });

  test('clear removes every row', () async {
    await record(1);
    await record(2);

    await store.clear();

    expect(await store.load(), isEmpty);
  });

  test('load, count and clear can be narrowed to one group', () async {
    await record(1, usedAt: 100);
    await record(2, usedAt: 200);
    await record(3, groupId: 'group.2', usedAt: 300);

    expect((await store.load(groupIds: {'group.1'})).map((row) => row.entryId), [2, 1]);
    expect((await store.load(groupIds: {'group.2'})).map((row) => row.entryId), [3]);
    expect(await store.count(groupIds: {'group.1'}), 2);
    expect(await store.count(groupIds: {'group.2'}), 1);
    expect(await store.count(groupIds: {'group.3'}), 0);

    await store.clear(groupId: 'group.1');

    expect(await store.load(groupIds: {'group.1'}), isEmpty);
    expect(await store.count(), 1);
    expect((await store.load()).map((row) => row.entryId), [3]);
  });

  test('load and count union several groups and surfaces', () async {
    await record(1, groupId: 'a', usedAt: 100);
    await record(2, groupId: 'b', usedAt: 200, surface: WallpaperSurface.lock);
    await record(3, groupId: 'c', usedAt: 300);

    expect((await store.load(groupIds: {'a', 'b'})).map((row) => row.entryId), [2, 1]);
    expect(await store.count(groupIds: {'a', 'b'}), 2);
    expect((await store.load(groupIds: {'a', 'c'}, surfaces: {WallpaperSurface.home})).map((row) => row.entryId), [3, 1]);
    expect(await store.count(groupIds: {'a', 'c'}, surfaces: {WallpaperSurface.home}), 2);
    expect(await store.count(groupIds: {'b'}, surfaces: {WallpaperSurface.home}), 0);
  });

  test('empty sets match no rows', () async {
    await record(1, usedAt: 100);
    await record(2, usedAt: 200, surface: WallpaperSurface.lock);

    expect(await store.load(groupIds: const {}), isEmpty);
    expect(await store.load(surfaces: const {}), isEmpty);
    expect(await store.count(groupIds: const {}), 0);
    expect(await store.count(surfaces: const {}), 0);
  });

  test('countsByGroup keeps each group under the chosen surfaces', () async {
    await record(1, groupId: 'a', usedAt: 100);
    await record(2, groupId: 'a', usedAt: 200);
    await record(3, groupId: 'b', usedAt: 300, surface: WallpaperSurface.lock);

    expect(await store.countsByGroup(), {'a': 2, 'b': 1});
    expect(await store.countsByGroup(surfaces: {WallpaperSurface.home}), {'a': 2});
    expect(await store.countsByGroup(surfaces: {WallpaperSurface.lock}), {'b': 1});
    expect(await store.countsByGroup(surfaces: const {}), isEmpty);
  });

  test('the total count includes records a deleted group left behind', () async {
    await record(1, groupId: 'a', usedAt: 100);
    await record(2, groupId: 'deleted', usedAt: 200);

    expect(await store.count(groupIds: {'a'}), 1);
    expect(await store.count(), 2);
    expect(await store.countsByGroup(), {'a': 1, 'deleted': 1});
  });

  test('the clear confirmation is off by default and survives a round trip', () async {
    final groups = WallpaperGroupStore(db);
    expect(await groups.readHistoryClearSkipConfirm(), isFalse);

    await groups.writeHistoryClearSkipConfirm(true);
    expect(await groups.readHistoryClearSkipConfirm(), isTrue);

    await groups.writeHistoryClearSkipConfirm(false);
    expect(await groups.readHistoryClearSkipConfirm(), isFalse);
  });

  test('the stored limit defaults to the model default and is clamped', () async {
    final groups = WallpaperGroupStore(db);
    expect(await groups.readHistoryLimit(), GroupedWallpaperHistoryLimit.defaultLimit);

    await groups.writeHistoryLimit(4000);
    expect(await groups.readHistoryLimit(), GroupedWallpaperHistoryLimit.maxLimit);

    await groups.writeHistoryLimit(-5);
    expect(await groups.readHistoryLimit(), 0);
  });

  test('writing the limit does not delete recorded rows', () async {
    await record(1, usedAt: 100);
    await record(2, usedAt: 200);

    await WallpaperGroupStore(db).writeHistoryLimit(1);

    expect(await store.count(), 2);
    // The new limit only applies to the next shown photo.
    await record(3, usedAt: 300, limit: 1);
    expect((await store.load()).map((row) => row.entryId), [3]);
  });

  test('deleting records removes only the named rows', () async {
    await record(1, groupId: 'a', usedAt: 100);
    await record(2, groupId: 'a', usedAt: 200);
    await record(1, groupId: 'a', usedAt: 300, surface: WallpaperSurface.lock);
    await record(1, groupId: 'b', usedAt: 400);
    final target = (await store.load(groupIds: {'a'}, surfaces: {WallpaperSurface.home})).firstWhere((row) => row.entryId == 1);

    // The same record passed twice is still one row.
    final deleted = await store.deleteRecords([target, target]);

    expect(deleted, 1);
    final rows = await store.load();
    expect(rows, hasLength(3));
    expect(
      rows.map((row) => (row.entryId, row.groupId, row.surface)),
      containsAll([
        (2, 'a', WallpaperSurface.home),
        (1, 'a', WallpaperSurface.lock),
        (1, 'b', WallpaperSurface.home),
      ]),
    );
  });

  test('an empty record selection deletes nothing', () async {
    await record(1);

    expect(await store.deleteRecords(const []), 0);
    expect(await store.count(), 1);
  });

  test('the condition snapshot unions the selected groups', () async {
    await record(1, groupId: 'a', usedAt: 100);
    await record(2, groupId: 'b', usedAt: 200);
    await record(3, groupId: 'c', usedAt: 300);

    expect(await store.entryIdsFor(groupIds: {'a', 'b'}), {1, 2});
    expect(await store.entryIdsFor(), {1, 2, 3});
  });

  test('the condition snapshot unions the selected surfaces', () async {
    await record(1, surface: WallpaperSurface.home, usedAt: 100);
    await record(2, surface: WallpaperSurface.lock, usedAt: 200);

    expect(await store.entryIdsFor(surfaces: {WallpaperSurface.home}), {1});
    expect(await store.entryIdsFor(surfaces: {WallpaperSurface.lock}), {2});
    expect(await store.entryIdsFor(), {1, 2});
  });
}
