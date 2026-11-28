import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/range_shortcut.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/services/range_shortcut_launch.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../helpers/sqlite3_loader.dart';

/// The launch state machine: what a range shortcut does to the current group
/// and to the global lock.
void main() {
  setUpAll(() {
    ensureSqlite3Loaded();
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  late AppDatabase db;
  late VisibleRangeController controller;
  late VisibleRange groupA, groupB;
  late int now;

  Future<VisibleRangeController> restart() async {
    final next = VisibleRangeController(injectedDatabase: db, presetLoader: () async => const [], clock: () => now);
    addTearDown(next.dispose);
    await next.init();
    return next;
  }

  RangeShortcutSpec spec(String groupId, RangeShortcutBehavior behavior, {VisibleRangeLockPreset preset = VisibleRangeLockPreset.readOnly, RangeShortcutWhenLocked whenLocked = RangeShortcutWhenLocked.keep}) {
    return RangeShortcutSpec(groupId: groupId, behavior: behavior, preset: preset, whenLocked: whenLocked);
  }

  Future<void> apply(RangeShortcutSpec spec, {VisibleRangeController? on}) async {
    final plan = planRangeShortcutLaunch(spec, on ?? controller);
    if (plan != null) {
      await applyRangeShortcutPlan(on ?? controller, plan);
    }
  }

  setUp(() async {
    now = DateTime.now().millisecondsSinceEpoch;
    db = AppDatabase(NativeDatabase.memory());
    controller = VisibleRangeController(injectedDatabase: db, presetLoader: () async => const [], clock: () => now);
    addTearDown(controller.dispose);
    await controller.init();
    groupA = await controller.addGalleryGroup(name: 'A', makeCurrent: false);
    groupB = await controller.addGalleryGroup(name: 'B', makeCurrent: false);
  });

  tearDown(() => db.close());

  test('an unlocked lock shortcut selects the target and locks it with the shortcut preset', () async {
    await apply(spec(groupB.id, RangeShortcutBehavior.lock, preset: VisibleRangeLockPreset.manageable));

    expect(controller.currentGalleryGroupId, groupB.id);
    expect(controller.gallery.locked, isTrue);
    expect(controller.gallery.permissions, VisibleRangePermissions.of(VisibleRangeLockPreset.manageable));
  });

  test('an unlocked toggle shortcut selects the target and locks it', () async {
    await apply(spec(groupB.id, RangeShortcutBehavior.toggle));

    expect(controller.currentGalleryGroupId, groupB.id);
    expect(controller.gallery.locked, isTrue);
    expect(controller.gallery.permissions, VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));
  });

  test('an unlocked accept shortcut selects the target without adding a lock', () async {
    await apply(spec(groupB.id, RangeShortcutBehavior.accept));

    expect(controller.currentGalleryGroupId, groupB.id);
    expect(controller.gallery.locked, isFalse);
  });

  test('a lock shortcut on the locked target re-applies the configured preset', () async {
    await controller.selectGalleryGroup(groupA.id);
    await controller.lock(permissions: VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));

    await apply(spec(groupA.id, RangeShortcutBehavior.lock, preset: VisibleRangeLockPreset.manageable));

    expect(controller.currentGalleryGroupId, groupA.id);
    expect(controller.gallery.locked, isTrue);
    expect(controller.gallery.permissions, VisibleRangePermissions.of(VisibleRangeLockPreset.manageable));
  });

  test('a toggle shortcut on the locked target unlocks it and keeps the target', () async {
    await controller.selectGalleryGroup(groupA.id);
    await controller.lock(permissions: VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));

    await apply(spec(groupA.id, RangeShortcutBehavior.toggle));

    expect(controller.currentGalleryGroupId, groupA.id);
    expect(controller.gallery.locked, isFalse);
  });

  test('an accept shortcut keeps a lock on the target', () async {
    await controller.selectGalleryGroup(groupA.id);
    await controller.lock(permissions: VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));

    await apply(spec(groupA.id, RangeShortcutBehavior.accept));

    expect(controller.currentGalleryGroupId, groupA.id);
    expect(controller.gallery.locked, isTrue);
  });

  test('a lock shortcut keeps another locked range when configured to keep', () async {
    await controller.selectGalleryGroup(groupA.id);
    await controller.lock(permissions: VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));

    await apply(spec(groupB.id, RangeShortcutBehavior.lock, whenLocked: RangeShortcutWhenLocked.keep));

    expect(controller.currentGalleryGroupId, groupA.id);
    expect(controller.gallery.locked, isTrue);
    expect(controller.gallery.permissions, VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));
  });

  test('a lock shortcut moves the lock to the target when configured to switch', () async {
    await controller.selectGalleryGroup(groupA.id);
    await controller.lock(permissions: VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));

    await apply(spec(groupB.id, RangeShortcutBehavior.lock, preset: VisibleRangeLockPreset.manageable, whenLocked: RangeShortcutWhenLocked.switchToThis));

    expect(controller.currentGalleryGroupId, groupB.id);
    expect(controller.gallery.locked, isTrue);
    expect(controller.gallery.permissions, VisibleRangePermissions.of(VisibleRangeLockPreset.manageable));
  });

  test('a toggle shortcut keeps another locked range when configured to keep', () async {
    await controller.selectGalleryGroup(groupA.id);
    await controller.lock(permissions: VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));

    await apply(spec(groupB.id, RangeShortcutBehavior.toggle, whenLocked: RangeShortcutWhenLocked.keep));

    expect(controller.currentGalleryGroupId, groupA.id);
    expect(controller.gallery.locked, isTrue);
  });

  test('a toggle shortcut switches to the target unlocked when configured to switch', () async {
    await controller.selectGalleryGroup(groupA.id);
    await controller.lock(permissions: VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));

    await apply(spec(groupB.id, RangeShortcutBehavior.toggle, whenLocked: RangeShortcutWhenLocked.switchToThis));

    expect(controller.currentGalleryGroupId, groupB.id);
    expect(controller.gallery.locked, isFalse);
  });

  test('an accept shortcut never moves another locked range', () async {
    await controller.selectGalleryGroup(groupA.id);
    await controller.lock(permissions: VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));

    await apply(spec(groupB.id, RangeShortcutBehavior.accept, whenLocked: RangeShortcutWhenLocked.switchToThis));

    expect(controller.currentGalleryGroupId, groupA.id);
    expect(controller.gallery.locked, isTrue);
  });

  test('a toggle that switches clears a stale lock on the target', () async {
    // A locked non-current group can survive a restore. A toggle that starts
    // locked must end unlocked even after selecting such a target.
    await VisibleRangeStore(db).saveRange(groupB.copyWith(locked: true, permissions: VisibleRangePermissions.readOnly));
    controller = await restart();
    await controller.selectGalleryGroup(groupA.id);
    await controller.lock(permissions: VisibleRangePermissions.of(VisibleRangeLockPreset.readOnly));

    await apply(spec(groupB.id, RangeShortcutBehavior.toggle, whenLocked: RangeShortcutWhenLocked.switchToThis));

    expect(controller.currentGalleryGroupId, groupB.id);
    expect(controller.gallery.locked, isFalse);
  });

  test('a missing group leaves the current range untouched', () async {
    await apply(spec('group.missing', RangeShortcutBehavior.lock));

    expect(controller.currentGalleryGroupId, VisibleRange.galleryRangeId);
    expect(controller.gallery.locked, isFalse);
  });

  test('the unrestricted sentinel is not a shortcut target', () async {
    await apply(spec(VisibleRange.galleryRangeId, RangeShortcutBehavior.lock));

    expect(controller.currentGalleryGroupId, VisibleRange.galleryRangeId);
    expect(controller.gallery.locked, isFalse);
  });

  test('a temporary group is not a shortcut target', () async {
    final temporary = await controller.createEntrySetGroup(entryIds: {1}, lifetime: const Duration(minutes: 5));

    await apply(spec(temporary.id, RangeShortcutBehavior.lock));

    expect(controller.currentGalleryGroupId, temporary.id);
    expect(controller.gallery.locked, isFalse);
  });

  test('unlocking a range does not stop the next lock launch from locking again', () async {
    await apply(spec(groupA.id, RangeShortcutBehavior.lock));
    expect(controller.gallery.locked, isTrue);

    await controller.unlock();
    expect(controller.gallery.locked, isFalse);

    await apply(spec(groupA.id, RangeShortcutBehavior.lock));
    expect(controller.gallery.locked, isTrue);
  });

  test('a lock survives a restart on the same group', () async {
    await apply(spec(groupA.id, RangeShortcutBehavior.lock, preset: VisibleRangeLockPreset.manageable));

    final restarted = await restart();

    expect(restarted.currentGalleryGroupId, groupA.id);
    expect(restarted.gallery.locked, isTrue);
    expect(restarted.gallery.permissions, VisibleRangePermissions.of(VisibleRangeLockPreset.manageable));
  });
}
