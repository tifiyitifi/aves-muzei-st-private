import 'dart:convert';

import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_store.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_artwork_open_target.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_control_pad_layout.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_frame_retention.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_gestures.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_limit.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_nav_mode.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_actions.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_pad_config.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_transition.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_auto_advance.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_effects.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_framing.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:drift/drift.dart';

/// Persistence for wallpaper groups.
///
/// Each group owns one `wallpaper`-scope visible range; the range itself stays
/// owned by [VisibleRangeStore], and only the cascade on deletion lives here so
/// a group can never leave its range behind.
class WallpaperGroupStore {
  /// What a group that never stored a framing reads.
  ///
  /// Turning a mismatched photo is the point of the feature, so a group starts
  /// with a direction already chosen: a fresh group rotates a landscape photo on
  /// a portrait screen without the user having to find the dropdown first. The
  /// direction is drawn per photo, because either quarter turn is as "upright"
  /// on a screen the photo does not match.
  static const defaultFraming = WallpaperFraming.groupedDefault;

  /// AppMeta key of the bundled defaults version already applied. `AppMetaStore`
  /// is the fork's generic bookkeeping table, so this feature needs no table of
  /// its own just for one marker.
  static const keyDefaultsVersion = 'wallpaper.defaultsVersion';

  /// AppMeta key of the explicit "the grouped wallpaper is off" switch.
  ///
  /// It is deliberately separate from the `current` flag: disabling keeps the
  /// group that was playing so turning the feature back on returns to it, and it
  /// has to survive a reboot, where the wallpaper service starts again and would
  /// otherwise mistake the restart for a fresh activation.
  static const keyDisabled = 'wallpaper.groupedDisabled';

  /// AppMeta key of the gesture bindings, which are global to both wallpapers.
  static const keyGestures = 'wallpaper.groupedGestures';

  /// AppMeta key of the ordering before each group owned one.
  ///
  /// Only the v11 migration reads it, to seed the per-group column; nothing writes
  /// it any more.
  static const keyLegacyOrdering = 'wallpaper.groupedOrdering';

  /// AppMeta key of the notification bar switch.
  ///
  /// It is the user's answer to "may this wallpaper keep a notification around":
  /// off means the service posts nothing and never promotes itself to a
  /// foreground service, not a hidden bar.
  static const keyNotification = 'wallpaper.groupedNotification';

  /// AppMeta key of where the bar may be shown.
  ///
  /// A comma-separated list of [GroupedWallpaperNotificationSurface] wire names.
  /// An empty value is a real choice ("no bar"); an absent value falls back to
  /// [keyNotification] so an upgrade keeps the previous on/off answer.
  static const keyNotificationSurfaces = 'wallpaper.groupedNotificationSurfaces';

  /// AppMeta key of the notification bar's default button set.
  ///
  /// Global like the switches below: the bar belongs to the wallpaper, not to a
  /// group, and the value travels to the service in `state.json` so the bar can
  /// pick its set without asking the app.
  static const keyNotificationActions = 'wallpaper.groupedNotificationActions';

  /// AppMeta key of the home-screen scroll effect switch.
  ///
  /// It is global to the grouped wallpaper: it changes how every group is baked,
  /// so it never belongs to a group row and never bumps `updatedAt`.
  static const keyScrollEffect = 'wallpaper.groupedScrollEffect';

  /// AppMeta key of how many photos the usage history keeps.
  ///
  /// Global like the switches above: the history spans every group, so its size
  /// is a property of the wallpaper, not of one group. `0` turns recording off
  /// without deleting what was already recorded.
  static const keyHistoryLimit = 'wallpaper.groupedHistoryLimit';

  /// AppMeta key of how the grouped wallpaper's bottom-bar entry is placed.
  ///
  /// The entry is derived at build time rather than written into the user's
  /// `bottomNavigationActions`, so its placement needs a home of its own.
  static const keyNavMode = 'wallpaper.groupedNavMode';

