import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:aves/features/grouped_wallpaper/engine/grouped_frame_baker.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_baker.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_bridge.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_entry_source.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_history_recorder.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_names.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_plan.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_state.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_state_store.dart';
import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_command.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_frame_retention.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_gestures.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_entry.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_limit.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_lock_surface_status.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_restore_reason.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_actions.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_transition.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_capability.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_frame_geometry.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_empty_notice.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_framing.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_auto_switch_service.dart';
import 'package:aves/features/wallpaper_lock/services/wallpaper_lock_service.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// The grouped wallpaper's control plane.
///
/// It owns the only writes to `state.json` and the slot photos: the current
/// group's media set is resolved in Dart (Aves has the EXIF-aware decoders and
/// the database), baked to cover-cropped PNGs, then the native renderer is asked
/// to reload.
///
/// Two entry points share the same pipeline:
/// - [prepare] keeps the queue ready for the saved group and never requires the
///   service to be the system wallpaper yet, because the system picker can take
///   a moment to hand it over;
/// - [syncNow] is the user asking for the next photo, and only applies while the
///   service really is the system wallpaper.
///
/// The queue is `previous → current → next`, both neighbours baked: the renderer
/// promotes either side without waiting for Flutter (a wallpaper tap goes
/// forward, the bar's "previous" goes back), records what it did in
/// `runtime.json`, and Dart refills the frame it left behind from the cache. So
/// stepping through the usage history needs no bake, in either direction.
class GroupedWallpaperEngine implements WallpaperEngineConnection {
  /// How many candidates one slot tries before giving up.
  ///
  /// A decode failure steps to the next photo instead of leaving the slot empty.
  static const int maxBakeAttempts = 5;

  final GroupedWallpaperPlatform platform;
  final GroupedFrameBaker frameBaker;
  final GroupedWallpaperPlanStore planStore;
  final GroupedWallpaperEntrySource entrySource;
  final GroupedWallpaperNameResolver nameResolver;
  final WallpaperEngineLink link;

  /// Writes the usage history; injectable so a test can assert the rows without
  /// opening a database.
  final GroupedWallpaperHistoryRecorder history;

  /// Clock, injectable so a test can assert the written `bakedAt`.
  final int Function() now;

  /// Whether the group-switch lock is on, injectable so a test does not need the
  /// lock service's database and encrypted store.
  final bool Function() _groupSwitchLocked;

  final Future<Size?> Function() _targetSize;

  /// Whether to bake the frame the step after the next one will want.
  ///
  /// A burst promotes the queued neighbour and then waits for the refill to bake
  /// the new one; doing that bake ahead of time turns the second step into a
  /// cache hit. It changes nothing else: the cursor, the rewind stack and
  /// `state.json` are only written by a real step.
  final bool prewarm;

  GroupedWallpaperStateStore? _store;

  /// The frame baked ahead of the queue, kept out of the cache's eviction.
  GroupedWallpaperSlot? _prewarmed;

  /// The last capability line logged, so a sync never repeats it.
  String? _lastCapabilityLog;

  /// Runs one pipeline at a time: the service's start request and the page's
  /// button must never bake two frames into the same file.
  Future<void> _queue = Future.value();

  new({
    required this.platform,
    GroupedFrameBaker? frameBaker,
    GroupedWallpaperPlanStore? planStore,
    GroupedWallpaperEntrySource? entrySource,
    GroupedWallpaperNameResolver? nameResolver,
    WallpaperEngineLink? link,
    GroupedWallpaperHistoryRecorder? history,
    Future<Size?> Function()? targetSize,
    int Function()? now,
    bool Function()? groupSwitchLocked,
    this.prewarm = true,
  }) : frameBaker = frameBaker ?? NativeFrameBaker(platform),
       planStore = planStore ?? SavedGroupedWallpaperPlanStore(),
       entrySource = entrySource ?? GroupedWallpaperDbEntrySource(),
       nameResolver = nameResolver ?? resolveGroupedWallpaperName,
       link = link ?? wallpaperEngineLink,
       history = history ?? DbGroupedWallpaperHistoryRecorder(),
       now = now ?? (() => DateTime.now().millisecondsSinceEpoch),
       _groupSwitchLocked = groupSwitchLocked ?? (() => wallpaperLockService.groupSwitchLocked),
       _targetSize = targetSize ?? platform.wallpaperSize;

  bool get isAttached => _store != null;

  /// Wires the engine to the platform channel and to the page's entries.
  ///
  /// Inert on a host without the service (desktop, tests): the page then keeps
  /// its entries greyed out instead of failing.
  Future<void> attach() async {
    if (_store != null) return;
    final root = await platform.stateRoot();
    if (root == null) return;
    final store = GroupedWallpaperStateStore(Directory(root));
    // Device-protected storage, readable before the first unlock: the snapshot
    // there is what the lock screen draws until this root becomes readable.
    final bootRoot = await platform.bootRoot();
    if (bootRoot != null) store.bootDir = Directory(bootRoot);
    await store.ensureLayout();
    // A crash or a kill leaves its staging file behind, and the frame cache only
    // deletes whole directories, so a kept key would keep the garbage forever.
    // Best effort inside, with an age threshold; awaited so no stale walk can run
    // beside the first bake or hold the root while the engine is torn down.
    await store.sweepTemporaries();
    _store = store;
    // The bar can lock without the app running, so its request is persisted on
    // disk: adopting it here is what keeps a tap from being lost between the tap
    // and the next start.
    final adoptedLock = await _adoptLockRequest();
    await _upgradeState();
    // The service asks for a frame when it starts, and that moment is also the
    // activation: the system picker may not have committed the switch yet, so
    // the request must not be filtered by `isActive`.
    platform.setSyncRequestHandler(
      onSyncRequested: () => unawaited(prepare(activation: true)),
      onCommand: (command) => unawaited(handleCommand(command)),
    );
    link.attach(this);
    final active = await link.refreshActive();
    await link.refreshDisabled();
    // The bar was showing a pending lock; the persisted one has to replace it,
    // or the group buttons stay greyed until the next bake.
    if (adoptedLock) await refreshLock();
    // A service the system killed never runs its cleanup, so its bar can outlive
    // the wallpaper. When this is no longer the system wallpaper, drop it now
    // instead of leaving it until the next boot.
    if (!active) await platform.cancelNotification();
  }

  void detach() {
    platform.setSyncRequestHandler();
    link.detach();
    _store = null;
    _prewarmed = null;
  }

  @override
  Future<bool> isActive() => platform.isActive();

  @override
  Future<bool> isRunning() => platform.isRunning();

  @override
  Future<WallpaperCapability> capability() => platform.capability();

  @override
  Future<bool> restoreOffer() => platform.restoreOffer();

  @override
  Future<GroupedWallpaperRestoreReason> restoreReason() => platform.restoreReason();

  @override
  Future<bool> isDisabled() async => (await planStore.load()).disabled;

  @override
  Future<bool> openChooser() => platform.openChooser();

  /// The state the renderer is showing, or null when nothing was ever baked.
  @override
  Future<GroupedWallpaperState?> readState() async => await _store?.readState();

  /// [readState] moved to the slot the wallpaper engine is actually drawing.
  @override
  Future<GroupedWallpaperState?> readDisplayedState({WallpaperSurface surface = WallpaperSurface.home}) async => (await readDisplayedFrame(surface: surface))?.state;

  /// The state, the slot drawn and the effect image, read in one snapshot.
  ///
  /// `state.json` is what Dart baked; the renderer may have promoted a slot on
  /// its own, or kept drawing one a reload no longer calls current. Reading
  /// `current` alone therefore describes a photo the user may not be looking at,
  /// which is what made the view page differ from the wallpaper.
  ///
  /// A slot id is only valid inside the generation that produced it, so the
  /// renderer's snapshot wins over resolving the id against this state. A
  /// missing or pruned slot falls back to the state: a stale answer beats none.
  ///
  /// [surface] picks which picture is described. The decoy lock frame is not a
  /// slot, so it is read straight from the state; the home frame follows the
  /// renderer's promotion as before.
  @override
  Future<GroupedWallpaperDisplayedFrame?> readDisplayedFrame({WallpaperSurface surface = WallpaperSurface.home}) async {
    final store = _store;
    final state = await store?.readState();
    if (store == null || state == null) return null;
    if (surface.isLock) {
      final lock = state.lock;
      return GroupedWallpaperDisplayedFrame(
        state: state,
        photoPath: lock == null ? null : store.lockPhotoOf(lock)?.path,
        lockScreen: true,
        surface: WallpaperSurface.lock,
      );
    }
    final displayed = await platform.displayedSlot();
    var selection = selectDisplayedSlot(state: state, displayed: displayed);
    var photo = selection.slot == null ? null : store.slotEffectPhotoOf(selection.slot!, lock: selection.lockScreen);
    // The renderer can still name a slot whose frame the cache has already
    // evicted, for example between a bake and the reload that adopts it. The
    // baked current is the photo the step produced, so describe it instead of
    // the empty placeholder.
    if (photo == null && state.currentSlot != null) {
      final current = state.currentSlot!;
      final currentPhoto = store.slotEffectPhotoOf(current, lock: false);
      if (currentPhoto != null) {
        selection = (state: state, slot: current, lockScreen: false);
        photo = currentPhoto;
      }
    }
    return GroupedWallpaperDisplayedFrame(
      state: selection.state,
      photoPath: photo?.path,
      lockScreen: selection.lockScreen,
      surface: WallpaperSurface.home,
    );
  }

  /// The frame the last bake wrote, ignoring what the renderer is drawing.
  ///
  /// A step that falls back to a bake writes the new state and asks the renderer
  /// to reload it, but the reload is asynchronous: reading the displayed slot
  /// right away would describe the frame the step just replaced. The page uses
  /// this after a bake so it names the photo the step produced, and reads
  /// [readDisplayedFrame] again on resume, when the renderer has caught up.
  @override
  Future<GroupedWallpaperDisplayedFrame?> readBakedFrame({WallpaperSurface surface = WallpaperSurface.home}) async {
    final store = _store;
    final state = await store?.readState();
    if (store == null || state == null) return null;
    if (surface.isLock) {
      final lock = state.lock;
      return GroupedWallpaperDisplayedFrame(
        state: state,
        photoPath: lock == null ? null : store.lockPhotoOf(lock)?.path,
        lockScreen: true,
        surface: WallpaperSurface.lock,
      );
    }
    final slot = state.currentSlot;
    return GroupedWallpaperDisplayedFrame(
      state: state,
      photoPath: slot == null ? null : store.slotEffectPhotoOf(slot, lock: false)?.path,
      lockScreen: false,
      surface: WallpaperSurface.home,
    );
  }

  /// Absolute path of the image one surface draws, for the effects editor.
  ///
  /// The home surface returns its sharp base, so the editor can filter it on the
  /// GPU as the sliders move. The lock surface returns its final file instead
  /// (the decoy, or the home queue's lock image): that file already has the lock
  /// effects and the lock framing baked in, so filtering it again would apply
  /// them twice.
  @override
  Future<String?> currentPhotoPath({WallpaperSurface surface = WallpaperSurface.home}) async {
    final state = await readDisplayedState(surface: surface);
    final store = _store;
    if (surface.isLock) {
      final lock = state?.lock;
      if (lock != null) return store?.lockPhotoOf(lock)?.path;
      // No split: the lock screen draws the home queue through its lock image,
      // which may be the sharp home base when the lock effects are the identity.
      final slot = state?.currentSlot;
      return slot == null || store == null ? null : store.slotEffectPhotoOf(slot, lock: true)?.path;
    }
    final slot = state?.currentSlot;
    if (slot == null) return null;
    return store?.slotPhotoOf(slot)?.path;
  }

  @override
  Future<GroupedWallpaperLockSurfaceStatus> lockSurfaceStatus() => platform.lockSurfaceStatus();

  /// Records the explicit off/on switch without touching the current group.
  @override
  Future<void> setDisabled(bool disabled) async {
    await planStore.setDisabled(disabled);
    await link.refreshDisabled();
  }

  @override
  Future<bool> isNotificationEnabled() async => (await planStore.load()).notification;

  /// Records whether the wallpaper may show its notification bar.
  ///
  /// The bar belongs to the service, so the flag has to reach `state.json` even
  /// when no frame is baked: the app rewrites the state the service is reading and
  /// then asks it to refresh, which is what makes the toggle immediate.
  @override
  Future<void> setNotification(bool enabled) => setNotificationSurfaces(enabled ? GroupedWallpaperNotificationSurface.all : const {});

