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
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:flutter_test/flutter_test.dart';

/// `WallpaperEngineLink`: the page-facing contract, its cached active/disabled
/// flags and the inert behaviour before the engine attaches.
void main() {
  late WallpaperEngineLink link;
  late _FakeConnection connection;

  setUp(() {
    link = WallpaperEngineLink();
    connection = _FakeConnection();
  });

  test('a detached link is inert', () async {
    expect(link.isAttached, isFalse);
    expect(link.isActive, isFalse);
    expect(link.isDisabled, isFalse);
    expect(link.isPlaying, isFalse);
    expect(await link.refreshActive(), isFalse);
    expect(await link.readState(), isNull);
    expect(await link.prepare(), GroupedWallpaperSyncResult.notActive);
    expect(await link.syncNow(), GroupedWallpaperSyncResult.notActive);
    expect(await link.openChooser(), isFalse);
    // An unattached link cannot measure the device, and unknown never narrows.
    expect((await link.capability()).panVerdict, CapabilityVerdict.unknown);
  });

  test('refreshActive caches the probe result', () async {
    link.attach(connection);

    expect(link.isActive, isFalse);
    expect(await link.refreshActive(), isTrue);
    expect(link.isActive, isTrue);

    connection.active = false;
    // Still the cached value until the page asks again.
    expect(link.isActive, isTrue);
    expect(await link.refreshActive(), isFalse);
    expect(link.isActive, isFalse);
  });

  test('a failed probe counts as not active', () async {
    connection.error = StateError('channel gone');
    link.attach(connection);

    expect(await link.refreshActive(), isFalse);
    expect(link.isActive, isFalse);
  });

  test('restoreOffer is only true once the platform says so', () async {
    // Detached: nothing can be offered, whatever the platform would answer.
    expect(await link.refreshRestoreOffer(), isFalse);

    link.attach(connection);
    expect(await link.refreshRestoreOffer(), isFalse);

    connection.offer = true;
    expect(await link.refreshRestoreOffer(), isTrue);

    connection.offer = false;
    expect(await link.refreshRestoreOffer(), isFalse);
  });

  test('a failed restore probe offers nothing', () async {
    // A wrong offer would open a picker over a wallpaper the user still has.
    connection.error = StateError('channel gone');
    link.attach(connection);

    expect(await link.refreshRestoreOffer(), isFalse);
  });

  test('a bound service that is not running is not playing', () async {
    link.attach(connection);
    await link.refreshActive();
    await link.refreshDisabled();
    expect(link.isActive, isTrue);
    expect(link.isPlaying, isTrue);

    // The component stays bound after a crash, so liveness is its own answer.
    connection.running = false;
    await link.refreshActive();
    expect(link.isActive, isTrue);
    expect(link.isRunning, isFalse);
    expect(link.isPlaying, isFalse);
  });

  test('playing needs both the service on screen and the feature on', () async {
    link.attach(connection);
    await link.refreshActive();
    await link.refreshDisabled();
    expect(link.isPlaying, isTrue);

    // Turned off: the service keeps the last frame but the feature is not
    // following its group any more.
    await link.setDisabled(true);
    expect(link.isDisabled, isTrue);
    expect(link.isActive, isTrue);
    expect(link.isPlaying, isFalse);

    // The service is no longer the wallpaper: also not playing.
    await link.setDisabled(false);
    connection.active = false;
    await link.refreshActive();
    expect(link.isPlaying, isFalse);
  });

  test('refreshDisabled reads the saved switch', () async {
    link.attach(connection);
    connection.disabled = true;

    await link.refreshDisabled();

    expect(link.isDisabled, isTrue);
  });

  test('the notification switch is cached and written through', () async {
    link.attach(connection);
    connection.notification = false;

    expect(link.notificationEnabled, isTrue);
    await link.refreshNotification();
    expect(link.notificationEnabled, isFalse);

    await link.setNotification(true);
    expect(link.notificationEnabled, isTrue);
    expect(connection.notification, isTrue);
  });

  test('a detached link reports the notification as on', () async {
    expect(link.notificationEnabled, isTrue);
    await link.refreshNotification();
    expect(link.notificationEnabled, isTrue);
  });

  test('delegates the engine actions', () async {
    link.attach(connection);
    connection.state = const GroupedWallpaperState(
      status: GroupedWallpaperStatus.ready,
      groupNumber: 2,
      groupName: 'DCIM',
      current: 0,
      slots: [
        GroupedWallpaperSlot(id: 0, entryId: 7, uri: 'content://7', title: 'IMG_7', photo: 'slots/0/photo.png'),
      ],
    );

    expect((await link.readState())?.groupNumber, 2);
    expect(await link.prepare(), GroupedWallpaperSyncResult.unchanged);
    expect(connection.prepares, 1);
    expect(await link.syncNow(), GroupedWallpaperSyncResult.baked);
    expect(connection.syncs, 1);
    expect(await link.openChooser(), isTrue);
  });

  test('pruning the history walk is forwarded to the engine', () async {
    link.attach(connection);
    const key = (entryId: 7, groupId: 'group.1', surface: WallpaperSurface.home);

    await link.pruneHistory({key});

    expect(connection.pruned, {key});
  });

  test('detaching forgets the engine and the cached flags', () async {
    link.attach(connection);
    await link.refreshActive();
    await link.refreshDisabled();
    expect(link.isActive, isTrue);

    link.detach();

    expect(link.isAttached, isFalse);
    expect(link.isActive, isFalse);
    expect(link.isDisabled, isFalse);
    expect(await link.syncNow(), GroupedWallpaperSyncResult.notActive);
  });
}

