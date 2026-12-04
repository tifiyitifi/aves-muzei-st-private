import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_plan.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_condition_pool.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_auto_advance.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/model/filters/path.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../helpers/sqlite3_loader.dart';

/// `SavedGroupedWallpaperPlanStore`: the wallpaper follows the committed group,
/// never the page's draft, and remembers an explicit off switch.
void main() {
  setUpAll(() {
    ensureSqlite3Loaded();
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  late AppDatabase db;
  late WallpaperGroupStore groups;
  late VisibleRangeStore ranges;
  late SavedGroupedWallpaperPlanStore planStore;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    groups = WallpaperGroupStore(db);
    ranges = VisibleRangeStore(db);
    planStore = SavedGroupedWallpaperPlanStore(provider: AppDatabaseProvider(injected: db));
  });

  tearDown(() => db.close());

  WallpaperGroup group(String id, {bool enabled = true, bool current = false}) => WallpaperGroup(id: id, name: '@wallpaperGroupDefaultAll', enabled: enabled, current: current, createdAt: 1, updatedAt: 2);

  VisibleRange range(
    String groupId, {
    bool locked = false,
    Set<CollectionFilter> base = const {},
    int baseSurfaces = WallpaperConditionSurfaces.home,
    List<VisibleRangeRule> rules = const [],
  }) => VisibleRange.legacy(
    id: wallpaperGroupRangeId(groupId),
    scope: VisibleRangeScope.wallpaper,
    ownerId: groupId,
    baseName: '@wallpaperGroupDefaultDcim',
    baseFilters: base,
    // The pool stores the mark, not a per-surface copy: a directly written
    // range must say which surface uses its base.
    baseSurfaces: base.isEmpty ? 0 : baseSurfaces,
    rules: rules,
    locked: locked,
    createdAt: 1,
    updatedAt: 2,
  );

  test('loads the current enabled group and its saved range', () async {
    await groups.saveGroups([group('a'), group('b', current: true)]);
    await ranges.saveRange(range('b', base: {PathFilter('/dcim')}));

    final plan = await planStore.load();

    expect(plan.group.id, 'b');
    expect(plan.group.number, 2);
    expect(plan.range?.baseFilters, {PathFilter('/dcim')});
    expect(plan.locked, isFalse);
    expect(plan.isNone, isFalse);
  });

  test('loads both surfaces of a split group, and only home when split off', () async {
    await groups.saveGroups([group('a', current: true).copyWith(separateLockRange: true)]);
    await ranges.saveRange(
      range(
        'a',
        base: {PathFilter('/dcim')},
        baseSurfaces: WallpaperConditionSurfaces.all,
        rules: [
          VisibleRangeRule(id: 'r-home', rangeId: wallpaperGroupRangeId('a'), kind: VisibleRangeRuleKind.restriction, filters: {MimeFilter.image}, surfaces: WallpaperConditionSurfaces.home),
          VisibleRangeRule(id: 'r-lock', rangeId: wallpaperGroupRangeId('a'), kind: VisibleRangeRuleKind.restriction, position: 1, filters: {MimeFilter.video}, surfaces: WallpaperConditionSurfaces.lock),
        ],
      ),
    );

    final split = await planStore.load();
    // One pool, two projections: the base is marked for both and each rule only
    // reaches the surface that marks it.
    expect(split.range?.baseFilters, {PathFilter('/dcim')});
    expect(split.lockRange?.baseFilters, {PathFilter('/dcim')});
    expect(split.range?.rules.where((rule) => rule.kind != VisibleRangeRuleKind.source).map((rule) => rule.id), ['r-home']);
    expect(split.lockRange?.rules.where((rule) => rule.kind != VisibleRangeRuleKind.source).map((rule) => rule.id), ['r-lock']);
    expect(split.hasLockRange, isTrue);

    await groups.saveGroups([group('a', current: true)]);
    final joined = await planStore.load();
    expect(joined.range?.baseFilters, {PathFilter('/dcim')});
    expect(joined.lockRange, isNull);
    expect(joined.hasLockRange, isFalse);
  });

  test('falls back to group 0 when no group is current', () async {
    await groups.saveGroups([group('a'), group('b')]);
    await ranges.saveRange(range('a', base: {PathFilter('/dcim')}));

    final plan = await planStore.load();

    expect(plan.group.isNone, isTrue);
    expect(plan.group.number, 0);
    expect(plan.range, isNull);
  });

  test('a disabled current group falls back to group 0', () async {
    await groups.saveGroups([group('a', enabled: false, current: true), group('b')]);

    expect((await planStore.load()).group.isNone, isTrue);
  });

  test('a missing range is an unrestricted group, not a failure', () async {
    await groups.saveGroups([group('a', current: true)]);

    final plan = await planStore.load();

    expect(plan.group.id, 'a');
    expect(plan.range, isNull);
    expect(plan.locked, isFalse);
  });

  test('a locked range is reported as locked', () async {
    await groups.saveGroups([group('a', current: true)]);
    await ranges.saveRange(range('a', locked: true));

    expect((await planStore.load()).locked, isTrue);
  });

  test('the page draft does not change what the wallpaper uses', () async {
    await groups.saveGroups([group('a', current: true), group('b')]);
    final controller = WallpaperGroupController(injectedDatabase: db, defaultLoader: () async => []);
    await controller.init();
    await controller.beginDraft();
    await controller.selectCurrent('b');
    expect(controller.current.id, 'b');
    expect(controller.dirty, isTrue);

    final plan = await planStore.load();

    expect(plan.group.id, 'a');
  });

  test('an install that was never switched off is enabled', () async {
    await groups.saveGroups([group('a', current: true)]);

    final plan = await planStore.load();

    expect(plan.disabled, isFalse);
    expect(plan.enabled, isTrue);
  });

  test('the off switch survives a reload without touching the current group', () async {
    await groups.saveGroups([group('a', current: true), group('b')]);

    await planStore.setDisabled(true);
    final off = await planStore.load();
    expect(off.disabled, isTrue);
    expect(off.enabled, isFalse);
    // Turning the feature off keeps the group, so turning it back on returns to
    // the same content instead of guessing.
    expect(off.group.id, 'a');

    await planStore.setDisabled(false);
    expect((await planStore.load()).disabled, isFalse);
  });

  test('adopting the first enabled group makes it current and turns the feature on', () async {
    await groups.saveGroups([group('a', enabled: false), group('b'), group('c')]);
    await planStore.setDisabled(true);

    final plan = await planStore.adoptFirstEnabledGroup();

    expect(plan.group.id, 'b');
    expect(plan.group.current, isTrue);
    expect(plan.disabled, isFalse);
    expect((await planStore.load()).group.id, 'b');
    expect((await planStore.load()).disabled, isFalse);
  });

  test('adopting keeps the group that is already current', () async {
    await groups.saveGroups([group('a'), group('b', current: true)]);

    final plan = await planStore.adoptFirstEnabledGroup();

    expect(plan.group.id, 'b');
    expect(plan.group.number, 2);
  });

  test('adopting with no enabled group leaves the feature off', () async {
    await groups.saveGroups([group('a', enabled: false), group('b', enabled: false)]);

    final plan = await planStore.adoptFirstEnabledGroup();

    expect(plan.isNone, isTrue);
    expect(plan.disabled, isTrue);
    expect((await planStore.load()).disabled, isTrue);
  });

  test('the adopted plan carries the group range', () async {
    await groups.saveGroups([group('a')]);
    await ranges.saveRange(range('a', base: {PathFilter('/dcim')}));

    final plan = await planStore.adoptFirstEnabledGroup();

    expect(plan.range?.baseFilters, {PathFilter('/dcim')});
  });

  test('the plan carries the enabled rotation for the notification', () async {
    await groups.saveGroups([group('a', current: true), group('b', enabled: false), group('c')]);

    final plan = await planStore.load();

    expect(plan.groups.map((group) => group.id), ['a', 'c']);
    // Numbers follow the stored order, which normalizing compacts to the enabled
    // segment first: the bar shows the same number the state already carries.
    expect(plan.groups.map((group) => group.number), [1, 2]);
  });

  test('next group skips disabled groups and wraps around', () async {
    await groups.saveGroups([group('a', current: true), group('b', enabled: false), group('c')]);

    final next = await planStore.switchGroup(1);
    expect(next.group.id, 'c');
    expect((await planStore.load()).group.id, 'c');

    final wrapped = await planStore.switchGroup(1);
    expect(wrapped.group.id, 'a');
  });

  test('previous group wraps to the last enabled group', () async {
    await groups.saveGroups([group('a', current: true), group('b', enabled: false), group('c')]);

    final previous = await planStore.switchGroup(-1);

    expect(previous.group.id, 'c');
  });

  test('from group 0 next enters at the first enabled and previous at the last', () async {
    await groups.saveGroups([group('a'), group('b', enabled: false), group('c')]);
    expect((await planStore.switchGroup(1)).group.id, 'a');

    await groups.saveGroups([group('a'), group('b', enabled: false), group('c')]);
    expect((await planStore.switchGroup(-1)).group.id, 'c');
  });

  test('a confirmed target jumps over the groups in between', () async {
    await groups.saveGroups([group('a', current: true), group('b'), group('c'), group('d'), group('e')]);

    final plan = await planStore.switchGroupTo('e');

    expect(plan?.group.id, 'e');
    expect((await planStore.load()).group.id, 'e');
  });

  test('a confirmed target that is missing, disabled or current does not move', () async {
    await groups.saveGroups([group('a', current: true), group('b', enabled: false), group('c')]);

    expect(await planStore.switchGroupTo('missing'), isNull);
    expect(await planStore.switchGroupTo('b'), isNull);
    expect(await planStore.switchGroupTo('a'), isNull);
    expect((await planStore.load()).group.id, 'a');
  });

  test('switching group carries the new rotation', () async {
    await groups.saveGroups([group('a', current: true), group('b')]);

    final plan = await planStore.switchGroup(1);

    expect(plan.group.id, 'b');
    expect(plan.groups.map((group) => group.id), ['a', 'b']);
  });

  test('switching with no enabled group keeps group 0', () async {
    await groups.saveGroups([group('a', enabled: false), group('b', enabled: false)]);

    final plan = await planStore.switchGroup(1);

    expect(plan.isNone, isTrue);
  });

  test('the plan carries the current group\'s own interval and ordering', () async {
    await groups.saveGroups([
      group('a', current: true).copyWith(interval: const WallpaperAdvanceInterval(60 * 60), ordering: GroupedWallpaperOrdering.random),
      group('b').copyWith(interval: const WallpaperAdvanceInterval(15 * 60), ordering: GroupedWallpaperOrdering.inOrder),
    ]);

    final plan = await planStore.load();

    expect(plan.interval, const WallpaperAdvanceInterval(60 * 60));
    expect(plan.ordering, GroupedWallpaperOrdering.random);
  });

  test('switching groups carries the target group\'s interval and ordering', () async {
    await groups.saveGroups([
      group('a', current: true).copyWith(interval: const WallpaperAdvanceInterval(60 * 60)),
      group('b').copyWith(interval: const WallpaperAdvanceInterval(15 * 60), ordering: GroupedWallpaperOrdering.inOrder),
    ]);

    final plan = await planStore.switchGroup(1);

    expect(plan.interval, const WallpaperAdvanceInterval(15 * 60));
    expect(plan.ordering, GroupedWallpaperOrdering.inOrder);
  });

  test('group 0 has auto-advance off and the default ordering', () async {
    await groups.saveGroups([group('a')]);

    final plan = await planStore.load();

    expect(plan.isNone, isTrue);
    expect(plan.interval, WallpaperAdvanceInterval.off);
    expect(plan.ordering, GroupedWallpaperOrdering.newThenRandom);
  });
}
