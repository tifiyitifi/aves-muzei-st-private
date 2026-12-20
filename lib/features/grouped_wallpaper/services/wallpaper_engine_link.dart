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

/// What the page needs from the wallpaper engine.
///
/// The link depends on this interface instead of the engine class, so the page
/// never has to know how a frame is baked and a test can stand in for the engine.
abstract interface class WallpaperEngineConnection {
  /// Whether the grouped service is the current system wallpaper.
  Future<bool> isActive();

  /// Whether the bound service is actually alive.
  ///
  /// [isActive] only reports the system binding, which survives a crashed
  /// service (a reboot before the unlock), so the page asks both before it
  /// calls the wallpaper playing.
  Future<bool> isRunning();

  /// Where the wallpaper is bound and whether the launcher can pan it.
  Future<WallpaperCapability> capability();

  /// Whether the wallpaper was in use and the system dropped it.
  Future<bool> restoreOffer();

  /// Why the wallpaper should be offered back, for the notice's wording.
  Future<GroupedWallpaperRestoreReason> restoreReason();

  /// Whether the grouped wallpaper is explicitly turned off.
  Future<bool> isDisabled();

  /// The state the renderer is showing, or null when nothing was ever baked.
  Future<GroupedWallpaperState?> readState();

  /// [readState] moved to the slot the wallpaper engine is actually drawing.
  ///
  /// The renderer can promote a slot on its own, and a reload keeps drawing the
  /// slot it had, so `current` in `state.json` may name another photo than the
  /// one on screen. Surfaces that describe "the photo I am looking at" read this
  /// instead. [surface] selects the decoy frame when the group splits them.
  Future<GroupedWallpaperState?> readDisplayedState({WallpaperSurface surface});

  /// The state and the effect image on screen, read as one snapshot.
  ///
  /// The view page uses it so the title, the entry and the pixels it shows all
  /// describe the same frame, with the home or lock effect the renderer applied.
  Future<GroupedWallpaperDisplayedFrame?> readDisplayedFrame({WallpaperSurface surface});

  /// The frame the last bake wrote, ignoring what the renderer is drawing.
  ///
  /// A step that had to bake writes the new state and asks the renderer to
  /// reload it, but the reload is asynchronous: the displayed slot can still be
  /// the frame the step replaced. The page uses this right after a bake, then
  /// reads [readDisplayedFrame] again on resume when the renderer has caught up.
  Future<GroupedWallpaperDisplayedFrame?> readBakedFrame({WallpaperSurface surface});

  /// Absolute path of the image one surface draws, or null when there is none.
  ///
  /// The home surface returns the sharp base; the lock surface returns the final
  /// image with its effects and framing baked in (see the engine's override).
  Future<String?> currentPhotoPath({WallpaperSurface surface});

  /// Whether the system lock screen draws this app's live wallpaper.
  Future<GroupedWallpaperLockSurfaceStatus> lockSurfaceStatus();

  /// Keeps a frame ready for the saved group, without requiring the service to
  /// be the system wallpaper yet.
  Future<GroupedWallpaperSyncResult> prepare({bool activation = false});

  /// Re-bakes the saved current group and applies it now.
  Future<GroupedWallpaperSyncResult> syncNow();

  /// Re-applies the current group's auto-advance interval to the scheduler.
  Future<void> refreshSchedule();

  /// Records the explicit off/on switch without touching the current group.
  Future<void> setDisabled(bool disabled);

  /// Whether the wallpaper may show its notification bar.
  Future<bool> isNotificationEnabled();

  /// Records the notification bar switch and applies it now.
  Future<void> setNotification(bool enabled);