class _FakeConnection implements WallpaperEngineConnection {
  bool active = true;
  bool running = true;
  bool disabled = false;
  Object? error;
  int prepares = 0;
  int syncs = 0;
  GroupedWallpaperState? state;

  @override
  Future<bool> isActive() async {
    final failure = error;
    if (failure != null) throw failure;
    return active;
  }

  @override
  Future<bool> isRunning() async {
    final failure = error;
    if (failure != null) throw failure;
    return running;
  }

  @override
  Future<WallpaperCapability> capability() async => WallpaperCapability.unknown;

  @override
  Future<bool> restoreOffer() async {
    final failure = error;
    if (failure != null) throw failure;
    return offer;
  }

  @override
  Future<GroupedWallpaperRestoreReason> restoreReason() async {
    final failure = error;
    if (failure != null) throw failure;
    return offer ? reason : GroupedWallpaperRestoreReason.none;
  }

  bool offer = false;
  GroupedWallpaperRestoreReason reason = GroupedWallpaperRestoreReason.stopped;

  @override
  Future<bool> isDisabled() async => disabled;

  @override
  Future<GroupedWallpaperState?> readState() async => state;

  @override
  Future<GroupedWallpaperState?> readDisplayedState({WallpaperSurface surface = WallpaperSurface.home}) async => state;

  @override
  Future<GroupedWallpaperDisplayedFrame?> readDisplayedFrame({WallpaperSurface surface = WallpaperSurface.home}) async => state == null ? null : GroupedWallpaperDisplayedFrame(state: state!, surface: surface);

  @override
  Future<GroupedWallpaperDisplayedFrame?> readBakedFrame({WallpaperSurface surface = WallpaperSurface.home}) async => state == null ? null : GroupedWallpaperDisplayedFrame(state: state!, surface: surface);

  @override
  Future<String?> currentPhotoPath({WallpaperSurface surface = WallpaperSurface.home}) async => null;

  @override
  Future<GroupedWallpaperLockSurfaceStatus> lockSurfaceStatus() async => GroupedWallpaperLockSurfaceStatus.unknown;

  @override
  Future<GroupedWallpaperSyncResult> prepare({bool activation = false}) async {
    prepares++;
    return GroupedWallpaperSyncResult.unchanged;
  }

  @override
  Future<GroupedWallpaperSyncResult> syncNow() async {
    syncs++;
    return GroupedWallpaperSyncResult.baked;
  }

  @override
  Future<void> refreshSchedule() async => schedules++;

  int schedules = 0;

  @override
  Future<void> setDisabled(bool disabled) async => this.disabled = disabled;

  @override
  Future<bool> isNotificationEnabled() async => notification;

  @override
  Future<void> setNotification(bool enabled) async => notification = enabled;

  bool notification = true;

  @override
  Future<void> setNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> surfaces) async => notificationSurfaces = surfaces;

  Set<GroupedWallpaperNotificationSurface> notificationSurfaces = GroupedWallpaperNotificationSurface.all;

  @override
  Future<void> setNotificationActions(GroupedWallpaperNotificationActions actions) async => notificationActions = actions;

  GroupedWallpaperNotificationActions notificationActions = GroupedWallpaperNotificationActions.defaultActions;

  @override
  Future<void> setHistoryLimit(int limit) async => historyLimit = limit;

  int historyLimit = 200;

  @override
  Future<void> setTransition(GroupedWallpaperTransition transition) async => this.transition = transition;

  GroupedWallpaperTransition transition = GroupedWallpaperTransition.defaultTransition;

  @override
  Future<void> setFrameRetention(GroupedWallpaperFrameRetention retention) async => frameRetention = retention;

  GroupedWallpaperFrameRetention frameRetention = GroupedWallpaperFrameRetention.defaultRetention;

  @override
  Future<void> clearRewind() async => rewinds++;

  int rewinds = 0;

  @override
  Future<void> pruneHistory(Iterable<GroupedWallpaperHistoryRecordKey> removed) async => pruned.addAll(removed);

  final pruned = <GroupedWallpaperHistoryRecordKey>{};

  @override
  Future<void> refreshLock() async {}

  @override
  Future<GroupedWallpaperSyncResult> previousArtwork() async => GroupedWallpaperSyncResult.unchanged;

  @override
  Future<GroupedWallpaperSyncResult> nextArtwork() async => GroupedWallpaperSyncResult.unchanged;

  @override
  Future<bool> containsEntry(int entryId) async => false;

  @override
  Future<bool> containsLockEntry(int entryId) async => false;

  @override
  Future<GroupedWallpaperSyncResult> showEntry(int entryId) async => GroupedWallpaperSyncResult.unchanged;

  @override
  Future<GroupedWallpaperSyncResult> showLockEntry(int entryId) async => GroupedWallpaperSyncResult.unchanged;

  @override
  Future<bool> promotePhoto({required bool previous}) async => false;

  @override
  Future<GroupedWallpaperSyncResult> switchGroup(int delta) async => GroupedWallpaperSyncResult.unchanged;

  @override
  Future<GroupedWallpaperSyncResult> switchGroupTo(String groupId) async => GroupedWallpaperSyncResult.unchanged;

  @override
  Future<GroupedWallpaperSyncResult> nextLockArtwork() async => GroupedWallpaperSyncResult.unchanged;

  @override
  Future<GroupedWallpaperSyncResult> previousLockArtwork() async => GroupedWallpaperSyncResult.unchanged;

  @override
  Future<bool> openChooser() async => true;
}