  /// AppMeta key of the photo-change animation.
  ///
  /// Global like the switches above: the renderer fades between frames that may
  /// belong to different groups, so no group can own the value.
  static const keyTransition = 'wallpaper.groupedTransition';

  /// AppMeta key of how many baked frames the renderer keeps on the GPU.
  ///
  /// Global like the transition: the renderer keeps frames that may belong to
  /// different groups, and the switch trades memory for an instant tap.
  static const keyFrameRetention = 'wallpaper.groupedFrameRetention';

  /// AppMeta key of "do not ask before clearing the whole usage history".
  ///
  /// Clearing is all-or-nothing, so the confirmation dialog is the only guard.
  /// A user who is sure can turn it off, and the history page's menu keeps a
  /// checked "confirm before clearing" entry to turn it back on: the dialog
  /// cannot offer that once it is skipped.
  static const keyHistoryClearSkipConfirm = 'wallpaper.groupedHistoryClearSkipConfirm';

  /// AppMeta key of the immersive view's floating control pad resting place.
  ///
  /// A per-device UI answer, not a wallpaper switch: it sits beside the history
  /// "do not ask" flag for the same reason, and the stored value is normalized so
  /// a rotation keeps the pad within thumb reach.
  static const keyViewPadPosition = 'wallpaper.groupedViewPad';

  /// AppMeta key of the view page pad's slots and presentation switches.
  ///
  /// Global like the pad's place: the pad belongs to the immersive page, not to a
  /// group, so switching groups must not rearrange its buttons.
  static const keyViewPadConfig = 'wallpaper.groupedViewPadConfig';

  /// AppMeta key of where tapping the view page's artwork title opens it.
  ///
  /// Global like the pad configuration: it describes how the view explores a
  /// photo, not how a wallpaper group selects or draws one.
  static const keyViewArtworkOpenTarget = 'wallpaper.groupedViewOpenTarget';

  /// AppMeta key of "the grouped wallpaper has been the system wallpaper".
  ///
  /// Another wallpaper replacing it looks exactly like a wallpaper the user never
  /// set, so this marker is what tells the two apart when the page warns about an
  /// external replacement. It is cleared once the warning is shown.
  static const keyWasActive = 'wallpaper.groupedWasActive';

  /// AppMeta key of "do not warn about another wallpaper replacing this one".
  static const keyOverwriteDismissed = 'wallpaper.groupedOverwriteDismissed';

  /// AppMeta key of the device + launcher pair already warned about the home
  /// screen not running (or not panning) this wallpaper.
  ///
  /// The warning is about the device, not about the group, and repeating it on
  /// every apply would be noise. Storing the pair means switching to a launcher
  /// that may behave differently asks once more.
  static const keyCapabilityWarned = 'wallpaper.groupedCapabilityWarned';

  final AppDatabase db;

  new(this.db);

  /// Groups in display order; the number is derived from that order.
  ///
  /// A group written before the scroll switch moved into its effects reads the
  /// old app-wide value, so an upgrade never silently changes how the wallpaper
  /// pans.
  Future<List<WallpaperGroup>> loadGroups() async {
    final query = db.select(db.wallpaperGroupRows)..orderBy([(t) => OrderingTerm.asc(t.position)]);
    final rows = await query.get();
    final legacyScrollEffect = await readScrollEffect();
    return [
      for (var i = 0; i < rows.length; i++) _toGroup(rows[i], i + 1, legacyScrollEffect: legacyScrollEffect),
    ];
  }

  /// Writes the whole list in one transaction.
  ///
  /// The controller always owns the complete list, so a single writer keeps the
  /// stored order, the derived numbers and the single `current` flag consistent.
  /// Rows outside the list are left alone: deletion is explicit.
  Future<void> saveGroups(Iterable<WallpaperGroup> groups) async {
    final list = groups.toList();
    await db.transaction(() async {
      for (var i = 0; i < list.length; i++) {
        final group = list[i];
        await db
            .into(db.wallpaperGroupRows)
            .insertOnConflictUpdate(
              WallpaperGroupRowsCompanion.insert(
                id: group.id,
                createdAt: group.createdAt,
                updatedAt: group.updatedAt,
                name: Value(group.name),
                description: Value(group.description),
                enabled: Value(group.enabled),
                current: Value(group.current),
                position: Value(i),
                effects: Value(jsonEncode(group.effects.toJsonMap())),
                interval: Value(group.interval.seconds),
                ordering: Value(group.ordering.name),
                separateLockRange: Value(group.separateLockRange),
                lockRangeSeeded: Value(group.lockRangeSeeded),
              ),
            );
      }
    });
  }

