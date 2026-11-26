import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_nav_mode.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_transfer.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_auto_advance.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_effects.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/filters/path.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:aves/services/common/services.dart';

import '../../helpers/sqlite3_loader.dart';

/// The portability contract of the wallpaper groups: append with fresh ids,
/// keep each group's range and settings, never make an imported group current.
void main() {
  setUpAll(() {
    ensureSqlite3Loaded();
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  late AppDatabase db;
  late WallpaperGroupStore store;
  late VisibleRangeStore ranges;
  late GroupedWallpaperTransfer transfer;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = WallpaperGroupStore(db);
    ranges = VisibleRangeStore(db);
    transfer = GroupedWallpaperTransfer(store);
  });

  tearDown(() => db.close());

  Future<void> seed() async {
    await store.saveGroups([
      const WallpaperGroup(
        id: 'group.1',
        name: 'Private',
        enabled: true,
        current: true,
        createdAt: 1,
        updatedAt: 2,
        effects: WallpaperEffectsConfig(home: WallpaperEffects(blur: 30), link: true),
        interval: WallpaperAdvanceInterval(30),
        ordering: GroupedWallpaperOrdering.random,
        separateLockRange: true,
        lockRangeSeeded: true,
      ),
    ]);
    final rangeId = wallpaperGroupRangeId('group.1');
    await ranges.saveRange(
      VisibleRange(
        id: rangeId,
        scope: VisibleRangeScope.wallpaper,
        ownerId: 'group.1',
        rules: [
          VisibleRangeRule(
            id: 'rule.1',
            rangeId: rangeId,
            kind: VisibleRangeRuleKind.restriction,
            filters: {PathFilter('/private')},
            surfaces: 3,
          ),
        ],
        createdAt: 1,
        updatedAt: 2,
      ),
    );
    await store.writeNotification(true);
    await store.writeNavMode(GroupedWallpaperNavMode.shared);
  }

  test('export carries each group with its range and settings', () async {
    await seed();
    final json = await transfer.export();

    expect(json['schema'], GroupedWallpaperTransfer.schemaVersion);
    final groups = json['groups'] as List;
    expect(groups, hasLength(1));
    final body = groups.single as Map;
    expect(body['name'], 'Private');
    expect(body['separateLockRange'], isTrue);
    expect((body['range'] as Map)['rules'], hasLength(1));
    expect((json['settings'] as Map)['notification'], isTrue);
    expect((json['settings'] as Map)['navMode'], GroupedWallpaperNavMode.shared.name);
  });

  test('export omits device-local state', () async {
    await seed();
    await store.writeWasActive(true);
    await store.writeCapabilityWarned('device');
    final settings = (await transfer.export())['settings'] as Map;
    expect(settings.containsKey('wasActive'), isFalse);
    expect(settings.containsKey('capabilityWarned'), isFalse);
    expect(settings.containsKey('viewPadPosition'), isFalse);
  });

  test('import appends a fresh group and keeps the range content', () async {
    await seed();
    final exported = await transfer.export();

    final count = await transfer.import(exported);
    expect(count, 1);

    final groups = await store.loadGroups();
    expect(groups, hasLength(2));
    final imported = groups.firstWhere((group) => group.name == 'Private' && group.id != 'group.1');
    expect(imported.current, isFalse);
    expect(imported.separateLockRange, isTrue);
    expect(imported.lockRangeSeeded, isTrue);
    expect(imported.effects.home.blur, 30);
    expect(imported.interval.seconds, 30);
    expect(imported.ordering, GroupedWallpaperOrdering.random);

    final range = await ranges.loadRange(scope: VisibleRangeScope.wallpaper, ownerId: imported.id);
    expect(range!.rules.single.filters, {PathFilter('/private')});
    expect(range.rules.single.surfaces, 3);
  });

  test('import restores the portable settings', () async {
    await seed();
    final exported = await transfer.export();

    await store.writeNotification(false);
    await store.writeNavMode(GroupedWallpaperNavMode.separateLeft);

    await transfer.import(exported);

    expect(await store.readNotification(), isTrue);
    expect(await store.readNavMode(), GroupedWallpaperNavMode.shared);
  });

  test('a second import appends another copy', () async {
    await seed();
    final exported = await transfer.export();

    await transfer.import(exported);
    await transfer.import(exported);

    expect(await store.loadGroups(), hasLength(3));
  });

  test('an unsupported schema is refused', () async {
    expect(
      () => transfer.import({'schema': 999}),
      throwsA(isA<FormatException>()),
    );
  });
}
