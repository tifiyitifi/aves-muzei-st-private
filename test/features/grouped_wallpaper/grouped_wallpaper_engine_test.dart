import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'dart:convert';

import 'package:aves/features/grouped_wallpaper/engine/grouped_frame_baker.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_baker.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_bridge.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_engine.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_entry_source.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_history_recorder.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_plan.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_state.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_state_store.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_frame_retention.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_gestures.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_entry.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_limit.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_lock_surface_status.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_actions.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_restore_reason.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_transition.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_capability.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_frame_geometry.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_empty_notice.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_auto_advance.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_effects.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_framing.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// `GroupedWallpaperEngine`: the promotion queue, the ordering metadata, what a
/// run writes, and how every failure degrades to the placeholder instead of a
/// stale image.
void main() {
  const dcimGroup = WallpaperGroup(id: 'group.1', number: 1, name: '@wallpaperGroupDefaultDcim', current: true, updatedAt: 10);
  // The baseline keeps the scroll effect off, so the queue tests assert the
  // surface-sized bake they were written for. The scroll effect has its own group.
  const noScrollGroup = WallpaperGroup(
    id: 'group.1',
    number: 1,
    name: '@wallpaperGroupDefaultDcim',
    current: true,
    updatedAt: 10,
    effects: WallpaperEffectsConfig(homeScrollEffect: false),
  );
  const plan = GroupedWallpaperPlan(group: noScrollGroup);

  late Directory dir;
  late _FakePlatform platform;
  late _FakeBaker baker;
  late _FakePlanStore planStore;
  late _FakeEntrySource entrySource;
  late _FakeHistoryRecorder historyRecorder;
  late GroupedWallpaperStateStore store;
  late WallpaperEngineLink link;
  late GroupedWallpaperEngine engine;
  late bool groupSwitchLocked;

  AvesEntry entry(int id, {int width = 300, int height = 100}) => AvesEntry(
    id: id,
    uri: 'content://media/$id',
    path: null,
    contentId: id,
    pageId: null,
    mimeType: 'image/jpeg',
    width: width,
    height: height,
    rotationDegrees: 0,
    sizeBytes: 1,
    sourceTitle: 'IMG_$id',
    dateAddedSecs: 1,
    dateModifiedMillis: 2,
    sourceDateTakenMillis: 3,
    durationMillis: 0,
    trashed: false,
    origin: EntryOrigins.mediaStoreContent,
  );

  /// Newest first, as the database returns them.
  List<AvesEntry> entries(int n, {int first = 50}) => [for (var i = 0; i < n; i++) entry(first - i)];

  void serve(List<AvesEntry> list, {List<AvesEntry> fresh = const [], int? newest}) {
    entrySource.entries = list;
    entrySource.fresh = fresh;
    entrySource.total = list.length;
    entrySource.newest = newest ?? (list.isEmpty ? 0 : list.first.id);
  }

  setUp(() async {
    groupedWallpaperEmptyNotice.clearEpisode();
    dir = await Directory.systemTemp.createTemp('aves_grouped_engine_');
    platform = _FakePlatform(dir.path)..bootRootValue = '${dir.path}${Platform.pathSeparator}boot';
    baker = _FakeBaker();
    planStore = _FakePlanStore(plan);
    entrySource = _FakeEntrySource();
    historyRecorder = _FakeHistoryRecorder();
    store = GroupedWallpaperStateStore(dir);
    link = WallpaperEngineLink();
    groupSwitchLocked = false;
    engine = GroupedWallpaperEngine(
      platform: platform,
      frameBaker: SkiaFrameBaker(baker),
      planStore: planStore,
      entrySource: entrySource,
      nameResolver: (group) => 'DCIM',
      link: link,
      history: historyRecorder,
      targetSize: () async => platform.size,
      now: () => 1234,
      groupSwitchLocked: () => groupSwitchLocked,
      // The history and cache assertions below count exactly the bakes a step
      // needs; the prewarm has its own group.
      prewarm: false,
    );
    await engine.attach();
  });

  tearDown(() async {
    engine.detach();
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('attach wires the platform, the link and the service request', () {
    expect(engine.isAttached, isTrue);
    expect(link.isAttached, isTrue);
    expect(link.isActive, isTrue);
    expect(link.isDisabled, isFalse);
    expect(link.isPlaying, isTrue);
    expect(platform.syncHandler, isNotNull);
    // Still the system wallpaper: the bar this service may have posted is kept.
    expect(platform.notificationCancels, 0);
  });

  test('a bake mirrors the frame the lock screen draws for the pre-unlock window', () async {
    serve(entries(2));
    await engine.prepare();

    final bootRoot = platform.bootRootValue!;
    final boot = File('$bootRoot${Platform.pathSeparator}${GroupedWallpaperStateStore.bootPhotoFileName}');
    final meta = File('$bootRoot${Platform.pathSeparator}${GroupedWallpaperStateStore.bootMetaFileName}');
    expect(await boot.exists(), isTrue);
    expect(await meta.exists(), isTrue);

    // The snapshot is a copy of the frame the lock screen would draw, not a
    // second encode: the pre-unlock screen must show the same pixels.
    final state = (await store.readState())!;
    final drawing = File('${dir.path}${Platform.pathSeparator}${state.lockScreenPhoto}');
    expect(await boot.readAsBytes(), await drawing.readAsBytes());
    final bootMeta = jsonDecode(await meta.readAsString()) as Map<String, Object?>;
    expect(bootMeta['entryId'], state.lockScreenEntryId);
  });

  test('a state with no photo drops the pre-unlock snapshot', () async {
    serve(entries(2));
    await engine.prepare();
    final bootRoot = platform.bootRootValue!;
    final boot = File('$bootRoot${Platform.pathSeparator}${GroupedWallpaperStateStore.bootPhotoFileName}');
    expect(await boot.exists(), isTrue);

    // A first-run bake failure has nothing to keep: a snapshot from an earlier
    // install would show a picture the wallpaper does not have.
    store.bootDir = Directory(bootRoot);
    await store.writeState(const GroupedWallpaperState(status: GroupedWallpaperStatus.unavailable, slots: []));

    expect(await boot.exists(), isFalse);
  });

  test('attach drops a leftover bar once the wallpaper is no longer ours', () async {
    // A service the system killed never ran its cleanup, so its bar can outlive
    // the wallpaper. Attaching while replaced is the moment to drop it.
    final replacedPlatform = _FakePlatform(dir.path)..active = false;
    final replacedLink = WallpaperEngineLink();
    final replaced = GroupedWallpaperEngine(
      platform: replacedPlatform,
      planStore: _FakePlanStore(plan),
      link: replacedLink,
    );

    await replaced.attach();

    expect(replacedPlatform.notificationCancels, 1);
    expect(replacedLink.isActive, isFalse);
    replaced.detach();
  });

  test('attach upgrades a state from before the rewind stack', () async {
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow();
    final baked = (await store.readState())!;
    // What an older build left on disk.
    await store.writeState(baked.copyWith(version: 4));

    final freshPlatform = _FakePlatform(dir.path);
    final freshLink = WallpaperEngineLink();
    final freshEngine = GroupedWallpaperEngine(
      platform: freshPlatform,
      planStore: _FakePlanStore(plan),
      link: freshLink,
    );
    await freshEngine.attach();

    final raw = jsonDecode(await store.stateFile.readAsString()) as Map<String, Object?>;
    expect(raw['version'], GroupedWallpaperState.currentVersion);
    expect(raw['rewind'], isA<List>());
    // The stack travels with the state, so the bar stops greying "previous".
    expect(raw['canPrevious'], isTrue);
    freshEngine.detach();
  });

  test('a host without the service stays inert', () async {
    final hostless = _FakePlatform(null);
    final hostlessLink = WallpaperEngineLink();
    final hostlessEngine = GroupedWallpaperEngine(platform: hostless, link: hostlessLink);

    await hostlessEngine.attach();

    expect(hostlessEngine.isAttached, isFalse);
    expect(hostlessLink.isAttached, isFalse);
    expect(await hostlessEngine.syncNow(), GroupedWallpaperSyncResult.notActive);
  });

  test('syncNow does nothing while the grouped wallpaper is not the system wallpaper', () async {
    platform.active = false;
    serve(entries(12));

    expect(await engine.syncNow(), GroupedWallpaperSyncResult.notActive);
    expect(await store.stateFile.exists(), isFalse);
    expect(baker.bakeCount, 0);
    expect(link.isActive, isFalse);
  });

  group('prepare', () {
    test('bakes a queue before the service is the system wallpaper', () async {
      platform.active = false;
      serve(entries(12));

      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      final state = (await store.readState())!;
      expect(state.status, GroupedWallpaperStatus.ready);
      expect(state.groupId, dcimGroup.id);
      // One neighbour each way, and the walk has no older record yet.
      expect(state.queueLength, 2);
      expect(state.currentSlot?.entryId, 50);
      expect(state.nextSlot?.entryId, 49);
      expect(state.previous, -1);
      expect(state.count, 12);
      expect(state.width, 100);
      expect(state.height, 200);
      expect(state.recent.map((entry) => entry.entryId), [50]);
      expect(state.newestEntryId, 50);
      for (final slot in state.slots) {
        expect(await store.slotPhotoOf(slot)?.exists(), isTrue);
      }
    });

    test('keeps the queue it already has instead of cycling on every start', () async {
      serve(entries(12));
      await engine.prepare();
      final first = (await store.readState())!;

      expect(await engine.prepare(), GroupedWallpaperSyncResult.unchanged);

      expect(baker.bakeCount, 2);
      expect((await store.readState())!.current, first.current);
    });

    test('re-bakes when the group range was saved after the bake', () async {
      serve(entries(12));
      await engine.prepare();

      planStore.plan = GroupedWallpaperPlan(
        group: noScrollGroup,
        range: VisibleRange(id: 'group.1.range', scope: VisibleRangeScope.wallpaper, ownerId: dcimGroup.id, updatedAt: 2000),
      );
      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      // A range change starts the walk over, but the frames it already baked are
      // reused: only the photo queued ahead is new.
      expect(baker.bakeCount, 3);
    });

    test('re-bakes when a slot photo is gone from disk', () async {
      serve(entries(12));
      await engine.prepare();
      final state = (await store.readState())!;
      await store.slotPhotoOf(state.nextSlot!)!.delete();

      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      final healed = (await store.readState())!;
      expect(healed.queueLength, 2);
      for (final slot in healed.slots) {
        expect(store.slotPhotoOf(slot)?.existsSync(), isTrue);
      }
    });

    test('re-bakes when a slot effect file is gone from disk', () async {
      baker.distinctEffects = true;
      planStore.plan = GroupedWallpaperPlan(
        group: dcimGroup.copyWith(
          effects: const WallpaperEffectsConfig(
            home: WallpaperEffects(blur: 1),
            lock: WallpaperEffects(blur: 2),
          ),
        ),
      );
      serve(entries(12));
      await engine.prepare();
      final state = (await store.readState())!;
      expect(state.slots.map((slot) => slot.effectHome).toList(), everyElement(isNotEmpty));
      await store.slotEffectPhotoOf(state.nextSlot!, lock: false)!.delete();

      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      expect((await store.readState())!.queueLength, 2);
    });

    test('neighbours that share one slot id settle into two frames', () async {
      serve(entries(12));
      await engine.prepare();
      await engine.syncNow(); // 50 -> 49, so 50 becomes the older neighbour
      final before = (await store.readState())!;
      expect(before.previousSlot?.entryId, 50);
      expect(before.nextSlot?.entryId, 48);
      // What an upgraded file can look like: both sides point at the freed slot
      // id. Reusing it for both would leave the walk with one frame and no move.
      await store.writeState(before.copyWith(previous: before.next));

      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      final state = (await store.readState())!;
      expect(state.previous, isNot(state.next));
      expect(state.previousSlot?.entryId, 50);
      expect(state.nextSlot?.entryId, 48);
      expect(state.currentSlot?.entryId, 49);
    });

    test('a small group keeps fewer slots instead of repeating an image', () async {
      serve(entries(2));

      await engine.prepare();

      final state = (await store.readState())!;
      expect(state.queueLength, 2);
      expect(state.slots.map((slot) => slot.entryId).toSet(), {49, 50});
    });

    test('activation with no group adopts the first enabled group', () async {
      planStore.plan = const GroupedWallpaperPlan(group: WallpaperGroup.none);
      planStore.adopted = const GroupedWallpaperPlan(group: dcimGroup);
      serve(entries(3, first: 7));

      expect(await engine.prepare(activation: true), GroupedWallpaperSyncResult.baked);

      expect(planStore.adoptCount, 1);
      expect((await store.readState())!.groupId, dcimGroup.id);
    });

    test('a plain prepare does not adopt a group', () async {
      planStore.plan = const GroupedWallpaperPlan(group: WallpaperGroup.none);

      expect(await engine.prepare(), GroupedWallpaperSyncResult.unchanged);

      expect(planStore.adoptCount, 0);
      expect(baker.bakeCount, 0);
    });

    test('activation does not override an explicit off switch', () async {
      planStore.plan = const GroupedWallpaperPlan(group: WallpaperGroup.none, disabled: true);

      expect(await engine.prepare(activation: true), GroupedWallpaperSyncResult.disabled);

      expect(planStore.adoptCount, 0);
      expect(baker.bakeCount, 0);
    });

    test('the group range is what the media set is resolved from', () async {
      final range = VisibleRange(id: 'group.1.range', scope: VisibleRangeScope.wallpaper, ownerId: dcimGroup.id);
      planStore.plan = GroupedWallpaperPlan(group: dcimGroup, range: range);
      serve(entries(2));

      await engine.syncNow();

      expect(entrySource.lastRange, range);
    });

    test('bakes the current group effects for both surfaces', () async {
      planStore.plan = GroupedWallpaperPlan(
        group: dcimGroup.copyWith(
          effects: const WallpaperEffectsConfig(
            home: WallpaperEffects(blur: 250),
            lock: WallpaperEffects(grey: 500),
          ),
        ),
      );
      serve(entries(3));

      await engine.prepare();

      expect(baker.lastHome?.blur, 250);
      expect(baker.lastLock?.grey, 500);
    });

    test('identity effects reuse the sharp photo instead of writing a copy', () async {
      serve(entries(3));

      await engine.prepare();

      final state = (await store.readState())!;
      // An identity effect writes no second file: the renderer falls back to the
      // sharp photo, which is the same pixels.
      for (final slot in state.slots) {
        expect(slot.effectHome, isEmpty);
        expect(slot.effectLock, isEmpty);
        expect(store.slotEffectPhotoOf(slot, lock: false)?.path, store.slotPhotoOf(slot)!.path);
      }
    });

    test('writes home and lock effect files when they differ from the sharp photo', () async {
      baker.distinctEffects = true;
      planStore.plan = GroupedWallpaperPlan(
        group: dcimGroup.copyWith(
          effects: const WallpaperEffectsConfig(
            home: WallpaperEffects(blur: 1),
            lock: WallpaperEffects(blur: 2),
          ),
        ),
      );
      serve(entries(3));

      await engine.prepare();

      final state = (await store.readState())!;
      for (final slot in state.slots) {
        expect(slot.effectHome, endsWith('/home.png'));
        expect(slot.effectLock, endsWith('/lock.png'));
        expect(store.slotEffectPhotoOf(slot, lock: false)?.existsSync(), isTrue);
        expect(store.slotEffectPhotoOf(slot, lock: true)?.existsSync(), isTrue);
      }
    });
  });

  group('ordering', () {
    test('passes the plan ordering and the state metadata to the source', () async {
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup, ordering: GroupedWallpaperOrdering.inOrder);
      serve(entries(12));

      await engine.prepare();

      expect(entrySource.lastOrdering, GroupedWallpaperOrdering.inOrder);
      // The marker is seeded from the group before the first pick.
      expect(entrySource.lastNewestEntryId, 50);
      expect((await store.readState())!.ordering, GroupedWallpaperOrdering.inOrder);
    });

    test('the new-photo marker is seeded from the group before the first pick', () async {
      serve(entries(5));

      await engine.prepare();

      expect(entrySource.markerSeeds, [50]);
      expect(entrySource.firstPickNewestEntryId, 50);
      expect((await store.readState())!.newestEntryId, 50);
    });

    test('a same-group restart keeps the seeded marker', () async {
      serve(entries(5));
      await engine.prepare();
      final before = (await store.readState())!;
      entrySource.newest = 40;
      // The current photo left the range: the walk starts over in this group.
      entrySource.entries = [
        for (final item in entrySource.entries)
          if (item.id != before.currentSlot!.entryId) item,
      ];

      await engine.prepare();

      expect(entrySource.markerSeeds, [50]);
      final restarted = (await store.readState())!;
      expect(restarted.newestEntryId, before.newestEntryId);
      // A restart rebuilds the queue from scratch: its ids collide with the frame
      // on screen, so it is a deliberate state, not a promotion (R1d).
      expect(restarted.navigated, isTrue);
    });

    test('a marker that was never seeded is re-seeded before the next new photo', () async {
      serve(entries(12));
      await engine.prepare();
      final before = (await store.readState())!;
      // A state written by a build that did not seed the marker holds the last
      // shown photo's id, not the group's high-water.
      await store.writeState(before.copyWith(newestEntryId: 40, markerSeeded: false));

      await engine.syncNow();

      expect(entrySource.markerSeeds, [50, 50]);
      final after = (await store.readState())!;
      expect(after.newestEntryId, 50);
      expect(after.markerSeeded, isTrue);
    });

    test('changing the ordering re-seeds the marker without re-baking the photo', () async {
      planStore.plan = const GroupedWallpaperPlan(group: noScrollGroup, ordering: GroupedWallpaperOrdering.inOrder);
      serve(entries(12));
      await engine.prepare();
      expect((await store.readState())!.markerSeeded, isTrue);
      final shown = (await store.readState())!.currentSlot!.entryId;

      // Editing the ordering does not bump `updatedAt`, so no frame is re-baked.
      planStore.plan = const GroupedWallpaperPlan(group: noScrollGroup, ordering: GroupedWallpaperOrdering.newThenRandom);
      await engine.syncNow();

      expect(entrySource.markerSeeds, [50, 50]);
      final after = (await store.readState())!;
      expect(after.ordering, GroupedWallpaperOrdering.newThenRandom);
      expect(after.newestEntryId, 50);
      expect(after.markerSeeded, isTrue);
      expect(after.currentSlot!.entryId, isNot(shown));
    });

    test('switching group seeds a fresh marker from the new group', () async {
      serve(entries(5));
      await engine.prepare();
      entrySource.newest = 40;
      const nextGroup = WallpaperGroup(id: 'group.2', number: 2, name: '@wallpaperGroupDefaultPictures', current: true, updatedAt: 20);
      planStore.switched = const GroupedWallpaperPlan(group: nextGroup);

      await engine.switchGroup(1);

      expect(entrySource.markerSeeds, [50, 40]);
      expect((await store.readState())!.groupId, 'group.2');
    });

    test('new photos are served before the random fallback', () async {
      serve(entries(12), fresh: [entry(60), entry(61)], newest: 50);

      await engine.prepare();

      final state = (await store.readState())!;
      expect(state.currentSlot?.entryId, 60);
      expect(state.nextSlot?.entryId, 61);
      expect(state.previous, -1);
    });

    test('a tap keeps advancing through the whole group instead of cycling', () async {
      serve(entries(20));
      await engine.prepare();
      final seen = <int>{};

      for (var i = 0; i < 12; i++) {
        seen.add((await store.readState())!.currentSlot!.entryId);
        expect(await engine.syncNow(), GroupedWallpaperSyncResult.baked);
      }
      seen.add((await store.readState())!.currentSlot!.entryId);

      // A 20-image group with a 3-slot queue must not repeat after the first few.
      expect(seen.length, 13);
      expect(seen, {for (var id = 50; id >= 38; id--) id});
    });

    test('a random cycle plays every photo before repeating', () async {
      planStore.plan = const GroupedWallpaperPlan(group: noScrollGroup, ordering: GroupedWallpaperOrdering.random, historyLimit: 50);
      serve(entries(12));
      await engine.prepare();
      final seen = <int>{};

      for (var i = 0; i < 12; i++) {
        seen.add((await store.readState())!.currentSlot!.entryId);
        if (i < 11) expect(await engine.syncNow(), GroupedWallpaperSyncResult.baked);
      }

      expect(seen, hasLength(12));
    });

    test('a changed pool starts a new random cycle', () async {
      planStore.plan = const GroupedWallpaperPlan(group: noScrollGroup, ordering: GroupedWallpaperOrdering.random);
      serve(entries(12));
      await engine.prepare();
      final before = (await store.readState())!;

      serve(entries(6));
      await engine.syncNow();

      final after = (await store.readState())!;
      expect(after.shuffleTotal, 6);
      expect(after.shuffleSeed, isNot(before.shuffleSeed));
    });

    test('the in-order cursor walks the group and wraps around', () async {
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup, ordering: GroupedWallpaperOrdering.inOrder);
      serve(entries(3));
      await engine.prepare();
      expect((await store.readState())!.currentSlot?.entryId, 50);

      await engine.syncNow();
      expect((await store.readState())!.currentSlot?.entryId, 49);

      await engine.syncNow();
      expect((await store.readState())!.currentSlot?.entryId, 48);

      await engine.syncNow();
      expect((await store.readState())!.currentSlot?.entryId, 50);
    });
  });

  group('scroll effect', () {
    test("bakes the photo's whole width at the surface height", () async {
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup);
      serve(entries(12));

      await engine.prepare();

      final state = (await store.readState())!;
      expect(state.scrollEffect, isTrue);
      expect(state.surfaceWidth, 100);
      expect(state.surfaceHeight, 200);
      // A 3:1 photo at a 200 px surface height.
      expect(state.width, 600);
      expect(state.height, 200);
    });

    test('off bakes exactly the surface', () async {
      serve(entries(12));

      await engine.prepare();

      final state = (await store.readState())!;
      expect(state.scrollEffect, isFalse);
      expect(state.width, 100);
      expect(state.height, 200);
    });

    test('a photo narrower than the surface is not stretched', () async {
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup);
      serve([entry(1, width: 100, height: 200), entry(2, width: 100, height: 200)]);

      await engine.prepare();

      final state = (await store.readState())!;
      expect(state.width, 100);
      expect(state.height, 200);
    });

    test('a launcher that never pans gets the surface-sized frame', () async {
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup);
      platform.host = WallpaperHost.home;
      platform.scrollStepValue = 0;
      serve(entries(12));

      await engine.prepare();

      final state = (await store.readState())!;
      // The wide frame exists only for panning. A launcher that reports it never
      // pans would draw the extra width as a centred crop, so it is not baked.
      expect(state.scrollEffect, isFalse);
      expect(state.width, 100);
      expect(platform.capabilityReads, greaterThan(0));
    });

    test('a device that cannot be measured keeps the wide frame', () async {
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup);
      // No host yet: the wallpaper is not bound, so nothing is known about it.
      serve(entries(12));

      await engine.prepare();

      final state = (await store.readState())!;
      // Unknown must never narrow: a phone that pans would lose its effect.
      expect(state.scrollEffect, isTrue);
      expect(state.width, 600);
    });

    test('a moved offset keeps the wide frame even with a zero step', () async {
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup);
      platform.host = WallpaperHost.home;
      platform.scrollStepValue = 0;
      // The launcher scrolls the wallpaper but reports no step.
      platform.scrollOffsetMoved = true;
      serve(entries(12));

      await engine.prepare();

      final state = (await store.readState())!;
      expect(state.scrollEffect, isTrue);
      expect(state.width, 600);
    });

    test('the switch is followed through the capability probe', () async {
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup);
      serve(entries(12));

      await engine.prepare();

      expect(platform.capabilityReads, greaterThan(0));
      expect((await store.readState())!.scrollEffect, isTrue);
    });

    test('a launcher that starts panning widens the same frame', () async {
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup);
      platform.host = WallpaperHost.home;
      platform.scrollStepValue = 0;
      serve(entries(12));

      await engine.prepare();
      final narrow = (await store.readState())!;
      expect(narrow.scrollEffect, isFalse);
      expect(narrow.width, 100);

      // The launcher's first real offset callback reports a step: the layout is
      // stale, so the same photo is re-baked wider instead of being replaced.
      platform.scrollStepValue = 0.25;
      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      final wide = (await store.readState())!;
      expect(wide.scrollEffect, isTrue);
      expect(wide.width, 600);
      expect(wide.entryId, narrow.entryId);
    });

    test('a launcher that stops panning narrows once and stays narrow', () async {
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup);
      platform.host = WallpaperHost.home;
      platform.scrollStepValue = 0.25;
      serve(entries(12));

      await engine.prepare();
      final wide = (await store.readState())!;
      expect(wide.scrollEffect, isTrue);

      // `onOffsetsChanged` now reports a zero step: the host is bound but the
      // launcher does not move the wallpaper.
      platform.scrollStepValue = 0;
      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      final narrow = (await store.readState())!;
      expect(narrow.scrollEffect, isFalse);
      expect(narrow.width, 100);
      expect(narrow.entryId, wide.entryId);
      // One rebake, not a loop: the layout now matches the capability.
      expect(await engine.prepare(), GroupedWallpaperSyncResult.unchanged);
    });

    test('turning the group switch on re-bakes once and keeps the queue', () async {
      serve(entries(12));
      await engine.prepare();
      final first = (await store.readState())!;
      expect(first.scrollEffect, isFalse);

      // The effects page writes the group's config; the engine re-reads it.
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup);
      await engine.prepare();

      final toggled = (await store.readState())!;
      expect(toggled.scrollEffect, isTrue);
      // The same photo is re-baked wider: a layout change must not cost the user
      // the image on screen.
      expect(toggled.entryId, first.entryId);
      expect(toggled.width, 600);
      expect(baker.bakeCount, 4);

      expect(await engine.prepare(), GroupedWallpaperSyncResult.unchanged);
      expect(baker.bakeCount, 4);
    });

    test('a framing change re-bakes the photo on screen instead of picking another', () async {
      serve(entries(12));
      await engine.prepare();
      final first = (await store.readState())!;
      final firstEntry = first.currentSlot?.entryId;

      // The effects page writes the group config and bumps `updatedAt` past the
      // last bake; that is a display-only edit, so the walk must not restart.
      planStore.plan = GroupedWallpaperPlan(
        group: noScrollGroup.copyWith(
          updatedAt: 2000,
          effects: const WallpaperEffectsConfig(
            homeScrollEffect: false,
            framingHome: WallpaperFraming(fit: WallpaperImageFit.fit),
          ),
        ),
      );

      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      final rebound = (await store.readState())!;
      expect(rebound.currentSlot?.entryId, firstEntry, reason: 'the photo stays, only its pixels change');
      expect(rebound.currentSlot?.photo, isNot(first.currentSlot?.photo), reason: 'the cache key includes the framing');
    });

    test('a landscape photo is turned on a portrait surface when the framing asks for it', () async {
      planStore.plan = GroupedWallpaperPlan(
        group: noScrollGroup.copyWith(
          effects: const WallpaperEffectsConfig(
            homeScrollEffect: false,
            framingHome: WallpaperFraming(rotation: WallpaperRotation.clockwise),
          ),
        ),
      );
      serve(entries(12));

      await engine.prepare();

      // The fake entries are 300x100 and the surface is 100x300.
      expect(baker.lastHomeGeometry.quarterTurns, 1);
      expect(baker.lastHomeGeometry.fit, WallpaperImageFit.fill);
      expect(baker.lastLockGeometry.quarterTurns, 0, reason: 'the lock framing is still off');
      expect(baker.lastLockSharesHomeBase, isFalse, reason: 'the lock needs an upright base');
      // The view page reads the resolved value from the state, not from the
      // group config: the frame is surface-sized either way.
      expect((await store.readState())!.currentSlot?.quarterTurns, 1);
    });

    test('a slot written before the rotation marker is re-resolved from the cache', () async {
      planStore.plan = GroupedWallpaperPlan(
        group: noScrollGroup.copyWith(
          effects: const WallpaperEffectsConfig(
            homeScrollEffect: false,
            framingHome: WallpaperFraming(rotation: WallpaperRotation.clockwise),
          ),
        ),
      );
      serve([entry(50, width: 300, height: 100)]);
      await engine.prepare();
      final baked = (await store.readState())!;
      expect(baked.currentSlot?.quarterTurns, 1);
      final bakes = baker.bakeCount;

      GroupedWallpaperSlot legacy(GroupedWallpaperSlot slot) => GroupedWallpaperSlot(
        id: slot.id,
        entryId: slot.entryId,
        uri: slot.uri,
        title: slot.title,
        photo: slot.photo,
        effectHome: slot.effectHome,
        effectLock: slot.effectLock,
        width: slot.width,
        height: slot.height,
        darkness: slot.darkness,
        rotationSeed: slot.rotationSeed,
      );
      await store.writeState(baked.copyWith(slots: [for (final slot in baked.slots) legacy(slot)]));

      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);
      expect((await store.readState())!.currentSlot?.quarterTurns, 1);
      expect(baker.bakeCount, bakes, reason: 'the cache hit only re-resolves the marker');
    });

    test('a threshold raises the bar for a quarter turn', () async {
      GroupedWallpaperPlan planAt(double threshold, int updatedAt) => GroupedWallpaperPlan(
        group: noScrollGroup.copyWith(
          updatedAt: updatedAt,
          effects: WallpaperEffectsConfig(
            homeScrollEffect: false,
            rotationThreshold: threshold,
            framingHome: const WallpaperFraming(rotation: WallpaperRotation.clockwise),
          ),
        ),
      );
      // A 1.3:1 photo on a very tall surface is worth a turn by default, but no
      // longer once the user asks for a 1.5:1 mismatch.
      serve([entry(50, width: 130, height: 100)]);

      planStore.plan = planAt(WallpaperEffectsConfig.defaultRotationThreshold, 10);
      await engine.prepare();
      expect(baker.lastHomeGeometry.quarterTurns, 1);

      // The edit bumps `updatedAt`, so the engine re-bakes the same photo at the
      // new rule instead of leaving the old pixels on screen.
      planStore.plan = planAt(1.5, 2000);
      await engine.prepare();
      expect(baker.lastHomeGeometry.quarterTurns, 0);
    });

    test('the wide home frame ignores framing while the lock keeps its own', () async {
      const framing = WallpaperFraming(rotation: WallpaperRotation.clockwise);
      planStore.plan = GroupedWallpaperPlan(
        group: dcimGroup.copyWith(
          effects: const WallpaperEffectsConfig(framingHome: framing, framingLock: framing),
        ),
      );
      platform.host = WallpaperHost.home;
      platform.scrollStepValue = 0.25;
      serve(entries(12));

      await engine.prepare();

      final state = (await store.readState())!;
      expect(state.scrollEffect, isTrue);
      // A wide frame already has the photo's own aspect: rotating or letterboxing
      // it would only fight the launcher's pan.
      expect(baker.lastHomeGeometry, const GroupedFrameGeometry());
      // The lock never pans, so its framing applies and it needs its own base.
      expect(baker.lastLockGeometry.quarterTurns, 1);
      expect(baker.lastLockSharesHomeBase, isFalse);
    });

    test('a random rotation keeps its seed across a re-bake', () async {
      const effects = WallpaperEffectsConfig(
        homeScrollEffect: false,
        framingHome: WallpaperFraming(rotation: WallpaperRotation.random),
      );
      planStore.plan = GroupedWallpaperPlan(group: noScrollGroup.copyWith(effects: effects));
      serve(entries(12));

      await engine.prepare();
      final first = (await store.readState())!;
      final seed = first.currentSlot?.rotationSeed;
      expect(seed, isNotNull);

      // A display-only edit re-bakes the same slot; the drawn direction must not
      // flip while the photo is on screen.
      planStore.plan = GroupedWallpaperPlan(
        group: noScrollGroup.copyWith(
          updatedAt: 2000,
          effects: const WallpaperEffectsConfig(
            homeScrollEffect: false,
            framingHome: WallpaperFraming(rotation: WallpaperRotation.random, fit: WallpaperImageFit.stretch),
          ),
        ),
      );

      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      final rebound = (await store.readState())!;
      expect(rebound.currentSlot?.entryId, first.currentSlot?.entryId);
      expect(rebound.currentSlot?.rotationSeed, seed);
    });

    test('a surface change re-bakes once', () async {
      serve(entries(12));
      await engine.prepare();
      final first = (await store.readState())!;
      expect(first.surfaceWidth, 100);

      platform.size = const Size(200, 300);
      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      final state = (await store.readState())!;
      expect(state.surfaceWidth, 200);
      expect(state.surfaceHeight, 300);
      expect(state.entryId, first.entryId);
      expect(await engine.prepare(), GroupedWallpaperSyncResult.unchanged);
    });
  });

  group('advance', () {
    test('moves to the prefetched slot and refills the queue', () async {
      serve(entries(12));
      await engine.prepare();
      final first = (await store.readState())!;
      expect(first.currentSlot?.entryId, 50);
      expect(first.nextSlot?.entryId, 49);

      expect(await engine.syncNow(), GroupedWallpaperSyncResult.baked);

      final state = (await store.readState())!;
      expect(state.currentSlot?.entryId, 49);
      expect(state.queueLength, 3);
      expect(state.slots.map((slot) => slot.entryId).toSet(), {48, 49, 50});
      // Only the frame ahead is baked: the photo it replaced stays queued as the
      // older neighbour, so stepping back is instant.
      expect(baker.bakeCount, 3);
      expect(state.previousSlot?.entryId, 50);
      expect(state.recent.map((entry) => entry.entryId), [49, 50]);
    });

    test('a group with a single image keeps showing it', () async {
      serve(entries(1, first: 5));
      await engine.prepare();

      await engine.syncNow();

      final state = (await store.readState())!;
      expect(state.currentSlot?.entryId, 5);
      expect(state.queueLength, 1);
    });

    test('adopts the slot the renderer promoted to', () async {
      serve(entries(12));
      await engine.prepare();
      final first = (await store.readState())!;
      // The renderer promoted `next` on a tap and recorded it.
      await store.runtimeFile.writeAsString(
        '{"generation":${first.generation},"current":${first.next},"next":-1,"refillRequested":true}',
      );

      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      final state = (await store.readState())!;
      expect(state.currentSlot?.entryId, 49);
      expect(state.queueLength, 3);
    });

    test('a back promotion wins over a concurrent advance', () async {
      serve(entries(12));
      await engine.prepare();
      await engine.nextArtwork();
      final moved = (await store.readState())!;
      expect(moved.currentSlot?.entryId, 49);
      expect(moved.previousSlot?.entryId, 50);
      // The native bar promoted the previous photo while this run was due: the
      // runtime names it as current and the frame it left as the forward spare.
      await store.runtimeFile.writeAsString(
        '{"generation":${moved.generation},"current":${moved.previous},"next":${moved.current},"refillRequested":true}',
      );

      expect(await engine.syncNow(), GroupedWallpaperSyncResult.baked);

      final state = (await store.readState())!;
      // The adoption is the user's newest intent; this run's own advance must
      // not step straight back to the photo the promotion moved away from.
      expect(state.currentSlot?.entryId, 50);
      expect(state.generation, moved.generation + 1);
    });

    test('adopts a promotion made while the queue was baking', () async {
      serve(entries(12));
      await engine.prepare();
      final first = (await store.readState())!;
      // A missing current frame forces a bake; the renderer promotes the queued
      // neighbour while that bake runs.
      await store.slotPhotoOf(first.currentSlot!)!.delete();
      baker.onBake = () => store.runtimeFile.writeAsString(
        '{"generation":${first.generation},"current":${first.next},"next":-1,"refillRequested":true}',
      );

      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      final state = (await store.readState())!;
      expect(state.currentSlot?.entryId, 49);
      // The promoted photo is the new record and the one it replaced is its
      // neighbour, so the walk stays consistent with what was on screen.
      expect(state.previousSlot?.entryId, 50);
      expect(state.recent.map((entry) => entry.entryId), containsAll([49, 50]));
    });

    test('a runtime pointing at the current slot is not a promotion', () async {
      serve(entries(12));
      await engine.prepare();
      final first = (await store.readState())!;
      await store.runtimeFile.writeAsString('{"generation":${first.generation},"current":${first.current},"next":-1}');

      expect(await engine.prepare(), GroupedWallpaperSyncResult.unchanged);

      expect((await store.readState())!.currentSlot?.entryId, 50);
    });

    test('a stale runtime is ignored', () async {
      serve(entries(12));
      await engine.prepare();
      final first = (await store.readState())!;
      await store.runtimeFile.writeAsString('{"generation":${first.generation - 1},"current":${first.next},"next":-1}');

      expect(await engine.prepare(), GroupedWallpaperSyncResult.unchanged);

      expect((await store.readState())!.currentSlot?.entryId, 50);
    });
  });

  group('displayed slot', () {
    test('describes the slot the engine draws, not the baked current', () async {
      serve(entries(12));
      await engine.prepare();
      final state = (await store.readState())!;
      // The renderer promoted on its own after Dart wrote the state: `current`
      // still names the previous photo, the engine draws `next`.
      platform.displayedSlotValue = state.next;

      final displayed = (await engine.readDisplayedState())!;
      expect(displayed.current, state.next);
      expect(displayed.currentSlot?.entryId, state.nextSlot?.entryId);
      expect(await engine.currentPhotoPath(), store.slotPhotoOf(state.nextSlot!)!.path);
    });

    test('falls back to the baked current when no engine runs', () async {
      serve(entries(12));
      await engine.prepare();
      final state = (await store.readState())!;
      platform.displayedSlotValue = null;

      expect(await engine.currentPhotoPath(), store.slotPhotoOf(state.currentSlot!)!.path);
    });

    test('falls back when the drawn slot was pruned', () async {
      serve(entries(12));
      await engine.prepare();
      final state = (await store.readState())!;
      // The engine kept drawing a slot a reload has since freed: a stale answer
      // beats describing no photo at all.
      platform.displayedSlotValue = 999;

      final displayed = (await engine.readDisplayedState())!;
      expect(displayed.current, state.current);
    });

    test('describes the effect image of the surface on screen', () async {
      baker.distinctEffects = true;
      planStore.plan = GroupedWallpaperPlan(
        group: dcimGroup.copyWith(
          effects: const WallpaperEffectsConfig(
            home: WallpaperEffects(blur: 1),
            lock: WallpaperEffects(blur: 2),
          ),
        ),
      );
      serve(entries(3));
      await engine.prepare();
      final state = (await store.readState())!;
      platform.displayedSlotValue = state.current;
      platform.lockScreenValue = true;

      final frame = (await engine.readDisplayedFrame())!;

      expect(frame.lockScreen, isTrue);
      expect(frame.state.currentSlot, state.currentSlot);
      expect(frame.photoPath, store.slotEffectPhotoOf(state.currentSlot!, lock: true)!.path);
    });

    test("describes the drawn slot's own metadata, not the state at that id", () async {
      serve(entries(12));
      await engine.prepare();
      final state = (await store.readState())!;
      // The renderer draws `current`, but the snapshot it sends is the next
      // slot's, as if a newer bake had recycled the id. The snapshot must win:
      // resolving the id against the state would describe the wrong photo.
      platform.displayedSlotValue = state.current;
      platform.displayedEntryIdValue = state.nextSlot!.entryId;
      platform.displayedUriValue = state.nextSlot!.uri;
      platform.displayedPhotoValue = state.nextSlot!.photo;
      platform.displayedWidthValue = state.nextSlot!.width;
      platform.displayedHeightValue = state.nextSlot!.height;
      platform.displayedGenerationValue = state.generation - 1;

      final displayed = (await engine.readDisplayedState())!;

      expect(displayed.currentSlot?.entryId, state.nextSlot?.entryId);
    });

    test('after a bake, describes the baked current, not the renderer behind it', () async {
      serve(entries(12));
      await engine.prepare();
      final state = (await store.readState())!;
      // The renderer still draws a neighbour and has not adopted this state.
      platform.displayedSlotValue = state.next;
      platform.displayedGenerationValue = state.generation - 1;

      final frame = (await engine.readBakedFrame())!;

      expect(frame.state.current, state.current);
      expect(frame.photoPath, store.slotEffectPhotoOf(state.currentSlot!, lock: false)!.path);
    });

    test('a drawn frame whose file was evicted falls back to the baked current', () async {
      serve(entries(12));
      await engine.prepare();
      final state = (await store.readState())!;
      // The renderer names a slot but its frame is gone from the cache; the page
      // must show the baked current instead of the empty placeholder.
      platform.displayedSlotValue = state.next;
      platform.displayedEntryIdValue = state.nextSlot!.entryId;
      platform.displayedUriValue = state.nextSlot!.uri;
      platform.displayedPhotoValue = 'frames/missing/photo.webp';
      platform.displayedGenerationValue = state.generation;

      final frame = (await engine.readDisplayedFrame())!;

      expect(frame.photoPath, store.slotEffectPhotoOf(state.currentSlot!, lock: false)!.path);
    });
  });

  group('disabled', () {
    test('keeps the frame on screen and records the status', () async {
      serve(entries(3));
      await engine.prepare();
      final frozen = (await store.readState())!;

      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup, disabled: true);
      expect(await engine.prepare(), GroupedWallpaperSyncResult.disabled);

      final state = (await store.readState())!;
      expect(state.status, GroupedWallpaperStatus.disabled);
      expect(state.current, frozen.current);
      expect(state.hasPhoto, isTrue);
      expect(state.generation, frozen.generation + 1);
      expect(baker.bakeCount, 2);
    });

    test('the link reports it is no longer playing', () async {
      await link.setDisabled(true);

      expect(link.isDisabled, isTrue);
      expect(link.isPlaying, isFalse);
      expect(planStore.disabledWrites, [true]);
    });

    test('freezes when the group that was playing disappeared', () async {
      serve(entries(3));
      await engine.prepare();

      // The group was deleted or disabled: normalize leaves no current group.
      planStore.plan = const GroupedWallpaperPlan(group: WallpaperGroup.none);
      expect(await engine.prepare(), GroupedWallpaperSyncResult.disabled);

      expect(planStore.disabledWrites, [true]);
      final state = (await store.readState())!;
      expect(state.status, GroupedWallpaperStatus.disabled);
      expect(state.hasPhoto, isTrue);
      expect(baker.bakeCount, 2);
    });
  });

  test('an empty group records the new group and keeps the frame already on screen', () async {
    serve(entries(2));
    await engine.prepare();
    final before = (await store.readState())!;
    final keptEntry = before.entryId;
    final keptFrame = before.currentSlot!.photo;

    serve(const []);
    planStore.plan = const GroupedWallpaperPlan(
      group: WallpaperGroup(id: 'group.2', number: 2, name: 'B', current: true, updatedAt: 11),
    );

    expect(await engine.prepare(), GroupedWallpaperSyncResult.empty);

    final state = (await store.readState())!;
    // The new group is recorded, so the notification and the page describe the
    // group the user picked...
    expect(state.status, GroupedWallpaperStatus.emptyGroup);
    expect(state.groupId, 'group.2');
    expect(state.groupNumber, 2);
    expect(state.count, 0);
    // ...while the frame on screen is untouched: no placeholder, no cleared files.
    expect(state.current, before.current);
    expect(state.queueLength, before.queueLength);
    expect(state.entryId, keptEntry);
    expect(state.currentSlot!.photo, keptFrame);
    expect(await store.framesDir.exists(), isTrue);
    expect(groupedWallpaperEmptyNotice.isPending, isTrue);
    expect(groupedWallpaperEmptyNotice.groupName, 'DCIM');

    // A retry of the same empty group reports the notice but does not rewrite the
    // state or bump the generation.
    final generation = state.generation;
    expect(await engine.prepare(), GroupedWallpaperSyncResult.empty);
    expect((await store.readState())!.generation, generation);
  });

  test('an empty group rewrites when its config changes', () async {
    serve(entries(2));
    await engine.prepare();
    serve(const []);
    planStore.plan = const GroupedWallpaperPlan(
      group: WallpaperGroup(id: 'group.2', number: 2, name: 'B', current: true, updatedAt: 11),
    );
    await engine.prepare();
    final first = (await store.readState())!;
    expect(first.status, GroupedWallpaperStatus.emptyGroup);

    // Same group, status and count, but the ordering changed: the bar and the
    // renderer read it from the state, so the early return must not skip the write.
    planStore.plan = const GroupedWallpaperPlan(
      group: WallpaperGroup(id: 'group.2', number: 2, name: 'B', current: true, updatedAt: 12),
      ordering: GroupedWallpaperOrdering.inOrder,
    );
    expect(await engine.prepare(), GroupedWallpaperSyncResult.empty);

    final changed = (await store.readState())!;
    expect(changed.ordering, GroupedWallpaperOrdering.inOrder);
    expect(changed.generation, first.generation + 1);
  });

  test('an empty lock range keeps the previous decoy', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(
      group: dcimGroup.copyWith(separateLockRange: true),
      range: homeRange,
      lockRange: lockRange,
    );
    serve(entries(5));
    await engine.prepare();
    final before = (await store.readState())!;
    final decoy = before.lock!;
    expect(store.lockPhotoOf(decoy), isNotNull);

    // Only the lock range becomes empty: the home surface keeps its photo, so the
    // decoy must not be replaced by the placeholder.
    entrySource.lockTotal = 0;
    expect(await engine.prepare(), isNot(GroupedWallpaperSyncResult.failed));

    final state = (await store.readState())!;
    expect(state.lock, decoy);
    expect(state.lockRangeId, before.lockRangeId);
    expect(store.lockPhotoOf(state.lock!), isNotNull);
  });

  test('a split group bakes one decoy frame and records the lock surface', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(
      group: dcimGroup.copyWith(separateLockRange: true),
      range: homeRange,
      lockRange: lockRange,
    );
    serve(entries(5));

    expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

    final state = (await store.readState())!;
    expect(state.version, 7);
    expect(state.lock, isNotNull);
    expect(state.lockRangeId, lockRange.id);
    expect(state.lock!.photo, isNot(state.currentSlot!.photo));
    expect(store.lockPhotoOf(state.lock!), isNotNull);
    // The home queue is untouched: the decoy is not one of its slots.
    expect(state.slots.any((slot) => slot.photo == state.lock!.photo), isFalse);
    expect(historyRecorder.rows.where((row) => row.surface == WallpaperSurface.lock), hasLength(1));
  });

  test('the decoy seeds its new-photo marker from the lock range', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(
      group: dcimGroup.copyWith(separateLockRange: true),
      range: homeRange,
      lockRange: lockRange,
    );
    serve(entries(5));
    // Above every entry id, so the marker and the picked photo cannot coincide.
    entrySource.newest = 70;

    await engine.prepare();

    final state = (await store.readState())!;
    expect(entrySource.markerSeeds, [70, 70]);
    expect(state.newestEntryId, 70);
    expect(state.lock!.newestEntryId, 70);
  });

  test('the decoy re-seeds its marker when its range changes', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final firstLockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(group: dcimGroup.copyWith(separateLockRange: true), range: homeRange, lockRange: firstLockRange);
    serve(entries(5));
    entrySource.newest = 70;
    await engine.prepare();

    entrySource.newest = 80;
    final secondLockRange = VisibleRange(id: 'group.1.lock.2', scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 2);
    planStore.plan = GroupedWallpaperPlan(group: dcimGroup.copyWith(separateLockRange: true), range: homeRange, lockRange: secondLockRange);

    await engine.prepare();

    final state = (await store.readState())!;
    expect(entrySource.markerSeeds, [70, 70, 80]);
    expect(state.lock!.newestEntryId, 80);
  });

  test('the decoy re-seeds a marker left by a build that did not seed it', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(group: dcimGroup.copyWith(separateLockRange: true), range: homeRange, lockRange: lockRange);
    serve(entries(5));
    entrySource.newest = 70;
    await engine.prepare();
    final before = (await store.readState())!;
    final staleLock = GroupedWallpaperLockFrame(
      entryId: before.lock!.entryId,
      uri: before.lock!.uri,
      title: before.lock!.title,
      photo: before.lock!.photo,
      width: before.lock!.width,
      height: before.lock!.height,
      darkness: before.lock!.darkness,
      bakedAt: before.lock!.bakedAt,
      cursor: before.lock!.cursor,
      newestEntryId: 40,
      recent: before.lock!.recent,
      rotationSeed: before.lock!.rotationSeed,
      quarterTurns: before.lock!.quarterTurns,
    );
    await store.writeState(before.copyWith(lock: staleLock));
    entrySource.newest = 80;

    await engine.refill(advance: true);

    final after = (await store.readState())!;
    expect(entrySource.markerSeeds, [70, 70, 80]);
    expect(after.lock!.newestEntryId, 80);
    expect(after.lock!.markerSeeded, isTrue);
  });

  test('a split bake upgrades a v6 state so the native side reads the decoy', () async {
    serve(entries(5));
    await engine.prepare();
    // Simulate an install that just updated: the frame on screen is a v6 file.
    final before = (await store.readState())!;
    await store.writeState(before.copyWith(version: 6));

    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(
      group: dcimGroup.copyWith(separateLockRange: true),
      range: homeRange,
      lockRange: lockRange,
    );

    await engine.prepare();

    final state = (await store.readState())!;
    expect(state.version, GroupedWallpaperState.currentVersion);
    expect(state.lock, isNotNull);
  });

  test('the decoy advances on refill, walks back, and is cleared when joined', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(
      group: dcimGroup.copyWith(separateLockRange: true),
      range: homeRange,
      lockRange: lockRange,
    );
    serve(entries(5));
    await engine.prepare();
    final first = (await store.readState())!.lock!.entryId;

    await engine.refill(advance: true);
    final second = (await store.readState())!.lock!.entryId;
    expect(second, isNot(first));

    await engine.previousLockArtwork();
    expect((await store.readState())!.lock!.entryId, first);

    planStore.plan = GroupedWallpaperPlan(group: dcimGroup, range: homeRange);
    await engine.prepare();
    final joined = (await store.readState())!;
    expect(joined.lock, isNull);
    expect(joined.lockRangeId, isEmpty);
  });

  test('a scheduled refill advances only the surfaces it was given and leaves the cadence to native', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(
      group: dcimGroup.copyWith(separateLockRange: true),
      range: homeRange,
      lockRange: lockRange,
      interval: const WallpaperAdvanceInterval(15 * 60),
    );
    serve(entries(10));
    await engine.prepare();
    final first = (await store.readState())!;
    platform.restartedSeconds.clear();

    await engine.refill(advance: true, advanceLock: false);
    final homeOnly = (await store.readState())!;
    expect(homeOnly.currentSlot!.entryId, isNot(first.currentSlot!.entryId));
    expect(homeOnly.lock!.entryId, first.lock!.entryId);

    await engine.refill(advance: false, advanceLock: true);
    final lockOnly = (await store.readState())!;
    expect(lockOnly.currentSlot!.entryId, homeOnly.currentSlot!.entryId);
    expect(lockOnly.lock!.entryId, isNot(homeOnly.lock!.entryId));

    // The worker re-arms the interval; a second restart from Dart would queue a
    // second advance and make two photos change at the same boundary.
    expect(platform.restartedSeconds, isEmpty);
  });

  test('a home step never changes the lock photo', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(group: dcimGroup.copyWith(separateLockRange: true), range: homeRange, lockRange: lockRange);
    serve(entries(5));
    await engine.prepare();
    final first = (await store.readState())!;
    expect(first.lock, isNotNull);

    // A double tap / the bar's next button changes the desktop photo.
    await engine.nextArtwork();
    final after = (await store.readState())!;
    expect(after.currentSlot!.entryId, isNot(first.currentSlot!.entryId));
    // The decoy only moves with time or from the view page.
    expect(after.lock!.entryId, first.lock!.entryId);

    await engine.nextLockArtwork();
    expect((await store.readState())!.lock!.entryId, isNot(first.lock!.entryId));
  });

  test('previous lock photo skips a record that left the range', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(group: dcimGroup.copyWith(separateLockRange: true), range: homeRange, lockRange: lockRange);
    final all = entries(5);
    serve(all);
    await engine.prepare();
    await engine.refill(advance: true);
    await engine.refill(advance: true);
    final walk = (await store.readState())!.lock!.recent.map((record) => record.entryId).toList();
    expect(walk, hasLength(3));
    final dead = walk[1];

    // The photo left the range (a hidden filter, a locked vault): the walk must
    // step over it instead of returning on it and leaving "previous" a no-op.
    serve(all.where((entry) => entry.id != dead).toList());

    expect(await engine.previousLockArtwork(), GroupedWallpaperSyncResult.baked);
    expect((await store.readState())!.lock!.entryId, walk[2]);
  });

  test('previous lock photo trims records that can no longer be shown', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(group: dcimGroup.copyWith(separateLockRange: true), range: homeRange, lockRange: lockRange);
    final all = entries(5);
    serve(all);
    await engine.prepare();
    await engine.refill(advance: true);
    final walk = (await store.readState())!.lock!.recent.map((record) => record.entryId).toList();
    expect(walk, hasLength(2));
    final dead = walk[1];

    serve(all.where((entry) => entry.id != dead).toList());
    expect(await engine.previousLockArtwork(), GroupedWallpaperSyncResult.unchanged);

    // Nothing older can be shown, so the dead record leaves the walk: the view
    // page greys "previous" instead of offering a step that does nothing.
    final lock = (await store.readState())!.lock!;
    expect(lock.entryId, walk[0]);
    expect(lock.recent.map((record) => record.entryId), [walk[0]]);
  });

  test('the lock walk forgets records from the group that was left', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(group: dcimGroup.copyWith(separateLockRange: true), range: homeRange, lockRange: lockRange);
    serve(entries(5));
    await engine.prepare();
    await engine.refill(advance: true);
    expect((await store.readState())!.lock!.recent, hasLength(2));

    const other = WallpaperGroup(id: 'group.2', number: 2, name: 'B', current: true, updatedAt: 20);
    planStore.plan = GroupedWallpaperPlan(
      group: other.copyWith(separateLockRange: true),
      range: VisibleRange(id: wallpaperGroupRangeId('group.2'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.2', updatedAt: 2),
      lockRange: VisibleRange(id: wallpaperGroupLockRangeId('group.2'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.2'), updatedAt: 2),
    );
    await engine.prepare();

    final lock = (await store.readState())!.lock!;
    // A record of another group can never be resolved by this range, so keeping
    // it would only make "previous" a dead button.
    expect(lock.recent.every((record) => record.groupId == 'group.2'), isTrue);
  });

  test('a locked range keeps rotating', () async {
    serve(entries(12));
    await engine.prepare();
    final before = (await store.readState())!;

    planStore.plan = GroupedWallpaperPlan(
      group: dcimGroup,
      range: VisibleRange(id: 'group.1.range', scope: VisibleRangeScope.wallpaper, ownerId: dcimGroup.id, locked: true),
    );
    expect(await engine.nextArtwork(), GroupedWallpaperSyncResult.baked);

    final state = (await store.readState())!;
    // The lock protects editing, not the photos: the wallpaper follows the group
    // and keeps writing the regular ready status.
    expect(state.status, GroupedWallpaperStatus.ready);
    expect(state.currentSlot?.entryId, isNot(before.currentSlot?.entryId));
    expect(state.hasPhoto, isTrue);
  });

  test('a locked range with no frame bakes normally', () async {
    serve(entries(3));
    planStore.plan = GroupedWallpaperPlan(
      group: dcimGroup,
      range: VisibleRange(id: 'group.1.range', scope: VisibleRangeScope.wallpaper, ownerId: dcimGroup.id, locked: true),
    );

    expect(await engine.syncNow(), GroupedWallpaperSyncResult.baked);

    final state = (await store.readState())!;
    expect(state.status, GroupedWallpaperStatus.ready);
    expect(state.hasPhoto, isTrue);
    expect(state.groupId, dcimGroup.id);
    expect(baker.bakeCount, greaterThan(0));
  });

  test('a bake failure while filling the queue keeps the frame and the queue', () async {
    serve(entries(12));
    await engine.prepare();
    baker.error = const GroupedWallpaperBakeException('decode failed');

    expect(await engine.syncNow(), GroupedWallpaperSyncResult.baked);

    final state = (await store.readState())!;
    expect(state.currentSlot?.entryId, 49);
    // The freed slot stays empty rather than showing a broken photo.
    expect(state.next, -1);
  });

  test('a bake failure on the first frame clears the photos and shows the placeholder', () async {
    serve(entries(4));
    baker.error = const GroupedWallpaperBakeException('decode failed');

    expect(await engine.prepare(), GroupedWallpaperSyncResult.failed);

    final state = (await store.readState())!;
    expect(state.status, GroupedWallpaperStatus.unavailable);
    expect(state.hasPhoto, isFalse);
    expect(await store.framesDir.exists(), isFalse);
    expect(state.groupId, dcimGroup.id);
  });

  test('a plan read failure keeps the frame already on screen and reports once', () async {
    serve(entries(2));
    await engine.prepare();
    final before = (await store.readState())!;
    final keptEntry = before.entryId;
    final keptFrame = before.currentSlot!.photo;
    planStore.error = StateError('database is gone');

    expect(await engine.syncNow(), GroupedWallpaperSyncResult.failed);

    final state = (await store.readState())!;
    expect(state.status, GroupedWallpaperStatus.unavailable);
    expect(state.current, before.current);
    expect(state.entryId, keptEntry);
    expect(state.currentSlot!.photo, keptFrame);
    expect(groupedWallpaperEmptyNotice.isPending, isTrue);
    expect(groupedWallpaperEmptyNotice.isFailure, isTrue);

    // A repeated failed sync does not rewrite the state or re-report the notice.
    final generation = state.generation;
    expect(await engine.syncNow(), GroupedWallpaperSyncResult.failed);
    expect((await store.readState())!.generation, generation);
    expect(groupedWallpaperEmptyNotice.isPending, isTrue);
  });

  test('a reload failure after the write does not rewind the queue', () async {
    serve(entries(12));
    await engine.prepare();
    final before = (await store.readState())!;
    var thrown = false;
    platform.onReload = () {
      if (thrown) return;
      thrown = true;
      throw StateError('renderer reload failed');
    };

    expect(await engine.syncNow(), GroupedWallpaperSyncResult.failed);

    final state = (await store.readState())!;
    // The bake landed before the reload failed: the state on disk is the newer
    // one, and the failure path must not write the pre-run snapshot over it.
    expect(state.currentSlot?.entryId, 49);
    expect(state.status, GroupedWallpaperStatus.ready);
    expect(state.generation, before.generation + 1);
  });

  test('concurrent runs are serialized instead of writing at the same time', () async {
    serve(entries(4));

    final results = await Future.wait([engine.prepare(), engine.syncNow()]);

    expect(results, [GroupedWallpaperSyncResult.baked, GroupedWallpaperSyncResult.baked]);
    // The last write wins, and the queue never leaves two runs overlapping.
    expect((await store.readState())!.hasPhoto, isTrue);
  });

  test('the service request runs a prepare', () async {
    serve(entries(2, first: 3));
    final reloaded = Completer<void>();
    platform.onReload = () {
      if (!reloaded.isCompleted) reloaded.complete();
    };

    platform.syncHandler!();
    await reloaded.future;

    expect((await store.readState())!.hasPhoto, isTrue);
  });

  test('a group with a missing file skips it instead of baking a broken photo', () async {
    serve([entry(3).copyWith(path: '/gone/3.jpg'), entry(1)]);

    await engine.prepare();

    final state = (await store.readState())!;
    expect(state.currentSlot?.entryId, 1);
  });

  test('turning the notification off reaches the state and refreshes the bar', () async {
    serve(entries(12));
    await engine.prepare();
    final bakes = baker.bakeCount;

    await engine.setNotification(false);

    expect((await store.readState())!.notification, isFalse);
    expect((await store.readState())!.notificationSurfaces, isEmpty);
    expect(planStore.notificationSurfacesWrites, [<GroupedWallpaperNotificationSurface>{}]);
    expect(platform.notificationRefreshes, 1);
    // The frame on screen does not change, so nothing is re-baked.
    expect(baker.bakeCount, bakes);

    await engine.setNotification(true);

    expect((await store.readState())!.notification, isTrue);
    expect((await store.readState())!.notificationSurfaces, GroupedWallpaperNotificationSurface.all);
    expect(platform.notificationRefreshes, 2);
  });

  test('a bake keeps the notification switch of the plan', () async {
    serve(entries(12));
    planStore.plan = const GroupedWallpaperPlan(group: dcimGroup, notificationSurfaces: {});

    await engine.prepare();

    expect((await store.readState())!.notification, isFalse);
  });

  test('the notification button set reaches the state and refreshes the bar', () async {
    serve(entries(12));
    await engine.prepare();
    final bakes = baker.bakeCount;

    await engine.setNotificationActions(GroupedWallpaperNotificationActions.group);

    expect((await store.readState())!.notificationActions, GroupedWallpaperNotificationActions.group);
    expect(planStore.notificationActionsWrites, [GroupedWallpaperNotificationActions.group]);
    expect(platform.notificationRefreshes, 1);
    // Only the bar changes, so the frame on screen is not re-baked.
    expect(baker.bakeCount, bakes);
  });

  test('a bake keeps the notification button set of the plan', () async {
    serve(entries(12));
    planStore.plan = const GroupedWallpaperPlan(group: dcimGroup, notificationActions: GroupedWallpaperNotificationActions.group);

    await engine.prepare();

    expect((await store.readState())!.notificationActions, GroupedWallpaperNotificationActions.group);
  });

  test('a promotion swaps the queued neighbour and refills in the background', () async {
    serve(entries(12));
    await engine.prepare();
    final first = (await store.readState())!;
    platform.promotable = true;
    // The renderer records the promotion in runtime.json synchronously.
    platform.onPromote = () => store.runtimeFile.writeAsString(
      '{"generation":${first.generation},"current":${first.next},"next":-1,"refillRequested":true}',
    );

    expect(await engine.promotePhoto(previous: false), isTrue);
    // Drains the refill the promotion schedules, then reads what it settled.
    await engine.prepare();

    final state = (await store.readState())!;
    expect(platform.promotions, [false]);
    expect(state.currentSlot?.entryId, first.nextSlot?.entryId);
    // An explicit step restarts the countdown, exactly like the baked path.
    expect(platform.restartedSeconds, isNotEmpty);
  });

  test('a promotion is described before the refill', () async {
    serve(entries(12));
    await engine.prepare();
    final first = (await store.readState())!;
    platform.promotable = true;
    platform.onPromote = () => store.runtimeFile.writeAsString(
      '{"generation":${first.generation},"current":${first.next},"next":-1,"refillRequested":true}',
    );
    // The renderer draws the neighbour and reports it in the same snapshot.
    platform.displayedSlotValue = first.next;
    platform.displayedEntryIdValue = first.nextSlot!.entryId;
    platform.displayedUriValue = first.nextSlot!.uri;
    platform.displayedPhotoValue = first.nextSlot!.photo;
    platform.displayedGenerationValue = first.generation;

    expect(await engine.promotePhoto(previous: false), isTrue);
    final displayed = (await engine.readDisplayedState())!;

    // The page can name the photo at once: it does not wait for the refill.
    expect(displayed.currentSlot?.entryId, first.nextSlot?.entryId);
    // Drains the refill the promotion schedules: a bake still writing into the
    // temp root makes the tearDown's directory delete flaky on a Windows host.
    await engine.prepare();
  });

  test('a promotion the renderer refuses leaves the frame alone', () async {
    serve(entries(12));
    await engine.prepare();
    platform.promotable = false;
    final restarts = platform.restartedSeconds.length;

    expect(await engine.promotePhoto(previous: true), isFalse);

    expect(platform.promotions, [true]);
    expect(platform.restartedSeconds.length, restarts);
  });

  test('switching group makes the new group current and re-bakes', () async {
    serve(entries(12));
    await engine.prepare();
    const nextGroup = WallpaperGroup(id: 'group.2', number: 2, name: '@wallpaperGroupDefaultPictures', current: true, updatedAt: 20);
    planStore.switched = const GroupedWallpaperPlan(group: nextGroup);

    expect(await engine.switchGroup(1), GroupedWallpaperSyncResult.baked);

    final state = (await store.readState())!;
    expect(state.groupId, 'group.2');
    expect(state.status, GroupedWallpaperStatus.ready);
    // The new group's queue is built from scratch, so its ids collide with the
    // old frame's; the renderer must honor this state's current (R1d).
    expect(state.navigated, isTrue);
    expect(planStore.switchDeltas, [1]);
  });

  test('switching to a locked group still displays it', () async {
    serve(entries(4));
    await engine.prepare();
    const nextGroup = WallpaperGroup(id: 'group.2', number: 2, name: '@wallpaperGroupDefaultPictures', current: true, updatedAt: 20);
    planStore.switched = const GroupedWallpaperPlan(
      group: nextGroup,
      range: VisibleRange(id: 'group.2.range', scope: VisibleRangeScope.wallpaper, ownerId: 'group.2', locked: true),
    );

    expect(await engine.switchGroup(1), GroupedWallpaperSyncResult.baked);

    final state = (await store.readState())!;
    expect(state.groupId, 'group.2');
    expect(state.status, GroupedWallpaperStatus.ready);
    expect(state.hasPhoto, isTrue);
  });

  test('previous photo steps back and keeps the frame it replaced', () async {
    serve(entries(12));
    await engine.prepare();
    // One forward step: 50 → 49, so 50 is the recorded photo before it.
    await engine.syncNow();
    final advanced = (await store.readState())!;
    expect(advanced.currentSlot?.entryId, 49);
    expect(advanced.previousSlot?.entryId, 50);
    final bakes = baker.bakeCount;

    expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.baked);

    final state = (await store.readState())!;
    expect(state.currentSlot?.entryId, 50);
    expect(state.rewind.map((entry) => entry.entryId), [49, 50]);
    expect(state.rewindCursor, 1);
    expect(state.navigated, isTrue);
    // The step itself is a swap, but the refill bakes a new `next`: a forward
    // step follows the ordering and never points back at the record it left.
    expect(baker.bakeCount, greaterThan(bakes));
    expect(state.nextSlot?.entryId, isNot(49));
    expect(state.nextSlot, isNotNull);
    for (final slot in state.slots) {
      expect(store.slotPhotoOf(slot)?.existsSync(), isTrue);
    }
  });

  test('previous photo walks the whole stack instead of bouncing', () async {
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow(); // 50 → 49
    await engine.syncNow(); // 49 → 48

    expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.baked);
    var state = (await store.readState())!;
    expect(state.currentSlot?.entryId, 49);
    expect(state.rewindCursor, 1);
    expect(state.canGoPrevious, isTrue);

    expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.baked);
    state = (await store.readState())!;
    expect(state.currentSlot?.entryId, 50);
    expect(state.rewindCursor, 2);
    // Only three photos were shown: the walk stops at the oldest one.
    expect(state.canGoPrevious, isFalse);
    expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.unchanged);
  });

  test('next while rewound creates a new photo instead of replaying history', () async {
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow(); // 50 → 49
    await engine.syncNow(); // 49 → 48
    await engine.previousArtwork(); // 48 → 49
    await engine.previousArtwork(); // 49 → 50
    expect((await store.readState())!.rewindCursor, 2);

    expect(await engine.nextArtwork(), GroupedWallpaperSyncResult.baked);
    final state = (await store.readState())!;
    expect(state.currentSlot?.entryId, isNot(anyOf(48, 49, 50)));
    expect(state.rewindCursor, 0);
    expect(state.navigated, isTrue);
    expect(state.rewind.first.entryId, state.entryId);
    // The photo that was on screen stays in the usage records, not as `next`.
    expect(state.rewind.map((entry) => entry.entryId), contains(50));
  });

  test('previous photo restarts the auto-advance timer', () async {
    planStore.plan = const GroupedWallpaperPlan(group: dcimGroup, interval: WallpaperAdvanceInterval(15 * 60));
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow();
    platform.restartedSeconds.clear();

    await engine.previousArtwork();

    expect(platform.restartedSeconds, [const WallpaperAdvanceInterval(15 * 60).seconds]);
  });

  test('previous photo without history is a no-op', () async {
    serve(entries(12));
    await engine.prepare();
    final before = (await store.readState())!;

    expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.unchanged);

    final after = (await store.readState())!;
    expect(after.generation, before.generation);
    expect(after.current, before.current);
  });

  test('next photo advances the queue', () async {
    serve(entries(12));
    await engine.prepare();
    expect((await store.readState())!.currentSlot?.entryId, 50);

    expect(await engine.nextArtwork(), GroupedWallpaperSyncResult.baked);

    final state = (await store.readState())!;
    expect(state.currentSlot?.entryId, 49);
    expect(state.recent.map((entry) => entry.entryId), [49, 50]);
  });

  test('a step bumps the generation once', () async {
    serve(entries(12));
    await engine.prepare();
    final before = (await store.readState())!;

    expect(await engine.nextArtwork(), GroupedWallpaperSyncResult.baked);

    final after = (await store.readState())!;
    expect(after.generation, before.generation + 1);
  });

  test('previous photo skips a photo that left the media set', () async {
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow();
    // The recorded photo (50) is now hidden, e.g. by a locked vault.
    entrySource.entries = entries(12).where((entry) => entry.id != 50).toList();

    expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.unchanged);

    final state = (await store.readState())!;
    expect(state.currentSlot?.entryId, 49);
    // The dead record is dropped, so the bar stops offering it.
    expect(state.canGoPrevious, isFalse);
  });

  test('the history limit caps how far previous walks', () async {
    planStore.plan = const GroupedWallpaperPlan(group: dcimGroup, historyLimit: 2);
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow();
    await engine.syncNow();

    // The stack keeps the two most recent photos, so only one step is possible.
    expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.baked);
    expect((await store.readState())!.canGoPrevious, isFalse);
    expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.unchanged);
  });

  test('lowering the history limit clears the baked previous step', () async {
    planStore.plan = const GroupedWallpaperPlan(group: dcimGroup, historyLimit: 5);
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow();
    await engine.syncNow();
    expect((await store.readState())!.canGoPrevious, isTrue);

    await engine.setHistoryLimit(1);

    final state = (await store.readState())!;
    expect(state.historyLimit, 1);
    expect(state.previous, -1, reason: 'the baked neighbour is outside the new window');
    expect(state.canGoPrevious, isFalse);
    expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.unchanged);
  });

  test('clearRewind keeps the current photo as the only anchor', () async {
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow();

    await engine.clearRewind();

    final state = (await store.readState())!;
    expect(state.rewind.map((entry) => entry.entryId), [state.entryId]);
    expect(state.rewindCursor, 0);
    expect(state.canGoPrevious, isFalse);
  });

  test('clearRewind trims the lock walk too', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(group: dcimGroup.copyWith(separateLockRange: true), range: homeRange, lockRange: lockRange);
    serve(entries(5));
    await engine.prepare();
    await engine.refill(advance: true);
    expect((await store.readState())!.lock!.recent, hasLength(2));

    await engine.clearRewind();

    final lock = (await store.readState())!.lock!;
    expect(lock.recent.map((record) => record.entryId), [lock.entryId]);
  });

  test('pruning a deleted record keeps the current photo as the anchor', () async {
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow();
    await engine.syncNow();
    final before = (await store.readState())!;
    final current = before.entryId!;
    final removed = before.rewind[1].entryId;
    expect(before.rewind, hasLength(3));

    await engine.pruneHistory([(entryId: removed, groupId: dcimGroup.id, surface: WallpaperSurface.home)]);

    final after = (await store.readState())!;
    expect(after.rewind.map((record) => record.entryId), isNot(contains(removed)));
    expect(after.rewind.first.entryId, current);
    expect(after.rewindCursor, 0);
    expect(after.generation, before.generation + 1);
    expect(platform.reloadCount, greaterThan(0));
  });

  test('pruning history records ignores another group', () async {
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow();
    final before = (await store.readState())!;

    await engine.pruneHistory([(entryId: before.rewind.first.entryId, groupId: 'group.2', surface: WallpaperSurface.home)]);

    expect(await store.readState(), before);
  });

  test('pruning a record the walk does not hold writes nothing', () async {
    serve(entries(12));
    await engine.prepare();
    final before = (await store.readState())!;
    final reloads = platform.reloadCount;

    await engine.pruneHistory([(entryId: 999, groupId: dcimGroup.id, surface: WallpaperSurface.home)]);

    expect((await store.readState())!.generation, before.generation);
    expect(platform.reloadCount, reloads);
  });

  test('pruning lock records trims the lock walk', () async {
    final homeRange = VisibleRange(id: wallpaperGroupRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: 'group.1', updatedAt: 1);
    final lockRange = VisibleRange(id: wallpaperGroupLockRangeId('group.1'), scope: VisibleRangeScope.wallpaper, ownerId: wallpaperGroupLockOwnerId('group.1'), updatedAt: 1);
    planStore.plan = GroupedWallpaperPlan(group: dcimGroup.copyWith(separateLockRange: true), range: homeRange, lockRange: lockRange);
    serve(entries(5));
    await engine.prepare();
    await engine.refill(advance: true);
    final lock = (await store.readState())!.lock!;
    expect(lock.recent.length, greaterThan(1));
    final removed = lock.recent[1].entryId;

    await engine.pruneHistory([(entryId: removed, groupId: dcimGroup.id, surface: WallpaperSurface.lock)]);

    final after = (await store.readState())!.lock!;
    expect(after.recent.map((record) => record.entryId), isNot(contains(removed)));
    expect(after.entryId, lock.entryId);
  });

  test('showEntry records the given photo as a new forward step', () async {
    serve(entries(12));
    await engine.prepare();
    final before = (await store.readState())!;

    expect(await engine.showEntry(45), GroupedWallpaperSyncResult.baked);

    final state = (await store.readState())!;
    expect(state.currentSlot?.entryId, 45);
    expect(state.previousSlot?.entryId, before.entryId);
    expect(state.rewindCursor, 0);
    expect(state.rewind.first.entryId, 45);
    expect(state.nextSlot, isNotNull);
    expect(historyRecorder.rows.map((row) => row.entryId), contains(45));
  });

  test('showEntry refuses a photo outside the group', () async {
    serve(entries(12));
    await engine.prepare();

    expect(await engine.showEntry(1), GroupedWallpaperSyncResult.unchanged);
  });

  test('a native forward promotion records a new photo', () async {
    serve(entries(12));
    await engine.prepare();
    await engine.syncNow();
    await engine.previousArtwork();
    final rewound = (await store.readState())!;
    expect(rewound.rewindCursor, 1);
    // The renderer promoted the queued neighbour on a double tap. That neighbour
    // is a fresh pick, not the newer usage record.
    await store.runtimeFile.writeAsString(
      '{"generation":${rewound.generation},"current":${rewound.next},"next":-1,"refillRequested":true}',
    );

    expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

    final state = (await store.readState())!;
    expect(state.currentSlot?.entryId, rewound.nextSlot?.entryId);
    expect(state.rewindCursor, 0);
    expect(state.rewind.first.entryId, state.entryId);
    expect(state.rewind.map((entry) => entry.entryId), contains(rewound.entryId));
  });

  test('a bake records the group-switch lock in the state', () async {
    groupSwitchLocked = true;
    serve(entries(2));

    await engine.prepare();

    expect((await store.readState())!.switchLocked, isTrue);
  });

  test('refreshLock records the group-switch lock without baking', () async {
    serve(entries(12));
    await engine.prepare();
    final before = (await store.readState())!;
    final bakes = baker.bakeCount;
    expect(before.switchLocked, isFalse);

    groupSwitchLocked = true;
    await engine.refreshLock();

    final after = (await store.readState())!;
    expect(after.switchLocked, isTrue);
    expect(after.entryId, before.entryId);
    expect(baker.bakeCount, bakes);
    expect(platform.notificationRefreshes, greaterThan(0));

    // The same value writes nothing more.
    final generation = after.generation;
    await engine.refreshLock();
    expect((await store.readState())!.generation, generation);
  });

  test('a locked group switch refuses the notification command', () async {
    serve(entries(2));
    await engine.prepare();
    groupSwitchLocked = true;

    await engine.handleCommand('nextGroup');
    await engine.handleCommand('previousGroup');

    expect(planStore.switchDeltas, isEmpty);

    groupSwitchLocked = false;
    await engine.handleCommand('nextGroup');
    expect(planStore.switchDeltas, [1]);
  });

  test('a confirmed group command applies the selected target once', () async {
    serve(entries(2));
    await engine.prepare();
    const target = WallpaperGroup(id: 'group.2', number: 2, name: 'Pictures', current: true, updatedAt: 20);
    planStore.switchedTo = const GroupedWallpaperPlan(group: target);

    await engine.handleCommand('switchGroupTo:${target.id}');

    expect(planStore.switchTargets, [target.id]);
    expect((await store.readState())!.groupId, target.id);
  });

  test('a confirmed group command is refused while the switch lock is on', () async {
    serve(entries(2));
    await engine.prepare();
    groupSwitchLocked = true;
    planStore.switchedTo = const GroupedWallpaperPlan(group: dcimGroup);

    await engine.handleCommand('switchGroupTo:${dcimGroup.id}');

    expect(planStore.switchTargets, isEmpty);
  });

  test('an unknown notification command is ignored', () async {
    serve(entries(2));
    await engine.prepare();

    await engine.handleCommand('deleteEverything');

    expect((await store.readState())!.hasPhoto, isTrue);
  });

  test('attach wires the notification command handler', () {
    expect(platform.commandHandler, isNotNull);
  });

  group('auto-advance', () {
    test('prepare applies the current group interval to the scheduler', () async {
      serve(entries(12));
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup, interval: WallpaperAdvanceInterval(15 * 60));

      await engine.prepare();

      expect(platform.scheduledSeconds.last, const WallpaperAdvanceInterval(15 * 60).seconds);
    });

    test('refreshSchedule re-applies an edited interval without baking', () async {
      serve(entries(12));
      await engine.prepare();
      final bakeCount = baker.bakeCount;
      planStore.plan = const GroupedWallpaperPlan(group: dcimGroup, interval: WallpaperAdvanceInterval(6 * 60 * 60));

      await engine.refreshSchedule();

      expect(platform.scheduledSeconds.last, const WallpaperAdvanceInterval(6 * 60 * 60).seconds);
      expect(baker.bakeCount, bakeCount);
    });
  });

  group('history', () {
    test('records the photo on screen, not the prefetched ones', () async {
      serve(entries(12));

      await engine.prepare();

      expect(historyRecorder.rows.map((row) => row.entryId), [50]);
      final row = historyRecorder.rows.single;
      expect(row.groupId, dcimGroup.id);
      expect(row.groupName, dcimGroup.name);
      expect(row.groupNumber, dcimGroup.number);
      expect(row.usedAt, 1234);
      expect(historyRecorder.limit, GroupedWallpaperHistoryLimit.defaultLimit);
    });

    test('a repeat prepare and a layout re-bake add no row', () async {
      serve(entries(12));
      await engine.prepare();
      expect(await engine.prepare(), GroupedWallpaperSyncResult.unchanged);
      platform.size = const Size(1000, 2000);
      expect(await engine.prepare(), GroupedWallpaperSyncResult.baked);

      expect(historyRecorder.rows, hasLength(1));
    });

    test('advancing records the photo it moves to', () async {
      serve(entries(12));
      await engine.prepare();

      expect(await engine.syncNow(), GroupedWallpaperSyncResult.baked);

      expect(historyRecorder.rows.map((row) => row.entryId), [50, 49]);
    });

    test('previous reuses a record instead of writing a new one', () async {
      serve(entries(12));
      await engine.prepare();
      await engine.syncNow();

      expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.baked);

      // Browsing is not "using" a photo again: rewriting `usedAt` would reorder
      // the very history the walk is based on.
      expect(historyRecorder.rows.map((row) => row.entryId), [50, 49]);
    });

    test('a zero limit records nothing and makes previous inert', () async {
      planStore.plan = const GroupedWallpaperPlan(group: noScrollGroup, historyLimit: 0);
      serve(entries(12));

      await engine.prepare();
      expect(historyRecorder.rows, isEmpty);
      expect(await engine.syncNow(), GroupedWallpaperSyncResult.baked);
      expect(historyRecorder.rows, isEmpty);
      // The queue still advances: only the history is off.
      expect((await store.readState())!.currentSlot?.entryId, 49);

      expect(await engine.previousArtwork(), GroupedWallpaperSyncResult.unchanged);
      expect((await store.readState())!.currentSlot?.entryId, 49);
    });

    test('setHistoryLimit writes the plan and the state without pruning', () async {
      serve(entries(12));
      await engine.prepare();
      final refreshes = platform.notificationRefreshes;

      await engine.setHistoryLimit(5);

      expect(planStore.historyLimitWrites, [5]);
      expect((await store.readState())!.historyLimit, 5);
      expect(platform.notificationRefreshes, greaterThan(refreshes));
      // The frame on screen is untouched: only the limit changed.
      expect(platform.reloadCount, 1);
    });

    test('setTransition writes the plan and the state and reloads', () async {
      serve(entries(12));
      await engine.prepare();
      final reloads = platform.reloadCount;
      final generation = (await store.readState())!.generation;

      await engine.setTransition(GroupedWallpaperTransition.long);

      expect(planStore.transitionWrites, [GroupedWallpaperTransition.long]);
      final persisted = (await store.readState())!;
      expect(persisted.transitionMs, GroupedWallpaperTransition.long.durationMs);
      // Same generation: the renderer must not move the frame on screen just
      // because the animation changed.
      expect(persisted.generation, generation);
      expect(platform.reloadCount, reloads + 1);
    });

    test('setFrameRetention writes the plan and the state and reloads', () async {
      serve(entries(12));
      await engine.prepare();
      final reloads = platform.reloadCount;
      final generation = (await store.readState())!.generation;

      await engine.setFrameRetention(GroupedWallpaperFrameRetention.displayed);

      expect(planStore.frameRetentionWrites, [GroupedWallpaperFrameRetention.displayed]);
      final persisted = (await store.readState())!;
      expect(persisted.frameRetention, GroupedWallpaperFrameRetention.displayed);
      // Same generation: capping the resident frames must not move the photo.
      expect(persisted.generation, generation);
      expect(platform.reloadCount, reloads + 1);
    });
  });

  group('prewarm', () {
    late GroupedWallpaperEngine warming;

    /// The prewarm runs after the step that scheduled it, on the engine's own
    /// queue; draining that queue means another run, so the test waits instead.
    Future<void> waitForBake(int count) async {
      for (var i = 0; i < 200 && baker.bakeCount < count; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    /// The engine serializes its runs, so a no-op run waits for the prewarm to
    /// finish writing (and closing its file).
    Future<void> drain() => warming.setHistoryLimit(GroupedWallpaperHistoryLimit.defaultLimit);

    setUp(() async {
      warming = GroupedWallpaperEngine(
        platform: platform,
        frameBaker: SkiaFrameBaker(baker),
        planStore: planStore,
        entrySource: entrySource,
        nameResolver: (group) => 'DCIM',
        link: link,
        history: historyRecorder,
        targetSize: () async => platform.size,
        now: () => 1234,
        groupSwitchLocked: () => groupSwitchLocked,
      );
      await warming.attach();
    });

    tearDown(() => warming.detach());

    test('bakes the next step ahead without touching the history', () async {
      serve(entries(12));
      await warming.prepare();
      final bakes = baker.bakeCount;
      final stateBefore = await store.stateFile.readAsString();

      await waitForBake(bakes + 1);

      expect(baker.bakeCount, bakes + 1);
      // Nothing was committed: `state.json` is byte-identical, so the cursor, the
      // rewind stack and the queue are exactly what the step wrote.
      expect(await store.stateFile.readAsString(), stateBefore);
      await drain();
    });

    test('the prewarmed frame survives the cache eviction', () async {
      serve(entries(12));
      await warming.prepare();
      final bakes = baker.bakeCount;
      await waitForBake(bakes + 1);
      await drain();
      final prewarmed = await prewarmedPhoto(store, baker.lastEntry!.id);
      expect(prewarmed, isNotNull, reason: 'the prewarm must write a cached frame');

      // Frames no queue references, so a small cache has to drop them.
      for (var entryId = 200; entryId < 210; entryId++) {
        await store.writeFramePhoto(entryId, 'old', Uint8List.fromList([1]));
      }
      await warming.setHistoryLimit(1);

      expect(await prewarmed!.exists(), isTrue, reason: 'the eviction must keep the frame it baked ahead');
    });
  });
}

/// The cached photo the prewarm wrote for [entryId], if any.
Future<File?> prewarmedPhoto(GroupedWallpaperStateStore store, int entryId) async {
  final dir = Directory('${store.framesDir.path}/$entryId');
  if (!await dir.exists()) return null;
  await for (final entity in dir.list()) {
    if (entity is! Directory) continue;
    final photo = File('${entity.path}/${GroupedWallpaperStateStore.framePhotoFileName}');
    if (await photo.exists()) return photo;
  }
  return null;
}

class _FakeHistoryRecorder implements GroupedWallpaperHistoryRecorder {
  final List<GroupedWallpaperHistoryEntry> rows = [];

  @override
  Future<void> record({
    required int entryId,
    required String groupId,
    required String groupName,
    required int groupNumber,
    required int usedAt,
    required int limit,
    required WallpaperSurface surface,
  }) async {
    rows.add(
      GroupedWallpaperHistoryEntry(
        entryId: entryId,
        groupId: groupId,
        groupName: groupName,
        groupNumber: groupNumber,
        surface: surface,
        usedAt: usedAt,
      ),
    );
    this.limit = limit;
  }

  /// The last limit the engine asked to record with.
  int? limit;
}

class _FakePlatform implements GroupedWallpaperPlatform {
  final String? root;
  bool active = true;
  Size size = const Size(100, 200);
  double? scrollStepValue;
  int reloadCount = 0;
  bool chooserOpened = false;
  final List<int> scheduledSeconds = [];
  void Function()? syncHandler;
  void Function(String command)? commandHandler;
  VoidCallback? onReload;

  new(this.root);

  @override
  Future<bool> isActive() async => active;

  /// Whether the bound service is alive; false mirrors a reboot crash that
  /// kept the component bound.
  bool running = true;

  @override
  Future<bool> isRunning() async => running;

  /// The capability the platform answers with; the engine reads it on every
  /// bake to decide how wide the frame should be.
  WallpaperHost host = WallpaperHost.none;
  int? scrollSpan;
  bool scrollOffsetMoved = false;
  int capabilityReads = 0;

  @override
  Future<WallpaperCapability> capability() async {
    capabilityReads++;
    return WallpaperCapability(
      host: host,
      launcherPackage: 'com.example.launcher',
      deviceModel: 'Test Model',
      scrollSpan: scrollSpan,
      scrollStep: scrollStepValue,
      scrollOffsetMoved: scrollOffsetMoved,
    );
  }

  @override
  Future<bool> restoreOffer() async => offer;

  bool offer = false;

  @override
  Future<GroupedWallpaperRestoreReason> restoreReason() async => offer ? GroupedWallpaperRestoreReason.stopped : GroupedWallpaperRestoreReason.none;

  @override
  Future<String?> stateRoot() async => root;

  /// The device-protected directory of the pre-unlock snapshot; the tests keep
  /// it beside the state root so a bake can be checked.
  String? bootRootValue;

  @override
  Future<String?> bootRoot() async => bootRootValue;

  @override
  Future<Size?> wallpaperSize() async => size;

  /// The slot the "engine" is drawing; null mirrors "no engine".
  int? displayedSlotValue;

  /// The surface that engine draws; the lock effect applies when true.
  bool lockScreenValue = false;

  /// The surface the engine reports; a split group's decoy reports lock.
  WallpaperSurface surfaceValue = WallpaperSurface.home;

  /// The renderer's generation. A snapshot that names a slot from another
  /// generation must still win over the on-disk state (`C1`).
  int displayedGenerationValue = -1;

  /// The drawn slot's metadata; `entryId < 0` mirrors an older native build
  /// that only sent the id.
  int displayedEntryIdValue = -1;
  String displayedUriValue = '';
  String displayedTitleValue = '';
  String displayedPhotoValue = '';
  String displayedEffectHomeValue = '';
  String displayedEffectLockValue = '';
  int displayedWidthValue = 0;
  int displayedHeightValue = 0;
  int displayedQuarterTurnsValue = 0;

  /// The lock screen's owner, as the platform would report it.
  GroupedWallpaperLockSurfaceStatus lockSurface = GroupedWallpaperLockSurfaceStatus.unknown;

  @override
  Future<GroupedDisplayedSlot?> displayedSlot() async => displayedSlotValue == null
      ? null
      : GroupedDisplayedSlot(
          slot: displayedSlotValue!,
          lock: lockScreenValue,
          surface: surfaceValue,
          generation: displayedGenerationValue,
          entryId: displayedEntryIdValue,
          uri: displayedUriValue,
          title: displayedTitleValue,
          photo: displayedPhotoValue,
          effectHome: displayedEffectHomeValue,
          effectLock: displayedEffectLockValue,
          width: displayedWidthValue,
          height: displayedHeightValue,
          quarterTurns: displayedQuarterTurnsValue,
        );

  @override
  Future<GroupedWallpaperLockSurfaceStatus> lockSurfaceStatus() async => lockSurface;

  @override
  Future<void> reload() async {
    reloadCount++;
    onReload?.call();
  }

  /// Whether the renderer would accept a promotion; false mirrors "no live
  /// engine, or the neighbour is not uploaded yet".
  bool promotable = false;

  /// Simulates the renderer writing `runtime.json` for the promotion.
  Future<void> Function()? onPromote;

  final List<bool> promotions = [];

  @override
  Future<bool> promotePhoto({required bool previous}) async {
    promotions.add(previous);
    if (!promotable) return false;
    await onPromote?.call();
    return true;
  }

  @override
  Future<void> scheduleAutoAdvance(int seconds) async {
    scheduledSeconds.add(seconds);
  }

  final List<int> restartedSeconds = [];

  @override
  Future<void> restartAutoAdvance(int seconds) async {
    restartedSeconds.add(seconds);
  }

  @override
  Future<void> refreshNotification() async {
    notificationRefreshes++;
  }

  int notificationRefreshes = 0;

  @override
  Future<void> cancelNotification() async {
    notificationCancels++;
  }

  int notificationCancels = 0;

  @override
  Future<bool> openChooser() async {
    chooserOpened = true;
    return true;
  }

  @override
  void setSyncRequestHandler({void Function()? onSyncRequested, void Function(String command)? onCommand}) {
    syncHandler = onSyncRequested;
    commandHandler = onCommand;
  }

  /// The fake platform never bakes natively: the engine's injected baker is the
  /// Dart one, exactly like a host without the service.
  @override
  Future<GroupedFrameWriteResult?> writeFrame({
    required AvesEntry entry,
    required Size targetSize,
    required GroupedFrameGeometry geometry,
    required String photoPath,
    required int quality,
  }) async => null;
}

class _FakeBaker extends GroupedWallpaperBaker {
  int bakeCount = 0;
  AvesEntry? lastEntry;
  Size? lastTarget;
  WallpaperEffects? lastHome;
  WallpaperEffects? lastLock;
  Object? error;

  /// Returns distinct bytes for each surface, so a test can assert the effect
  /// files are written.
  bool distinctEffects = false;

  /// Runs during a bake, so a test can simulate a promotion mid-run.
  Future<void> Function()? onBake;

  @override
  Future<GroupedWallpaperBake> bake({
    required AvesEntry entry,
    required Size targetSize,
    required WallpaperEffects home,
    required WallpaperEffects lock,
    GroupedFrameGeometry homeGeometry = const GroupedFrameGeometry(),
    GroupedFrameGeometry lockGeometry = const GroupedFrameGeometry(),
    Size? lockTargetSize,
    bool lockSharesHomeBase = true,
  }) async {
    bakeCount++;
    lastEntry = entry;
    lastTarget = targetSize;
    lastHome = home;
    lastLock = lock;
    lastHomeGeometry = homeGeometry;
    lastLockGeometry = lockGeometry;
    lastLockSharesHomeBase = lockSharesHomeBase;
    await onBake?.call();
    final failure = error;
    if (failure != null) throw failure;
    final sharp = Uint8List.fromList([1, 2, 3]);
    return GroupedWallpaperBake(
      sharpPng: sharp,
      effectsHomePng: distinctEffects ? Uint8List.fromList([4, 5, 6]) : sharp,
      effectsLockPng: distinctEffects ? Uint8List.fromList([7, 8, 9]) : sharp,
      size: targetSize,
      darkness: .5,
    );
  }

  GroupedFrameGeometry lastHomeGeometry = const GroupedFrameGeometry();
  GroupedFrameGeometry lastLockGeometry = const GroupedFrameGeometry();
  bool lastLockSharesHomeBase = true;
}

class _FakePlanStore implements GroupedWallpaperPlanStore {
  GroupedWallpaperPlan plan;
  GroupedWallpaperPlan adopted;

  /// The plan returned by [switchGroup]; null keeps the current plan.
  GroupedWallpaperPlan? switched;
  Object? error;
  int adoptCount = 0;
  final List<bool> disabledWrites = [];
  final List<int> switchDeltas = [];

  new(this.plan) : adopted = plan;

  @override
  Future<GroupedWallpaperPlan> load() async {
    final failure = error;
    if (failure != null) throw failure;
    return plan;
  }

  @override
  Future<GroupedWallpaperPlan> adoptFirstEnabledGroup() async {
    adoptCount++;
    plan = adopted;
    return plan;
  }

  @override
  Future<void> setDisabled(bool disabled) async {
    disabledWrites.add(disabled);
    plan = GroupedWallpaperPlan(
      group: plan.group,
      range: plan.range,
      disabled: disabled,
      gestures: plan.gestures,
      ordering: plan.ordering,
      interval: plan.interval,
      notificationSurfaces: plan.notificationSurfaces,
      notificationActions: plan.notificationActions,
    );
  }

  @override
  Future<void> setGestures(GroupedWallpaperGestures gestures) async {
    plan = GroupedWallpaperPlan(
      group: plan.group,
      range: plan.range,
      disabled: plan.disabled,
      gestures: gestures,
      ordering: plan.ordering,
      interval: plan.interval,
      notificationSurfaces: plan.notificationSurfaces,
      notificationActions: plan.notificationActions,
    );
  }

  @override
  Future<void> setNotification(bool enabled) async {
    notificationWrites.add(enabled);
    plan = GroupedWallpaperPlan(
      group: plan.group,
      range: plan.range,
      disabled: plan.disabled,
      gestures: plan.gestures,
      ordering: plan.ordering,
      interval: plan.interval,
      notificationSurfaces: enabled ? GroupedWallpaperNotificationSurface.all : const {},
      notificationActions: plan.notificationActions,
    );
  }

  final List<bool> notificationWrites = [];

  @override
  Future<void> setNotificationActions(GroupedWallpaperNotificationActions actions) async {
    notificationActionsWrites.add(actions);
    plan = GroupedWallpaperPlan(
      group: plan.group,
      range: plan.range,
      disabled: plan.disabled,
      gestures: plan.gestures,
      ordering: plan.ordering,
      interval: plan.interval,
      notificationSurfaces: plan.notificationSurfaces,
      notificationActions: actions,
    );
  }

  final List<GroupedWallpaperNotificationActions> notificationActionsWrites = [];

  final List<bool> scrollEffectWrites = [];

  @override
  Future<void> setHistoryLimit(int limit) async {
    historyLimitWrites.add(limit);
    plan = GroupedWallpaperPlan(
      group: plan.group,
      range: plan.range,
      disabled: plan.disabled,
      gestures: plan.gestures,
      ordering: plan.ordering,
      interval: plan.interval,
      notificationSurfaces: plan.notificationSurfaces,
      notificationActions: plan.notificationActions,
      historyLimit: limit,
      transition: plan.transition,
      frameRetention: plan.frameRetention,
    );
  }

  final List<int> historyLimitWrites = [];

  @override
  Future<void> setTransition(GroupedWallpaperTransition transition) async {
    transitionWrites.add(transition);
    plan = GroupedWallpaperPlan(
      group: plan.group,
      range: plan.range,
      disabled: plan.disabled,
      gestures: plan.gestures,
      ordering: plan.ordering,
      interval: plan.interval,
      notificationSurfaces: plan.notificationSurfaces,
      notificationActions: plan.notificationActions,
      historyLimit: plan.historyLimit,
      transition: transition,
      frameRetention: plan.frameRetention,
    );
  }

  final List<GroupedWallpaperTransition> transitionWrites = [];

  @override
  Future<void> setFrameRetention(GroupedWallpaperFrameRetention retention) async {
    frameRetentionWrites.add(retention);
    plan = GroupedWallpaperPlan(
      group: plan.group,
      range: plan.range,
      disabled: plan.disabled,
      gestures: plan.gestures,
      ordering: plan.ordering,
      interval: plan.interval,
      notificationSurfaces: plan.notificationSurfaces,
      notificationActions: plan.notificationActions,
      historyLimit: plan.historyLimit,
      transition: plan.transition,
      frameRetention: retention,
    );
  }

  final List<GroupedWallpaperFrameRetention> frameRetentionWrites = [];

  @override
  Future<GroupedWallpaperPlan> switchGroup(int delta) async {
    switchDeltas.add(delta);
    final target = switched;
    if (target == null) return plan;
    plan = target;
    return plan;
  }

  /// The plan returned by [switchGroupTo]; null means the target was refused.
  GroupedWallpaperPlan? switchedTo;
  final List<String> switchTargets = [];

  @override
  Future<GroupedWallpaperPlan?> switchGroupTo(String groupId) async {
    switchTargets.add(groupId);
    final target = switchedTo;
    if (target == null) return null;
    plan = target;
    return plan;
  }

  @override
  Future<void> setNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> surfaces) async {
    notificationSurfacesWrites.add(surfaces);
    plan = GroupedWallpaperPlan(
      group: plan.group,
      range: plan.range,
      disabled: plan.disabled,
      gestures: plan.gestures,
      ordering: plan.ordering,
      interval: plan.interval,
      notificationSurfaces: surfaces,
      notificationActions: plan.notificationActions,
      historyLimit: plan.historyLimit,
      transition: plan.transition,
      frameRetention: plan.frameRetention,
    );
  }

  final List<Set<GroupedWallpaperNotificationSurface>> notificationSurfacesWrites = [];
}