  /// Sets the single `current` flag without touching any other column.
  ///
  /// An automatic switch can run while the page's draft owns the rest of the
  /// list in memory: writing the whole list would persist edits the user has not
  /// saved, so this writes only the one global flag.
  Future<void> setCurrentGroup(String id) async {
    await db.transaction(() async {
      await db.update(db.wallpaperGroupRows).write(const WallpaperGroupRowsCompanion(current: Value(false)));
      await (db.update(db.wallpaperGroupRows)..where((row) => row.id.equals(id))).write(const WallpaperGroupRowsCompanion(current: Value(true)));
    });
  }

  /// Inserts one group at [position] without touching other rows.
  ///
  /// A save from another surface must not persist groups the page is still
  /// editing in its draft: `saveGroups` owns the whole list, this owns one row.
  Future<void> insertGroup(WallpaperGroup group, {required int position}) async {
    await db
        .into(db.wallpaperGroupRows)
        .insertOnConflictUpdate(
          WallpaperGroupRowsCompanion.insert(
            id: group.id,
            createdAt: group.createdAt,
            updatedAt: group.updatedAt,
            name: Value(group.name),
            description: Value(group.description),
            enabled: Value(group.enabled),
            current: Value(group.current),
            position: Value(position),
            effects: Value(jsonEncode(group.effects.toJsonMap())),
            interval: Value(group.interval.seconds),
            ordering: Value(group.ordering.name),
            separateLockRange: Value(group.separateLockRange),
            lockRangeSeeded: Value(group.lockRangeSeeded),
          ),
        );
  }

  /// Deletes a group together with both of its visible ranges and applied-rule
  /// targets.
  ///
  /// The lock range goes with the group even while the split is off: it is kept
  /// hidden, not orphaned, and deleting the group must not leave an ownerless
  /// range behind.
  Future<void> deleteGroup(String id) async {
    await db.transaction(() async {
      await (db.delete(db.wallpaperGroupRows)..where((t) => t.id.equals(id))).go();
      final ranges = VisibleRangeStore(db);
      await ranges.deleteRange(wallpaperGroupRangeId(id));
      await ranges.deleteRange(wallpaperGroupLockRangeId(id));
    });
  }

  Future<int> readDefaultsVersion() async {
    final values = await AppMetaStore(db).read({keyDefaultsVersion});
    return int.tryParse(values[keyDefaultsVersion] ?? '') ?? 0;
  }

  Future<void> writeDefaultsVersion(int version) => AppMetaStore(db).write({keyDefaultsVersion: '$version'});

  /// Whether the grouped wallpaper was explicitly turned off.
  Future<bool> readDisabled() async {
    final values = await AppMetaStore(db).read({keyDisabled});
    return values[keyDisabled] == 'true';
  }

  Future<void> writeDisabled(bool disabled) => AppMetaStore(db).write({keyDisabled: disabled ? 'true' : 'false'});

  /// The gestures the wallpaper recognises, global to both wallpapers.
  Future<GroupedWallpaperGestures> readGestures() async {
    final values = await AppMetaStore(db).read({keyGestures});
    return GroupedWallpaperGestures.fromJsonString(values[keyGestures]);
  }

  Future<void> writeGestures(GroupedWallpaperGestures gestures) => AppMetaStore(db).write({keyGestures: jsonEncode(gestures.toJsonMap())});

