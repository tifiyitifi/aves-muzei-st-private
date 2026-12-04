import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_frame_retention.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_gestures.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_limit.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_actions.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_transition.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_condition_pool.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group_layout.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_auto_advance.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_effects.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/services/common/services.dart';
import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// The saved group the wallpaper draws from.
///
/// It is read from the database, never from the page's in-memory draft: the live
/// wallpaper must keep showing the saved state until the user saves.
@immutable
class GroupedWallpaperPlan extends Equatable {
  final WallpaperGroup group;

  /// The group's saved range; null for group 0, which narrows nothing.
  final VisibleRange? range;

  /// The group's saved lock range, or null when its lock screen draws the home
  /// range.
  ///
  /// The lock surface is the decoy: it exists so the lock screen does not reveal
  /// which group the home screen is playing, so it has its own media set and its
  /// own single baked frame.
  final VisibleRange? lockRange;

  /// Whether the grouped wallpaper was explicitly turned off.
  ///
  /// Disabling keeps the last frame on screen and stops following the group; it
  /// never changes the wallpaper the system is showing.
  final bool disabled;

  /// The gestures the renderer acts on, global to both wallpapers.
  final GroupedWallpaperGestures gestures;

  /// How the next photo is chosen within the group.
  final GroupedWallpaperOrdering ordering;

  /// How often the group moves to its next photo; [WallpaperAdvanceInterval.off]
  /// leaves it still.
  final WallpaperAdvanceInterval interval;

  /// The enabled groups of the rotation, in display order.
  ///
  /// The notification computes its next/previous group natively, without waking
  /// the app, so the rotation and its display names travel with the plan into
  /// `state.json`.
  final List<WallpaperGroup> groups;

  /// Where the wallpaper may show its notification bar.
  ///
  /// None means no bar and no foreground service; one surface means the bar is
  /// posted only while the keyguard or the unlocked shade is the visible state.
  final Set<GroupedWallpaperNotificationSurface> notificationSurfaces;

  /// Whether the wallpaper may show its notification bar anywhere.
  bool get notification => notificationSurfaces.isNotEmpty;

  /// Which button set the bar shows while the phone is unlocked.
  ///
  /// It travels with the plan like [notification]: the bar is built natively
  /// from `state.json`, so its default set has to be there.
  final GroupedWallpaperNotificationActions notificationActions;

  /// How many photos the usage history keeps; `0` turns recording off.
  ///
  /// It travels with the plan because the engine is what records a shown photo,
  /// and the notification needs the same value to grey its "previous" button.
  final int historyLimit;

  /// How a photo change is animated on the wallpaper.
  ///
  /// It travels with the plan into `state.json` because the renderer fades on its
  /// own, without asking Dart.
  final GroupedWallpaperTransition transition;

  /// How many baked frames the renderer keeps on the GPU.
  ///
  /// It travels with the plan like [transition] because the renderer decodes and
  /// evicts frames on its own, without asking Dart.
  final GroupedWallpaperFrameRetention frameRetention;

  const new({
    required this.group,
    this.range,
    this.lockRange,
    this.disabled = false,
    this.gestures = const GroupedWallpaperGestures(),
    this.ordering = GroupedWallpaperOrdering.defaultOrdering,
    this.interval = WallpaperAdvanceInterval.off,
    this.groups = const [],
    this.notificationSurfaces = GroupedWallpaperNotificationSurface.all,
    this.notificationActions = GroupedWallpaperNotificationActions.defaultActions,
    this.historyLimit = GroupedWallpaperHistoryLimit.defaultLimit,
    this.transition = GroupedWallpaperTransition.defaultTransition,
    this.frameRetention = GroupedWallpaperFrameRetention.defaultRetention,
  });

  bool get isNone => group.isNone;

  bool get locked => range?.locked ?? false;

  /// The group's home/lock effects, applied to every slot this plan bakes.
  WallpaperEffectsConfig get effects => group.effects;

  /// Whether the lock screen draws its own range.
  bool get hasLockRange => lockRange != null;

  /// Whether a frame should follow [group] right now.
  bool get enabled => !disabled && !group.isNone;

  @override
  List<Object?> get props => [
        group,
        range,
        lockRange,
        disabled,
        gestures,
        ordering,
        interval,
        groups,
        notificationSurfaces.toList()..sort((a, b) => a.index.compareTo(b.index)),
        notificationActions,
        historyLimit,
        transition,
        frameRetention,
      ];
}

/// Reads and updates [GroupedWallpaperPlan].
abstract interface class GroupedWallpaperPlanStore {
  Future<GroupedWallpaperPlan> load();

  /// Makes the first enabled group current and turns the feature back on.
  ///
  /// This is the "activation with no group selected" rule: turning the grouped
  /// wallpaper on must never leave the placeholder, so it lands on the first
  /// enabled group instead. With no enabled group the feature stays off.
  Future<GroupedWallpaperPlan> adoptFirstEnabledGroup();

  /// Records the explicit off/on switch without touching the current group.
  Future<void> setDisabled(bool disabled);