/// A deterministic stand-in for the database-backed source.
///
/// It mirrors the three orderings without SQL: `inOrder` walks [entries],
/// `newThenRandom` serves [fresh] first, and `random` walks the not-yet-shown
/// entries in list order. That is enough to assert how the engine drives it.
class _FakeEntrySource implements GroupedWallpaperEntrySource {
  List<AvesEntry> entries = const [];
  List<AvesEntry> fresh = const [];
  int total = 0;
  int newest = 0;

  /// Count returned for a split surface's lock range; null uses [total].
  int? lockTotal;

  VisibleRange? lastRange;
  GroupedWallpaperOrdering? lastOrdering;
  int? lastNewestEntryId;

  /// The high-water the engine asked for before each surface started picking.
  final List<int> markerSeeds = [];

  /// Marker the engine passed to the very first pick.
  int? firstPickNewestEntryId;

  @override
  Future<int> count(VisibleRange? range) async => range != null && wallpaperGroupIdOfLockOwner(range.ownerId) != null ? lockTotal ?? total : total;

  @override
  Future<int> newPhotoMarker(VisibleRange? range) async {
    markerSeeds.add(newest);
    return newest;
  }

  @override
  Future<GroupedWallpaperPick> pick(
    VisibleRange? range, {
    required GroupedWallpaperOrdering ordering,
    required int cursor,
    int attempt = 0,
    int newestEntryId = 0,
    int shuffleSeed = 0,
    Set<int> excludeEntryIds = const {},
  }) async {
    lastRange = range;
    lastOrdering = ordering;
    lastNewestEntryId = newestEntryId;
    firstPickNewestEntryId ??= newestEntryId;

    bool usable(AvesEntry entry) => !entry.isMissingAtPath && !excludeEntryIds.contains(entry.id);

    if (ordering == GroupedWallpaperOrdering.newThenRandom) {
      final candidates = fresh.where(usable).toList();
      if (attempt < candidates.length) {
        return GroupedWallpaperPick(entry: candidates[attempt], total: total);
      }
    }
    if (ordering == GroupedWallpaperOrdering.inOrder) {
      if (entries.isEmpty) return GroupedWallpaperPick(total: total);
      final offset = (cursor + attempt) % entries.length;
      return GroupedWallpaperPick(entry: entries[offset], total: total, offset: offset);
    }
    // The fake's "permutation" is the list order: the engine still has to honor
    // the cursor it persists, so a full cycle stays repeat-free.
    for (var step = 0; step < entries.length; step++) {
      final position = (cursor + attempt + step) % entries.length;
      final candidate = entries[position];
      if (usable(candidate)) return GroupedWallpaperPick(entry: candidate, total: total, offset: position);
    }
    return GroupedWallpaperPick(total: total);
  }

  @override
  Future<AvesEntry?> entryById(VisibleRange? range, int id) async {
    for (final entry in [...entries, ...fresh]) {
      if (entry.id == id) return entry;
    }
    return null;
  }
}