  /// Writes one group's auto-advance contract.
  ///
  /// The contract belongs to the group, not the app: each group keeps its own
  /// interval and ordering, so a private group can stay still while a public one
  /// rotates. The values only affect future picks, so writing them does not bump
  /// `updatedAt` (which would re-bake the frame on screen).
  Future<void> writeAutoAdvance(String id, {WallpaperAdvanceInterval? interval, GroupedWallpaperOrdering? ordering}) async {
    if (interval == null && ordering == null) return;
    await (db.update(db.wallpaperGroupRows)..where((t) => t.id.equals(id))).write(
      WallpaperGroupRowsCompanion(
        interval: interval == null ? const Value.absent() : Value(interval.seconds),
        ordering: ordering == null ? const Value.absent() : Value(ordering.name),
      ),
    );
  }

  /// Whether the wallpaper may show its notification bar.
  ///
  /// Kept for the surfaces fallback and for the view page's one-tap toggle; the
  /// placement itself is [readNotificationSurfaces].
  Future<bool> readNotification() async {
    final values = await AppMetaStore(db).read({keyNotification});
    return values[keyNotification] != 'false';
  }

  Future<void> writeNotification(bool enabled) => writeNotificationSurfaces(enabled ? GroupedWallpaperNotificationSurface.all : const {});

  /// Where the bar may be shown; none means no bar at all.
  ///
  /// An absent surfaces value is an upgrade: the old boolean maps to both or to
  /// none. A present but empty value is the user's explicit "nowhere".
  Future<Set<GroupedWallpaperNotificationSurface>> readNotificationSurfaces() async {
    final values = await AppMetaStore(db).read({keyNotificationSurfaces, keyNotification});
    final raw = values[keyNotificationSurfaces];
    if (raw == null) return values[keyNotification] != 'false' ? GroupedWallpaperNotificationSurface.all : const {};
    return raw.split(',').map(GroupedWallpaperNotificationSurface.tryParse).whereType<GroupedWallpaperNotificationSurface>().toSet();
  }