  /// Records where the bar may be shown and re-posts (or drops) it now.
  ///
  /// Like the on/off switch, the surfaces have to reach `state.json` even when no
  /// frame is baked: the service reads the placement from there and switches its
  /// foreground state with the keyguard. The generation is kept so the frame on
  /// screen does not move.
  @override
  Future<void> setNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> surfaces) => _serialize(() async {
    await planStore.setNotificationSurfaces(surfaces);
    final store = _store;
    if (store != null) {
      final state = await store.readState();
      if (state != null) {
        await store.writeState(state.copyWith(notification: surfaces.isNotEmpty, notificationSurfaces: surfaces));
      }
    }
    await platform.refreshNotification();
  });

  /// Records which button set the unlocked bar shows and re-posts it.
  ///
  /// Like the notification switch, the value has to reach `state.json` even when
  /// no frame is baked, and the rewrite keeps the generation so the frame on
  /// screen does not move. The lock screen ignores the value: it always offers
  /// the group actions, which is what stops a stray tap from leaving the group
  /// the lock is protecting.
  @override
  Future<void> setNotificationActions(GroupedWallpaperNotificationActions actions) => _serialize(() async {
    await planStore.setNotificationActions(actions);
    final store = _store;
    if (store != null) {
      final state = await store.readState();
      if (state != null && state.notificationActions != actions) {
        await store.writeState(state.copyWith(notificationActions: actions));
      }
    }
    await platform.refreshNotification();
  });

  /// Shows the queued neighbour without waiting for a bake.
  ///
  /// This is the same move a next-photo gesture makes: the live renderer
  /// promotes the slot it already uploaded, so the frame changes in one texture
  /// swap. It only works on the home queue with that neighbour baked; the caller
  /// falls back to [nextArtwork] or [previousArtwork] when this answers false.
  /// The freed slot is refilled in the background, and the step restarts the
  /// auto-advance countdown exactly like an explicit step does.
  @override
  Future<bool> promotePhoto({required bool previous}) {
    return _serialize(() async {
      final promoted = await platform.promotePhoto(previous: previous);
      if (!promoted) return false;
      try {
        await _restartAutoAdvance(await planStore.load());
      } catch (error, stack) {
        // The frame has already changed: a failed countdown restart must not
        // surface as a step that did nothing.
        groupedWallpaperLog.w('failed to restart the auto-advance after a promotion', error, stack);
      }
      // Not awaited: the frame on screen has already changed, and the refill only
      // decides whether the next step is instant too.
      unawaited(prepare());
      groupedWallpaperLog.d('promote from app previous=$previous');
      return true;
    });
  }

  /// Records how many photos the usage history keeps and tells the bar about it.
  ///
  /// The value travels with the state so the notification can grey its "previous"
  /// button without asking the app. No generation bump: the frame on screen does
  /// not change, and a bump would cost a re-bake. Lowering the limit trims the
  /// rewind stack now, so "previous" cannot walk further back than the records
  /// the user chose to keep.
  @override
  Future<void> setHistoryLimit(int limit) {
    return _serialize(() async {
      final value = GroupedWallpaperHistoryLimit.sanitize(limit);
      await planStore.setHistoryLimit(value);
      final store = _store;
      if (store == null) return;
      final state = await store.readState();
      if (state == null) return;
      final kept = value <= 0 ? const <GroupedWallpaperRewindEntry>[] : state.rewind.take(value).toList(growable: false);
      // The current photo must stay the anchor even when the new limit is
      // smaller than how far the user had walked back.
      final current = state.currentSlot;
      final currentKept = current != null && state.rewindCursor < kept.length && kept[state.rewindCursor].entryId == current.entryId;
      final rewind = currentKept || current == null ? kept : <GroupedWallpaperRewindEntry>[GroupedWallpaperRewindEntry(entryId: current.entryId)];
      final rewindCursor = currentKept ? state.rewindCursor : 0;
      // The baked previous neighbour must not outlive the window it belonged
      // to: otherwise "previous" walks to a record the new limit just dropped.
      final previousKept = state.previousSlot != null && rewind.any((record) => record.entryId == state.previousSlot!.entryId);
      final previous = previousKept ? state.previous : -1;
      if (state.historyLimit == value && state.rewind.length == rewind.length && state.rewindCursor == rewindCursor && state.previous == previous) return;
      final updated = state.copyWith(historyLimit: value, rewind: rewind, rewindCursor: rewindCursor, previous: previous);
      await store.writeState(updated);
      await store.pruneFrames(keep: _keepPaths(updated), maxFrames: _frameCacheDepthFor(value));
      await platform.refreshNotification();
    });
  }

  /// Records the photo-change animation and applies it now.
  ///
  /// The duration travels in `state.json` because the renderer fades on its own,
  /// without asking Dart. Rewriting the state keeps the same generation, so the
  /// frame on screen does not move, and the reload is what makes a new value take
  /// effect before the next bake.
  @override
  Future<void> setTransition(GroupedWallpaperTransition transition) {
    return _serialize(() async {
      await planStore.setTransition(transition);
      final store = _store;
      if (store == null) return;
      final state = await store.readState();
      if (state == null || state.transitionMs == transition.durationMs) return;
      await store.writeState(state.copyWith(transitionMs: transition.durationMs));
      await platform.reload();
    });
  }

  /// Records how many baked frames the renderer keeps on the GPU.
  ///
  /// Like the animation duration, the switch travels in `state.json` because the
  /// renderer decodes and evicts frames on its own. Rewriting the state keeps the
  /// same generation, and the reload applies the new value to the frame already
  /// on screen instead of waiting for the next bake.
  @override
  Future<void> setFrameRetention(GroupedWallpaperFrameRetention retention) {
    return _serialize(() async {
      await planStore.setFrameRetention(retention);
      final store = _store;
      if (store == null) return;
      final state = await store.readState();
      if (state == null || state.frameRetention == retention) return;
      await store.writeState(state.copyWith(frameRetention: retention));
      await platform.reload();
    });
  }

  /// Drops the rewind stack after the usage history was cleared.
  ///
  /// The stack is the usage history as the wallpaper navigates it, so clearing
  /// the records must make "previous" unavailable instead of keeping a private
  /// copy of them. The current photo stays as the anchor.
  @override
  Future<void> clearRewind() {
    return _serialize(() async {
      final store = _store;
      if (store == null) return;
      final state = await store.readState();
      if (state == null) return;
      final current = state.currentSlot;
      final rewind = current == null ? const <GroupedWallpaperRewindEntry>[] : [GroupedWallpaperRewindEntry(entryId: current.entryId)];
      // The lock decoy keeps its own walk of the same history: clearing the
      // records must reset it too, or "previous lock photo" walks a private
      // copy of what the user just removed.
      final lock = state.lock;
      final lockKept = lock?.withRecent([
        if (lock.entryId > 0) GroupedWallpaperRecentEntry(entryId: lock.entryId, uri: lock.uri, title: lock.title, groupId: state.groupId),
      ]);
      final lockChanged = lockKept != null && lockKept != lock;
      if (state.rewind.length == rewind.length && state.rewindCursor == 0 && !lockChanged) return;
      final cleared = state.copyWith(generation: state.generation + 1, rewind: rewind, rewindCursor: 0, previous: -1, lock: lockKept);
      await store.writeState(cleared);
      // The frames of the cleared records are the same private copy: dropping the
      // records must drop them too, not just hide the button.
      _prewarmed = null;
      await store.clearFrames(keep: _keepPaths(cleared));
      await platform.reload();
      await platform.refreshNotification();
    });
  }

  /// Drops usage records the user deleted from the history page.
  ///
  /// The rows live in the app database, but the walks that navigate them live
  /// here: the home rewind stack and the lock decoy's recent list. Only the
  /// playing group's records are removed; another group's walk is never touched
  /// by a delete made from this group's history.
  @override
  Future<void> pruneHistory(Iterable<GroupedWallpaperHistoryRecordKey> removed) {
    final keys = removed.toList(growable: false);
    if (keys.isEmpty) return Future.value();
    return _serialize(() async {
      final store = _store;
      if (store == null) return;
      final state = await store.readState();
      if (state == null) return;
      final groupId = state.groupId;
      if (groupId.isEmpty) return;
      final home = <int>{
        for (final key in keys)
          if (key.groupId == groupId && key.surface == WallpaperSurface.home) key.entryId,
      };
      final lock = <int>{
        for (final key in keys)
          if (key.groupId == groupId && key.surface == WallpaperSurface.lock) key.entryId,
      };
      final pruned = state.withoutHistoryRecords(homeEntryIds: home, lockEntryIds: lock);
      if (identical(pruned, state)) return;
      // A generation bump makes the renderer drop a neighbour it can no longer
      // show, exactly like a history-limit trim.
      await store.writeState(pruned.copyWith(generation: state.generation + 1));
      await platform.reload();
      await platform.refreshNotification();
    });
  }

  /// Keeps the queue ready for the saved group, whether or not the grouped
  /// service is the system wallpaper yet.
  ///
  /// [activation] is the service telling us it was just created. Only then does
  /// "no group is current" fall back to the first enabled group: a restart of an
  /// install the user turned off must stay off.
  ///
  /// The slot the renderer promoted is read from `runtime.json` inside the run,
  /// so the refill never adopts a promotion the renderer did not write yet.
  @override
  Future<GroupedWallpaperSyncResult> prepare({bool activation = false}) {
    return _enqueue(() => _run(advance: false, requireActive: false, activation: activation));
  }

  /// Re-bakes the saved current group and applies it now.
  ///
  /// Only meaningful while the grouped wallpaper is the system wallpaper: writing
  /// a frame the renderer is not showing would claim a change that never happened.
  @override
  Future<GroupedWallpaperSyncResult> syncNow() {
    return _enqueue(() => _run(advance: true, requireActive: true, activation: false));
  }

  /// One run driven by the background worker.
  ///
  /// The worker gates each surface on whether the user has seen its current
  /// photo, so it names both flags instead of this method deriving them. A
  /// scheduled run leaves the countdown to the native scheduler: [scheduled]
  /// suppresses Dart's restart, which would queue a second advance.
  Future<GroupedWallpaperSyncResult> refill({required bool advance, bool? advanceLock}) {
    return _enqueue(
      () => _run(
        advance: advance,
        advanceLock: advanceLock ?? advance,
        requireActive: false,
        activation: false,
        scheduled: true,
      ),
    );
  }

  /// Freezes or resumes the wallpaper without baking anything.
  ///
  /// Only the flag and the generation change, so the renderer keeps the frame it
  /// already uploaded and simply stops promoting. The notification reads the new
  /// flag on the reload it gets from the same write. A frozen wallpaper also stops
  /// waking up for auto-advance; resuming starts a fresh countdown.
  /// Re-applies the current group's auto-advance interval to the scheduler.
  ///
  /// The page calls this after editing a group's interval or ordering: the values
  /// only affect the schedule, so no frame is re-baked.
  @override
  Future<void> refreshSchedule() {
    return _serialize(() async => _scheduleAutoAdvance(await planStore.load()));
  }

  /// Records the group-switch lock and re-posts the bar.
  ///
  /// Only the bar's group buttons change: the photo on screen and the queue are
  /// untouched, so this never bakes.
  @override
  Future<void> refreshLock() {
    return _serialize(() async {
      final store = _store;
      if (store == null) return;
      final state = await store.readState();
      if (state == null) return;
      final locked = _groupSwitchLocked();
      final lockedGroupId = wallpaperLockService.groupSwitchLockedGroupId ?? '';
      final changed = state.switchLocked != locked || state.switchLockedGroupId != lockedGroupId;
      if (changed) {
        await store.writeState(state.copyWith(generation: state.generation + 1, switchLocked: locked, switchLockedGroupId: lockedGroupId));
        await platform.reload();
        await platform.refreshNotification();
      }
      groupedWallpaperLog.i('refreshLock switchLocked=$locked wrote=$changed');
    });
  }

  /// Makes the next (`delta > 0`) or previous enabled group current and bakes it.
  ///
  /// A locked target range still displays: baking only reads the range, so the
  /// lock protects editing and browsing, not which group the wallpaper shows.
  /// The group-switch lock is the one guard: a stale bar or the view page could
  /// still send the step, so it is refused here rather than only in the menu.
  @override
  Future<GroupedWallpaperSyncResult> switchGroup(int delta) {
    return _serialize(() async {
      if (_refuseLockedGroupSwitch()) return GroupedWallpaperSyncResult.unchanged;
      final plan = await planStore.switchGroup(delta);
      if (plan.isNone) return GroupedWallpaperSyncResult.unchanged;
      return _run(advance: false, requireActive: false, activation: false);
    });
  }

  /// Shows the group the notification selected and baked only on confirm.
  ///
  /// The bar walks the target without touching the wallpaper, then sends its id:
  /// resolving the id once here skips the intermediate groups entirely. The
  /// group-switch lock only accepts a return to the locked group, which keeps a
  /// confirmed switch from leaving the group the lock protects.
  @override
  Future<GroupedWallpaperSyncResult> switchGroupTo(String groupId) {
    return _serialize(() async {
      if (groupId.isEmpty || _refuseLockedGroupSwitch(groupId)) return GroupedWallpaperSyncResult.unchanged;
      final plan = await planStore.switchGroupTo(groupId);
      if (plan == null || plan.isNone) return GroupedWallpaperSyncResult.unchanged;
      return _run(advance: false, requireActive: false, activation: false);
    });
  }

  /// Shows the older usage record when the walk still has one.
  @override
  Future<GroupedWallpaperSyncResult> previousArtwork() => _enqueue(() => _runRewind(1));

  /// Shows the next new photo of the group, per the group's ordering.
  ///
  /// It never walks the usage records: older photos are browsed from the
  /// history page, so the forward step always follows the ordering.
  @override
  Future<GroupedWallpaperSyncResult> nextArtwork() => _enqueue(() => _run(advance: true, requireActive: false, activation: false));

  /// Whether [entryId] belongs to the current group's home media set.
  @override
  Future<bool> containsEntry(int entryId) async {
    final plan = await planStore.load();
    if (plan.disabled || plan.isNone) return false;
    return await entrySource.entryById(plan.range, entryId) != null;
  }

  /// Whether [entryId] belongs to the current group's lock media set.
  @override
  Future<bool> containsLockEntry(int entryId) async {
    final plan = await planStore.load();
    final range = plan.lockRange;
    if (plan.disabled || plan.isNone || range == null) return false;
    return await entrySource.entryById(range, entryId) != null;
  }

  /// Shows [entryId] as the newest home photo, as if a forward step picked it.
  ///
  /// The photo must already belong to the group; callers that take it from
  /// outside the range add a one-entry source first. The result is the same as a
  /// next step that happened to name this photo: it becomes current, the old
  /// frame stays as `previous`, the usage history records it, and the next photo
  /// is pre-baked.
  @override
  Future<GroupedWallpaperSyncResult> showEntry(int entryId) => _enqueue(() => _showEntry(entryId));

  /// Shows [entryId] on the lock decoy, as if it had been the decoy's next pick.
  @override
  Future<GroupedWallpaperSyncResult> showLockEntry(int entryId) {
    return _enqueue(() async {
      final store = _store;
      if (store == null) return GroupedWallpaperSyncResult.notActive;
      final plan = await planStore.load();
      if (plan.disabled || plan.isNone || !plan.hasLockRange) return GroupedWallpaperSyncResult.unchanged;
      final state = await store.readState();
      final surface = await _resolveTargetSize();
      return _syncLock(
        store,
        plan,
        surface,
        advance: false,
        forceEntryId: entryId,
        orderingChanged: state != null && state.ordering != plan.ordering,
      );
    });
  }

  /// Refuses a group switch sent by the notification while its lock is on.
  ///
  /// The native bar already greys those buttons, so this only covers a bar
  /// posted before the lock changed. A confirmed target may still return to the
  /// locked group: the lock freezes leaving it, not coming back to it.
  bool _refuseLockedGroupSwitch([String? targetGroupId]) {
    if (!_groupSwitchLocked()) return false;
    final lockedGroupId = wallpaperLockService.groupSwitchLockedGroupId;
    if (targetGroupId != null && lockedGroupId != null && lockedGroupId.isNotEmpty && targetGroupId == lockedGroupId) return false;
    groupedWallpaperLog.i('ignoring a group switch: group switching is locked');
    return true;
  }

  /// Runs a command sent by the notification.
  Future<void> handleCommand(String command) async {
    const switchGroupToPrefix = GroupedWallpaperCommand.switchGroupToPrefix;
    if (command.startsWith(switchGroupToPrefix)) {
      await switchGroupTo(command.substring(switchGroupToPrefix.length));
      return;
    }
    final parsed = GroupedWallpaperCommand.tryParse(command);
    if (parsed == null) {
      groupedWallpaperLog.w('ignoring unknown wallpaper command $command');
      return;
    }
    switch (parsed) {
      case GroupedWallpaperCommand.previousArtwork:
        await previousArtwork();
      case GroupedWallpaperCommand.nextArtwork:
        await nextArtwork();
      case GroupedWallpaperCommand.nextGroup:
        if (_refuseLockedGroupSwitch()) return;
        await switchGroup(1);
      case GroupedWallpaperCommand.previousGroup:
        if (_refuseLockedGroupSwitch()) return;
        await switchGroup(-1);
      case GroupedWallpaperCommand.lockGroup:
        await _lockGroupFromBar();
      case GroupedWallpaperCommand.applyAutoSwitch:
        await wallpaperAutoSwitchService.evaluate();
    }
  }

  /// Locks the group on screen, as the notification's lock button asks.
  ///
  /// The bar already shows the lock and greys the group buttons, so this only
  /// persists it: the app's own guard is what refuses the next switch, and the
  /// refreshed state tells the bar that the lock is real instead of pending.
  Future<void> _lockGroupFromBar() async {
    if (await _adoptLockRequest()) {
      await refreshLock();
      return;
    }
    final groupId = (await _store?.readState())?.groupId ?? '';
    if (groupId.isEmpty || groupId == wallpaperGroupNoneId) {
      groupedWallpaperLog.w('ignoring a group lock with no group on screen');
      return;
    }
    await wallpaperLockService.init();
    await wallpaperLockService.lockGroup(groupId);
    await refreshLock();
    groupedWallpaperLog.i('lock.bar applied group=$groupId');
  }

  /// Rewrites a state from before the rewind stack.
  ///
  /// Parsing seeds the stack from `recent`; writing it back also puts
  /// `canPrevious` in `state.json`, so the bar stops greying "previous" without
  /// waiting for the next photo.
  Future<void> _upgradeState() async {
    final store = _store;
    if (store == null) return;
    try {
      // The headless worker can attach on the same root at the same moment: the
      // read-modify-write must run under the writer lock like every other write,
      // or the upgrade can overwrite a newer bake with its stale snapshot.
      final upgraded = await store.runExclusive(() async {
        final state = await store.readState();
        if (state == null || !state.needsUpgrade) return null;
        await store.writeState(state.copyWith(version: GroupedWallpaperState.currentVersion, needsUpgrade: false));
        return state;
      });
      if (upgraded == null) return;
      await platform.refreshNotification();
      groupedWallpaperLog.i('state upgraded version=${upgraded.version} -> ${GroupedWallpaperState.currentVersion}');
    } catch (error, stack) {
      // A failed upgrade must not keep the engine from attaching.
      groupedWallpaperLog.w('failed to upgrade the wallpaper state', error, stack);
    }
  }

  /// Persists a lock the notification recorded while the app was not listening.
  ///
  /// The request names the group that was on screen at tap time, so a group switch
  /// that completed in between cannot move the lock to another group.
  ///
  /// @return whether a request was waiting.
  Future<bool> _adoptLockRequest() async {
    final store = _store;
    if (store == null) return false;
    final groupId = await store.readLockRequest();
    if (groupId == null) return false;
    await wallpaperLockService.init();
    await wallpaperLockService.lockGroup(groupId);
    await store.clearLockRequest();
    groupedWallpaperLog.i('lock.request adopted group=$groupId');
    return true;
  }

  Future<GroupedWallpaperSyncResult> _enqueue(Future<GroupedWallpaperSyncResult> Function() body) => _serialize(body);

  /// Runs [body] after every earlier run, and keeps the queue alive after a
  /// failure so one bad bake cannot disable the engine for the session.
  Future<T> _serialize<T>(Future<T> Function() body) {
    // The in-isolate queue alone cannot fence the background worker: both
    // isolates read `state.json`, bump its generation and write it back. The
    // file lock makes the read-modify-write cross-process atomic.
    final result = _queue.then((_) async {
      final store = _store;
      if (store == null) return await body();
      return await store.runExclusive(body);
    });
    _queue = result.then((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<GroupedWallpaperSyncResult> _run({
    required bool advance,
    required bool requireActive,
    required bool activation,
    bool advanceLock = false,
    bool scheduled = false,
  }) async {
    final store = _store;
    if (store == null) return GroupedWallpaperSyncResult.notActive;
    if (requireActive && !await platform.isActive()) {
      await link.refreshActive();
      return GroupedWallpaperSyncResult.notActive;
    }
    await link.refreshActive();

    GroupedWallpaperPlan? plan;
    GroupedWallpaperState? previous;
    try {
      // Read the frame first: if the plan cannot be read, the failure path must
      // still know what to keep on screen.
      previous = await store.readState();
      plan = await planStore.load();
      // Turning the wallpaper on with no group selected must not leave the
      // placeholder: land on the first enabled group instead.
      if (activation && plan.isNone && !plan.disabled) {
        plan = await planStore.adoptFirstEnabledGroup();
      }
      // An interval run is already on the countdown, so only the runs the page or
      // the service start schedule it, and an unchanged interval keeps its
      // pending run instead of restarting.
      if (!advance && !advanceLock && !scheduled) await _scheduleAutoAdvance(plan);
      if (plan.disabled) {
        await _recordDisabled(store, previous);
        return GroupedWallpaperSyncResult.disabled;
      }
      if (plan.isNone) {
        if (_wasPlayingAGroup(previous)) {
          // The playing group was deleted or disabled: freeze its last frame and
          // turn the feature off rather than silently switching content.
          await planStore.setDisabled(true);
          await _recordDisabled(store, previous);
          return GroupedWallpaperSyncResult.disabled;
        }
        // No group was ever played: leave the frame alone until the wallpaper is
        // activated, which is what adopts the first group.
        return GroupedWallpaperSyncResult.unchanged;
      }

      final surface = await _resolveTargetSize();
      // The home surface is what the user sees first and what the app drives, so
      // it settles before the decoy. A failed home bake must not skip the decoy,
      // and a failed decoy must not cost the home wallpaper: each surface
      // records its own failure.
      GroupedWallpaperSyncResult homeResult;
      try {
        homeResult = await _runHome(store, plan, previous, surface: surface, advance: advance, scheduled: scheduled);
      } catch (error, stack) {
        groupedWallpaperLog.e('sync failed', error, stack);
        await _recordFailure(store, plan, previous);
        homeResult = GroupedWallpaperSyncResult.failed;
      }
      // An empty home group keeps the whole switch: the decoy must not move to a
      // group whose home surface could not produce a photo.
      if (homeResult == GroupedWallpaperSyncResult.baked) {
        groupedWallpaperEmptyNotice.clearEpisode();
      } else if (homeResult == GroupedWallpaperSyncResult.empty) {
        return homeResult;
      }
      if (plan.hasLockRange) {
        try {
          // Ordering edits do not re-bake the frame on screen, so the home run
          // may have already written the new value. Pass the signal captured
          // before it, or the decoy would keep a marker seeded by the old order.
          final orderingChanged = previous != null && previous.ordering != plan.ordering;
          await _syncLock(store, plan, surface, advance: advanceLock, orderingChanged: orderingChanged);
        } catch (error, stack) {
          // The decoy keeps its last frame: a failed bake must never blank the
          // home wallpaper or reveal the home range on the lock screen.
          groupedWallpaperLog.w('lock surface sync failed', error, stack);
        }
      } else {
        await _clearLock(store);
      }
      return homeResult;
    } catch (error, stack) {
      groupedWallpaperLog.e('sync failed', error, stack);
      await _recordFailure(store, plan, previous);
      return GroupedWallpaperSyncResult.failed;
    }
  }

  /// Settles the home queue: the existing three-frame walk, unchanged.
  Future<GroupedWallpaperSyncResult> _runHome(
    GroupedWallpaperStateStore store,
    GroupedWallpaperPlan plan,
    GroupedWallpaperState? previous, {
    required Size surface,
    required bool advance,
    bool scheduled = false,
  }) async {
    // The renderer may have promoted a slot on its own; adopt it before
    // deciding what to bake, or the freed slot would never be refilled. The
    // renderer writes the runtime synchronously, so this read always sees the
    // promotion that triggered this run.
    final runtime = await store.readRuntime();
    final adopted = _adoptRuntime(previous, runtime);
    final promoted = adopted != null && !identical(adopted.state, previous);
    if (promoted) {
      groupedWallpaperLog.d('queue.adopt runtime current=${runtime?.current} generation=${runtime?.generation}');
    }
    final scrollEffect = await _effectiveScrollEffect(plan);
    final known = adopted?.state ?? previous;
    final groupStale = _isStale(plan, known);
    final layoutStale = _isLayoutStale(known, surface, scrollEffect);
    // A display-only edit (effects, framing, the scroll switch) bumps the
    // group's `updatedAt` too. It must re-bake the photo on screen, not start the
    // walk over: changing a slider should never replace the picture.
    final configStale = _isConfigStale(plan, known);
    final total = await entrySource.count(plan.range);
    // A state written before the entry-keyed cache has to be rewritten once so
    // the native bar learns `canPrevious` instead of staying greyed.
    final migrated = previous?.needsUpgrade == true;

    // A group change, or a photo that left the range, starts the walk over.
    final current = adopted?.state ?? previous;
    // No photo at all (an empty library, or restrictions that match none) keeps
    // the frame already on screen: the group is recorded, but the placeholder is
    // never drawn over it.
    if (total <= 0) {
      return await _recordEmptyGroup(store, plan, current);
    }
    if (groupStale || current == null || !current.hasPhoto) {
      return await _startOver(store, plan, previous, total: total, surface: surface, scrollEffect: scrollEffect);
    }

    // A forward step always creates a new photo: it follows the group's
    // ordering, while older photos are browsed from the usage history. The
    // queued `next` is already that fresh pick, so the move stays a texture swap.
    //
    // A promotion adopted above is the newest intent, and the automatic advance
    // of this run must not walk over it. For a forward promotion the target is
    // already spent; for a backward one its `next` is the frame it left, so
    // stepping there would undo the user's tap before the settle re-adopts it.
    final move = advance && !promoted ? _moveTo(current, current.next, navigated: true, asNew: true) : null;
    if (move != null) {
      final result = await _settle(
        store,
        plan,
        move.state,
        total: total,
        surface: surface,
        scrollEffect: scrollEffect,
        newPhoto: move.newPhoto,
        navigated: true,
      );
      // A scheduled run is re-armed by the native worker once, after the whole
      // run. Restarting here too would append a second advance to the chain.
      if (result == GroupedWallpaperSyncResult.baked && !scheduled) await _restartAutoAdvance(plan);
      return result;
    }

    // A promoted slot must be recorded even when nothing is baked, so the
    // runtime stops matching and the next run starts from the new current.
    if (!layoutStale && !configStale && !promoted && !migrated && await _isQueueReady(store, total, current)) {
      return GroupedWallpaperSyncResult.unchanged;
    }
    return await _settle(
      store,
      plan,
      current,
      total: total,
      surface: surface,
      scrollEffect: scrollEffect,
      newPhoto: adopted?.newPhoto ?? false,
      // The renderer may have kept a frame; a plain settle must not claim it
      // was a history step, or it would override that decision.
      navigated: false,
    );
  }

  /// Keeps the decoy lock surface on its own single frame.
  ///
  /// The lock screen exists to mask the home one: showing the home range there
  /// would expose the very group the user is hiding. That is why a failed bake
  /// leaves the previous decoy untouched (or nothing at all) instead of falling
  /// back to the home photo, and why the surface has one frame rather than a
  /// queue: it advances only with time, and a second three-frame walk would cost
  /// memory and bakes for a move the user cannot make.
  ///
  /// [advance] is true only for a scheduled run: time passed, so a new photo is
  /// due. [forceEntryId] is the view page walking back through the lock history.
  Future<GroupedWallpaperSyncResult> _syncLock(
    GroupedWallpaperStateStore store,
    GroupedWallpaperPlan plan,
    Size surface, {
    required bool advance,
    bool orderingChanged = false,
    int? forceEntryId,
  }) async {
    final lockRange = plan.lockRange;
    final state = await store.readState();
    if (lockRange == null || state == null) return GroupedWallpaperSyncResult.unchanged;
    final current = state.lock;
    try {
      final total = await entrySource.count(lockRange);
      if (total <= 0) {
        // Keep the previous decoy rather than blanking the lock screen with the
        // placeholder. A split that never baked a decoy has nothing to keep; the
        // native side then draws its placeholder, which is the only alternative
        // to revealing the home frame.
        groupedWallpaperLog.i('empty.lock id=${lockRange.id} kept=${current != null}');
        return GroupedWallpaperSyncResult.empty;
      }
      if (forceEntryId != null) {
        final entry = await entrySource.entryById(lockRange, forceEntryId);
        if (entry == null) return GroupedWallpaperSyncResult.unchanged;
        final frame = await _bakeLockFrame(
          store,
          plan,
          entry,
          surface,
          previous: current,
          cursor: current?.cursor ?? 0,
          newestEntryId: math.max(current?.newestEntryId ?? 0, entry.id),
          promote: true,
          shuffleSeed: current?.shuffleSeed,
          shuffleTotal: current?.shuffleTotal,
          rotationSeed: current != null && current.entryId == entry.id ? current.rotationSeed : null,
        );
        await _writeLock(store, plan, state, frame);
        await _recordLockShown(plan, frame);
        return GroupedWallpaperSyncResult.baked;
      }

      final rangeChanged = state.lockRangeId != lockRange.id;
      final layoutChanged = current == null || current.width != surface.width.round() || current.height != surface.height.round();
      // `group.updatedAt` moves when the split toggles or the effects change;
      // `lockRange.updatedAt` moves when this surface's filters change.
      final effectsChanged = current != null && current.bakedAt < plan.group.updatedAt;
      final rangeEdited = current != null && current.bakedAt < lockRange.updatedAt;
      final missing = current == null || store.lockPhotoOf(current) == null;
      // Same one-time upgrade as the home slot: a missing marker is resolved from
      // the cached frame instead of leaving the subtitle without its note.
      final markerStale = current != null && current.quarterTurns == null;
      final stale = current == null || rangeChanged || layoutChanged || effectsChanged || rangeEdited || missing || markerStale;
      if (!advance && !stale) return GroupedWallpaperSyncResult.unchanged;

      // Time did not pass and the range did not move: only the pixels are stale
      // (effects or layout). Re-bake the photo already on the decoy rather than
      // picking a new one, so editing a slider does not change what is shown.
      if (!advance && !rangeChanged && !missing) {
        final reusable = current;
        final entry = await entrySource.entryById(lockRange, reusable.entryId);
        if (entry != null) {
          final frame = await _bakeLockFrame(
            store,
            plan,
            entry,
            surface,
            previous: reusable,
            cursor: reusable.cursor,
            newestEntryId: math.max(reusable.newestEntryId, entry.id),
            promote: false,
            shuffleSeed: reusable.shuffleSeed,
            shuffleTotal: reusable.shuffleTotal,
            rotationSeed: reusable.rotationSeed,
          );
          await _writeLock(store, plan, state, frame);
          return GroupedWallpaperSyncResult.baked;
        }
      }

      // A new photo: either time passed, or the photo on the decoy left the
      // range (a hidden filter, a locked vault). The decoy is its own source, so
      // its "new" marker is seeded when it starts or moves to another range.
      var markerSeed = current?.newestEntryId ?? 0;
      var markerSeeded = current?.markerSeeded ?? false;
      // An unseeded marker, or one seeded under the previous ordering, is the
      // last shown photo's id: without a re-seed the decoy walks its range in id
      // order before it ever picks at random.
      if (current == null || rangeChanged || orderingChanged || !markerSeeded || markerSeed <= 0) {
        markerSeed = await entrySource.newPhotoMarker(lockRange);
        markerSeeded = markerSeed > 0;
      }
      // The decoy owns the same no-repeat cycle as the home queue, but with its
      // own range and its own seed: a split lock must never reveal how far the
      // home cycle has walked.
      var shuffleSeed = current?.shuffleSeed ?? 0;
      var shuffleTotal = current?.shuffleTotal ?? 0;
      var cursor = current?.cursor ?? 0;
      if (current == null || rangeChanged || orderingChanged) {
        cursor = 0;
        shuffleSeed = 0;
        shuffleTotal = 0;
      }
      if (plan.ordering == GroupedWallpaperOrdering.inOrder) {
        shuffleSeed = 0;
        shuffleTotal = 0;
      } else if (shuffleSeed <= 0 || shuffleTotal != total || cursor >= total) {
        cursor = 0;
        shuffleSeed = _newShuffleSeed();
        shuffleTotal = total;
      }
      final excluded = <int>{
        if (current != null) current.entryId,
        for (final entry in current?.recent ?? const <GroupedWallpaperRecentEntry>[]) entry.entryId,
      };
      for (var attempt = 0; attempt < maxBakeAttempts; attempt++) {
        final pick = await entrySource.pick(
          lockRange,
          ordering: plan.ordering,
          cursor: cursor,
          attempt: attempt,
          newestEntryId: markerSeed,
          shuffleSeed: shuffleSeed,
          excludeEntryIds: excluded,
        );
        final entry = pick.entry;
        if (entry == null) break;
        try {
          final frame = await _bakeLockFrame(
            store,
            plan,
            entry,
            surface,
            previous: current,
            cursor: pick.offset >= 0 ? pick.offset + 1 : cursor,
            newestEntryId: math.max(markerSeed, entry.id),
            promote: true,
            markerSeeded: markerSeeded,
            shuffleSeed: shuffleSeed,
            shuffleTotal: shuffleTotal,
          );
          await _writeLock(store, plan, state, frame);
          if (current?.entryId != frame.entryId) await _recordLockShown(plan, frame);
          groupedWallpaperLog.d('lock.settled entry=${frame.entryId} cursor=${frame.cursor} count=$total');
          return GroupedWallpaperSyncResult.baked;
        } on GroupedWallpaperBakeException catch (error, stack) {
          groupedWallpaperLog.w('lock bake failed entry=${entry.id} attempt=$attempt', error, stack);
          excluded.add(entry.id);
        }
      }
      return GroupedWallpaperSyncResult.unchanged;
    } on GroupedWallpaperBakeException catch (error, stack) {
      groupedWallpaperLog.w('lock surface bake failed', error, stack);
      return GroupedWallpaperSyncResult.failed;
    }
  }

  /// Drops the lock block when the group's surfaces are joined again.
  ///
  /// The lock range itself is kept by the group: turning the split off only
  /// hides it, so re-enabling reuses the narrowing instead of copying home.
  Future<void> _clearLock(GroupedWallpaperStateStore store) async {
    final state = await store.readState();
    if (state == null || (state.lock == null && state.lockRangeId.isEmpty)) return;
    await _writeLock(store, null, state, null);
  }

  /// Writes the lock block, keeping the home queue and its generation intact
  /// apart from the bump that tells the renderer to reload.
  Future<void> _writeLock(GroupedWallpaperStateStore store, GroupedWallpaperPlan? plan, GroupedWallpaperState state, GroupedWallpaperLockFrame? frame, {bool keepSplit = false}) async {
    final next = frame == null
        ? state.copyWith(
            version: GroupedWallpaperState.currentVersion,
            generation: state.generation + 1,
            clearLock: true,
            needsUpgrade: false,
            lockRangeId: keepSplit ? (plan?.lockRange?.id ?? state.lockRangeId) : '',
          )
        : state.copyWith(version: GroupedWallpaperState.currentVersion, generation: state.generation + 1, lock: frame, needsUpgrade: false, lockRangeId: plan?.lockRange?.id ?? state.lockRangeId);
    await store.writeState(next);
    await store.pruneFrames(keep: _keepPaths(next), maxFrames: plan == null ? math.max(6, math.min(state.historyLimit, 24)) : _frameCacheDepth(plan));
    await platform.reload();
  }

  /// Bakes (or reuses) one lock frame for [entry].
  ///
  /// [promote] moves the entry to the front of the lock history, which is what
  /// the view page's "previous lock photo" walks; a re-bake for a pixel-only
  /// change keeps the order.
  Future<GroupedWallpaperLockFrame> _bakeLockFrame(
    GroupedWallpaperStateStore store,
    GroupedWallpaperPlan plan,
    AvesEntry entry,
    Size surface, {
    required GroupedWallpaperLockFrame? previous,
    required int cursor,
    required int newestEntryId,
    required bool promote,
    int? shuffleSeed,
    int? shuffleTotal,
    int? rotationSeed,
    bool? markerSeeded,
  }) async {
    final seed = rotationSeed ?? _newRotationSeed();
    final geometry = _geometryFor(framing: plan.effects.framingLock, entry: entry, surface: surface, seed: seed, lock: true, threshold: plan.effects.rotationThreshold);
    final key = _lockFrameKey(plan, surface, geometry);
    final title = entry.bestTitle ?? '';
    final cached = store.cachedFrame(entry.id, key);
    int width;
    int height;
    double darkness;
    String photo;
    if (cached != null) {
      width = cached.width;
      height = cached.height;
      darkness = cached.darkness;
      photo = cached.photo;
    } else {
      final bake = await frameBaker.bakeLockTo(
        entry: entry,
        targetSize: surface,
        effects: plan.effects.effectiveLock,
        geometry: geometry,
        photoPath: store.frameFile(entry.id, key, GroupedWallpaperStateStore.framePhotoFileName).path,
      );
      await store.writeFrameMeta(entry.id, key, width: bake.width, height: bake.height, darkness: bake.darkness, title: title, uri: entry.uri);
      photo = store.framePath(entry.id, key, GroupedWallpaperStateStore.framePhotoFileName);
      width = bake.width;
      height = bake.height;
      darkness = bake.darkness;
    }
    if (photo.isEmpty) throw GroupedWallpaperBakeException('the lock frame of entry ${entry.id} was not written');
    final recent = promote
        ? [
            GroupedWallpaperRecentEntry(entryId: entry.id, uri: entry.uri, title: title, groupId: plan.group.id),
            // The walk belongs to the group that is playing: a record left over
            // from the group the user switched away from can never be shown by
            // this range, and keeping it would make "previous" a dead button.
            ...(previous?.recent ?? const <GroupedWallpaperRecentEntry>[]).where((candidate) => candidate.entryId != entry.id && candidate.groupId == plan.group.id),
          ].take(GroupedWallpaperState.maxRecent).toList(growable: false)
        : previous?.recent ?? const <GroupedWallpaperRecentEntry>[];
    return GroupedWallpaperLockFrame(
      entryId: entry.id,
      uri: entry.uri,
      title: title,
      photo: photo,
      width: width,
      height: height,
      darkness: darkness,
      bakedAt: now(),
      cursor: cursor,
      newestEntryId: newestEntryId,
      markerSeeded: markerSeeded ?? previous?.markerSeeded ?? false,
      recent: recent,
      shuffleSeed: shuffleSeed ?? previous?.shuffleSeed ?? 0,
      shuffleTotal: shuffleTotal ?? previous?.shuffleTotal ?? 0,
      rotationSeed: seed,
      quarterTurns: geometry.quarterTurns,
    );
  }

  /// Steps the decoy to a new photo from the view page.
  ///
  /// The lock screen has no gesture, so this is the only manual way to change
  /// it: the action is in the app's management page, not on the lock screen.
  @override
  Future<GroupedWallpaperSyncResult> nextLockArtwork() {
    return _enqueue(() async {
      final store = _store;
      if (store == null) return GroupedWallpaperSyncResult.notActive;
      final plan = await planStore.load();
      if (plan.disabled || plan.isNone || !plan.hasLockRange) return GroupedWallpaperSyncResult.unchanged;
      final state = await store.readState();
      return _syncLock(
        store,
        plan,
        await _resolveTargetSize(),
        advance: true,
        orderingChanged: state != null && state.ordering != plan.ordering,
      );
    });
  }

  /// Steps the decoy back to a photo it already showed.
  @override
  Future<GroupedWallpaperSyncResult> previousLockArtwork() {
    return _enqueue(() async {
      final store = _store;
      if (store == null) return GroupedWallpaperSyncResult.notActive;
      final plan = await planStore.load();
      if (plan.disabled || plan.isNone || !plan.hasLockRange) return GroupedWallpaperSyncResult.unchanged;
      final state = await store.readState();
      final current = state?.lock;
      if (state == null || current == null) return GroupedWallpaperSyncResult.unchanged;
      final surface = await _resolveTargetSize();
      // A record can stay in the walk after it left the range (a hidden filter,
      // a locked vault) or after the user switched group. Skip those instead of
      // returning on the first one: that would keep "previous" a no-op for as
      // long as the dead record sits at the front of the list.
      final dead = <int>{};
      for (final candidate in current.recent) {
        if (candidate.entryId == current.entryId) continue;
        if (!dead.add(candidate.entryId)) continue;
        final result = await _syncLock(
          store,
          plan,
          surface,
          advance: false,
          orderingChanged: state.ordering != plan.ordering,
          forceEntryId: candidate.entryId,
        );
        if (result != GroupedWallpaperSyncResult.unchanged) return result;
      }
      if (dead.isEmpty) return GroupedWallpaperSyncResult.unchanged;
      // Nothing left can be shown: drop the dead tail so the view page greys
      // "previous" instead of offering a step that always does nothing.
      final kept = current.recent.where((candidate) => !dead.contains(candidate.entryId)).toList(growable: false);
      if (kept.length == current.recent.length) return GroupedWallpaperSyncResult.unchanged;
      await _writeLock(store, plan, state, current.withRecent(kept));
      await platform.refreshNotification();
      return GroupedWallpaperSyncResult.unchanged;
    });
  }

  /// Steps the wallpaper through the usage history by [delta].
  ///
  /// `+1` is "previous" and `-1` is "next". The step only changes which queued
  /// frame is drawn: both neighbours are already baked, so a tap never waits for
  /// a bake, and the frame that left the queue is refilled afterwards from the
  /// cache. A record that left the media set is skipped; at the end of the walk
  /// the stack is trimmed so the bar greys its button instead of offering a step
  /// that does nothing.
  Future<GroupedWallpaperSyncResult> _runRewind(int delta) async {
    final store = _store;
    if (store == null) return GroupedWallpaperSyncResult.notActive;
    try {
      final plan = await planStore.load();
      final state = await store.readState();
      if (plan.disabled || plan.isNone || state == null || !state.hasPhoto) return GroupedWallpaperSyncResult.unchanged;
      if (plan.historyLimit <= 0) return GroupedWallpaperSyncResult.unchanged;
      final target = delta > 0 ? state.previous : state.next;
      final targetSlot = state.slotById(target);
      // The queued frame may belong to a photo that left the media set since it
      // was baked (a locked vault, a hidden filter): stepping to it would bring a
      // hidden photo back, so the walk stops here instead.
      final entry = targetSlot == null ? null : await entrySource.entryById(plan.range, targetSlot.entryId);
      if (targetSlot == null || entry == null) {
        if (delta > 0 && state.previous >= 0) await _trimRewind(store, state, entryId: targetSlot?.entryId);
        return GroupedWallpaperSyncResult.unchanged;
      }
      final move = _moveTo(state, target, navigated: true);
      if (move == null) return GroupedWallpaperSyncResult.unchanged;
      final surface = await _resolveTargetSize();
      final scrollEffect = await _effectiveScrollEffect(plan);
      // A layout change must never swallow the step: the frames are re-baked for
      // the new surface as part of settling.
      final result = await _settle(
        store,
        plan,
        move.state,
        total: await entrySource.count(plan.range),
        surface: surface,
        scrollEffect: scrollEffect,
        newPhoto: move.newPhoto,
        navigated: true,
      );
      if (result == GroupedWallpaperSyncResult.baked) await _restartAutoAdvance(plan);
      groupedWallpaperLog.d('queue.step delta=$delta current=${move.state.current} cursor=${move.state.rewindCursor} newPhoto=${move.newPhoto}');
      return result;
    } on GroupedWallpaperBakeException catch (error, stack) {
      groupedWallpaperLog.w('history step failed', error, stack);
      return GroupedWallpaperSyncResult.failed;
    } catch (error, stack) {
      groupedWallpaperLog.e('history step failed', error, stack);
      return GroupedWallpaperSyncResult.failed;
    }
  }

  /// Drops the older records after a queued frame can no longer be shown.
  ///
  /// Without the write the bar would keep offering a "previous" the engine
  /// refuses, which is exactly the dead button this walk exists to avoid.
  Future<void> _trimRewind(GroupedWallpaperStateStore store, GroupedWallpaperState state, {int? entryId}) async {
    var keep = state.rewind.take(state.rewindCursor + 1).toList(growable: false);
    if (entryId != null) keep = keep.where((record) => record.entryId != entryId).toList(growable: false);
    if (keep.length == state.rewind.length) return;
    // A generation bump makes the renderer drop the in-memory neighbour it can no
    // longer show, instead of promoting a dead record on the next tap.
    await store.writeState(state.copyWith(generation: state.generation + 1, rewind: keep, rewindCursor: keep.isEmpty ? 0 : keep.length - 1, previous: -1));
    await platform.reload();
    await platform.refreshNotification();
  }

  /// Moves to the queued slot [target], keeping the frame it replaces as the
  /// opposite neighbour.
  ///
  /// `previous` walks the usage records by entry id, so stepping back and forth
  /// is one code path. `next` passes [asNew]: a forward step is a new photo even
  /// when its entry already appears in the older records, so it is de-duplicated
  /// and becomes the newest record instead of rewinding the cursor.
  static ({GroupedWallpaperState state, bool newPhoto})? _moveTo(GroupedWallpaperState state, int target, {required bool navigated, bool asNew = false}) {
    if (target < 0 || target == state.current) return null;
    final slot = state.slotById(target);
    if (slot == null) return null;
    final back = !asNew && target == state.previous;
    final index = asNew ? -1 : state.rewind.indexWhere((entry) => entry.entryId == slot.entryId);
    var newPhoto = false;
    var rewind = state.rewind;
    var cursor = state.rewindCursor;
    if (index >= 0) {
      cursor = index;
    } else {
      // A photo the walk has never seen, or a forced forward step, becomes the
      // newest record.
      newPhoto = true;
      final limit = state.historyLimit;
      rewind = limit <= 0
          ? const <GroupedWallpaperRewindEntry>[]
          : [
              GroupedWallpaperRewindEntry(entryId: slot.entryId),
              ...state.rewind.where((entry) => entry.entryId != slot.entryId),
            ].take(limit).toList(growable: false);
      cursor = 0;
    }
    // No generation bump here: [_settleOnce] owns the single bump for the write.
    // Pre-bumping made one step look like two generations and, worse, made
    // `runtime.matches(state)` fail for a promotion the renderer recorded while
    // the queue was baking.
    final moved = state.copyWith(
      status: GroupedWallpaperStatus.ready,
      current: target,
      previous: back ? -1 : state.current,
      next: back ? state.current : -1,
      rewind: rewind,
      rewindCursor: cursor,
      navigated: navigated,
    );
    return (state: moved, newPhoto: newPhoto);
  }

  /// Starts the walk over with a fresh photo as the newest record.
  ///
  /// A group change drops the old group's records; a photo that left the range
  /// keeps them, so "previous" still reaches what the user saw before it went
  /// away.
  Future<GroupedWallpaperSyncResult> _startOver(
    GroupedWallpaperStateStore store,
    GroupedWallpaperPlan plan,
    GroupedWallpaperState? previous, {
    required int total,
    required Size surface,
    required bool scrollEffect,
    Set<int> exclude = const {},
  }) async {
    final sameGroup = previous != null && previous.groupId == plan.group.id;
    // The queue is starting over: the frame baked for the old one is no longer
    // the step this group will take.
    _prewarmed = null;
    var base =
        previous?.copyWith(
          status: GroupedWallpaperStatus.ready,
          current: -1,
          previous: -1,
          next: -1,
          slots: const [],
          rewind: sameGroup ? previous.rewind : const [],
          rewindCursor: sameGroup ? previous.rewindCursor : 0,
          navigated: false,
        ) ??
        GroupedWallpaperState(
          status: GroupedWallpaperStatus.ready,
          groupId: plan.group.id,
          groupNumber: plan.group.number,
        );
    if (total <= 0) {
      return await _settle(store, plan, base, total: total, surface: surface, scrollEffect: scrollEffect, newPhoto: false, navigated: false);
    }
    // Muzei seeds "new" at source setup: it means added after this group started
    // playing, not "not shown yet". A state whose marker was never seeded (an
    // old build, or one written under another ordering) still holds a photo id,
    // which would walk the whole library in order before random was reached.
    // A seeded marker is kept on a same-group restart so queued new photos are
    // not swallowed by a fresh walk.
    if (!sameGroup || !base.markerSeeded || base.newestEntryId <= 0 || base.ordering != plan.ordering) {
      final marker = await entrySource.newPhotoMarker(plan.range);
      if (marker > 0) base = base.copyWith(newestEntryId: marker, markerSeeded: true);
    }
    // A random ordering walks a permutation of the whole group. A new group, a
    // changed ordering, a changed pool or a finished cycle starts a fresh one;
    // an in-order walk keeps its own date-order cursor and needs no seed.
    var shuffleSeed = base.shuffleSeed;
    var shuffleTotal = base.shuffleTotal;
    if (!sameGroup || base.ordering != plan.ordering) {
      base = base.copyWith(cursor: 0, shuffleSeed: 0, shuffleTotal: 0);
      shuffleSeed = 0;
      shuffleTotal = 0;
    }
    if (plan.ordering == GroupedWallpaperOrdering.inOrder) {
      shuffleSeed = 0;
      shuffleTotal = 0;
    } else {
      // Starting over means a fresh walk, not resuming the position the old
      // queue had reached: the caller is here because the range or group changed
      // or the photo on screen vanished.
      shuffleSeed = _newShuffleSeed();
      shuffleTotal = total;
      base = base.copyWith(cursor: 0, shuffleSeed: shuffleSeed, shuffleTotal: shuffleTotal);
    }
    // [exclude] holds the entry that just failed to resolve: picking it again
    // would loop between "the photo is gone" and "start over".
    final excluded = <int>{for (final entry in base.recent) entry.entryId, ...exclude};
    // Keep every old slot id reserved so the fresh frame cannot reuse the id the
    // renderer is currently showing. That id difference is what makes it honor
    // the restart without a generation pre-bump.
    final reservedSlotIds = {
      if (previous != null)
        for (final slot in previous.slots) slot.id,
    };
    for (var attempt = 0; attempt < maxBakeAttempts; attempt++) {
      final pick = await entrySource.pick(
        plan.range,
        ordering: plan.ordering,
        cursor: base.cursor,
        attempt: attempt,
        newestEntryId: base.newestEntryId,
        shuffleSeed: shuffleSeed,
        excludeEntryIds: excluded,
      );
      final entry = pick.entry;
      if (entry == null) break;
      try {
        final slot = await _slotForEntry(store, plan, entry, _nextSlotId(reservedSlotIds), surface, scrollEffect);
        final limit = plan.historyLimit;
        final rewind = limit <= 0
            ? const <GroupedWallpaperRewindEntry>[]
            : [
                GroupedWallpaperRewindEntry(entryId: entry.id),
                ...base.rewind.where((record) => record.entryId != entry.id),
              ].take(limit).toList(growable: false);
        final seeded = base.copyWith(
          status: GroupedWallpaperStatus.ready,
          current: slot.id,
          previous: -1,
          next: -1,
          slots: [slot],
          rewind: rewind,
          rewindCursor: 0,
          cursor: pick.offset >= 0 ? pick.offset + 1 : base.cursor,
          shuffleSeed: shuffleSeed,
          shuffleTotal: shuffleTotal,
          count: total,
          newestEntryId: entry.id > base.newestEntryId ? entry.id : base.newestEntryId,
          ordering: plan.ordering,
          bakedAt: now(),
        );
        final newPhoto = previous?.entryId != entry.id || !sameGroup;
        // A restart is deliberate: the frame on screen belongs to a queue that no
        // longer exists (another group, or a photo that left the range), so the
        // renderer must honor this state's `current` instead of keeping an id that
        // happens to collide with the fresh queue (recurrences R1d).
        return await _settle(store, plan, seeded, total: total, surface: surface, scrollEffect: scrollEffect, newPhoto: newPhoto, navigated: true);
      } on GroupedWallpaperBakeException catch (error, stack) {
        groupedWallpaperLog.w('start bake failed entry=${entry.id} attempt=$attempt', error, stack);
        excluded.add(entry.id);
      }
    }
    throw const GroupedWallpaperBakeException('no usable photo in the group');
  }

  /// Forces [entry] to the newest home record and settles the queue around it.
  ///
  /// The state is built as a forward step would leave it, then handed to
  /// [_settle] so the next photo is picked and baked by the same code path.
  Future<GroupedWallpaperSyncResult> _showEntry(int entryId) async {
    final store = _store;
    if (store == null) return GroupedWallpaperSyncResult.notActive;
    final plan = await planStore.load();
    if (plan.disabled || plan.isNone) return GroupedWallpaperSyncResult.unchanged;
    final entry = await entrySource.entryById(plan.range, entryId);
    if (entry == null) return GroupedWallpaperSyncResult.unchanged;
    final state = await store.readState();
    if (state?.currentSlot?.entryId == entryId) return GroupedWallpaperSyncResult.unchanged;
    final surface = await _resolveTargetSize();
    final scrollEffect = await _effectiveScrollEffect(plan);
    final total = await entrySource.count(plan.range);
    if (total <= 0) return GroupedWallpaperSyncResult.unchanged;
    final current = state?.currentSlot;
    // The forced photo takes its own slot id: keeping the old current's id would
    // make `previous` and `current` the same slot.
    final slot = await _slotForEntry(store, plan, entry, _nextSlotId({?current?.id}), surface, scrollEffect);
    final base =
        state ??
        GroupedWallpaperState(
          status: GroupedWallpaperStatus.ready,
          groupId: plan.group.id,
          groupNumber: plan.group.number,
          groupName: _resolveName(plan.group),
          count: total,
        );
    final limit = base.historyLimit;
    final rewind = limit <= 0
        ? const <GroupedWallpaperRewindEntry>[]
        : [
            GroupedWallpaperRewindEntry(entryId: entry.id),
            ...base.rewind.where((record) => record.entryId != entry.id),
          ].take(limit).toList(growable: false);
    final forced = base.copyWith(
      status: GroupedWallpaperStatus.ready,
      groupId: plan.group.id,
      groupNumber: plan.group.number,
      groupName: _resolveName(plan.group),
      count: total,
      current: slot.id,
      previous: current?.id ?? -1,
      next: -1,
      slots: [slot, ?current],
      rewind: rewind,
      rewindCursor: 0,
      navigated: true,
      ordering: plan.ordering,
      surfaceWidth: surface.width.round(),
      surfaceHeight: surface.height.round(),
      scrollEffect: scrollEffect,
      bakedAt: now(),
    );
    return _settle(store, plan, forced, total: total, surface: surface, scrollEffect: scrollEffect, newPhoto: true, navigated: true);
  }

  /// Makes [state] drawable, adopting a promotion the user made while it baked.
  ///
  /// The renderer can promote a neighbour at any time and records it in
  /// `runtime.json`. A bake is long enough for that to happen, so the queue is
  /// settled again from the promoted frame instead of writing a state that would
  /// visibly rewind the wallpaper.
  Future<GroupedWallpaperSyncResult> _settle(
    GroupedWallpaperStateStore store,
    GroupedWallpaperPlan plan,
    GroupedWallpaperState state, {
    required int total,
    required Size surface,
    required bool scrollEffect,
    required bool newPhoto,
    required bool navigated,
  }) async {
    var current = state;
    var recordsNewPhoto = newPhoto;
    var isNavigated = navigated;
    var result = GroupedWallpaperSyncResult.unchanged;
    // A tap during the first bake, then another during the refill: bounded so a
    // very fast wallpaper tap cannot spin here.
    for (var attempt = 0; attempt < 3; attempt++) {
      final outcome = await _settleOnce(
        store,
        plan,
        current,
        total: total,
        surface: surface,
        scrollEffect: scrollEffect,
        newPhoto: recordsNewPhoto,
        navigated: isNavigated,
      );
      result = outcome.result;
      final move = outcome.promoted;
      if (move == null) return result;
      current = move.state;
      recordsNewPhoto = move.newPhoto;
      isNavigated = true;
    }
    return result;
  }

  /// Makes [state] drawable: the current frame at the latest layout, plus a baked
  /// neighbour on each side of the cursor.
  ///
  /// At most one frame is baked: the side the move walked away from. Every other
  /// frame comes from the queue or from the cache, which is what makes stepping
  /// through the usage history feel instant.
  Future<({GroupedWallpaperSyncResult result, ({GroupedWallpaperState state, bool newPhoto})? promoted})> _settleOnce(
    GroupedWallpaperStateStore store,
    GroupedWallpaperPlan plan,
    GroupedWallpaperState state, {
    required int total,
    required Size surface,
    required bool scrollEffect,
    required bool newPhoto,
    required bool navigated,
  }) async {
    final layoutStale = _isLayoutStale(state, surface, scrollEffect) || _isConfigStale(plan, state);
    // A prewarmed frame belongs to the layout it was baked for; keeping it after
    // a layout or effect change would only hold a file the queue can never draw.
    if (layoutStale) _prewarmed = null;
    final slots = <int, GroupedWallpaperSlot>{};
    final usedIds = <int>{};

    var currentSlot = state.currentSlot;
    if (currentSlot == null) {
      final empty = GroupedWallpaperState(
        generation: state.generation + 1,
        status: total <= 0 ? GroupedWallpaperStatus.emptyGroup : GroupedWallpaperStatus.unavailable,
        groupId: plan.group.id,
        groupNumber: plan.group.number,
        groupName: _resolveName(plan.group),
        count: total,
        ordering: plan.ordering,
        gestures: plan.gestures,
        notification: plan.notification,
        notificationSurfaces: plan.notificationSurfaces,
        notificationActions: plan.notificationActions,
        surfaceWidth: surface.width.round(),
        surfaceHeight: surface.height.round(),
        scrollEffect: scrollEffect,
        historyLimit: plan.historyLimit,
        transitionMs: plan.transition.durationMs,
        frameRetention: plan.frameRetention,
        switchLocked: _groupSwitchLocked(),
        switchLockedGroupId: wallpaperLockService.groupSwitchLockedGroupId ?? '',
        groups: _groupSnapshot(plan),
        // The home queue may start over while the decoy keeps showing its own
        // photo: clearing it here would blank the lock screen.
        lock: state.lock,
        lockRangeId: state.lockRangeId,
        bakedAt: now(),
      );
      await store.clearSlots(keep: {if (state.lock != null) state.lock!.photo});
      await store.writeState(empty);
      await platform.reload();
      return (result: total <= 0 ? GroupedWallpaperSyncResult.empty : GroupedWallpaperSyncResult.unchanged, promoted: null);
    }
    final currentEntry = await entrySource.entryById(plan.range, currentSlot.entryId);
    if (currentEntry == null) {
      // The photo is gone: start the group over instead of keeping a frame the
      // range no longer contains.
      final result = await _startOver(store, plan, state, total: total, surface: surface, scrollEffect: scrollEffect, exclude: {currentSlot.entryId});
      return (result: result, promoted: null);
    }
    // A state written before the rotation marker existed still has its frame in
    // the cache: re-resolving it costs a cache hit, not a decode, and gives the
    // view page the value it needs to say the photo was turned.
    final markerStale = currentSlot.quarterTurns == null;
    if (layoutStale || markerStale || !_slotUsable(store, currentSlot)) {
      currentSlot = await _slotForEntry(store, plan, currentEntry, currentSlot.id, surface, scrollEffect, rotationSeed: currentSlot.rotationSeed);
    }
    slots[currentSlot.id] = currentSlot;
    usedIds.add(currentSlot.id);

    var rewind = state.rewind;
    var cursor = state.rewindCursor.clamp(0, rewind.isEmpty ? 0 : rewind.length - 1);
    GroupedWallpaperSlot? previousSlot = state.previousSlot;
    GroupedWallpaperSlot? nextSlot = state.nextSlot;
    // A queued next frame keeps its id even when the older neighbour is re-baked
    // first: an upgraded state can point both sides at that id, and stealing it
    // would turn the valid next frame into a fresh photo.
    final reservedIds = <int>{
      if (nextSlot != null) nextSlot.id,
    };

    /// The id a re-baked neighbour takes: its own while it is free, a fresh one
    /// otherwise. Reusing an id the other side already claimed would make both
    /// neighbours the same slot.
    int claimId(GroupedWallpaperSlot? queued, {bool allowReserved = false}) {
      final id = queued?.id;
      if (id != null && !usedIds.contains(id) && (allowReserved || !reservedIds.contains(id))) return id;
      return _nextSlotId({...usedIds, if (!allowReserved) ...reservedIds});
    }

    var pickCursor = state.cursor;
    var pickShuffleSeed = state.shuffleSeed;
    var pickShuffleTotal = state.shuffleTotal;
    var newestEntryId = state.newestEntryId;
    var markerSeeded = state.markerSeeded;
    // Ordering edits do not re-bake the frame, so a set-up state can still carry
    // a marker left by the previous ordering. Re-seed once here, before the
    // first new photo that ordering will pick, rather than walking every id
    // above that stale marker in order.
    if (!markerSeeded || newestEntryId <= 0 || state.ordering != plan.ordering) {
      final marker = await entrySource.newPhotoMarker(plan.range);
      if (marker > 0) {
        newestEntryId = marker;
        markerSeeded = true;
      }
    }

    if (cursor + 1 >= rewind.length || cursor + 1 >= plan.historyLimit) {
      previousSlot = null;
    } else {
      final entryId = rewind[cursor + 1].entryId;
      final queued = previousSlot;
      if (queued != null && queued.entryId == entryId && !usedIds.contains(queued.id) && !layoutStale && _slotUsable(store, queued)) {
        slots[queued.id] = queued;
        usedIds.add(queued.id);
      } else {
        final entry = await entrySource.entryById(plan.range, entryId);
        if (entry == null) {
          // It left the range: drop it and everything older, so "previous"
          // stops here instead of failing.
          rewind = rewind.take(cursor + 1).toList(growable: false);
          previousSlot = null;
        } else {
          previousSlot = await _slotForEntry(store, plan, entry, claimId(queued), surface, scrollEffect, rotationSeed: queued != null && queued.entryId == entry.id ? queued.rotationSeed : null);
          usedIds.add(previousSlot.id);
          slots[previousSlot.id] = previousSlot;
        }
      }
    }

    // `next` is always a new photo, never the newer usage record: a forward
    // step follows the ordering, while older photos are browsed from the usage
    // history page. A queued next is reused only when the walk has not seen it;
    // the record a `previous` step left behind is replaced by a fresh pick.
    final queuedIsHistory = nextSlot != null && rewind.any((record) => record.entryId == nextSlot!.entryId);
    final queuedNext = queuedIsHistory ? null : nextSlot;
    if (queuedNext != null && !usedIds.contains(queuedNext.id) && !layoutStale && _slotUsable(store, queuedNext)) {
      slots[queuedNext.id] = queuedNext;
      usedIds.add(queuedNext.id);
    } else {
      if (queuedIsHistory) nextSlot = null;
      // Pick from the marker this run re-seeded, not from the stale one on the
      // stored state: otherwise a marker reset by an ordering edit upgrades the
      // state but still walks the old sequence.
      final pickState = newestEntryId == state.newestEntryId && markerSeeded == state.markerSeeded ? state : state.copyWith(newestEntryId: newestEntryId, markerSeeded: markerSeeded);
      final picked = await _pickNext(store, plan, pickState, currentSlot, previousSlot, slots, usedIds, total: total, surface: surface, scrollEffect: scrollEffect);
      nextSlot = picked?.slot;
      if (picked != null) {
        pickCursor = picked.cursor;
        pickShuffleSeed = picked.shuffleSeed;
        pickShuffleTotal = picked.shuffleTotal;
        slots[picked.slot.id] = picked.slot;
      }
    }

    // A tap can promote one of the neighbours while this run bakes. The renderer
    // writes the runtime with the seed generation, so a matching one that names a
    // queued slot is exactly that: the user moved on, and the queue must follow.
    final runtime = await store.readRuntime();
    if (runtime != null && runtime.matches(state) && runtime.current != state.current && slots.containsKey(runtime.current)) {
      final move = _moveTo(
        state.copyWith(
          current: currentSlot.id,
          previous: previousSlot?.id ?? -1,
          next: nextSlot?.id ?? -1,
          slots: [for (final slot in slots.values) slot],
        ),
        runtime.current,
        navigated: true,
        asNew: runtime.current == state.next,
      );
      if (move != null) {
        groupedWallpaperLog.d('queue.adopt during bake current=${runtime.current}');
        return (result: GroupedWallpaperSyncResult.baked, promoted: move);
      }
    }

    if (previousSlot != null && nextSlot != null && previousSlot.id == nextSlot.id) nextSlot = null;
    if (previousSlot != null && previousSlot.id == currentSlot.id) previousSlot = null;
    if (nextSlot != null && nextSlot.id == currentSlot.id) nextSlot = null;

    if (currentSlot.entryId > newestEntryId) newestEntryId = currentSlot.entryId;
    final ordered = <int>{
      if (previousSlot != null) previousSlot.id,
      currentSlot.id,
      if (nextSlot != null) nextSlot.id,
    }.toList();
    final nextState = GroupedWallpaperState(
      generation: state.generation + 1,
      status: GroupedWallpaperStatus.ready,
      groupId: plan.group.id,
      groupNumber: plan.group.number,
      groupName: _resolveName(plan.group),
      count: total,
      current: currentSlot.id,
      previous: previousSlot?.id ?? -1,
      next: nextSlot?.id ?? -1,
      slots: [for (final id in ordered) slots[id]!],
      recent: GroupedWallpaperState.promoteRecent(state.recent, currentSlot, groupId: plan.group.id),
      rewind: rewind,
      rewindCursor: cursor,
      navigated: navigated,
      cursor: pickCursor,
      shuffleSeed: pickShuffleSeed,
      shuffleTotal: pickShuffleTotal,
      newestEntryId: newestEntryId,
      markerSeeded: markerSeeded,
      ordering: plan.ordering,
      gestures: plan.gestures,
      notification: plan.notification,
      notificationSurfaces: plan.notificationSurfaces,
      notificationActions: plan.notificationActions,
      surfaceWidth: surface.width.round(),
      surfaceHeight: surface.height.round(),
      scrollEffect: scrollEffect,
      historyLimit: plan.historyLimit,
      transitionMs: plan.transition.durationMs,
      frameRetention: plan.frameRetention,
      switchLocked: _groupSwitchLocked(),
      switchLockedGroupId: wallpaperLockService.groupSwitchLockedGroupId ?? '',
      groups: _groupSnapshot(plan),
      lock: state.lock,
      lockRangeId: state.lockRangeId,
      bakedAt: now(),
    );
    await store.writeState(nextState);
    await store.pruneFrames(keep: _keepPaths(nextState), maxFrames: _frameCacheDepth(plan));
    // Frames written before the entry-keyed cache lived under `slots/`.
    await store.pruneSlots(const []);
    if (newPhoto) await _recordShown(plan, currentSlot);
    await platform.reload();
    groupedWallpaperLog.d('queue.settled current=${nextState.current} previous=${nextState.previous} next=${nextState.next} cursor=${nextState.rewindCursor}/${rewind.length} count=$total');
    _schedulePrewarm(store, plan, nextState, surface: surface, scrollEffect: scrollEffect);
    return (result: GroupedWallpaperSyncResult.baked, promoted: null);
  }

  /// Picks the photo a forward step will show.
  ///
  /// It is baked now, so the next wallpaper tap or interval is instant. The
  /// forward step always records the pick as the newest photo, even when the
  /// ordering happens to name a photo the walk has seen before.
  Future<({GroupedWallpaperSlot slot, int cursor, int shuffleSeed, int shuffleTotal})?> _pickNext(
    GroupedWallpaperStateStore store,
    GroupedWallpaperPlan plan,
    GroupedWallpaperState state,
    GroupedWallpaperSlot currentSlot,
    GroupedWallpaperSlot? previousSlot,
    Map<int, GroupedWallpaperSlot> slots,
    Set<int> usedIds, {
    required int total,
    required Size surface,
    required bool scrollEffect,
  }) async {
    final excluded = <int>{
      for (final slot in slots.values) slot.entryId,
      currentSlot.entryId,
      if (previousSlot != null) previousSlot.entryId,
      for (final entry in state.recent) entry.entryId,
    };
    var cursor = state.cursor;
    var shuffleSeed = state.shuffleSeed;
    var shuffleTotal = state.shuffleTotal;
    if (state.ordering != plan.ordering) {
      cursor = 0;
      shuffleSeed = 0;
      shuffleTotal = 0;
    }
    if (plan.ordering == GroupedWallpaperOrdering.inOrder) {
      shuffleSeed = 0;
      shuffleTotal = 0;
    } else if (shuffleSeed <= 0 || shuffleTotal != total || cursor >= total) {
      cursor = 0;
      shuffleSeed = _newShuffleSeed();
      shuffleTotal = total;
    }
    for (var attempt = 0; attempt < maxBakeAttempts; attempt++) {
      final pick = await entrySource.pick(
        plan.range,
        ordering: plan.ordering,
        cursor: cursor,
        attempt: attempt,
        newestEntryId: state.newestEntryId,
        shuffleSeed: shuffleSeed,
        excludeEntryIds: excluded,
      );
      final entry = pick.entry;
      if (entry == null) return null;
      if (pick.offset >= 0) cursor = pick.offset + 1;
      final id = _nextSlotId(usedIds);
      try {
        final slot = await _slotForEntry(store, plan, entry, id, surface, scrollEffect, rotationSeed: _seedForEntry(entry));
        usedIds.add(id);
        return (slot: slot, cursor: cursor, shuffleSeed: shuffleSeed, shuffleTotal: shuffleTotal);
      } on GroupedWallpaperBakeException catch (error, stack) {
        groupedWallpaperLog.w('neighbour bake failed entry=${entry.id} attempt=$attempt', error, stack);
        excluded.add(entry.id);
      }
    }
    return null;
  }

  /// Bakes the photo the step after the next one will want, without recording it.
  ///
  /// A forward step promotes the queued neighbour and the refill that follows
  /// bakes the new one; baking it now makes that refill a cache hit. The pick is
  /// never committed: no cursor, rewind or `state.json` change happens here, so
  /// the usage history and previous/next behave exactly as before.
  Future<void> _prewarmNext(
    GroupedWallpaperStateStore store,
    GroupedWallpaperPlan plan,
    GroupedWallpaperState state, {
    required Size surface,
    required bool scrollEffect,
  }) async {
    final current = state.currentSlot;
    if (current == null) return;
    final slots = {for (final slot in state.slots) slot.id: slot};
    final usedIds = slots.keys.toSet();
    final picked = await _pickNext(store, plan, state, current, state.previousSlot, slots, usedIds, total: state.count, surface: surface, scrollEffect: scrollEffect);
    if (picked == null) return;
    _prewarmed = picked.slot;
    groupedWallpaperLog.d('frames.prewarm entry=${picked.slot.entryId} photo=${picked.slot.photo}');
  }

  /// Runs one prewarm after the current run, when a step forward needs a new photo.
  void _schedulePrewarm(
    GroupedWallpaperStateStore store,
    GroupedWallpaperPlan plan,
    GroupedWallpaperState state, {
    required Size surface,
    required bool scrollEffect,
  }) {
    if (!prewarm || state.next < 0 || state.rewindCursor != 0) return;
    // Serialized with the engine's own runs, so two bakes never write the same
    // frame file at once; the step that needs it then waits only for a lookup.
    unawaited(
      _serialize<void>(() async {
        try {
          await _prewarmNext(store, plan, state, surface: surface, scrollEffect: scrollEffect);
        } catch (error, stack) {
          // A prewarm is an optimization: failing it must never fail the step
          // that triggered it.
          groupedWallpaperLog.w('prewarm failed', error, stack);
        }
      }),
    );
  }

  /// Every file the state may draw, for the frame cache's eviction.
  static Set<String> _framePaths(GroupedWallpaperState state) => {
    for (final slot in state.slots) ..._slotPaths(slot),
    if (state.lock != null) state.lock!.photo,
  };

  static Set<String> _slotPaths(GroupedWallpaperSlot slot) => {
    slot.photo,
    if (slot.effectHome.isNotEmpty) slot.effectHome,
    if (slot.effectLock.isNotEmpty) slot.effectLock,
  };

  /// [_framePaths] plus the prewarmed frame, which no slot references yet.
  ///
  /// Without this the eviction would treat the frame baked ahead of the queue as
  /// garbage and delete it before the step that needs it.
  Set<String> _keepPaths(GroupedWallpaperState state) => {
    ..._framePaths(state),
    if (_prewarmed != null) ..._slotPaths(_prewarmed!),
  };

  /// How many frames the cache keeps, so stepping back stays instant.
  ///
  /// Bounded so a long history does not turn into hundreds of megabytes of PNGs;
  /// a frame beyond the cache is baked once more when it is reached.
  static int _frameCacheDepth(GroupedWallpaperPlan plan) => _frameCacheDepthFor(plan.historyLimit);

  /// The retained frame cache is bounded to a small window regardless of how long
  /// the usage history is: `historyLimit` may be 1000, but only a handful of
  /// frames are ever needed around the current one.
  static int _frameCacheDepthFor(int limit) => math.max(6, math.min(limit, 24));

  /// Whether a slot's files are all still on disk.
  static bool _slotUsable(GroupedWallpaperStateStore store, GroupedWallpaperSlot slot) {
    if (store.slotPhotoOf(slot) == null) return false;
    if (slot.effectHome.isNotEmpty && !store.effectPhotoExists(slot.effectHome)) return false;
    if (slot.effectLock.isNotEmpty && !store.effectPhotoExists(slot.effectLock)) return false;
    return true;
  }

  /// The frame of [entry] for slot [id], from the cache when it was baked before.
  ///
  /// The cache key carries the target size, the effects and the resolved
  /// geometry, so a hit is exactly the frame this slot would have produced:
  /// stepping back through the usage history costs a file reference instead of a
  /// decode, an effect pass and an encode.
  ///
  /// [rotationSeed] is the slot's one random direction. It is passed on a re-bake
  /// so the same photo never flips while it stays on screen, and left null when
  /// the wallpaper selects a new photo.
  Future<GroupedWallpaperSlot> _slotForEntry(GroupedWallpaperStateStore store, GroupedWallpaperPlan plan, AvesEntry entry, int id, Size surface, bool scrollEffect, {int? rotationSeed}) async {
    final seed = rotationSeed ?? _newRotationSeed();
    final target = scrollEffect ? _scrollTarget(surface, entry) : surface;
    // A wide frame already has the photo's own aspect, so rotation and fit would
    // only letterbox or crop a frame the launcher is about to pan. The lock
    // screen never pans, so its framing always applies.
    final homeGeometry = scrollEffect ? const GroupedFrameGeometry() : _geometryFor(framing: plan.effects.framingHome, entry: entry, surface: surface, seed: seed, lock: false, threshold: plan.effects.rotationThreshold);
    final lockGeometry = _geometryFor(framing: plan.effects.framingLock, entry: entry, surface: surface, seed: seed, lock: true, threshold: plan.effects.rotationThreshold);
    final homeOnSurface = scrollEffect ? const GroupedFrameGeometry() : homeGeometry;
    final lockSharesHomeBase = lockGeometry == homeOnSurface;
    final key = _frameKey(plan, target, scrollEffect, homeGeometry, lockGeometry, lockSharesHomeBase);
    final title = entry.bestTitle ?? '';
    final cached = store.cachedFrame(entry.id, key);
    if (cached != null) {
      return GroupedWallpaperSlot(
        id: id,
        entryId: entry.id,
        uri: entry.uri,
        title: title,
        photo: cached.photo,
        effectHome: cached.effectHome,
        effectLock: cached.effectLock,
        width: cached.width,
        height: cached.height,
        darkness: cached.darkness,
        rotationSeed: seed,
        quarterTurns: homeGeometry.quarterTurns,
      );
    }
    final bake = await frameBaker.bakeTo(
      entry: entry,
      targetSize: target,
      home: plan.effects.home,
      lock: plan.effects.effectiveLock,
      homeGeometry: homeGeometry,
      lockGeometry: lockGeometry,
      lockTargetSize: surface,
      lockSharesHomeBase: lockSharesHomeBase,
      photoPath: store.frameFile(entry.id, key, GroupedWallpaperStateStore.framePhotoFileName).path,
      effectHomePath: store.frameFile(entry.id, key, GroupedWallpaperStateStore.slotEffectHomeFileName).path,
      effectLockPath: store.frameFile(entry.id, key, GroupedWallpaperStateStore.slotEffectLockFileName).path,
    );
    String effectPathOf(GroupedFrameEffect effect) => switch (effect) {
      GroupedFrameEffect.none => '',
      GroupedFrameEffect.home => store.framePath(entry.id, key, GroupedWallpaperStateStore.slotEffectHomeFileName),
      GroupedFrameEffect.lock => store.framePath(entry.id, key, GroupedWallpaperStateStore.slotEffectLockFileName),
    };
    final photo = store.framePath(entry.id, key, GroupedWallpaperStateStore.framePhotoFileName);
    if (photo.isEmpty) throw GroupedWallpaperBakeException('the frame of entry ${entry.id} was not written');
    // An identity effect is the sharp frame: leaving the path empty makes the
    // renderer fall back to it instead of storing a second copy.
    final effectHome = effectPathOf(bake.homeEffect);
    final effectLock = effectPathOf(bake.lockEffect);
    await store.writeFrameMeta(entry.id, key, width: bake.width, height: bake.height, darkness: bake.darkness, title: title, uri: entry.uri);
    return GroupedWallpaperSlot(
      id: id,
      entryId: entry.id,
      uri: entry.uri,
      title: title,
      photo: photo,
      effectHome: effectHome,
      effectLock: effectLock,
      width: bake.width,
      height: bake.height,
      darkness: bake.darkness,
      rotationSeed: seed,
      quarterTurns: homeGeometry.quarterTurns,
    );
  }

  /// Cache key of one photo at one layout.
  ///
  /// The surface, the effects and the resolved geometry decide every pixel of a
  /// baked frame, so a change to any of them must miss the cache instead of
  /// showing the previous rendering.
  static String _frameKey(GroupedWallpaperPlan plan, Size target, bool scrollEffect, GroupedFrameGeometry homeGeometry, GroupedFrameGeometry lockGeometry, bool lockSharesHomeBase) {
    final effects = jsonEncode([
      plan.effects.home.toJsonMap(),
      plan.effects.effectiveLock.toJsonMap(),
      scrollEffect,
      homeGeometry.toJsonMap(),
      lockGeometry.toJsonMap(),
      lockSharesHomeBase,
    ]);
    return '${target.width.round()}x${target.height.round()}-${_fingerprint(effects)}';
  }

  /// Cache key of one lock frame at one layout.
  ///
  /// The decoy's pixels are the lock effects and the resolved lock geometry at
  /// the surface size, so those values are the whole key. It is prefixed so a
  /// lock frame can never collide with a home frame of the same photo and layout.
  static String _lockFrameKey(GroupedWallpaperPlan plan, Size target, GroupedFrameGeometry geometry) {
    final effects = jsonEncode([plan.effects.effectiveLock.toJsonMap(), geometry.toJsonMap()]);
    return 'lock.${target.width.round()}x${target.height.round()}-${_fingerprint(effects)}';
  }

  /// A fresh deterministic seed for a random ordering cycle.
  ///
  /// Zero is reserved for "no cycle yet", so the value is never zero.
  static int _newShuffleSeed() => math.Random().nextInt((1 << 31) - 1) + 1;

  /// A fresh random direction for a photo the wallpaper just selected.
  static int _newRotationSeed() => math.Random().nextInt(1 << 31);

  /// The geometry of one surface for [entry].
  ///
  /// The rotation setting only picks the *direction*: whether to rotate at all is
  /// decided by the photo, the surface aspect and the group's threshold (see
  /// `wallpaperNeedsRotation`).
  GroupedFrameGeometry _geometryFor({
    required WallpaperFraming framing,
    required AvesEntry entry,
    required Size surface,
    required int seed,
    required bool lock,
    required double threshold,
  }) => GroupedFrameGeometry(
    quarterTurns: wallpaperRotationQuarterTurns(
      photoSize: entry.displaySize,
      surfaceSize: surface,
      rotation: framing.rotation,
      randomClockwise: wallpaperRandomClockwise(seed, lock: lock),
      threshold: threshold,
    ),
    fit: framing.fit,
  );

  /// The seed the prewarmed frame of [entry] used, so a pick that lands on it is
  /// a cache hit instead of a second bake with another random direction.
  int? _seedForEntry(AvesEntry entry) {
    final prewarmed = _prewarmed;
    return prewarmed != null && prewarmed.entryId == entry.id ? prewarmed.rotationSeed : null;
  }

  /// A short, stable hash for a directory name.
  ///
  /// `String.hashCode` is randomized per process, so it cannot name a file.
  static String _fingerprint(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  /// The smallest slot id not in use, so a freed slot is recycled instead of
  /// growing the directory forever.
  static int _nextSlotId(Set<int> used) {
    for (var id = 0; ; id++) {
      if (!used.contains(id)) return id;
    }
  }

  /// Adopts the slot the native renderer promoted to, when the runtime still
  /// belongs to the state we know about.
  ///
  /// The renderer only ever promotes one of the two queued neighbours, so the
  /// move and its cursor are exactly what a page tap would have done: stepping
  /// back and forth through the usage records, and creating a new record only
  /// from the newest one.
  static ({GroupedWallpaperState state, bool newPhoto})? _adoptRuntime(GroupedWallpaperState? state, GroupedWallpaperRuntime? runtime) {
    if (state == null || runtime == null) return null;
    if (!runtime.matches(state)) return null;
    // A promotion of the queued next is a forward step, so it becomes a new
    // record even when that photo is old. Promoting `previous` still walks back.
    return _moveTo(state, runtime.current, navigated: true, asNew: runtime.current == state.next);
  }

  /// Whether [previous] is a frame of a real group, i.e. the wallpaper was
  /// following something that has since disappeared.
  static bool _wasPlayingAGroup(GroupedWallpaperState? previous) => previous != null && previous.hasPhoto && previous.groupId.isNotEmpty;

  /// Whether [previous] was baked for another group, or before its range changed.
  ///
  /// Saving a draft or switching the group bumps the range's (and the group's)
  /// `updatedAt`, so a changed *content* always starts the walk over. A group's
  /// own `updatedAt` also moves for display-only edits (effects, framing, the
  /// scroll switch); those must keep the photo on screen, so they are handled by
  /// [_isConfigStale] instead of replacing the picture on every slider change.
  static bool _isStale(GroupedWallpaperPlan plan, GroupedWallpaperState? previous) {
    if (previous == null) return true;
    if (previous.groupId != plan.group.id) return true;
    if (previous.bakedAt < (plan.range?.updatedAt ?? 0)) return true;
    return false;
  }

  /// Whether [state] was baked before a display-only group edit.
  ///
  /// Such an edit does not change which photos the range contains, so the engine
  /// re-bakes the photo on screen at the new effects or geometry instead of
  /// picking another one.
  static bool _isConfigStale(GroupedWallpaperPlan plan, GroupedWallpaperState? state) => state == null || state.bakedAt < plan.group.updatedAt;

  /// Whether [previous] was baked for another surface or scroll effect.
  ///
  /// The launcher changes the surface on rotation and when it updates its
  /// dimension hints, and the switch changes the width of every frame: keeping
  /// the old texture would stretch or crop it, so either re-bakes once.
  static bool _isLayoutStale(GroupedWallpaperState? previous, Size surface, bool scrollEffect) {
    if (previous == null) return true;
    if (previous.surfaceWidth != surface.width.round()) return true;
    if (previous.surfaceHeight != surface.height.round()) return true;
    return previous.scrollEffect != scrollEffect;
  }

  /// Whether frames should keep the photo's whole width for the launcher to pan.
  ///
  /// The switch is the user's alone, but it is only half the answer: a device
  /// that cannot put this service on the home screen, or a launcher that never
  /// pans, would draw the extra width as a centred crop while paying for the
  /// bake and the texture. [WallpaperCapability.bakesWide] is deliberately
  /// conservative — an unmeasured device keeps the wide frame — so a phone that
  /// does pan is never narrowed by a missing answer.
  /// An automatic switch (`null`) and an explicit "on" behave the same here: both
  /// defer to the device, because a wide frame nothing pans only costs memory.
  /// Only an explicit "off" is a decision the capability must not override.
  Future<bool> _effectiveScrollEffect(GroupedWallpaperPlan plan) async {
    if (plan.effects.homeScrollEffect == false) return false;
    final capability = await platform.capability();
    final wide = capability.bakesWide;
    // Logged on change only: the launcher reports its step on every frame, and
    // the capability is re-read on every sync.
    final line =
        'capability host=${capability.host.name} launcher=${capability.launcherPackage} '
        'span=${capability.scrollSpan} step=${capability.scrollStep} moved=${capability.scrollOffsetMoved} wide=$wide';
    if (line != _lastCapabilityLog) {
      _lastCapabilityLog = line;
      groupedWallpaperLog.d(line);
    }
    return wide;
  }

  /// The photo's whole width at the surface height, capped by the texture limit.
  ///
  /// The renderer maps the launcher's `0..1` offset onto the whole texture, so a
  /// frame this wide lets the home pages show the rest of the photo. A photo
  /// narrower than the surface keeps the surface size: there is nothing to pan.
  static Size _scrollTarget(Size surface, AvesEntry entry) {
    final display = entry.displaySize;
    if (display.width <= 0 || display.height <= 0) return surface;
    final width = surface.height * display.width / display.height;
    if (!width.isFinite || width <= surface.width) return surface;
    return Size(math.min(width, GroupedWallpaperBaker.maxDimension.toDouble()), surface.height);
  }

  /// Whether [state] already has the neighbours its cursor implies, on disk.
  ///
  /// A missing side normally means a bake is pending; the caller then settles
  /// instead of writing a state the bar would have to refuse.
  Future<bool> _isQueueReady(GroupedWallpaperStateStore store, int total, GroupedWallpaperState state) async {
    if (state.status == GroupedWallpaperStatus.emptyGroup && total == 0) return true;
    if (state.status != GroupedWallpaperStatus.ready || !state.hasPhoto) return false;
    final wantsOlder = state.rewindCursor + 1 < state.rewind.length && state.rewindCursor + 1 < state.historyLimit;
    if (wantsOlder != (state.previous >= 0)) return false;
    if (state.next < 0) return false;
    // Both sides must name different slots: a file that queues one id twice
    // describes no move at all.
    if (state.previous >= 0 && state.previous == state.next) return false;
    if (state.previous == state.current || state.next == state.current) return false;
    for (final slot in state.slots) {
      if (!_slotUsable(store, slot)) return false;
    }
    return true;
  }

  /// Records a photo the walk has never seen as the newest usage record.
  ///
  /// Stepping back and forth through the records does not call this: browsing is
  /// not "using" a photo again, and rewriting `usedAt` on every step would reorder
  /// the history the walk is based on.
  Future<void> _recordShown(GroupedWallpaperPlan plan, GroupedWallpaperSlot slot) async {
    if (slot.entryId <= 0) return;
    await _recordHistory(plan, entryId: slot.entryId, surface: WallpaperSurface.home);
  }

  /// Records a lock photo the decoy has never shown before.
  Future<void> _recordLockShown(GroupedWallpaperPlan plan, GroupedWallpaperLockFrame frame) => _recordHistory(plan, entryId: frame.entryId, surface: WallpaperSurface.lock);

  Future<void> _recordHistory(GroupedWallpaperPlan plan, {required int entryId, required WallpaperSurface surface}) async {
    if (entryId <= 0) return;
    if (plan.historyLimit <= 0) return;
    try {
      await history.record(
        entryId: entryId,
        groupId: plan.group.id,
        groupName: plan.group.name,
        groupNumber: plan.group.number,
        usedAt: now(),
        limit: plan.historyLimit,
        surface: surface,
      );
    } catch (error, stack) {
      // A failed write must never cost the user their wallpaper.
      groupedWallpaperLog.w('failed to record the wallpaper history', error, stack);
    }
  }

  /// Records that the grouped wallpaper is off without touching the frame.
  ///
  /// Disabling never changes what the system is showing: the photo stays, and
  /// only the status tells the page and the notification that the group is no
  /// longer being followed.
  Future<void> _recordDisabled(GroupedWallpaperStateStore store, GroupedWallpaperState? previous) async {
    if (previous == null || previous.status == GroupedWallpaperStatus.disabled) return;
    await store.writeState(previous.copyWith(generation: previous.generation + 1, status: GroupedWallpaperStatus.disabled));
    await platform.reload();
  }

  /// Records a group that resolves to no photo without touching the frame.
  ///
  /// The wallpaper is seen without opening the app, so replacing a working photo
  /// with the grey placeholder because a range matched nothing would look like
  /// the feature broke. The new group is still written — the notification, the
  /// page and a later run all describe the group the user selected — while the
  /// slots, the current slot and the decoy stay exactly as they were. The notice
  /// lets the page explain the no-op once.
  Future<GroupedWallpaperSyncResult> _recordEmptyGroup(GroupedWallpaperStateStore store, GroupedWallpaperPlan plan, GroupedWallpaperState? previous) async {
    // The status alone is not enough: renaming a group, changing its ordering or
    // gestures edits the plan, and the notification bar and renderer read that
    // config from the state. Rewrite when any of it differs.
    final configMatches =
        previous != null &&
        previous.groupNumber == plan.group.number &&
        previous.groupName == _resolveName(plan.group) &&
        previous.ordering == plan.ordering &&
        previous.gestures == plan.gestures &&
        previous.notification == plan.notification &&
        setEquals(previous.notificationSurfaces, plan.notificationSurfaces) &&
        previous.notificationActions == plan.notificationActions &&
        previous.historyLimit == plan.historyLimit &&
        previous.transitionMs == plan.transition.durationMs &&
        previous.frameRetention == plan.frameRetention &&
        previous.switchLocked == _groupSwitchLocked() &&
        previous.switchLockedGroupId == (wallpaperLockService.groupSwitchLockedGroupId ?? '') &&
        const ListEquality<GroupedWallpaperGroup>().equals(previous.groups, _groupSnapshot(plan));
    final recorded = previous != null && previous.groupId == plan.group.id && previous.status == GroupedWallpaperStatus.emptyGroup && previous.count == 0 && configMatches;
    if (!recorded) {
      final next =
          previous?.copyWith(
            version: GroupedWallpaperState.currentVersion,
            generation: previous.generation + 1,
            status: GroupedWallpaperStatus.emptyGroup,
            groupId: plan.group.id,
            groupNumber: plan.group.number,
            groupName: _resolveName(plan.group),
            count: 0,
            needsUpgrade: false,
            ordering: plan.ordering,
            gestures: plan.gestures,
            notification: plan.notification,
            notificationSurfaces: plan.notificationSurfaces,
            notificationActions: plan.notificationActions,
            historyLimit: plan.historyLimit,
            transitionMs: plan.transition.durationMs,
            frameRetention: plan.frameRetention,
            switchLocked: _groupSwitchLocked(),
            switchLockedGroupId: wallpaperLockService.groupSwitchLockedGroupId ?? '',
            groups: _groupSnapshot(plan),
            bakedAt: now(),
          ) ??
          GroupedWallpaperState(
            generation: 1,
            status: GroupedWallpaperStatus.emptyGroup,
            groupId: plan.group.id,
            groupNumber: plan.group.number,
            groupName: _resolveName(plan.group),
            gestures: plan.gestures,
            notification: plan.notification,
            notificationSurfaces: plan.notificationSurfaces,
            notificationActions: plan.notificationActions,
            historyLimit: plan.historyLimit,
            transitionMs: plan.transition.durationMs,
            frameRetention: plan.frameRetention,
            switchLocked: _groupSwitchLocked(),
            switchLockedGroupId: wallpaperLockService.groupSwitchLockedGroupId ?? '',
            groups: _groupSnapshot(plan),
            bakedAt: now(),
          );
      await store.writeState(next);
      await platform.reload();
      groupedWallpaperLog.i('empty.group id=${plan.group.id} keptCurrent=${next.current} count=0');
    }
    groupedWallpaperEmptyNotice.report(groupId: plan.group.id, groupName: _resolveName(plan.group));
    return GroupedWallpaperSyncResult.empty;
  }

  /// A failed sync keeps the frame already on screen.
  ///
  /// A fault must not blank the wallpaper or look like the group changed: the new
  /// group is recorded for the notification and the page, while the slots, the
  /// current slot and the decoy stay as they were. The notice explains the no-op
  /// once. Only a first-run failure, with no frame to keep, shows the placeholder.
  Future<void> _recordFailure(GroupedWallpaperStateStore store, GroupedWallpaperPlan? plan, GroupedWallpaperState? previous) async {
    final groupId = plan?.group.id ?? previous?.groupId ?? '';
    final groupName = plan == null ? (previous?.groupName ?? '') : _resolveName(plan.group);
    // A repeated failure for the group already recorded needs no second write;
    // only the one-time notice may be reported again (it dedupes itself).
    if (previous != null && previous.status == GroupedWallpaperStatus.unavailable && previous.groupId == groupId) {
      if (groupId.isNotEmpty) groupedWallpaperEmptyNotice.report(groupId: groupId, groupName: groupName, failed: true);
      return;
    }
    // The reload that failed can come after the state write succeeded (a bake
    // landed, the renderer refused the reload). Writing the pre-run snapshot now
    // would bump the generation a second time and rewind the queue to a slot the
    // failed run already freed, so the newer state on disk stays authoritative.
    final stored = await store.readState();
    final writtenAlready = previous == null ? (stored?.generation ?? 0) > 0 : stored != null && stored.generation > previous.generation;
    if (writtenAlready) {
      groupedWallpaperLog.w('sync.failure after a write generation=${stored!.generation}');
      if (groupId.isNotEmpty) groupedWallpaperEmptyNotice.report(groupId: groupId, groupName: groupName, failed: true);
      return;
    }
    GroupedWallpaperState? written;
    try {
      written = previous == null
          ? GroupedWallpaperState(
              generation: 1,
              status: GroupedWallpaperStatus.unavailable,
              groupId: plan?.group.id ?? '',
              groupNumber: plan?.group.number ?? 0,
              groupName: plan == null ? '' : _resolveName(plan.group),
              gestures: plan?.gestures ?? const GroupedWallpaperGestures(),
              notification: plan?.notification ?? true,
              notificationSurfaces: plan?.notificationSurfaces ?? GroupedWallpaperNotificationSurface.all,
              notificationActions: plan?.notificationActions ?? GroupedWallpaperNotificationActions.defaultActions,
              historyLimit: plan?.historyLimit ?? GroupedWallpaperHistoryLimit.defaultLimit,
              transitionMs: plan?.transition.durationMs ?? GroupedWallpaperTransition.defaultTransition.durationMs,
              frameRetention: plan?.frameRetention ?? GroupedWallpaperFrameRetention.defaultRetention,
              switchLocked: _groupSwitchLocked(),
              switchLockedGroupId: wallpaperLockService.groupSwitchLockedGroupId ?? '',
              groups: plan == null ? const [] : _groupSnapshot(plan),
              bakedAt: now(),
            )
          : previous.copyWith(
              generation: previous.generation + 1,
              status: GroupedWallpaperStatus.unavailable,
              groupId: plan?.group.id ?? previous.groupId,
              groupNumber: plan?.group.number ?? previous.groupNumber,
              groupName: plan == null ? previous.groupName : _resolveName(plan.group),
              needsUpgrade: false,
              ordering: plan?.ordering ?? previous.ordering,
              gestures: plan?.gestures ?? previous.gestures,
              notification: plan?.notification ?? previous.notification,
              notificationSurfaces: plan?.notificationSurfaces ?? previous.notificationSurfaces,
              notificationActions: plan?.notificationActions ?? previous.notificationActions,
              historyLimit: plan?.historyLimit ?? previous.historyLimit,
              transitionMs: plan?.transition.durationMs ?? previous.transitionMs,
              frameRetention: plan?.frameRetention ?? previous.frameRetention,
              switchLocked: _groupSwitchLocked(),
              switchLockedGroupId: wallpaperLockService.groupSwitchLockedGroupId ?? '',
              groups: plan == null ? previous.groups : _groupSnapshot(plan),
              bakedAt: now(),
            );
      await store.writeState(written);
      await platform.reload();
      groupedWallpaperLog.w('sync.failure id=${written.groupId} keptCurrent=${written.current}');
    } catch (error, stack) {
      // A failure recording a failure must not escape either.
      groupedWallpaperLog.e('failed to record the sync failure', error, stack);
    }
    if (groupId.isNotEmpty) groupedWallpaperEmptyNotice.report(groupId: groupId, groupName: groupName, failed: true);
  }

  /// Keeps the native interval in step with the group that is playing.
  ///
  /// A frozen, disabled or group-0 wallpaper schedules nothing, so it does not
  /// wake up for a frame it would refuse to show. The scheduler keeps an
  /// unchanged interval's pending run, so this is safe to call on every run.
  Future<void> _scheduleAutoAdvance(GroupedWallpaperPlan plan) async {
    final seconds = plan.disabled || plan.isNone ? 0 : plan.interval.seconds;
    await platform.scheduleAutoAdvance(seconds);
  }

  /// Restarts the interval after an explicit step.
  ///
  /// The scheduler keeps an unchanged interval's pending run on purpose, but a
  /// step is the user changing the wallpaper by hand, so the countdown starts
  /// over instead of firing right after it.
  Future<void> _restartAutoAdvance(GroupedWallpaperPlan plan) async {
    final seconds = plan.disabled || plan.isNone ? 0 : plan.interval.seconds;
    await platform.restartAutoAdvance(seconds);
  }

  String _resolveName(WallpaperGroup group) {
    try {
      return nameResolver(group);
    } catch (error, stack) {
      // A missing localization must not cost the user their wallpaper.
      groupedWallpaperLog.w('failed to resolve the group name', error, stack);
      return group.name;
    }
  }

  /// The rotation the bar switches through, with names it can display.
  ///
  /// Resolved on write so the native side never has to know an `@arbKey` or the
  /// app language: the bar keeps working while the app is not running.
  List<GroupedWallpaperGroup> _groupSnapshot(GroupedWallpaperPlan plan) => [
    for (final group in plan.groups) GroupedWallpaperGroup(id: group.id, number: group.number, name: _resolveName(group)),
  ];

  Future<Size> _resolveTargetSize() async {
    final requested = await _targetSize();
    if (requested != null && requested.width > 0 && requested.height > 0) return requested;
    final view = ui.PlatformDispatcher.instance.views.firstOrNull;
    final size = view == null ? null : view.physicalSize / view.devicePixelRatio;
    if (size != null && size.width > 0 && size.height > 0) return size;
    return const Size(1080, 1920);
  }
}

/// The app-wide engine.
///
/// It is attached at startup so the service can ask for a frame even when the
/// wallpaper page was never opened.
final groupedWallpaperEngine = GroupedWallpaperEngine(platform: GroupedWallpaperBridge.instance);