  /// Stores the gesture bindings, which are global to both wallpapers.
  Future<void> setGestures(GroupedWallpaperGestures gestures);

  /// Records whether the wallpaper may show its notification bar.
  Future<void> setNotification(bool enabled);

  /// Records where the bar may be shown; an empty set means no bar at all.
  Future<void> setNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> surfaces);

  /// Records which button set the unlocked bar shows.
  Future<void> setNotificationActions(GroupedWallpaperNotificationActions actions);

  /// Records how many photos the usage history keeps.
  ///
  /// It only affects the next recorded photo: lowering it never deletes rows on
  /// its own.
  Future<void> setHistoryLimit(int limit);

  /// Records how a photo change is animated.
  Future<void> setTransition(GroupedWallpaperTransition transition);

  /// Records how many baked frames the renderer keeps on the GPU.
  Future<void> setFrameRetention(GroupedWallpaperFrameRetention retention);

  /// Makes the next (`delta > 0`) or previous enabled group current.
  ///
  /// Group 0 is not part of the rotation: from it, "next" starts at the first
  /// enabled group and "previous" at the last.
  Future<GroupedWallpaperPlan> switchGroup(int delta);

  /// Makes [groupId] current, after the notification's target was confirmed.
  ///
  /// The bar selects a group without baking, then confirms one target: resolving
  /// the id here means the selected group is applied once, even when the group
  /// list moved while the selection was open. A missing, disabled or already
  /// current target returns null, so the engine does not re-bake the same group.
  Future<GroupedWallpaperPlan?> switchGroupTo(String groupId);
}

/// Reads the plan from the app database.
///
/// The page keeps a draft of the groups and ranges; the wallpaper deliberately
/// bypasses it and reads the committed rows, so an unsaved edit cannot change
/// what is on the home screen.
class SavedGroupedWallpaperPlanStore implements GroupedWallpaperPlanStore {
  final AppDatabaseProvider? provider;

  new({this.provider});

  Future<AppDatabase> _open() async => await (provider ?? getIt<AppDatabaseProvider>()).open();

  /// Loads a group's condition pool and projects the surfaces a plan needs.
  ///
  /// Home and lock share one stored pool, so both projections come from the same
  /// row; the ids stay the historical per-surface ones, which is what the engine
  /// compares against `state.json`.
  static Future<(VisibleRange?, VisibleRange?)> _projectRanges(AppDatabase db, WallpaperGroup group) async {
    final pool = await VisibleRangeStore(db).loadRange(scope: VisibleRangeScope.wallpaper, ownerId: group.id);
    if (pool == null) return (null, null);
    return (
      projectWallpaperGroupRange(pool, groupId: group.id, surface: WallpaperSurface.home),
      group.separateLockRange ? projectWallpaperGroupRange(pool, groupId: group.id, surface: WallpaperSurface.lock) : null,
    );
  }

  @override
  Future<GroupedWallpaperPlan> load() async {
    final db = await _open();
    final store = WallpaperGroupStore(db);
    final groups = normalizeWallpaperGroups(await store.loadGroups());
    final disabled = await store.readDisabled();
    final gestures = await store.readGestures();
    final notificationSurfaces = await store.readNotificationSurfaces();
    final notificationActions = await store.readNotificationActions();
    final historyLimit = await store.readHistoryLimit();
    final transition = await store.readTransition();
    final frameRetention = await store.readFrameRetention();
    final group = groups.firstWhereOrNull((candidate) => candidate.current && candidate.enabled) ?? WallpaperGroup.none;
    if (group.isNone) {
      return GroupedWallpaperPlan(
        group: group,
        disabled: disabled,
        gestures: gestures,
        ordering: group.ordering,
        interval: group.interval,
        groups: enabledWallpaperGroups(groups),
        notificationSurfaces: notificationSurfaces,
        notificationActions: notificationActions,
        historyLimit: historyLimit,
        transition: transition,
        frameRetention: frameRetention,
      );
    }
    final (range, lockRange) = await _projectRanges(db, group);
    return GroupedWallpaperPlan(
      group: group,
      range: range,
      lockRange: lockRange,
      disabled: disabled,
      gestures: gestures,
      ordering: group.ordering,
      interval: group.interval,
      groups: enabledWallpaperGroups(groups),
      notificationSurfaces: notificationSurfaces,
      notificationActions: notificationActions,
      historyLimit: historyLimit,
      transition: transition,
      frameRetention: frameRetention,
    );
  }

