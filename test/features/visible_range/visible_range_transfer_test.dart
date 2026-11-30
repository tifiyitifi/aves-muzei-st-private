import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/services/visible_range_transfer.dart';
import 'package:aves/model/filters/path.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:aves/services/common/services.dart';

import '../../helpers/sqlite3_loader.dart';

/// The portability contract of the gallery groups: append with fresh ids, keep
/// the outside rules, and never move the user into an imported group.
void main() {
  setUpAll(() {
    ensureSqlite3Loaded();
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  late AppDatabase db;
  late VisibleRangeStore store;
  late VisibleRangeTransfer transfer;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = VisibleRangeStore(db);
    transfer = VisibleRangeTransfer(store);
  });

  tearDown(() => db.close());

  Future<void> seed() async {
    await store.saveRange(
      VisibleRange(
        id: 'group.1',
        scope: VisibleRangeScope.gallery,
        ownerId: 'group.1',
        name: 'Private',
        position: 1,
        enabled: false,
        rules: [
          VisibleRangeRule(
            id: 'rule.1',
            rangeId: 'group.1',
            kind: VisibleRangeRuleKind.source,
            filters: {PathFilter('/private')},
          ),
        ],
        createdAt: 1,
        updatedAt: 2,
      ),
    );
    final outside = VisibleRange.emptyOutside(now: 1).copyWith(
      rules: [
        VisibleRangeRule(
          id: 'rule.outside',
          rangeId: VisibleRange.galleryOutsideId,
          kind: VisibleRangeRuleKind.restriction,
          filters: {PathFilter('/secret', reversed: true)},
        ),
      ],
    );
    await store.saveRange(outside);
    await store.savePreset(
      VisibleRangePreset(
        id: 'preset.user',
        name: 'Mine',
        filters: {PathFilter('/mine')},
        position: 0,
      ),
    );
  }

  test('export carries groups, the outside pool and user presets', () async {
    await seed();
    final json = await transfer.export();

    expect(json['schema'], VisibleRangeTransfer.schemaVersion);
    final groups = json['groups'] as List;
    expect(groups, hasLength(1));
    expect((groups.single as Map)['name'], 'Private');
    expect((groups.single as Map)['enabled'], isFalse);
    expect((json['outside'] as Map)['rules'], hasLength(1));
    expect(json['presets'], hasLength(1));
  });

  test('the current group and temporary groups stay out of the file', () async {
    await seed();
    await store.saveRange(
      const VisibleRange(
        id: 'group.temp',
        scope: VisibleRangeScope.gallery,
        ownerId: 'group.temp',
        name: 'Temporary',
        position: 2,
        transient: true,
        expiresAt: 99,
        createdAt: 1,
        updatedAt: 1,
      ),
    );

    final groups = (await transfer.export())['groups'] as List;
    expect(groups, hasLength(1));
    expect((groups.single as Map)['name'], 'Private');
  });

  test('import appends with fresh ids and keeps the filter content', () async {
    await seed();
    final exported = await transfer.export();

    final count = await transfer.import(exported);
    expect(count, 1);

    final groups = await store.loadGroups(VisibleRangeScope.gallery);
    expect(groups, hasLength(2));
    final imported = groups.firstWhere((group) => group.name == 'Private' && group.id != 'group.1');
    expect(imported.id, isNot('group.1'));
    expect(imported.enabled, isFalse);
    expect(imported.rules.single.filters, {PathFilter('/private')});
    expect(imported.rules.single.rangeId, imported.id);
  });

  test('a second import appends another copy', () async {
    await seed();
    final exported = await transfer.export();

    await transfer.import(exported);
    await transfer.import(exported);

    expect(await store.loadGroups(VisibleRangeScope.gallery), hasLength(3));
  });

  test('the outside rules are appended, not replaced', () async {
    await seed();
    final exported = await transfer.export();

    await transfer.import(exported);

    final outside = await store.loadOutside(VisibleRangeScope.gallery);
    expect(outside!.rules, hasLength(2));
    expect(outside.rules.map((rule) => rule.filters.single), contains(PathFilter('/secret', reversed: true)));
  });

  test('presets are appended as user presets', () async {
    await seed();
    final exported = await transfer.export();

    await transfer.import(exported);

    final presets = await store.loadPresets();
    expect(presets.where((preset) => !preset.builtin), hasLength(2));
  });

  test('an unsupported schema is refused', () async {
    expect(
      () => transfer.import({'schema': 999}),
      throwsA(isA<FormatException>()),
    );
  });
}