  /// Records where the bar may be shown; an empty set means no bar at all.
  Future<void> setNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> surfaces);

  /// Records which button set the unlocked bar shows and re-posts it.
  Future<void> setNotificationActions(GroupedWallpaperNotificationActions actions);

  /// Records how many photos the usage history keeps.
  Future<void> setHistoryLimit(int limit);

  /// Records how a photo change is animated and applies it now.
  Future<void> setTransition(GroupedWallpaperTransition transition);

  /// Records how many baked frames the renderer keeps on the GPU.
  Future<void> setFrameRetention(GroupedWallpaperFrameRetention retention);

  /// Drops the rewind stack after the usage history was cleared.
  Future<void> clearRewind();

  /// Drops usage records the user deleted from the history page.
  ///
  /// Only the playing group's walks are touched: the home rewind stack and the
  /// lock decoy's recent list. The photo on screen stays as the anchor.
  Future<void> pruneHistory(Iterable<GroupedWallpaperHistoryRecordKey> removed);

  /// Makes the wallpaper bar reflect the group-switch lock.
  Future<void> refreshLock();

  /// Shows the photo before the current one, when the history remembers one.
  Future<GroupedWallpaperSyncResult> previousArtwork();

  /// Shows the next new photo of the group, per the group's ordering.
  Future<GroupedWallpaperSyncResult> nextArtwork();

  /// Whether the entry belongs to the current group's home media set.
  Future<bool> containsEntry(int entryId);

  /// Whether the entry belongs to the current group's lock media set.
  Future<bool> containsLockEntry(int entryId);

  /// Shows the entry as the newest home photo, as a forward step would.
  Future<GroupedWallpaperSyncResult> showEntry(int entryId);

  /// Shows the entry on the lock decoy.
  Future<GroupedWallpaperSyncResult> showLockEntry(int entryId);

  /// Shows the queued neighbour in one texture swap, like a wallpaper tap.
  ///
  /// False means there is nothing to promote, so the caller has to use
  /// [previousArtwork] or [nextArtwork] instead.
  Future<bool> promotePhoto({required bool previous});

  /// Makes the next (`delta > 0`) or previous enabled group current.
  Future<GroupedWallpaperSyncResult> switchGroup(int delta);

  /// Makes the confirmed picker target current, exactly once.
  ///
  /// The target id is resolved against the committed groups, so walking from
  /// group 1 to 5 never applies 2, 3 and 4 on the way.
  Future<GroupedWallpaperSyncResult> switchGroupTo(String groupId);

  /// Steps the decoy lock surface to a new photo (the view page's action).
  Future<GroupedWallpaperSyncResult> nextLockArtwork();

  /// Steps the decoy lock surface back to a photo it already showed.
  Future<GroupedWallpaperSyncResult> previousLockArtwork();

  /// Opens the system live-wallpaper chooser for this service.
  Future<bool> openChooser();
}

/// The grouped wallpaper engine's hook into the page.
///
/// [isActive] and [isDisabled] are cached because the page's menu is built
/// synchronously: [refreshActive] re-probes when the page opens or resumes.
/// Until the engine is attached the entries stay greyed out with a reason, never
/// a silent success.
class WallpaperEngineLink {
  WallpaperEngineConnection? _connection;
  bool _active = false;
  bool _running = false;
  bool _disabled = false;
  bool _notification = true;
  GroupedWallpaperRestoreReason _restoreReason = GroupedWallpaperRestoreReason.none;

  /// Why the wallpaper should be offered back, as of the last
  /// [refreshRestoreOffer].
  GroupedWallpaperRestoreReason get restoreReason => _restoreReason;

  /// Whether the engine is wired to the platform channel.
  bool get isAttached => _connection != null;

  /// Whether the grouped wallpaper is the system wallpaper, as of the last
  /// [refreshActive].
  bool get isActive => isAttached && _active;

  /// Whether the bound wallpaper service is alive, as of the last
  /// [refreshActive].
  bool get isRunning => isAttached && _running;

  /// Whether the grouped wallpaper is explicitly turned off.
  bool get isDisabled => _disabled;

  /// Whether the wallpaper may show its notification bar, as of the last
  /// [refreshNotification].
  bool get notificationEnabled => _notification;

