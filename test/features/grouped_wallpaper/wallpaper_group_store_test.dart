import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_store.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_artwork_open_target.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_control_pad_layout.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_actions.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_pad_config.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_auto_advance.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_effects.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_framing.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/model/visible_range_usage.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/model/filters/path.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../helpers/sqlite3_loader.dart';

/// Persistence of the group list and the cascade onto each group's range.
void main() {
  setUpAll(() {
    ensureSqlite3Loaded();
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  late AppDatabase db;
  late WallpaperGroupStore store;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = WallpaperGroupStore(db);
  });

  tearDown(() => db.close());

  WallpaperGroup group(String id, {bool enabled = true, bool current = false, String name = ''}) => WallpaperGroup(id: id, name: name, enabled: enabled, current: current, createdAt: 1, updatedAt: 2);

  test('the notification button set defaults to the wallpaper actions', () async {
    // A fresh install, and every build before the switch existed, showed the
    // wallpaper actions while unlocked.
    expect(await store.readNotificationActions(), GroupedWallpaperNotificationActions.wallpaper);

    await store.writeNotificationActions(GroupedWallpaperNotificationActions.group);
    expect(await store.readNotificationActions(), GroupedWallpaperNotificationActions.group);

    await store.writeNotificationActions(GroupedWallpaperNotificationActions.wallpaper);
    expect(await store.readNotificationActions(), GroupedWallpaperNotificationActions.wallpaper);
  });

  test('the notification surfaces default to both and migrate the old switch', () async {
    expect(await store.readNotificationSurfaces(), GroupedWallpaperNotificationSurface.all);

    // A file written before the multi-select: the boolean still answers.
    await AppMetaStore(db).write({WallpaperGroupStore.keyNotification: 'false'});
    expect(await store.readNotificationSurfaces(), isEmpty);

    await store.writeNotificationSurfaces({GroupedWallpaperNotificationSurface.lockScreen});
    expect(await store.readNotificationSurfaces(), {GroupedWallpaperNotificationSurface.lockScreen});
    // The old switch stays in sync, so a downgrade keeps the on/off answer.
    expect(await store.readNotification(), isTrue);

    await store.writeNotificationSurfaces(const {});
    expect(await store.readNotificationSurfaces(), isEmpty);
    expect(await store.readNotification(), isFalse);
  });

  test('the artwork title target defaults to the viewer and round-trips', () async {
    expect(await store.readViewArtworkOpenTarget(), GroupedWallpaperArtworkOpenTarget.viewer);

    for (final target in GroupedWallpaperArtworkOpenTarget.values) {
      await store.writeViewArtworkOpenTarget(target);
      expect(await store.readViewArtworkOpenTarget(), target);
    }
  });

  test('an unreadable artwork title target falls back to the viewer', () async {
    await AppMetaStore(db).write({WallpaperGroupStore.keyViewArtworkOpenTarget: 'unknown'});
    expect(await store.readViewArtworkOpenTarget(), GroupedWallpaperArtworkOpenTarget.viewer);
  });

  test('the view pad place is absent until a drag and round-trips', () async {
    // Null lets the page resolve the centered anchor against the real viewport;
    // a stored fraction would be wrong on a different screen.
    expect(await store.readViewPadPosition(), isNull);

    const moved = GroupedWallpaperControlPadPosition(.25, .8);
    await store.writeViewPadPosition(moved);
    expect(await store.readViewPadPosition(), moved);

    // A value another build (or a hand edit) wrote out of range is clamped
    // rather than trusted, so the pad can never open off screen.
    await store.writeViewPadPosition(const GroupedWallpaperControlPadPosition(3, -1));
    expect(await store.readViewPadPosition(), const GroupedWallpaperControlPadPosition(1, 0));
  });

  test('the view pad config defaults to the historical layout and round-trips', () async {
    expect(await store.readViewPadConfig(), GroupedWallpaperPadConfig.defaultConfig);

    final custom = GroupedWallpaperPadConfig.safe(
      slots: const [
        GroupedWallpaperPadAction.delete,
        null,
        GroupedWallpaperPadAction.more,
        GroupedWallpaperPadAction.share,
      ],
      fitToActions: true,
    );
    await store.writeViewPadConfig(custom);
    expect(await store.readViewPadConfig(), custom);
  });

  test('round-trips the list in display order with derived numbers', () async {
    await store.saveGroups([
      group('a'),
      group('b', current: true),
      group('c', enabled: false),
    ]);

    final loaded = await store.loadGroups();
    expect(loaded.map((g) => g.id), ['a', 'b', 'c']);
    expect(loaded.map((g) => g.number), [1, 2, 3]);
    expect(loaded.map((g) => g.current), [false, true, false]);
    expect(loaded.last.enabled, isFalse);
    expect(loaded.first.createdAt, 1);
    expect(loaded.first.updatedAt, 2);
  });

  test('saving the whole list rewrites the stored order', () async {
    await store.saveGroups([group('a'), group('b'), group('c')]);
    await store.saveGroups([group('c'), group('a'), group('b')]);

    expect((await store.loadGroups()).map((g) => g.id), ['c', 'a', 'b']);
  });

  test('a group keeps its own interval and ordering', () async {
    await store.saveGroups([
      group('a').copyWith(interval: const WallpaperAdvanceInterval(60 * 60), ordering: GroupedWallpaperOrdering.random),
      group('b'),
    ]);

    var loaded = await store.loadGroups();
    expect(loaded.first.interval, const WallpaperAdvanceInterval(60 * 60));
    expect(loaded.first.ordering, GroupedWallpaperOrdering.random);
    expect(loaded.last.interval, WallpaperAdvanceInterval.off);
    expect(loaded.last.ordering, GroupedWallpaperOrdering.newThenRandom);

    await store.writeAutoAdvance('a', interval: const WallpaperAdvanceInterval(15 * 60));

    loaded = await store.loadGroups();
    expect(loaded.first.interval, const WallpaperAdvanceInterval(15 * 60));
    expect(loaded.first.ordering, GroupedWallpaperOrdering.random);
    // The contract only affects future picks, so it must not re-bake the frame.
    expect(loaded.first.updatedAt, 2);

    // A value the old enum never offered must survive the round-trip.
    await store.writeAutoAdvance('a', interval: const WallpaperAdvanceInterval(7200));
    loaded = await store.loadGroups();
    expect(loaded.first.interval, const WallpaperAdvanceInterval(7200));
  });

  test('deleting a group also deletes its range, rules and applied targets', () async {
    await store.saveGroups([group('a'), group('b')]);
    final ranges = VisibleRangeStore(db);
    final rangeId = wallpaperGroupRangeId('b');
    await ranges.saveRange(
      VisibleRange.legacy(
        id: rangeId,
        scope: VisibleRangeScope.wallpaper,
        ownerId: 'b',
        baseFilters: {PathFilter('/pictures')},
        rules: [
          VisibleRangeRule(id: 'r1', rangeId: rangeId, kind: VisibleRangeRuleKind.restriction, filters: {MimeFilter.image}),
        ],
        createdAt: 1,
        updatedAt: 2,
      ),
    );
    await ranges.saveUsage(VisibleRangeRuleUsage.forRule(ruleId: 'r1', rangeId: rangeId, kind: VisibleRangeRuleKind.restriction, usedAt: 1));
    expect(await ranges.loadRange(scope: VisibleRangeScope.wallpaper, ownerId: 'b'), isNotNull);

    await store.deleteGroup('b');

    expect((await store.loadGroups()).map((g) => g.id), ['a']);
    expect(await ranges.loadRange(scope: VisibleRangeScope.wallpaper, ownerId: 'b'), isNull);
    expect(await db.select(db.visibleRangeRuleRows).get(), isEmpty);
    expect(await db.select(db.visibleRangeRuleUsageRows).get(), isEmpty);
  });

  test('the defaults version round-trips through appMeta', () async {
    expect(await store.readDefaultsVersion(), 0);
    await store.writeDefaultsVersion(3);
    expect(await store.readDefaultsVersion(), 3);
  });

  test('the scroll effect switch has no value until it is chosen', () async {
    // A fresh install follows the device instead of recording a choice nobody
    // made, so the grouped wallpaper starts where the launcher can pan.
    expect(await store.readScrollEffect(), isNull);

    await store.writeScrollEffect(false);
    expect(await store.readScrollEffect(), isFalse);

    await store.writeScrollEffect(true);
    expect(await store.readScrollEffect(), isTrue);
  });

  test('a group written before the scroll switch takes the legacy value', () async {
    await store.saveGroups([group('a')]);
    // What an older build stored: the per-group effects, without the switch that
    // later moved next to them.
    await (db.update(db.wallpaperGroupRows)..where((t) => t.id.equals('a'))).write(
      const WallpaperGroupRowsCompanion(effects: Value('{"home":{},"lock":{},"link":false}')),
    );

    await store.writeScrollEffect(false);
    expect((await store.loadGroups()).single.effects.homeScrollEffect, isFalse);

    await store.writeScrollEffect(true);
    expect((await store.loadGroups()).single.effects.homeScrollEffect, isTrue);
  });

  test('a group without a stored framing reads the grouped default', () async {
    await store.saveGroups([group('a')]);
    await (db.update(db.wallpaperGroupRows)..where((t) => t.id.equals('a'))).write(
      const WallpaperGroupRowsCompanion(effects: Value('{"home":{},"lock":{},"link":false}')),
    );

    final effects = (await store.loadGroups()).single.effects;
    expect(effects.framingHome, WallpaperGroupStore.defaultFraming);
    expect(effects.framingLock, WallpaperGroupStore.defaultFraming);
    expect(effects.rotationThreshold, WallpaperEffectsConfig.defaultRotationThreshold);
  });

  test('a stored framing and threshold survive a reload', () async {
    await store.saveGroups([
      group('a').copyWith(
        effects: const WallpaperEffectsConfig(
          homeScrollEffect: false,
          rotationThreshold: 1.5,
          framingHome: WallpaperFraming(rotation: WallpaperRotation.clockwise, fit: WallpaperImageFit.fit),
          framingLock: WallpaperFraming(rotation: WallpaperRotation.off),
        ),
      ),
    ]);

    final effects = (await store.loadGroups()).single.effects;
    expect(effects.homeScrollEffect, isFalse);
    expect(effects.rotationThreshold, 1.5);
    expect(effects.framingHome.rotation, WallpaperRotation.clockwise);
    expect(effects.framingHome.fit, WallpaperImageFit.fit);
    expect(effects.framingLock.rotation, WallpaperRotation.off);
  });

  test('the current flag is stored as one flag per group', () async {
    await store.saveGroups([group('a', current: true), group('b')]);
    expect((await store.loadGroups()).where((g) => g.current).single.id, 'a');

    await store.saveGroups([group('a'), group('b', current: true)]);
    expect((await store.loadGroups()).where((g) => g.current).single.id, 'b');
  });
}
