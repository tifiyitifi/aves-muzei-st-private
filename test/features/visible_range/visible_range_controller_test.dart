import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/visible_range/data/default_presets.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/entry_set_filter.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/model/visible_range_pin.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/model/filters/favourite.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../helpers/sqlite3_loader.dart';

/// The controller's persistence, seeding, group handling, lock gate and applied
/// targets.
void main() {
  setUpAll(() {
    ensureSqlite3Loaded();
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  late AppDatabase db;
  late VisibleRangeController controller;
  late int now;

  final image = MimeFilter.image;
  final video = MimeFilter.video;
  const favourite = FavouriteFilter.instance;

  List<VisibleRangePresetDefinition> definitions() => [
    VisibleRangePresetDefinition(id: 'builtin.image', nameKey: 'visibleRangePresetImage', filters: {image}),
    VisibleRangePresetDefinition(id: 'builtin.video', nameKey: 'visibleRangePresetVideo', filters: {video}),
  ];

  setUp(() async {
    now = DateTime.now().millisecondsSinceEpoch;
    db = AppDatabase(NativeDatabase.memory());
    controller = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions(), clock: () => now);
    addTearDown(controller.dispose);
    await controller.init();
  });

  tearDown(() => db.close());

  test('starts on the unrestricted default with the built-in groups seeded once', () async {
    expect(controller.gallery.name, isEmpty);
    expect(controller.gallery.rules, isEmpty);
    expect(controller.galleryFilter, isNull);
    expect(controller.galleryGroups, hasLength(3));
    expect(controller.galleryGroups.where((group) => isVisibleRangeBuiltinGroup(group.id)).map((group) => group.id), [
      visibleRangeBuiltinGroupId('builtin.image'),
      visibleRangeBuiltinGroupId('builtin.video'),
    ]);

    // A new connection on the same data must not duplicate.
    final second = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions());
    await second.init();
    expect(second.galleryGroups, hasLength(3));
  });

  test('a built-in group carries one source condition', () async {
    final group = controller.galleryGroupById(visibleRangeBuiltinGroupId('builtin.image'))!;
    expect(group.rulesOf(VisibleRangeRuleKind.source).single.filters, {image});
    expect(group.name, '@visibleRangePresetImage');
  });

  test('a built-in definition with several sources seeds one rule per source', () async {
    final localDb = AppDatabase(NativeDatabase.memory());
    addTearDown(localDb.close);
    final local = VisibleRangeController(
      injectedDatabase: localDb,
      presetLoader: () async => [
        VisibleRangePresetDefinition(
          id: 'builtin.multi',
          nameKey: 'visibleRangePresetCameraAlbum',
          sources: [
            {image},
            {video},
          ],
        ),
        VisibleRangePresetDefinition(
          id: 'builtin.hidden',
          nameKey: 'visibleRangePresetPanorama',
          filters: {favourite},
          enabled: false,
        ),
      ],
      clock: () => now,
    );
    addTearDown(local.dispose);
    await local.init();

    final multi = local.galleryGroupById(visibleRangeBuiltinGroupId('builtin.multi'))!;
    expect(multi.rulesOf(VisibleRangeRuleKind.source).map((rule) => rule.filters), [
      {image},
      {video},
    ]);
    final hidden = local.galleryGroupById(visibleRangeBuiltinGroupId('builtin.hidden'))!;
    expect(hidden.enabled, isFalse);
  });

  test('disabling the current group returns to unrestricted and persists', () async {
    final id = visibleRangeBuiltinGroupId('builtin.video');
    await controller.selectGalleryGroup(id);
    expect(controller.galleryFilter, video);

    await controller.setGalleryGroupEnabled(id, false);

    expect(controller.currentGalleryGroupId, VisibleRange.galleryRangeId);
    expect(controller.galleryFilter, isNull);
    final reloaded = await VisibleRangeStore(db).loadRange(scope: VisibleRangeScope.gallery, ownerId: id);
    expect(reloaded!.enabled, isFalse);

    await controller.setGalleryGroupEnabled(id, true);
    expect(controller.galleryGroupById(id)!.enabled, isTrue);
  });

  test('enabling a disabled group does not switch browsing to it', () async {
    final id = visibleRangeBuiltinGroupId('builtin.video');
    await controller.setGalleryGroupEnabled(id, false);
    expect(controller.currentGalleryGroupId, VisibleRange.galleryRangeId);

    await controller.setGalleryGroupEnabled(id, true);

    expect(controller.currentGalleryGroupId, VisibleRange.galleryRangeId);
    expect(controller.galleryGroupById(id)!.enabled, isTrue);
  });

  test('group 0 can never be disabled', () async {
    await controller.setGalleryGroupEnabled(VisibleRange.galleryRangeId, false);
    expect(controller.galleryGroupById(VisibleRange.galleryRangeId)!.enabled, isTrue);
  });

  test('a disabled group is not a save target', () async {
    final id = visibleRangeBuiltinGroupId('builtin.image');
    await controller.setGalleryGroupEnabled(id, false);
    final targets = await controller.loadPinTargets();
    expect(targets.where((target) => target.id == id), isEmpty);
  });

  test('duplicating a group copies its rules and enabled state, and inserts after it', () async {
    final sourceId = visibleRangeBuiltinGroupId('builtin.image');
    final source = controller.galleryGroupById(sourceId)!;
    final index = controller.galleryGroups.indexWhere((group) => group.id == sourceId);

    final copy = await controller.duplicateGalleryGroup(sourceId, name: 'Copy');

    expect(copy, isNotNull);
    expect(copy!.enabled, source.enabled);
    expect(copy.rulesOf(VisibleRangeRuleKind.source).single.filters, {image});
    expect(copy.rules.single.id, isNot(source.rules.single.id));
    expect(controller.galleryGroups.indexWhere((group) => group.id == copy.id), index + 1);
    expect(controller.currentGalleryGroupId, isNot(copy.id));
  });

  test('selecting a source persists and resolves', () async {
    await controller.addGalleryGroup(name: 'Test');
    final groupId = controller.currentGalleryGroupId;
    await controller.selectBase(presetId: '', name: '', filters: {image});

    expect(controller.galleryFilter, image);
    expect(controller.galleryRestricted, isTrue);

    final reloaded = await VisibleRangeStore(db).loadRange(scope: VisibleRangeScope.gallery, ownerId: groupId);
    expect(reloaded!.rulesOf(VisibleRangeRuleKind.source).single.filters, {image});
  });

  test('clearing the sources returns to unrestricted', () async {
    await controller.addGalleryGroup(name: 'Test');
    await controller.selectBase(presetId: '', name: '', filters: {image});
    await controller.clearSources();
    expect(controller.galleryFilter, isNull);
    expect(controller.galleryRestricted, isFalse);
  });

  test('switching groups changes the browsing filter', () async {
    await controller.selectGalleryGroup(visibleRangeBuiltinGroupId('builtin.video'));
    expect(controller.galleryFilter, video);
    expect(controller.currentGalleryGroupId, visibleRangeBuiltinGroupId('builtin.video'));
  });

  test('rules persist, toggle and delete', () async {
    await controller.addGalleryGroup(name: 'Test');
    final groupId = controller.gallery.id;
    final rule = await controller.addRule(kind: VisibleRangeRuleKind.restriction, filters: {favourite});
    expect(rule, isNotNull);
    expect(controller.galleryFilter, favourite);

    await controller.toggleRule(rule!.id);
    expect(controller.gallery.ruleById(rule.id)!.active, isFalse);
    expect(controller.galleryFilter, isNull);

    await controller.deleteRules({rule.id});
    expect(controller.gallery.rules, isEmpty);
    expect((await VisibleRangeStore(db).loadRules(groupId)), isEmpty);
  });

  test('adding an empty rule is a no-op', () async {
    await controller.addGalleryGroup(name: 'Test');
    expect(await controller.addRule(kind: VisibleRangeRuleKind.restriction, filters: {}), isNull);
    expect(controller.gallery.rules, isEmpty);
  });

  test('the outside pool has no source role', () async {
    expect(await controller.addRule(kind: VisibleRangeRuleKind.source, filters: {image}, rangeId: controller.outside.id), isNull);
    expect(await controller.addRule(kind: VisibleRangeRuleKind.restriction, filters: {favourite}, rangeId: controller.outside.id), isNotNull);
    expect(controller.galleryFilter, favourite);
    expect(controller.galleryRestricted, isTrue);
  });

  test('group 0 is the unrestricted sentinel and takes no conditions', () async {
    expect(controller.currentGalleryGroupId, VisibleRange.galleryRangeId);
    expect(controller.isGroupZero(controller.currentGalleryGroupId), isTrue);
    expect(controller.canEditCurrentGroup, isFalse);
    expect(await controller.addRule(kind: VisibleRangeRuleKind.restriction, filters: {favourite}), isNull);
    await controller.addSource(VisibleRange.galleryRangeId, {image});
    expect(controller.gallery.rules, isEmpty);
    expect(controller.galleryFilter, isNull);
  });

  test('group 0 is never a save target', () async {
    final targets = await controller.loadPinTargets();
    expect(targets.where((target) => target.rangeId == VisibleRange.galleryRangeId), isEmpty);
    final result = await controller.pinFilters(
      VisibleRangePinRequest(filters: {image}, name: 'Nope', description: '', targetIds: const {VisibleRange.galleryRangeId}),
    );
    expect(result.pinned, 0);
    expect(controller.gallery.rules, isEmpty);
  });

  test('group 0 cannot be renamed, deleted or moved out of first place', () async {
    await controller.renameGalleryGroup(VisibleRange.galleryRangeId, name: 'Nope');
    expect(controller.galleryGroupById(VisibleRange.galleryRangeId)!.name, isEmpty);
    expect(await controller.deleteGalleryGroups({VisibleRange.galleryRangeId}), isFalse);
    expect(controller.galleryGroupById(VisibleRange.galleryRangeId), isNotNull);
    expect(controller.galleryGroups.first.id, VisibleRange.galleryRangeId);
  });

  test('data groups are numbered from 1 and group 0 stays 0', () async {
    final group = await controller.addGalleryGroup(name: 'Test');
    final dataIds = controller.galleryGroups.where((g) => !controller.isGroupZero(g.id)).map((g) => g.id).toList();
    expect(controller.galleryGroupNumber(VisibleRange.galleryRangeId), 0);
    expect(controller.galleryGroupNumber(dataIds.first), 1);
    expect(controller.galleryGroupNumber(group.id), dataIds.indexOf(group.id) + 1);
    expect(controller.currentGalleryGroupId, group.id);
  });

  test('a stored condition in group 0 is cleared on the next start', () async {
    final store = VisibleRangeStore(db);
    final zero = controller.gallery;
    await store.saveRule(VisibleRangeRule(id: 'stale', rangeId: zero.id, kind: VisibleRangeRuleKind.restriction, filters: {favourite}));

    final restarted = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions());
    await restarted.init();
    expect(restarted.galleryGroupById(VisibleRange.galleryRangeId)!.rules, isEmpty);
  });

  test('saving a group editor draft persists the whole group', () async {
    final group = await controller.addGalleryGroup(name: 'Draft');
    final draft = group.copyWith(
      rules: [
        VisibleRangeRule(id: 'r1', rangeId: group.id, kind: VisibleRangeRuleKind.restriction, filters: {favourite}),
      ],
    );
    await controller.saveGalleryGroup(draft);
    expect(controller.galleryGroupById(group.id)!.rules.single.filters, {favourite});
    expect(controller.galleryFilter, favourite);
  });

  test('a locked gallery freezes group switching and edits', () async {
    await controller.addGalleryGroup(name: 'Test');
    final rule = await controller.addRule(kind: VisibleRangeRuleKind.restriction, filters: {favourite});
    await controller.lock(permissions: VisibleRangePermissions.readOnly);

    expect(controller.locked, isTrue);
    expect(controller.canEdit, isFalse);
    await expectLater(controller.toggleRule(rule!.id), throwsStateError);
    await expectLater(controller.deleteRules({rule.id}), throwsStateError);
    await expectLater(controller.selectGalleryGroup(visibleRangeBuiltinGroupId('builtin.image')), throwsStateError);
    await expectLater(controller.addRule(kind: VisibleRangeRuleKind.restriction, filters: {image}, rangeId: controller.outside.id), throwsStateError);

    await controller.unlock();
    expect(controller.canEdit, isTrue);
  });

  test('quick lock reuses the last permissions preset', () async {
    await controller.lockWithPreset(VisibleRangeLockPreset.manageable);
    expect(controller.lastLockPreset, VisibleRangeLockPreset.manageable);
    expect(controller.gallery.permissions.edit, isTrue);

    await controller.unlock();
    await controller.lockWithPreset(controller.lastLockPreset);
    expect(controller.gallery.permissions.trash, isTrue);
  });

  test('the active conditions default to the section style', () async {
    expect(controller.activeStyle, VisibleRangeActiveStyle.section);
    expect(VisibleRangeActiveStyle.parse(null), VisibleRangeActiveStyle.section);
    expect(VisibleRangeActiveStyle.parse('compactChips'), VisibleRangeActiveStyle.compactChips);
    expect(VisibleRangeActiveStyle.parse('tiles'), VisibleRangeActiveStyle.tiles);
  });

  test('view preferences persist across a restart', () async {
    await controller.setActiveStyle(VisibleRangeActiveStyle.tiles);

    final restarted = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions());
    await restarted.init();
    expect(restarted.activeStyle, VisibleRangeActiveStyle.tiles);
  });

  test('the pinned injection mode is remembered only when asked', () async {
    await controller.setPinInjection(mode: VisibleRangeInjectionMode.park, remembered: true);
    final restarted = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions());
    await restarted.init();
    expect(restarted.pinInjectionRemembered, isTrue);
    expect(restarted.pinInjectionMode, VisibleRangeInjectionMode.park);
  });

  test('clearing the remember option forgets the stored injection mode', () async {
    await controller.setPinInjection(mode: VisibleRangeInjectionMode.park, remembered: true);
    // Unchecking the switch and saving is a write too: without it the next open
    // would still restore the old mode while the switch reads as off.
    await controller.setPinInjection(mode: VisibleRangeInjectionMode.enable, remembered: false);

    final restarted = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions());
    await restarted.init();
    expect(restarted.pinInjectionRemembered, isFalse);
    expect(restarted.pinInjectionMode, VisibleRangeInjectionMode.auto);
  });

  test('a defaults bump adds missing groups and keeps user work', () async {
    final userGroup = await controller.addGalleryGroup(name: 'Mine');

    // Pretend the install predates the current defaults version.
    final store = VisibleRangeStore(db);
    await store.writeState(VisibleRangeStore.keyDefaultsVersion, '1');
    await store.deleteRange(visibleRangeBuiltinGroupId('builtin.video'));

    final migrated = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions());
    await migrated.init();

    expect(migrated.galleryGroupById(visibleRangeBuiltinGroupId('builtin.video')), isNotNull);
    expect(migrated.galleryGroupById(userGroup.id)?.name, 'Mine');
    expect(await store.readState(VisibleRangeStore.keyDefaultsVersion), '${VisibleRangeStore.defaultsVersion}');
  });

  test('re-adding defaults restores a missing group with its declared sources', () async {
    final id = visibleRangeBuiltinGroupId('builtin.image');
    await controller.deleteGalleryGroups({id});
    expect(controller.galleryGroupById(id), isNull);

    final result = await controller.reAddDefaultPresets();

    expect(result.added, greaterThan(0));
    final restored = controller.galleryGroupById(id);
    expect(restored, isNotNull);
    expect(restored!.rulesOf(VisibleRangeRuleKind.source).single.filters, {image});
  });

  test('re-adding defaults skips groups that already exist', () async {
    final result = await controller.reAddDefaultPresets();
    expect(result.added, 0);
    expect(result.skipped, 2);
  });

  test('restriction and supplement defaults are seeded switched off in the outside pool', () async {
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    final withRules = [
      VisibleRangePresetDefinition(id: 'builtin.image', nameKey: 'visibleRangePresetImage', filters: {image}),
      VisibleRangePresetDefinition(id: 'builtin.restriction.image', nameKey: 'visibleRangePresetImage', kind: VisibleRangePresetKind.restriction, filters: {video}),
      VisibleRangePresetDefinition(id: 'builtin.supplement.favourite', nameKey: 'visibleRangePresetFavourite', kind: VisibleRangePresetKind.supplement, filters: {favourite}),
    ];
    final seeded = VisibleRangeController(injectedDatabase: fresh, presetLoader: () async => withRules);
    await seeded.init();

    final rules = seeded.outside.rules;
    expect(rules, hasLength(2));
    expect(rules.every((rule) => !rule.active), isTrue);
    expect(rules.map((rule) => rule.kind).toSet(), {VisibleRangeRuleKind.restriction, VisibleRangeRuleKind.supplement});
    expect(rules.every((rule) => rule.label.startsWith('@')), isTrue);
    // Seeded defaults never restrict the library by themselves.
    expect(seeded.gallery.isRestricted(outside: seeded.outside), isFalse);
  });

  test('a deleted outside default is restored switched off', () async {
    final fresh = AppDatabase(NativeDatabase.memory());
    addTearDown(fresh.close);
    final withRules = [
      VisibleRangePresetDefinition(id: 'builtin.image', nameKey: 'visibleRangePresetImage', filters: {image}),
      VisibleRangePresetDefinition(id: 'builtin.restriction.image', nameKey: 'visibleRangePresetImage', kind: VisibleRangePresetKind.restriction, filters: {video}),
    ];
    final seeded = VisibleRangeController(injectedDatabase: fresh, presetLoader: () async => withRules);
    await seeded.init();
    final rule = seeded.outside.rules.single;
    await seeded.deleteRules({rule.id});
    expect(seeded.outside.rules, isEmpty);

    final result = await seeded.reAddDefaultPresets();
    expect(result.added, 1);
    expect(seeded.outside.rules.single.id, rule.id);
    expect(seeded.outside.rules.single.active, isFalse);
  });

  group('temporary visible', () {
    test('creating a temporary entry set makes it current and remembers the return group', () async {
      final original = controller.currentGalleryGroupId;
      final group = await controller.createEntrySetGroup(entryIds: {3, 1, 2}, lifetime: const Duration(minutes: 30), lock: true);

      expect(controller.currentGalleryGroupId, group.id);
      expect(group.expiresAt, now + const Duration(minutes: 30).inMilliseconds);
      expect(group.transient, isTrue);
      expect(group.returnToGroupId, original);
      expect(group.locked, isTrue);
      final source = group.rulesOf(VisibleRangeRuleKind.source).single;
      expect(source.filters.single, isA<EntrySetFilter>());
      expect((source.filters.single as EntrySetFilter).ids, [1, 2, 3]);
      expect(controller.galleryFilter, isA<EntrySetFilter>());
      expect(controller.gallery.locked, isTrue);
    });

    test('a permanent entry set has no clock and no return target', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1}, temporary: false);

      expect(group.isTemporary, isFalse);
      expect(group.expiresAt, isNull);
      expect(group.returnToGroupId, isNull);
      expect(group.locked, isFalse);
      expect(controller.currentGalleryGroupId, group.id);
      expect(controller.galleryFilter, isA<EntrySetFilter>());
    });

    test('expiry restores the previous group and deletes a transient group even when locked', () async {
      final original = controller.currentGalleryGroupId;
      final group = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5), lock: true);

      now = group.expiresAt! + 1;
      await controller.checkExpiry();

      expect(controller.currentGalleryGroupId, original);
      expect(controller.galleryGroupById(group.id), isNull);
      expect(controller.gallery.locked, isFalse);
    });

    test('expiry clears a user-created temporary group instead of deleting it', () async {
      final original = await controller.addGalleryGroup(name: 'Original');
      final store = VisibleRangeStore(db);
      await store.saveRange(original.copyWith(expiresAt: now + 1000, returnToGroupId: VisibleRange.galleryRangeId, transient: false, locked: true));

      final restarted = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions(), clock: () => now + 2000);
      addTearDown(restarted.dispose);
      await restarted.init();

      final kept = restarted.galleryGroupById(original.id);
      expect(kept, isNotNull);
      expect(kept!.isTemporary, isFalse);
      expect(kept.expiresAt, isNull);
      expect(kept.returnToGroupId, isNull);
      expect(kept.locked, isFalse);
      expect(restarted.currentGalleryGroupId, VisibleRange.galleryRangeId);
    });

    test('the browsing getter falls back before the cleanup write lands', () async {
      final original = controller.currentGalleryGroupId;
      final group = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5), lock: true);

      now = group.expiresAt! + 1;

      expect(controller.gallery.id, original);
      expect(controller.gallery.locked, isFalse);
      // The row is still there until the timer's cleanup runs.
      expect(controller.galleryGroupById(group.id), isNotNull);
    });

    test('keeping a temporary group clears the clock and the session lock', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5), lock: true);
      await controller.unlock();
      await controller.keepTemporaryGroup(group.id);

      final kept = controller.galleryGroupById(group.id)!;
      expect(kept.isTemporary, isFalse);
      expect(kept.transient, isFalse);
      expect(kept.expiresAt, isNull);
      expect(kept.returnToGroupId, isNull);
      expect(kept.locked, isFalse);
      expect(controller.currentGalleryGroupId, group.id);
    });

    test('a new temporary view returns to the original group, not to another temporary one', () async {
      final original = controller.currentGalleryGroupId;
      final first = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5));
      final second = await controller.createEntrySetGroup(entryIds: {2}, lifetime: const Duration(minutes: 5));

      expect(first.returnToGroupId, original);
      expect(second.returnToGroupId, original);
    });

    test('ending a temporary group returns to its target and deletes it', () async {
      final original = controller.currentGalleryGroupId;
      final group = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5));

      await controller.endTemporaryGroup(group.id);

      expect(controller.currentGalleryGroupId, original);
      expect(controller.galleryGroupById(group.id), isNull);
    });

    test('startup removes an expired temporary group and restores its target', () async {
      final original = controller.currentGalleryGroupId;
      final group = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5), lock: true);

      now = group.expiresAt! + 1;
      final restarted = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions(), clock: () => now);
      addTearDown(restarted.dispose);
      await restarted.init();

      expect(restarted.currentGalleryGroupId, original);
      expect(restarted.galleryGroupById(group.id), isNull);
      expect(restarted.gallery.locked, isFalse);
    });

    test('a locked temporary group refuses keep and end until unlocked', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5), lock: true);

      await expectLater(controller.keepTemporaryGroup(group.id), throwsStateError);
      await expectLater(controller.endTemporaryGroup(group.id), throwsStateError);

      expect(controller.gallery.locked, isTrue);
      expect(controller.galleryGroupById(group.id), isNotNull);
    });

    test('a missing return target falls back to unrestricted', () async {
      final original = await controller.addGalleryGroup(name: 'Original');
      final group = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5));

      await controller.deleteGalleryGroups({original.id});
      now = group.expiresAt! + 1;
      await controller.checkExpiry();

      expect(controller.currentGalleryGroupId, VisibleRange.galleryRangeId);
      expect(controller.galleryGroupById(group.id), isNull);
    });

    test('deleting the current temporary group returns to its target', () async {
      final original = controller.currentGalleryGroupId;
      final group = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5));

      await controller.deleteGalleryGroups({group.id});

      expect(controller.currentGalleryGroupId, original);
    });
  });

  group('collection membership', () {
    test('adding entries unions them into the collection set', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1, 2}, temporary: false);

      final result = await controller.addEntrySetMembers(group.id, {2, 3});

      expect(result, isNotNull);
      expect(result!.changed, 1);
      expect(result.group.entrySetFilter!.ids, [1, 2, 3]);
      final reloaded = await VisibleRangeStore(db).loadRange(scope: VisibleRangeScope.gallery, ownerId: group.id);
      expect(reloaded!.entrySetFilter!.ids, [1, 2, 3]);
    });

    test('removing entries subtracts only the members present', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1, 2, 3}, temporary: false);

      final result = await controller.removeEntrySetMembers(group.id, {2, 9});

      expect(result!.changed, 1);
      expect(result.group.entrySetFilter!.ids, [1, 3]);
      expect((controller.galleryFilter! as EntrySetFilter).ids, [1, 3]);
    });

    test('removing the last member leaves an empty collection', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1}, temporary: false);

      final result = await controller.removeEntrySetMembers(group.id, {1});

      expect(result!.changed, 1);
      expect(result.group.entrySetFilter!.ids, isEmpty);
      expect(result.group.isEntrySetCollection, isTrue);
      expect((controller.galleryFilter! as EntrySetFilter).ids, isEmpty);
    });

    test('a no-op membership edit writes nothing', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1, 2}, temporary: false);
      final before = controller.galleryGroupById(group.id)!;

      final add = await controller.addEntrySetMembers(group.id, {1});
      final remove = await controller.removeEntrySetMembers(group.id, {9});

      expect(add!.changed, 0);
      expect(remove!.changed, 0);
      expect(controller.galleryGroupById(group.id), before);
    });

    test('a composed group refuses membership edits', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1}, temporary: false);
      await controller.addRule(kind: VisibleRangeRuleKind.restriction, filters: {image});

      expect(await controller.addEntrySetMembers(group.id, {2}), isNull);
      expect(await controller.removeEntrySetMembers(group.id, {1}), isNull);
      expect(controller.galleryGroupById(group.id)!.entrySetFilter, isNull);
    });

    test('a temporary group refuses membership edits', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5));

      expect(await controller.addEntrySetMembers(group.id, {2}), isNull);
      expect(await controller.removeEntrySetMembers(group.id, {1}), isNull);
    });

    test('a locked current collection refuses membership edits until unlocked', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1}, temporary: false);
      await controller.lockWithPreset(VisibleRangeLockPreset.readOnly);

      await expectLater(controller.addEntrySetMembers(group.id, {2}), throwsStateError);
      await expectLater(controller.removeEntrySetMembers(group.id, {1}), throwsStateError);

      await controller.unlock();
      expect((await controller.addEntrySetMembers(group.id, {2}))!.changed, 1);
    });

    test('a locked non-current collection is listed but not writable', () async {
      final store = VisibleRangeStore(db);
      const lockedId = 'group.locked';
      await store.saveRange(
        VisibleRange.emptyGroup(scope: VisibleRangeScope.gallery, id: lockedId, name: 'Locked', position: 1, now: now).copyWith(
          rules: [
            VisibleRangeRule(id: 'rule.locked', rangeId: lockedId, kind: VisibleRangeRuleKind.source, filters: {EntrySetFilter(const {1})}),
          ],
          locked: true,
        ),
      );
      final restarted = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions(), clock: () => now);
      addTearDown(restarted.dispose);
      await restarted.init();

      expect(restarted.currentGalleryGroupId, isNot(lockedId));
      expect(restarted.entrySetCollections.map((group) => group.id), contains(lockedId));
      expect(await restarted.addEntrySetMembers(lockedId, {2}), isNull);
      expect((await VisibleRangeStore(db).loadRange(scope: VisibleRangeScope.gallery, ownerId: lockedId))!.entrySetFilter!.ids, [1]);
    });

    test('editing membership preserves the rule and group fields', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1}, temporary: false, name: 'Trip');
      final ruleBefore = group.rules.single;
      now += 1000;

      final result = await controller.addEntrySetMembers(group.id, {2});

      final ruleAfter = result!.group.rules.single;
      expect(ruleAfter.id, ruleBefore.id);
      expect(ruleAfter.kind, ruleBefore.kind);
      expect(ruleAfter.label, ruleBefore.label);
      expect(ruleAfter.active, ruleBefore.active);
      expect(ruleAfter.position, ruleBefore.position);
      expect(result.group.name, 'Trip');
      expect(result.group.position, group.position);
      expect(result.group.updatedAt, now);
    });

    test('editing the current collection notifies browsing readers', () async {
      final group = await controller.createEntrySetGroup(entryIds: {1}, temporary: false);
      var notifications = 0;
      void listener() => notifications++;
      controller.addListener(listener);
      addTearDown(() => controller.removeListener(listener));

      await controller.addEntrySetMembers(group.id, {2});

      expect(notifications, 1);
      expect((controller.galleryFilter! as EntrySetFilter).ids, [1, 2]);
    });
  });
}