  /// Whether the grouped wallpaper is on screen and following its group.
  ///
  /// A disabled feature keeps its last frame, so it is not "playing" even while
  /// its service is still the system wallpaper. A bound but dead service is not
  /// playing either: the component outlives a crash.
  bool get isPlaying => isActive && isRunning && !_disabled;

  void attach(WallpaperEngineConnection connection) {
    _connection = connection;
  }

  void detach() {
    _connection = null;
    _active = false;
    _running = false;
    _disabled = false;
    _restoreReason = GroupedWallpaperRestoreReason.none;
  }

  /// Re-reads whether the grouped service is the current system wallpaper and
  /// whether the feature is turned on.
  Future<bool> refreshActive() async {
    final connection = _connection;
    if (connection == null) {
      _active = false;
      return false;
    }
    try {
      _active = await connection.isActive();
      // A bound service can still be dead (a reboot crash), so liveness is
      // asked only when the binding exists.
      _running = _active && await connection.isRunning();
    } catch (_) {
      // A failed probe is "not active": the page then explains why instead of
      // offering a sync that cannot apply anything.
      _active = false;
      _running = false;
    }
    return _active;
  }

  /// Where the wallpaper is bound and whether the launcher can pan it.
  ///
  /// A missing connection or a failing probe is [WallpaperCapability.unknown],
  /// which never narrows a frame.
  Future<WallpaperCapability> capability() async {
    final connection = _connection;
    if (connection == null) return WallpaperCapability.unknown;
    try {
      return await connection.capability();
    } catch (_) {
      return WallpaperCapability.unknown;
    }
  }

  /// Re-asks whether the wallpaper was in use and the system dropped it.
  ///
  /// The app asks on every return instead of trusting an older answer: the
  /// binding is lost while the app is away (an update), and it comes back when
  /// the user re-applies through the system chooser.
  Future<bool> refreshRestoreOffer() async {
    final connection = _connection;
    if (connection == null) {
      _restoreReason = GroupedWallpaperRestoreReason.none;
      return false;
    }
    try {
      _restoreReason = await connection.restoreReason();
    } catch (_) {
      // Without an answer there is nothing to offer: a wrong notice would send
      // the user to a picker that takes over a wallpaper they did not lose.
      _restoreReason = GroupedWallpaperRestoreReason.none;
    }
    return _restoreReason.isOffered;
  }

  /// Re-reads the explicit off switch, which the page may have just written.
  Future<void> refreshDisabled() async {
    final connection = _connection;
    if (connection == null) {
      _disabled = false;
      return;
    }
    try {
      _disabled = await connection.isDisabled();
    } catch (_) {
      // An unreadable flag is "on": the engine itself re-reads the saved value
      // before it bakes anything.
      _disabled = false;
    }
  }

  /// Re-reads the notification bar switch.
  Future<void> refreshNotification() async {
    final connection = _connection;
    if (connection == null) {
      _notification = true;
      return;
    }
    try {
      _notification = await connection.isNotificationEnabled();
    } catch (_) {
      // An unreadable flag is "on", like the off switch above.
      _notification = true;
    }
  }

  Future<GroupedWallpaperState?> readState() async => await _connection?.readState();

  Future<GroupedWallpaperState?> readDisplayedState({WallpaperSurface surface = WallpaperSurface.home}) async => await _connection?.readDisplayedState(surface: surface);

  Future<GroupedWallpaperDisplayedFrame?> readDisplayedFrame({WallpaperSurface surface = WallpaperSurface.home}) async => await _connection?.readDisplayedFrame(surface: surface);

  /// The frame the last bake wrote, ignoring the renderer's asynchronous reload.
  Future<GroupedWallpaperDisplayedFrame?> readBakedFrame({WallpaperSurface surface = WallpaperSurface.home}) async => await _connection?.readBakedFrame(surface: surface);