  @override
  Future<GroupedWallpaperPlan> adoptFirstEnabledGroup() async {
    final db = await _open();
    final store = WallpaperGroupStore(db);
    final groups = normalizeWallpaperGroups(await store.loadGroups());
    final gestures = await store.readGestures();
    final notificationSurfaces = await store.readNotificationSurfaces();
    final notificationActions = await store.readNotificationActions();
    final historyLimit = await store.readHistoryLimit();
    final transition = await store.readTransition();
    final frameRetention = await store.readFrameRetention();
    // A group that is already current is the answer: adopting is idempotent, so
    // a repeated activation never moves the wallpaper to another group.
    final group = groups.firstWhereOrNull((candidate) => candidate.current && candidate.enabled) ?? enabledWallpaperGroups(groups).firstOrNull;
    if (group == null) {
      await store.writeDisabled(true);
      return GroupedWallpaperPlan(
        group: WallpaperGroup.none,
        disabled: true,
        gestures: gestures,
        groups: enabledWallpaperGroups(groups),
        notificationSurfaces: notificationSurfaces,
        notificationActions: notificationActions,
        historyLimit: historyLimit,
        transition: transition,
        frameRetention: frameRetention,
      );
    }
    if (!group.current) {
      await store.saveGroups(
        normalizeWallpaperGroups([
          for (final candidate in groups) candidate.copyWith(current: candidate.id == group.id),
        ]),
      );
    }
    await store.writeDisabled(false);
    final (range, lockRange) = await _projectRanges(db, group);
    return GroupedWallpaperPlan(
      group: group.copyWith(current: true),
      range: range,
      lockRange: lockRange,
      gestures: gestures,
      ordering: group.ordering,
      interval: group.interval,
      groups: enabledWallpaperGroups(groups),
      notificationSurfaces: notificationSurfaces,
      notificationActions: notificationActions,
      historyLimit: historyLimit,
      transition: transition,
      frameRetention: frameRetention,
    );
  }

  @override
  Future<void> setDisabled(bool disabled) async => WallpaperGroupStore(await _open()).writeDisabled(disabled);

  @override
  Future<void> setGestures(GroupedWallpaperGestures gestures) async => WallpaperGroupStore(await _open()).writeGestures(gestures);

  @override
  Future<void> setNotification(bool enabled) async => WallpaperGroupStore(await _open()).writeNotification(enabled);

  @override
  Future<void> setNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> surfaces) async => WallpaperGroupStore(await _open()).writeNotificationSurfaces(surfaces);

  @override
  Future<void> setNotificationActions(GroupedWallpaperNotificationActions actions) async => WallpaperGroupStore(await _open()).writeNotificationActions(actions);

  @override
  Future<void> setHistoryLimit(int limit) async => WallpaperGroupStore(await _open()).writeHistoryLimit(limit);

  @override
  Future<GroupedWallpaperPlan> switchGroup(int delta) async {
    final db = await _open();
    final store = WallpaperGroupStore(db);
    final groups = normalizeWallpaperGroups(await store.loadGroups());
    final enabled = enabledWallpaperGroups(groups);
    if (enabled.isEmpty) return load();
    final currentId = currentWallpaperGroupId(groups);
    final index = enabled.indexWhere((group) => group.id == currentId);
    // From group 0, "next" enters at the first group and "previous" at the last.
    final start = index >= 0 ? index : (delta > 0 ? -1 : 0);
    final target = enabled[((start + delta) % enabled.length + enabled.length) % enabled.length];
    return _activateGroup(db, store, groups, enabled, target);
  }

  @override
  Future<GroupedWallpaperPlan?> switchGroupTo(String groupId) async {
    final db = await _open();
    final store = WallpaperGroupStore(db);
    final groups = normalizeWallpaperGroups(await store.loadGroups());
    final enabled = enabledWallpaperGroups(groups);
    final target = enabled.firstWhereOrNull((group) => group.id == groupId);
    if (target == null || currentWallpaperGroupId(groups) == target.id) return null;
    return _activateGroup(db, store, groups, enabled, target);
  }

  /// Commits [target] as current and builds the plan the engine bakes.
  ///
  /// A private step so the rotation and a confirmed id resolve to exactly the
  /// same plan, including the ranges and the global switches.
  Future<GroupedWallpaperPlan> _activateGroup(
    AppDatabase db,
    WallpaperGroupStore store,
    List<WallpaperGroup> groups,
    List<WallpaperGroup> enabled,
    WallpaperGroup target,
  ) async {
    await store.saveGroups(
      normalizeWallpaperGroups([
        for (final group in groups) group.copyWith(current: group.id == target.id),
      ]),
    );
    final (range, lockRange) = await _projectRanges(db, target);
    return GroupedWallpaperPlan(
      group: target.copyWith(current: true),
      range: range,
      lockRange: lockRange,
      disabled: await store.readDisabled(),
      gestures: await store.readGestures(),
      ordering: target.ordering,
      interval: target.interval,
      groups: enabled,
      notificationSurfaces: await store.readNotificationSurfaces(),
      notificationActions: await store.readNotificationActions(),
      historyLimit: await store.readHistoryLimit(),
      transition: await store.readTransition(),
      frameRetention: await store.readFrameRetention(),
    );
  }

  @override
  Future<void> setTransition(GroupedWallpaperTransition transition) async => WallpaperGroupStore(await _open()).writeTransition(transition);

  @override
  Future<void> setFrameRetention(GroupedWallpaperFrameRetention retention) async => WallpaperGroupStore(await _open()).writeFrameRetention(retention);
}