  Future<void> writeNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> surfaces) => AppMetaStore(db).write({
        keyNotificationSurfaces: surfaces.map((surface) => surface.wireName).join(','),
        // Keep the old key in sync so a rollback keeps the same on/off answer.
        keyNotification: surfaces.isNotEmpty ? 'true' : 'false',
      });

  /// The button set the unlocked bar offers.
  ///
  /// A missing value is a fresh install (or a build before the switch existed),
  /// which shows the wallpaper actions, exactly like those builds did.
  Future<GroupedWallpaperNotificationActions> readNotificationActions() async {
    final values = await AppMetaStore(db).read({keyNotificationActions});
    return GroupedWallpaperNotificationActions.tryParse(values[keyNotificationActions]);
  }

  Future<void> writeNotificationActions(GroupedWallpaperNotificationActions actions) => AppMetaStore(db).write({keyNotificationActions: actions.name});

  /// Whether frames keep the photo's whole width for the launcher to pan.
  ///
  /// This is the app-wide switch groups used before the value moved into each
  /// group's config, so only an upgraded install has one. `null` means there was
  /// never a choice: the grouped wallpaper then follows the device instead of
  /// storing a value nobody picked.
  Future<bool?> readScrollEffect() async {
    final values = await AppMetaStore(db).read({keyScrollEffect});
    final raw = values[keyScrollEffect];
    if (raw == null) return null;
    return raw != 'false';
  }

  Future<void> writeScrollEffect(bool enabled) => AppMetaStore(db).write({keyScrollEffect: enabled ? 'true' : 'false'});

  /// How many photos the usage history keeps.
  ///
  /// A missing value is a fresh install (or a build before the history existed),
  /// which starts at [GroupedWallpaperHistoryLimit.defaultLimit]. The stored value
  /// is clamped on read, so a corrupted row cannot disable the history page or
  /// grow it without bound.
  Future<int> readHistoryLimit() async {
    final values = await AppMetaStore(db).read({keyHistoryLimit});
    final parsed = int.tryParse(values[keyHistoryLimit] ?? '');
    return GroupedWallpaperHistoryLimit.sanitize(parsed ?? GroupedWallpaperHistoryLimit.defaultLimit);
  }

  /// Stores the history limit without touching the recorded rows.
  ///
  /// Lowering the limit only changes what the next shown photo prunes, exactly as
  /// the user asked: changing a number must never delete history on its own.
  Future<void> writeHistoryLimit(int limit) => AppMetaStore(db).write({keyHistoryLimit: '${GroupedWallpaperHistoryLimit.sanitize(limit)}'});

  /// Whether clearing the usage history skips its confirmation dialog.
  Future<bool> readHistoryClearSkipConfirm() async {
    final values = await AppMetaStore(db).read({keyHistoryClearSkipConfirm});
    return values[keyHistoryClearSkipConfirm] == 'true';
  }

  Future<void> writeHistoryClearSkipConfirm(bool skip) => AppMetaStore(db).write({keyHistoryClearSkipConfirm: skip ? 'true' : 'false'});

  /// How the grouped wallpaper's bottom-bar entry is placed.
  Future<GroupedWallpaperNavMode> readNavMode() async {
    final values = await AppMetaStore(db).read({keyNavMode});
    return groupedWallpaperNavModeFrom(values[keyNavMode]);
  }

  Future<void> writeNavMode(GroupedWallpaperNavMode mode) => AppMetaStore(db).write({keyNavMode: mode.name});

  /// How a photo change is animated on the wallpaper.
  ///
  /// Global like the switches above: the renderer animates between frames that
  /// may belong to different groups, so the value cannot live in a group's
  /// effects, which also double as the frame cache key.
  Future<GroupedWallpaperTransition> readTransition() async {
    final values = await AppMetaStore(db).read({keyTransition});
    return GroupedWallpaperTransition.tryParse(values[keyTransition]);
  }

  Future<void> writeTransition(GroupedWallpaperTransition transition) => AppMetaStore(db).write({keyTransition: transition.name});

  /// How many baked frames the renderer keeps on the GPU.
  ///
  /// Global like the transition above: the renderer owns the frames, and the
  /// switch cannot live in a group's effects, which also key the frame cache.
  Future<GroupedWallpaperFrameRetention> readFrameRetention() async {
    final values = await AppMetaStore(db).read({keyFrameRetention});
    return GroupedWallpaperFrameRetention.tryParse(values[keyFrameRetention]);
  }

  Future<void> writeFrameRetention(GroupedWallpaperFrameRetention retention) => AppMetaStore(db).write({keyFrameRetention: retention.name});

  /// Where the view page's floating control pad rests, or null before a drag.
  ///
  /// Null is deliberately distinct from the old default: the page resolves a
  /// missing value against the current viewport, so a fresh install opens the pad
  /// at the screen center instead of a hard-coded fraction of some other screen.
  Future<GroupedWallpaperControlPadPosition?> readViewPadPosition() async {
    final values = await AppMetaStore(db).read({keyViewPadPosition});
    return GroupedWallpaperControlPadPosition.tryParse(values[keyViewPadPosition]);
  }

  Future<void> writeViewPadPosition(GroupedWallpaperControlPadPosition position) => AppMetaStore(db).write({keyViewPadPosition: position.encode()});

  /// The view page pad's slots and switches.
  ///
  /// A missing or unreadable value is the historical layout: the pad is drawn as
  /// the full 3x3 staircase and the bottom-bar mode is off.
  Future<GroupedWallpaperPadConfig> readViewPadConfig() async {
    final values = await AppMetaStore(db).read({keyViewPadConfig});
    return GroupedWallpaperPadConfig.tryParse(values[keyViewPadConfig]) ?? GroupedWallpaperPadConfig.defaultConfig;
  }

  Future<void> writeViewPadConfig(GroupedWallpaperPadConfig config) => AppMetaStore(db).write({keyViewPadConfig: config.encode()});

  /// Where tapping the artwork title opens it, defaulting to the viewer.
  Future<GroupedWallpaperArtworkOpenTarget> readViewArtworkOpenTarget() async {
    final values = await AppMetaStore(db).read({keyViewArtworkOpenTarget});
    return GroupedWallpaperArtworkOpenTarget.tryParse(values[keyViewArtworkOpenTarget]);
  }

  Future<void> writeViewArtworkOpenTarget(GroupedWallpaperArtworkOpenTarget target) => AppMetaStore(db).write({keyViewArtworkOpenTarget: target.name});

  /// Whether the grouped wallpaper has already been the system wallpaper.
  Future<bool> readWasActive() async {
    final values = await AppMetaStore(db).read({keyWasActive});
    return values[keyWasActive] == 'true';
  }

  Future<void> writeWasActive(bool active) => AppMetaStore(db).write({keyWasActive: active ? 'true' : 'false'});

  /// Whether the user asked not to be warned about an external replacement.
  Future<bool> readOverwriteDismissed() async {
    final values = await AppMetaStore(db).read({keyOverwriteDismissed});
    return values[keyOverwriteDismissed] == 'true';
  }

  Future<void> writeOverwriteDismissed(bool dismissed) => AppMetaStore(db).write({keyOverwriteDismissed: dismissed ? 'true' : 'false'});

  /// The device + launcher pair the capability warning was last shown on.
  Future<String?> readCapabilityWarned() async {
    final values = await AppMetaStore(db).read({keyCapabilityWarned});
    final value = values[keyCapabilityWarned];
    return value == null || value.isEmpty ? null : value;
  }

  Future<void> writeCapabilityWarned(String deviceKey) => AppMetaStore(db).write({keyCapabilityWarned: deviceKey});

  /// Writes one group's effects and bumps its `updatedAt` so the next bake sees
  /// the change.
  ///
  /// This deliberately bypasses the page's draft: the effects page applies as the
  /// sliders move, like Muzei, while range edits still wait for "save changes".
  Future<void> writeEffects(String id, WallpaperEffectsConfig effects, {required int updatedAt}) => writeEffectsFor({id}, effects, updatedAt: updatedAt);

  /// Copies [effects] to every group in [ids] in one transaction.
  Future<void> writeEffectsFor(Set<String> ids, WallpaperEffectsConfig effects, {required int updatedAt}) async {
    if (ids.isEmpty) return;
    final encoded = jsonEncode(effects.toJsonMap());
    await db.transaction(() async {
      for (final id in ids) {
        await (db.update(db.wallpaperGroupRows)..where((t) => t.id.equals(id))).write(
          WallpaperGroupRowsCompanion(
            effects: Value(encoded),
            updatedAt: Value(updatedAt),
          ),
        );
      }
    });
  }

  static WallpaperGroup _toGroup(WallpaperGroupRow row, int number, {required bool? legacyScrollEffect}) => WallpaperGroup(
    id: row.id,
    number: number,
    name: row.name,
    description: row.description,
    enabled: row.enabled,
    current: row.current,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    effects: _effects(row.effects, legacyScrollEffect: legacyScrollEffect),
    interval: WallpaperAdvanceInterval.fromSeconds(row.interval),
    ordering: GroupedWallpaperOrdering.tryParse(row.ordering),
    separateLockRange: row.separateLockRange,
    lockRangeSeeded: row.lockRangeSeeded,
  );

  /// Parses the stored effects, falling back to the grouped defaults when the
  /// value is from a newer build or was truncated.
  static WallpaperEffectsConfig _effects(String raw, {required bool? legacyScrollEffect}) {
    WallpaperEffectsConfig fallback() => WallpaperEffectsConfig(homeScrollEffect: legacyScrollEffect, framingHome: defaultFraming, framingLock: defaultFraming);
    if (raw.isEmpty) return fallback();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return WallpaperEffectsConfig.fromJsonMap(
          decoded.map((key, value) => MapEntry(key.toString(), value)),
          legacyScrollEffect: legacyScrollEffect,
          defaultFraming: defaultFraming,
        );
      }
    } catch (_) {
      // A corrupt value must not cost the user their wallpaper.
    }
    return fallback();
  }
}
