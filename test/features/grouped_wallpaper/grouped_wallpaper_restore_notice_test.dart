import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_state.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_frame_retention.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_entry.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_lock_surface_status.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_actions.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_restore_reason.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_transition.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_capability.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_restore_notice.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:flutter_test/flutter_test.dart';

/// `GroupedWallpaperRestoreNotice`: the app-side notice over the platform's
/// "the wallpaper was in use and is gone" answer.
void main() {
  late WallpaperEngineLink link;
  late _FakeConnection connection;
  late GroupedWallpaperRestoreNotice notice;

  setUp(() {
    link = WallpaperEngineLink();
    connection = _FakeConnection();
    notice = GroupedWallpaperRestoreNotice(link: link);
  });

  test('offers nothing until the platform says the wallpaper is gone', () async {
    link.attach(connection);

    expect(notice.isOffered, isFalse);
    await notice.refresh();
    expect(notice.isOffered, isFalse);

    connection.offer = true;
    await notice.refresh();
    expect(notice.isOffered, isTrue);
  });

  test('a detached link never offers', () async {
    await notice.refresh();

    expect(notice.isOffered, isFalse);
  });

  test('dismissing hides the loss the user already saw', () async {
    link.attach(connection);
    connection.offer = true;
    await notice.refresh();

    notice.dismiss();
    expect(notice.isOffered, isFalse);

    // The platform still reports the same loss; re-probing must not nag.
    await notice.refresh();
    expect(notice.isOffered, isFalse);
  });

  test('a fresh loss is offered again after the user dismissed an older one', () async {
    link.attach(connection);
    connection.offer = true;
    await notice.refresh();
    notice.dismiss();

    // Re-applied: the answer clears.
    connection.offer = false;
    await notice.refresh();
    expect(notice.isOffered, isFalse);

    // A later loss is a new event, not the one that was dismissed.
    connection.offer = true;
    await notice.refresh();
    expect(notice.isOffered, isTrue);
  });

  test('notifies only when the answer changes', () async {
    link.attach(connection);
    var notifications = 0;
    notice.addListener(() => notifications++);

    connection.offer = false;
    await notice.refresh();
    expect(notifications, 0);

    connection.offer = true;
    await notice.refresh();
    expect(notifications, 1);

    await notice.refresh();
    expect(notifications, 1);

    notice.dismiss();
    expect(notifications, 2);
  });

  test('a partial loss is offered with its own reason', () async {
    link.attach(connection);
    connection.offer = true;
    connection.reason = GroupedWallpaperRestoreReason.partial;

    await notice.refresh();

    expect(notice.isOffered, isTrue);
    expect(notice.reason, GroupedWallpaperRestoreReason.partial);
  });

  test('re-applying opens the system picker', () async {
    link.attach(connection);

    expect(await notice.reapply(), isTrue);
    expect(connection.chooserOpened, isTrue);
  });
}

class _FakeConnection implements WallpaperEngineConnection {
  bool offer = false;
  bool chooserOpened = false;
  GroupedWallpaperRestoreReason reason = GroupedWallpaperRestoreReason.stopped;

  @override
  Future<bool> isActive() async => false;

  @override
  Future<bool> isRunning() async => true;

  @override
  Future<WallpaperCapability> capability() async => WallpaperCapability.unknown;

  @override
  Future<bool> restoreOffer() async => offer;

  @override
  Future<GroupedWallpaperRestoreReason> restoreReason() async => offer ? reason : GroupedWallpaperRestoreReason.none;

  @override
  Future<bool> openChooser() async {
    chooserOpened = true;
    return true;
  }

  @override
  Future<bool> isDisabled() async => false;

  @override
  Future<GroupedWallpaperState?> readState() async => null;

  @override
  Future<GroupedWallpaperState?> readDisplayedState({WallpaperSurface surface = WallpaperSurface.home}) async => null;

  @override
  Future<GroupedWallpaperDisplayedFrame?> readDisplayedFrame({WallpaperSurface surface = WallpaperSurface.home}) async => null;

  @override
  Future<GroupedWallpaperDisplayedFrame?> readBakedFrame({WallpaperSurface surface = WallpaperSurface.home}) async => null;

  @override
  Future<String?> currentPhotoPath({WallpaperSurface surface = WallpaperSurface.home}) async => null;

  @override
  Future<GroupedWallpaperLockSurfaceStatus> lockSurfaceStatus() async => GroupedWallpaperLockSurfaceStatus.unknown;

  @override
  Future<GroupedWallpaperSyncResult> prepare({bool activation = false}) async => GroupedWallpaperSyncResult.notActive;

  @override
  Future<GroupedWallpaperSyncResult> syncNow() async => GroupedWallpaperSyncResult.notActive;

  @override
  Future<void> refreshSchedule() async {}

  @override
  Future<void> setDisabled(bool disabled) async {}

  @override
  Future<bool> isNotificationEnabled() async => false;

  @override
  Future<void> setNotification(bool enabled) async {}

  @override
  Future<void> setNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> surfaces) async {}

  @override
  Future<void> setNotificationActions(GroupedWallpaperNotificationActions actions) async {}

  @override
  Future<void> setTransition(GroupedWallpaperTransition transition) async {}

  @override
  Future<void> setFrameRetention(GroupedWallpaperFrameRetention retention) async {}

  @override
  Future<void> setHistoryLimit(int limit) async {}

  @override
  Future<void> clearRewind() async {}

  @override
  Future<void> pruneHistory(Iterable<GroupedWallpaperHistoryRecordKey> removed) async {}

  @override
  Future<void> refreshLock() async {}

  @override
  Future<GroupedWallpaperSyncResult> previousArtwork() async => GroupedWallpaperSyncResult.notActive;

  @override
  Future<GroupedWallpaperSyncResult> nextArtwork() async => GroupedWallpaperSyncResult.notActive;

  @override
  Future<bool> containsEntry(int entryId) async => false;

  @override
  Future<bool> containsLockEntry(int entryId) async => false;

  @override
  Future<GroupedWallpaperSyncResult> showEntry(int entryId) async => GroupedWallpaperSyncResult.notActive;

  @override
  Future<GroupedWallpaperSyncResult> showLockEntry(int entryId) async => GroupedWallpaperSyncResult.notActive;

  @override
  Future<bool> promotePhoto({required bool previous}) async => false;

  @override
  Future<GroupedWallpaperSyncResult> switchGroup(int delta) async => GroupedWallpaperSyncResult.notActive;

  @override
  Future<GroupedWallpaperSyncResult> switchGroupTo(String groupId) async => GroupedWallpaperSyncResult.notActive;

  @override
  Future<GroupedWallpaperSyncResult> nextLockArtwork() async => GroupedWallpaperSyncResult.notActive;

  @override
  Future<GroupedWallpaperSyncResult> previousLockArtwork() async => GroupedWallpaperSyncResult.notActive;
}