  Future<String?> currentPhotoPath({WallpaperSurface surface = WallpaperSurface.home}) async => await _connection?.currentPhotoPath(surface: surface);

  /// Whether the system lock screen draws this app's live wallpaper.
  Future<GroupedWallpaperLockSurfaceStatus> lockSurfaceStatus() async {
    try {
      return await _connection?.lockSurfaceStatus() ?? GroupedWallpaperLockSurfaceStatus.unknown;
    } catch (_) {
      return GroupedWallpaperLockSurfaceStatus.unknown;
    }
  }

  Future<GroupedWallpaperSyncResult> prepare() async => await _connection?.prepare() ?? GroupedWallpaperSyncResult.notActive;

  Future<GroupedWallpaperSyncResult> syncNow() async => await _connection?.syncNow() ?? GroupedWallpaperSyncResult.notActive;

  Future<void> refreshSchedule() async => await _connection?.refreshSchedule();

  Future<void> setDisabled(bool disabled) async {
    await _connection?.setDisabled(disabled);
    _disabled = disabled;
  }

  Future<void> setNotification(bool enabled) async {
    await _connection?.setNotification(enabled);
    _notification = enabled;
  }

  Future<void> setNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> surfaces) async => await _connection?.setNotificationSurfaces(surfaces);

  Future<void> setNotificationActions(GroupedWallpaperNotificationActions actions) async => await _connection?.setNotificationActions(actions);

  Future<void> setHistoryLimit(int limit) async => await _connection?.setHistoryLimit(limit);

  Future<void> setTransition(GroupedWallpaperTransition transition) async => await _connection?.setTransition(transition);

  Future<void> setFrameRetention(GroupedWallpaperFrameRetention retention) async => await _connection?.setFrameRetention(retention);

  Future<void> clearRewind() async => await _connection?.clearRewind();

  Future<void> pruneHistory(Iterable<GroupedWallpaperHistoryRecordKey> removed) async => await _connection?.pruneHistory(removed);

  Future<void> refreshLock() async => await _connection?.refreshLock();

  Future<GroupedWallpaperSyncResult> previousArtwork() async => await _connection?.previousArtwork() ?? GroupedWallpaperSyncResult.notActive;

  Future<GroupedWallpaperSyncResult> nextArtwork() async => await _connection?.nextArtwork() ?? GroupedWallpaperSyncResult.notActive;

  Future<bool> containsEntry(int entryId) async => await _connection?.containsEntry(entryId) ?? false;

  Future<bool> containsLockEntry(int entryId) async => await _connection?.containsLockEntry(entryId) ?? false;

  Future<GroupedWallpaperSyncResult> showEntry(int entryId) async => await _connection?.showEntry(entryId) ?? GroupedWallpaperSyncResult.notActive;

  Future<GroupedWallpaperSyncResult> showLockEntry(int entryId) async => await _connection?.showLockEntry(entryId) ?? GroupedWallpaperSyncResult.notActive;

  Future<bool> promotePhoto({required bool previous}) async => await _connection?.promotePhoto(previous: previous) ?? false;

  Future<GroupedWallpaperSyncResult> switchGroup(int delta) async => await _connection?.switchGroup(delta) ?? GroupedWallpaperSyncResult.notActive;

  Future<GroupedWallpaperSyncResult> switchGroupTo(String groupId) async => await _connection?.switchGroupTo(groupId) ?? GroupedWallpaperSyncResult.notActive;

  Future<GroupedWallpaperSyncResult> nextLockArtwork() async => await _connection?.nextLockArtwork() ?? GroupedWallpaperSyncResult.notActive;

  Future<GroupedWallpaperSyncResult> previousLockArtwork() async => await _connection?.previousLockArtwork() ?? GroupedWallpaperSyncResult.notActive;

  Future<bool> openChooser() async => await _connection?.openChooser() ?? false;
}

/// The process-wide engine link.
final wallpaperEngineLink = WallpaperEngineLink();
