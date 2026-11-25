import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/grouped_wallpaper/data/default_groups.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_condition_pool.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_target_source.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/model/visible_range_candidate.dart';
import 'package:aves/features/visible_range/model/visible_range_pin.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../helpers/sqlite3_loader.dart';

/// Pinning addresses a group's condition pool, one target per group, and stores
/// the conditions unmarked.
void main() {
  setUpAll(() {
    ensureSqlite3Loaded();
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  late AppDatabase db;
  late WallpaperGroupController groups;
  late VisibleRangeController ranges;
  late WallpaperGroupTargetSource source;

  List<WallpaperGroupDefinition> bundle() => const [
    WallpaperGroupDefinition(id: 'a', nameKey: 'wallpaperGroupDefaultAll', current: true),
    WallpaperGroupDefinition(id: 'b', nameKey: 'wallpaperGroupDefaultDcim'),
  ];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    groups = WallpaperGroupController(injectedDatabase: db, defaultLoader: () async => bundle());
    await groups.init();
    ranges = VisibleRangeController(injectedDatabase: db, presetLoader: () async => const []);
    await ranges.init();
    source = WallpaperGroupTargetSource(groups);
    ranges.targetSource = source;
  });

  tearDown(() => db.close());

  VisibleRangePinRequest request({
    Set<CollectionFilter> filters = const {},
    Set<String>? targets,
    String name = 'Pinned',
    VisibleRangeInjectionMode injection = VisibleRangeInjectionMode.auto,
  }) {
    return VisibleRangePinRequest(
      filters: filters.isEmpty ? {MimeFilter.image} : filters,
      name: name,
      description: 'note',
      targetIds: targets ?? {wallpaperGroupRangeId('a')},
      injection: injection,
    );
  }

  test('a split group is still one pin target', () async {
    await groups.setSeparateLockRange('a', true);

    final targets = await ranges.loadPinTargets();
    final groupTargets = targets.where((target) => !target.isGallery).toList();

    expect(groupTargets, hasLength(2));
    expect(groupTargets.map((target) => target.rangeId), [wallpaperGroupRangeId('a'), wallpaperGroupRangeId('b')]);
    expect(groupTargets.map((target) => target.rangeId), isNot(contains(wallpaperGroupLockRangeId('a'))));
  });

  test('a parked all-images source lands in the base unmarked and does not reach a surface', () async {
    final result = await ranges.pinFilters(request(injection: VisibleRangeInjectionMode.park));

    expect(result.pinned, 1);
    final pool = await groups.groupPool('a');
    final rule = pool.rules.single;
    expect(rule.kind, VisibleRangeRuleKind.source);
    expect(rule.filters, {MimeFilter.image});
    expect(rule.surfaces, 0);
    expect(pool.baseFilters, {MimeFilter.image});
    // Neither projection uses it until the user marks a surface.
    expect((await groups.groupRange('a')).rules, isEmpty);
    expect((await groups.groupRange('a', surface: WallpaperSurface.lock)).rules, isEmpty);

    // Marking Home is what activates the shared condition for that surface only.
    await groups.saveGroupPool(pool.copyWith(rules: [rule.copyWith(surfaces: WallpaperConditionSurfaces.home)]));
    expect((await groups.groupRange('a')).rules.single.filters, {MimeFilter.image});
    expect((await groups.groupRange('a', surface: WallpaperSurface.lock)).rules, isEmpty);
  });

  test('re-pinning updates the shared condition instead of adding one per surface', () async {
    await ranges.pinFilters(request());
    final first = (await groups.groupPool('a')).rules.single;
    await groups.saveGroupPool((await groups.groupPool('a')).copyWith(rules: [first.copyWith(surfaces: WallpaperConditionSurfaces.lock)]));

    await ranges.pinFilters(request(name: 'Renamed'));

    final pool = await groups.groupPool('a');
    expect(pool.rules, hasLength(1));
    expect(pool.rules.single.id, first.id);
    expect(pool.rules.single.label, 'Renamed');
    expect(pool.rules.single.surfaces, WallpaperConditionSurfaces.lock);
  });

  test('a parked pin keeps its surface marks through a re-pin', () async {
    // A parked condition is stored but inert until the user marks a surface.
    await ranges.pinFilters(request(name: 'Base one', injection: VisibleRangeInjectionMode.park));
    var pool = await groups.groupPool('a');
    expect(pool.rulesOf(VisibleRangeRuleKind.source).single.filters, {MimeFilter.image});
    expect(pool.rulesOf(VisibleRangeRuleKind.source).single.surfaces, 0);

    // Once Home uses it, re-pinning the same filters keeps that mark.
    await groups.saveGroupPool(
      pool.copyWith(
        rules: [
          for (final rule in pool.rules) rule.kind == VisibleRangeRuleKind.source ? rule.copyWith(surfaces: WallpaperConditionSurfaces.home) : rule,
        ],
      ),
    );
    await ranges.pinFilters(request(name: 'Base one', injection: VisibleRangeInjectionMode.park));

    pool = await groups.groupPool('a');
    expect(pool.rulesOf(VisibleRangeRuleKind.source).single.label, 'Base one');
    expect(pool.rulesOf(VisibleRangeRuleKind.source).single.surfaces, WallpaperConditionSurfaces.home);
  });

  test('a historical lock range id resolves and saves as the pool', () async {
    await groups.setSeparateLockRange('a', true);
    final pool = await groups.groupPool('a');

    expect((await source.loadRange(wallpaperGroupLockRangeId('a')))?.id, pool.id);

    // A writer that still builds a lock projection cannot create a second row.
    final legacy = VisibleRange.legacy(
      id: wallpaperGroupLockRangeId('a'),
      scope: VisibleRangeScope.wallpaper,
      ownerId: wallpaperGroupLockOwnerId('a'),
      baseName: 'Legacy base',
      baseFilters: {MimeFilter.image},
    );
    await source.saveRange(legacy);

    final saved = await groups.groupPool('a');
    expect(saved.id, pool.id);
    expect(saved.ownerId, 'a');
    expect(saved.baseName, 'Legacy base');
    expect(saved.rulesOf(VisibleRangeRuleKind.source).single.filters, {MimeFilter.image});
    expect(saved.rules.where((rule) => rule.kind != VisibleRangeRuleKind.source), isEmpty);
  });

  VisibleRange pendingPool() => VisibleRange(
    id: 'pending',
    scope: VisibleRangeScope.wallpaper,
    ownerId: '',
    createdAt: 1,
    updatedAt: 1,
    rules: [
      VisibleRangeRule(
        id: 'pending.rule',
        rangeId: 'pending',
        kind: VisibleRangeRuleKind.source,
        filters: {MimeFilter.image},
        active: true,
        surfaces: WallpaperConditionSurfaces.all,
      ),
    ],
  );

  VisibleRangePinRequest newGroupRequest() => VisibleRangePinRequest(
    filters: {MimeFilter.image},
    name: 'Pinned',
    description: 'now',
    targetIds: const {},
    newGroups: const [VisibleRangeNewGroup(kind: VisibleRangeNewGroupKind.wallpaper, name: 'Private')],
  );

  test('a group created by a pin is off the rotation and keeps only its conditions', () async {
    final result = await ranges.pinFilters(newGroupRequest());

    expect(result.pinned, 1);
    expect(result.created, 1);
    final created = groups.groups.firstWhere((group) => group.name == 'Private');
    expect(created.enabled, isFalse);
    expect(created.current, isFalse);
    expect(groups.enabledGroups.map((group) => group.id), isNot(contains(created.id)));

    final pool = await groups.groupPool(created.id);
    expect(pool.rules, hasLength(1));
    final rule = pool.rules.single;
    expect(rule.rangeId, wallpaperGroupRangeId(created.id));
    expect(rule.surfaces, WallpaperConditionSurfaces.all);
    expect(rule.filters, {MimeFilter.image});
  });

  test('a new group written to a clean page draft does not make it dirty', () async {
    await groups.beginDraft();
    expect(groups.dirty, isFalse);

    final target = await source.createDataGroup(const VisibleRangeNewGroup(kind: VisibleRangeNewGroupKind.wallpaper, name: 'Private'), pendingPool());

    expect(target, isNotNull);
    expect(groups.dirty, isFalse);
    expect(groups.groups.map((group) => group.name), contains('Private'));
    await groups.saveDraft();

    final reloaded = WallpaperGroupController(injectedDatabase: db, defaultLoader: () async => bundle());
    await reloaded.init();
    expect(reloaded.groups.map((group) => group.name), contains('Private'));
  });

  test('discarding a page draft keeps a group written by the save sheet', () async {
    await groups.beginDraft();
    await groups.setEnabled('b', false);
    expect(groups.dirty, isTrue);

    await ranges.pinFilters(newGroupRequest());
    expect(groups.dirty, isTrue);
    final created = groups.groups.firstWhere((group) => group.name == 'Private');
    expect(groups.groups.map((group) => group.id), contains(created.id));

    await groups.discardDraft();

    final reloaded = WallpaperGroupController(injectedDatabase: db, defaultLoader: () async => bundle());
    await reloaded.init();
    expect(reloaded.groups.map((group) => group.name), contains('Private'));
    expect(reloaded.groups.firstWhere((group) => group.id == 'b').enabled, isTrue);
    final pool = await reloaded.groupPool(created.id);
    expect(pool.rules.single.filters, {MimeFilter.image});
    expect(pool.rules.single.surfaces, WallpaperConditionSurfaces.all);
  });

  test('a locked group set refuses a new group', () async {
    final locked = WallpaperGroupTargetSource(groups, lockProbe: () => true);

    final target = await locked.createDataGroup(const VisibleRangeNewGroup(kind: VisibleRangeNewGroupKind.wallpaper, name: 'Private'), pendingPool());

    expect(target, isNull);
    expect(groups.groups.map((group) => group.name), isNot(contains('Private')));
  });

  test('a write-back addressed through the lock id still names its group', () async {
    await groups.setSeparateLockRange('a', true);
    await ranges.pinFilters(request());

    final rule = (await groups.groupPool('a')).rules.single;
    await ranges.markAppliedTargets(rangeId: wallpaperGroupLockRangeId('a'), candidates: [VisibleRangeCandidate.fromRule(rule)]);

    final targets = await ranges.loadAppliedTargets();
    expect(targets, hasLength(1));
    expect(targets.single.isGallery, isFalse);
    expect(targets.single.number, 1);
    expect(targets.single.ownerName, '@wallpaperGroupDefaultAll');
    expect(targets.single.label, 'Pinned');
  });
}
