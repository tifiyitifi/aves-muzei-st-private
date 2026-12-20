import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_state.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_actions.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_frame_retention.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_gestures.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_limit.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_transition.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:flutter_test/flutter_test.dart';

/// `GroupedWallpaperState`: the `state.json` contract, the slot queue, the
/// ordering metadata, and its tolerance of a file written by another build or
/// truncated by a crash.
void main() {
  GroupedWallpaperSlot slot(int id, int entryId) => GroupedWallpaperSlot(
    id: id,
    entryId: entryId,
    uri: 'content://media/$entryId',
    title: 'IMG_$entryId',
    photo: 'slots/$id/photo.png',
    width: 1080,
    height: 2400,
  );

  const state = GroupedWallpaperState(
    generation: 3,
    status: GroupedWallpaperStatus.ready,
    groupId: 'wallpaper.group.dcim',
    groupNumber: 2,
    groupName: 'DCIM',
    count: 42,
    current: 0,
    previous: 2,
    next: 1,
    slots: [
      GroupedWallpaperSlot(
        id: 0,
        entryId: 7,
        uri: 'content://media/7',
        title: 'IMG_7',
        photo: 'slots/0/photo.png',
        effectHome: 'slots/0/home.png',
        effectLock: 'slots/0/lock.png',
        width: 1080,
        height: 2400,
        quarterTurns: 1,
      ),
      GroupedWallpaperSlot(id: 1, entryId: 8, uri: 'content://media/8', title: 'IMG_8', photo: 'slots/1/photo.png', width: 1080, height: 2400),
      GroupedWallpaperSlot(id: 2, entryId: 9, uri: 'content://media/9', title: 'IMG_9', photo: 'slots/2/photo.png', width: 1080, height: 2400),
    ],
    recent: [
      GroupedWallpaperRecentEntry(entryId: 7, uri: 'content://media/7', title: 'IMG_7', groupId: 'wallpaper.group.dcim'),
      GroupedWallpaperRecentEntry(entryId: 6, uri: 'content://media/6', title: 'IMG_6', groupId: 'wallpaper.group.dcim'),
    ],
    cursor: 5,
    shuffleSeed: 99,
    shuffleTotal: 42,
    newestEntryId: 9,
    ordering: GroupedWallpaperOrdering.inOrder,
    rewind: [
      GroupedWallpaperRewindEntry(entryId: 7),
      GroupedWallpaperRewindEntry(entryId: 6),
    ],
    rewindCursor: 1,
    navigated: true,
    historyLimit: 500,
    switchLocked: true,
    switchLockedGroupId: 'wallpaper.group.dcim',
    notificationActions: GroupedWallpaperNotificationActions.group,
    groups: [
      GroupedWallpaperGroup(id: 'wallpaper.group.dcim', number: 1, name: 'DCIM'),
      GroupedWallpaperGroup(id: 'wallpaper.group.camera', number: 2, name: 'Camera'),
    ],
    bakedAt: 1234,
  );

  test('round-trips every field', () {
    final parsed = GroupedWallpaperState.tryFromJsonMap(state.toJsonMap())!;
    expect(parsed, state);
    expect(parsed.currentSlot?.entryId, 7);
    expect(parsed.nextSlot?.entryId, 8);
    expect(parsed.previousSlot?.entryId, 9);
    expect(parsed.canGoPrevious, isTrue);
    expect(parsed.canGoNext, isTrue);
    expect(parsed.entryId, 7);
    expect(parsed.entryTitle, 'IMG_7');
    expect(parsed.currentSlot?.effectHome, 'slots/0/home.png');
    expect(parsed.currentSlot?.effectLock, 'slots/0/lock.png');
    expect(parsed.currentSlot?.quarterTurns, 1);
    expect(parsed.currentSlot?.isRotated, isTrue);
    expect(parsed.recent.map((entry) => entry.entryId), [7, 6]);
    expect(parsed.recent.first.groupId, 'wallpaper.group.dcim');
    expect(parsed.cursor, 5);
    expect(parsed.shuffleSeed, 99);
    expect(parsed.shuffleTotal, 42);
    expect(parsed.newestEntryId, 9);
    expect(parsed.ordering, GroupedWallpaperOrdering.inOrder);
    expect(parsed.rewind.map((entry) => entry.entryId), [7, 6]);
    expect(parsed.rewindCursor, 1);
    expect(parsed.navigated, isTrue);
    expect(parsed.historyLimit, 500);
    expect(parsed.switchLocked, isTrue);
    expect(parsed.switchLockedGroupId, 'wallpaper.group.dcim');
    expect(parsed.notificationActions, GroupedWallpaperNotificationActions.group);
    expect(parsed.groups.map((group) => group.id), ['wallpaper.group.dcim', 'wallpaper.group.camera']);
    expect(parsed.groups.map((group) => group.name), ['DCIM', 'Camera']);
  });

  test('a marker seeded for the current group survives the state round-trip', () {
    final seeded = state.copyWith(newestEntryId: 1234, markerSeeded: true);
    final parsed = GroupedWallpaperState.tryFromJsonMap(seeded.toJsonMap())!;
    expect(parsed.newestEntryId, 1234);
    expect(parsed.markerSeeded, isTrue);
  });

  test('a state written before seeding reads as unseeded', () {
    final json = state.toJsonMap()..remove('markerSeeded');
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.markerSeeded, isFalse);
  });

  test('a v4 state seeds the rewind stack from its recent list', () {
    final json = state.toJsonMap()
      ..['version'] = 4
      ..remove('rewind')
      ..remove('rewindCursor')
      ..remove('canPrevious')
      ..remove('navigated')
      ..remove('previous');
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.rewind.map((entry) => entry.entryId), [7, 6]);
    expect(parsed.rewindCursor, 0);
    expect(parsed.navigated, isFalse);
    expect(parsed.needsUpgrade, isTrue);
    // The older neighbour is baked by the first run after the upgrade, not read
    // from the file, so the button stays greyed until then.
    expect(parsed.canGoPrevious, isFalse);
  });

  test('a v5 state reads without the baked neighbours and upgrades', () {
    final json = state.toJsonMap()
      ..['version'] = 5
      ..remove('previous')
      ..remove('canPrevious');
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.previous, -1);
    expect(parsed.next, 1);
    expect(parsed.needsUpgrade, isTrue);
    expect(parsed.canGoPrevious, isFalse);
  });

  test('an explicitly empty rewind stack is not reseeded after a clear', () {
    final json = state.toJsonMap()..['rewind'] = <Object?>[];
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.rewind, isEmpty);
  });

  test('the rewind stack is capped by the history limit', () {
    final json = state.toJsonMap()..['historyLimit'] = 1;
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.rewind, hasLength(1));
    expect(parsed.rewindCursor, 0);
  });

  test('the group-switch lock travels with the state', () {
    final locked = state.copyWith(switchLocked: true);
    expect(GroupedWallpaperState.tryFromJsonMap(locked.toJsonMap())!.switchLocked, isTrue);
    // A file written before the lock existed reads as unlocked, with no group
    // named and no rotation to offer.
    final json = state.toJsonMap()
      ..remove('switchLocked')
      ..remove('switchLockedGroupId')
      ..remove('groups');
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.switchLocked, isFalse);
    expect(parsed.switchLockedGroupId, isEmpty);
    expect(parsed.groups, isEmpty);
  });

  test('a file written before the history limit existed records at the default', () {
    final json = state.toJsonMap()..remove('historyLimit');
    expect(GroupedWallpaperState.tryFromJsonMap(json)!.historyLimit, GroupedWallpaperHistoryLimit.defaultLimit);

    final outOfRange = state.toJsonMap()..['historyLimit'] = 100000;
    expect(GroupedWallpaperState.tryFromJsonMap(outOfRange)!.historyLimit, GroupedWallpaperHistoryLimit.maxLimit);
  });

  test('the photo-change animation travels with the state', () {
    final json = state.toJsonMap()..['transitionMs'] = 0;
    expect(GroupedWallpaperState.tryFromJsonMap(json)!.transitionMs, 0);

    final missing = state.toJsonMap()..remove('transitionMs');
    expect(GroupedWallpaperState.tryFromJsonMap(missing)!.transitionMs, GroupedWallpaperTransition.defaultTransition.durationMs);

    // A file written by another build keeps the closest known duration instead of
    // freezing the wallpaper on a value no switch can name.
    final unknown = state.toJsonMap()..['transitionMs'] = 420;
    expect(GroupedWallpaperState.tryFromJsonMap(unknown)!.transitionMs, GroupedWallpaperTransition.long.durationMs);
  });

  test('the frame retention switch travels with the state', () {
    final json = state.toJsonMap()..['frameRetention'] = 'displayed';
    expect(GroupedWallpaperState.tryFromJsonMap(json)!.frameRetention, GroupedWallpaperFrameRetention.displayed);

    // A file written before the switch existed kept every frame.
    final missing = state.toJsonMap()..remove('frameRetention');
    expect(GroupedWallpaperState.tryFromJsonMap(missing)!.frameRetention, GroupedWallpaperFrameRetention.defaultRetention);

    final unknown = state.toJsonMap()..['frameRetention'] = 'nonsense';
    expect(GroupedWallpaperState.tryFromJsonMap(unknown)!.frameRetention, GroupedWallpaperFrameRetention.defaultRetention);
  });

  test('the notification surfaces travel with the state', () {
    expect(GroupedWallpaperState.tryFromJsonMap(state.toJsonMap())!.notificationSurfaces, GroupedWallpaperNotificationSurface.all);

    final lockOnly = state.copyWith(
      notification: true,
      notificationSurfaces: const {GroupedWallpaperNotificationSurface.lockScreen},
    );
    expect(GroupedWallpaperState.tryFromJsonMap(lockOnly.toJsonMap())!.notificationSurfaces, {GroupedWallpaperNotificationSurface.lockScreen});

    final none = state.copyWith(notification: false, notificationSurfaces: const {});
    expect(GroupedWallpaperState.tryFromJsonMap(none.toJsonMap())!.notificationSurfaces, isEmpty);

    // A file written before the multi-select falls back to the old boolean.
    final legacyOff = state.toJsonMap()
      ..remove('notificationSurfaces')
      ..['notification'] = false;
    expect(GroupedWallpaperState.tryFromJsonMap(legacyOff)!.notificationSurfaces, isEmpty);
    final legacyOn = state.toJsonMap()
      ..remove('notificationSurfaces')
      ..['notification'] = true;
    expect(GroupedWallpaperState.tryFromJsonMap(legacyOn)!.notificationSurfaces, GroupedWallpaperNotificationSurface.all);
  });

  test('the notification button set travels with the state', () {
    final json = state.toJsonMap()..['notificationActions'] = 'wallpaper';
    expect(GroupedWallpaperState.tryFromJsonMap(json)!.notificationActions, GroupedWallpaperNotificationActions.wallpaper);

    // A file written before the switch existed showed the wallpaper actions.
    final missing = state.toJsonMap()..remove('notificationActions');
    expect(GroupedWallpaperState.tryFromJsonMap(missing)!.notificationActions, GroupedWallpaperNotificationActions.defaultActions);

    final unknown = state.toJsonMap()..['notificationActions'] = 'nonsense';
    expect(GroupedWallpaperState.tryFromJsonMap(unknown)!.notificationActions, GroupedWallpaperNotificationActions.defaultActions);
  });

  test('a v3 file reads as playing, with no group on its history', () {
    final json = state.toJsonMap()
      ..['version'] = 3
      ..['recent'] = [
        {'entryId': 7, 'uri': 'content://media/7', 'title': 'IMG_7'},
      ];
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.recent.single.groupId, isEmpty);
  });

  test('a state from another version is ignored', () {
    final json = state.toJsonMap()..['version'] = GroupedWallpaperState.currentVersion + 1;
    expect(GroupedWallpaperState.tryFromJsonMap(json), isNull);
  });

  test('an unknown status is ignored instead of guessed', () {
    final json = state.toJsonMap()..['status'] = 'paused';
    expect(GroupedWallpaperState.tryFromJsonMap(json), isNull);
  });

  test('an unknown ordering falls back to the default', () {
    final json = state.toJsonMap()..['ordering'] = 'shuffled';
    expect(GroupedWallpaperState.tryFromJsonMap(json)!.ordering, GroupedWallpaperOrdering.defaultOrdering);
  });

  test('ready without a slot degrades to the placeholder', () {
    final json = state.toJsonMap()
      ..['slots'] = <Object?>[]
      ..['current'] = -1;
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.status, GroupedWallpaperStatus.unavailable);
    expect(parsed.hasPhoto, isFalse);
  });

  test('locked keeps the queue it froze on', () {
    final json = state.toJsonMap()..['status'] = GroupedWallpaperStatus.locked.name;
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.status, GroupedWallpaperStatus.locked);
    expect(parsed.hasPhoto, isTrue);
    expect(parsed.queueLength, 3);
  });

  test('disabled keeps the frame the feature stopped on', () {
    final json = state.toJsonMap()..['status'] = GroupedWallpaperStatus.disabled.name;
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.status, GroupedWallpaperStatus.disabled);
    expect(parsed.status.keepsFrame, isTrue);
    expect(parsed.hasPhoto, isTrue);
  });

  test('a slot without a photo is dropped', () {
    final json = state.toJsonMap()
      ..['slots'] = [
        {'id': 0, 'entryId': 7, 'photo': ''},
      ]
      ..['current'] = 0;
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.slots, isEmpty);
    expect(parsed.status, GroupedWallpaperStatus.unavailable);
  });

  test('a v1 state is read as a single-slot queue', () {
    final parsed = GroupedWallpaperState.tryFromJsonMap({
      'version': 1,
      'generation': 4,
      'status': 'ready',
      'groupId': 'group.1',
      'groupNumber': 1,
      'groupName': 'DCIM',
      'count': 12,
      'entryId': 5,
      'entryTitle': 'IMG_5',
      'photo': 'current.png',
      'width': 2340,
      'height': 2340,
      'bakedAt': 9,
    })!;
    expect(parsed.version, GroupedWallpaperState.currentVersion);
    expect(parsed.generation, 4);
    expect(parsed.current, 0);
    expect(parsed.next, -1);
    expect(parsed.currentSlot?.photo, 'current.png');
    expect(parsed.currentSlot?.entryId, 5);
    expect(parsed.currentSlot?.title, 'IMG_5');
    expect(parsed.hasPhoto, isTrue);
    expect(parsed.recent, isEmpty);
  });

  test('a v2 state keeps its queue and starts the ordering metadata empty', () {
    final parsed = GroupedWallpaperState.tryFromJsonMap({
      'version': 2,
      'generation': 4,
      'status': 'ready',
      'groupId': 'group.1',
      'groupNumber': 1,
      'groupName': 'DCIM',
      'count': 12,
      'current': 0,
      'next': 1,
      'next2': -1,
      'slots': [
        {'id': 0, 'entryId': 7, 'uri': '', 'title': 'IMG_7', 'photo': 'slots/0/photo.png'},
        {'id': 1, 'entryId': 8, 'uri': '', 'title': 'IMG_8', 'photo': 'slots/1/photo.png'},
      ],
      'gestures': {'doubleTap': 'viewArtwork', 'threeFinger': 'nextArtwork'},
      'bakedAt': 9,
    })!;
    expect(parsed.version, GroupedWallpaperState.currentVersion);
    expect(parsed.queueLength, 2);
    expect(parsed.recent, isEmpty);
    expect(parsed.cursor, 0);
    expect(parsed.newestEntryId, 0);
    expect(parsed.ordering, GroupedWallpaperOrdering.defaultOrdering);
    expect(parsed.gestures, const GroupedWallpaperGestures());
  });

  test('missing fields fall back to defaults instead of throwing', () {
    final parsed = GroupedWallpaperState.tryFromJsonMap({
      'version': GroupedWallpaperState.currentVersion,
      'status': GroupedWallpaperStatus.unavailable.name,
    })!;
    expect(parsed.generation, 0);
    expect(parsed.groupId, isEmpty);
    expect(parsed.count, 0);
    expect(parsed.current, -1);
    expect(parsed.bakedAt, 0);
    expect(parsed.recent, isEmpty);
    expect(parsed.hasPhoto, isFalse);
  });

  test('a wrong-typed field is ignored, not fatal', () {
    final json = state.toJsonMap()
      ..['count'] = 'many'
      ..['groupId'] = 7;
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.count, 0);
    expect(parsed.groupId, isEmpty);
  });

  test('the recent list is de-duplicated and capped', () {
    final recent = [
      for (var i = 0; i < GroupedWallpaperState.maxRecent + 1; i++) GroupedWallpaperRecentEntry(entryId: i + 1),
    ];
    final promoted = GroupedWallpaperState.promoteRecent(recent, slot(0, 10));

    expect(promoted.first.entryId, 10);
    expect(promoted.length, GroupedWallpaperState.maxRecent);
    // The promoted photo is moved, not duplicated, and the oldest one is dropped.
    expect(promoted.where((entry) => entry.entryId == 10).length, 1);
    expect(promoted.map((entry) => entry.entryId), isNot(contains(GroupedWallpaperState.maxRecent + 1)));
  });

  test('the runtime only matches the state it was written for', () {
    const runtime = GroupedWallpaperRuntime(generation: 3, current: 1, next: 2);
    expect(runtime.matches(state), isTrue);
    expect(runtime.matches(state.copyWith(generation: 4)), isFalse);
  });

  test('a v7 lock frame round-trips and a v6 file reads no decoy', () {
    const lock = GroupedWallpaperLockFrame(
      entryId: 12,
      uri: 'content://media/12',
      title: 'IMG_12',
      photo: 'frames/12/lock.100x200-abcd/photo.webp',
      width: 100,
      height: 200,
      darkness: .4,
      bakedAt: 5,
      cursor: 3,
      shuffleSeed: 77,
      shuffleTotal: 12,
      newestEntryId: 12,
      recent: [GroupedWallpaperRecentEntry(entryId: 12), GroupedWallpaperRecentEntry(entryId: 11)],
      quarterTurns: 3,
    );
    final current = state.copyWith(lock: lock, lockRangeId: 'group.1.lock.range');
    final parsed = GroupedWallpaperState.tryFromJsonMap(current.toJsonMap())!;
    expect(parsed.lock, lock);
    expect(parsed.hasLock, isTrue);
    expect(parsed.lock?.quarterTurns, 3);
    expect(parsed.lock?.isRotated, isTrue);
    expect(parsed.lockRangeId, 'group.1.lock.range');

    final v6 = state.copyWith(version: 6).toJsonMap()
      ..remove('lock')
      ..remove('lockRangeId');
    final upgraded = GroupedWallpaperState.tryFromJsonMap(v6)!;
    expect(upgraded.lock, isNull);
    expect(upgraded.lockRangeId, isEmpty);
  });

  test('a slot written before the rotation marker reads upright', () {
    final json = state.toJsonMap();
    for (final rawSlot in json['slots']! as List) {
      (rawSlot as Map).remove('quarterTurns');
    }
    final parsed = GroupedWallpaperState.tryFromJsonMap(json)!;
    expect(parsed.currentSlot?.quarterTurns, isNull);
    expect(parsed.currentSlot?.isRotated, isFalse);
  });

  test('the runtime round-trips through JSON', () {
    const runtime = GroupedWallpaperRuntime(generation: 3, current: 1, next: 2, refillRequested: true);
    expect(GroupedWallpaperRuntime.tryFromJsonMap(runtime.toJsonMap()), runtime);
    expect(GroupedWallpaperRuntime.tryFromJsonMap({'current': 1}), isNull);
  });

  test('a slot id is resolved in the renderer generation, not the newer file', () {
    // The renderer draws generation 3's slot 1 (entry 8). A later bake wrote
    // generation 4, where id 1 names entry 99. Resolving the id against the file
    // would describe the wrong photo; the renderer's snapshot must win (`C1`).
    final newer = state.copyWith(
      generation: state.generation + 1,
      slots: [
        state.slots[0],
        const GroupedWallpaperSlot(id: 1, entryId: 99, uri: 'content://media/99', title: 'IMG_99', photo: 'slots/1/other.png', width: 1080, height: 2400),
        state.slots[2],
      ],
    );
    const displayed = GroupedDisplayedSlot(
      slot: 1,
      generation: 3,
      entryId: 8,
      uri: 'content://media/8',
      title: 'IMG_8',
      photo: 'slots/1/photo.png',
      width: 1080,
      height: 2400,
    );

    final selection = selectDisplayedSlot(state: newer, displayed: displayed);

    expect(selection.slot?.entryId, 8);
    expect(selection.state.currentSlot?.entryId, 8);
    expect(selection.state.current, 1);
  });

  test('consecutive steps keep describing the drawn slot', () {
    // Two steps, each with the snapshot of the generation it was promoted in.
    // Even when a newer file has recycled both ids, every step describes its own
    // photo (the "1→2 works, 3→4 does not" regression).
    final newer = state.copyWith(
      generation: state.generation + 1,
      slots: [
        const GroupedWallpaperSlot(id: 0, entryId: 97, uri: 'content://media/97', title: 'IMG_97', photo: 'slots/0/other.png', width: 1080, height: 2400),
        const GroupedWallpaperSlot(id: 1, entryId: 98, uri: 'content://media/98', title: 'IMG_98', photo: 'slots/1/other.png', width: 1080, height: 2400),
        const GroupedWallpaperSlot(id: 2, entryId: 99, uri: 'content://media/99', title: 'IMG_99', photo: 'slots/2/other.png', width: 1080, height: 2400),
      ],
    );
    const first = GroupedDisplayedSlot(slot: 1, generation: 3, entryId: 8, uri: 'content://media/8', title: 'IMG_8', photo: 'slots/1/photo.png');
    const second = GroupedDisplayedSlot(slot: 2, generation: 3, entryId: 9, uri: 'content://media/9', title: 'IMG_9', photo: 'slots/2/photo.png');

    final one = selectDisplayedSlot(state: newer, displayed: first);
    final two = selectDisplayedSlot(state: newer, displayed: second);

    expect(one.slot?.entryId, 8);
    expect(two.slot?.entryId, 9);
  });

  test('no engine falls back to the baked current', () {
    final selection = selectDisplayedSlot(state: state, displayed: null);
    expect(selection.slot?.entryId, state.currentSlot?.entryId);
  });

  test('a home request while the split decoy is drawn falls back to the current', () {
    const displayed = GroupedDisplayedSlot(slot: -1, lock: true, surface: WallpaperSurface.lock);
    final selection = selectDisplayedSlot(state: state, displayed: displayed);
    expect(selection.slot?.entryId, state.currentSlot?.entryId);
    expect(selection.lockScreen, isFalse);
  });

  group('pruning deleted usage records', () {
    GroupedWallpaperState walking() => state.copyWith(
      rewind: const [
        GroupedWallpaperRewindEntry(entryId: 10),
        GroupedWallpaperRewindEntry(entryId: 7),
        GroupedWallpaperRewindEntry(entryId: 6),
      ],
      rewindCursor: 1,
    );

    test('a deleted record before the cursor keeps the cursor on the same photo', () {
      final pruned = walking().withoutHistoryRecords(homeEntryIds: {10});

      expect(pruned.rewind.map((record) => record.entryId), [7, 6]);
      expect(pruned.rewindCursor, 0);
      expect(pruned.currentSlot?.entryId, 7);
    });

    test('the current photo stays the anchor when its own record is deleted', () {
      final pruned = walking().withoutHistoryRecords(homeEntryIds: {7, 6});

      expect(pruned.rewind.map((record) => record.entryId), [10, 7]);
      expect(pruned.rewindCursor, 1);
    });

    test('a queued previous frame of a deleted record is dropped', () {
      final pruned = walking().withoutHistoryRecords(homeEntryIds: {9});

      expect(pruned.previous, -1);
      expect(pruned.canGoPrevious, isFalse);
    });

    test('the lock walk drops deleted lock records but keeps its photo', () {
      const lock = GroupedWallpaperLockFrame(
        entryId: 12,
        photo: 'frames/12/lock/photo.webp',
        recent: [
          GroupedWallpaperRecentEntry(entryId: 12),
          GroupedWallpaperRecentEntry(entryId: 11),
          GroupedWallpaperRecentEntry(entryId: 10),
        ],
      );
      final withLock = state.copyWith(lock: lock);

      final pruned = withLock.withoutHistoryRecords(lockEntryIds: {11, 10});

      expect(pruned.lock?.entryId, 12);
      expect(pruned.lock?.recent.map((record) => record.entryId), [12]);
    });

    test('a state without matching records is returned unchanged', () {
      final untouched = walking();

      expect(identical(untouched.withoutHistoryRecords(homeEntryIds: {999}), untouched), isTrue);
    });
  });
}
