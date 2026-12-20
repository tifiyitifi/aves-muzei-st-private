import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_frame_retention.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_gestures.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_limit.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_actions.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_transition.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// What the grouped wallpaper is showing, and why.
///
/// [disabled], [emptyGroup] and [unavailable] keep the frame on screen: the
/// feature stays installed but did not choose a new photo, so the last one is
/// left untouched instead of blanking. [locked] is a legacy value no build
/// writes any more: the range lock protects editing and browsing, not the photos,
/// so an old `state.json` carrying it still draws and navigates like [ready].
enum GroupedWallpaperStatus {
  /// A baked photo is on screen.
  ready,

  /// Legacy: a range-locked group used to freeze its frame.
  ///
  /// The native side still accepts it, because an upgraded install may read an
  /// old `state.json`, but the engine no longer writes it.
  locked,

  /// The grouped wallpaper is turned off: the last frame stays, nothing new is
  /// baked, and the wallpaper the system shows is left untouched.
  disabled,

  /// The group resolves to no image.
  ///
  /// The frame already on screen is kept (see the engine's empty-group path):
  /// the state describes the empty group, but its slots stay drawable.
  emptyGroup,

  /// Reading, querying, baking or writing failed.
  ///
  /// The frame already on screen is kept when there is one (see the engine's
  /// failure path): a fault must not blank the wallpaper or claim the group
  /// changed. Only a first-run failure, with no frame to keep, has no photo.
  unavailable;

  /// Whether the renderer must keep showing the photo it already has.
  bool get keepsFrame => this == locked || this == disabled || this == emptyGroup || this == unavailable;

  static GroupedWallpaperStatus? tryParse(Object? value) {
    for (final status in values) {
      if (status.name == value) return status;
    }
    return null;
  }
}

/// What one sync did, for the page to report.
enum GroupedWallpaperSyncResult {
  /// A photo was baked and is now on screen.
  baked,

  /// The group resolves to no image: the frame already on screen was kept.
  empty,

  /// The grouped wallpaper is turned off: its last frame was kept.
  disabled,

  /// The frame already matched the saved group: nothing was written.
  unchanged,

  /// The grouped wallpaper is not the system wallpaper: nothing was written.
  notActive,

  /// Reading, querying, baking or writing failed: the previous frame is kept.
  failed,
}

/// One baked photo the renderer can promote to.
///
/// Slots are the promotion queue: the native renderer moves to [GroupedWallpaperState.next]
/// on a wallpaper tap without waiting for Flutter, and Dart bakes the slot it
/// left behind. [id] is stable while the slot exists, so the renderer can keep
/// the texture it already uploaded; [entryId] and [photo] tell it that the slot
/// was re-baked with another image.
@immutable
class GroupedWallpaperSlot extends Equatable {
  final int id;
  final int entryId;
  final String uri;
  final String title;

  /// Photo path relative to the state root.
  final String photo;

  /// Baked home/lock effect paths, relative to the state root.
  ///
  /// Empty when the effect is the identity: the renderer then falls back to
  /// [photo], so an untouched group never writes a second copy of the same PNG.
  final String effectHome;
  final String effectLock;

  final int width;
  final int height;

  /// Average luminance of the sharp frame, in `0..1`, used by the effects
  /// preview to reproduce the baked dim.
  final double darkness;

  /// Seed of the slot's one random rotation direction.
  ///
  /// Drawn when the photo is selected, so a re-bake of the same slot never flips
  /// it. Null for a state written before random rotation existed; the engine
  /// then draws one and writes it back.
  final int? rotationSeed;

  /// Quarter turns the engine actually applied to the baked frame, `0..3`, or
  /// null when the state was written before the marker existed.
  ///
  /// The frame is always surface-sized, so its width/height cannot tell a turned
  /// photo from an upright one. Null is deliberately distinct from 0: the engine
  /// re-resolves the value from its cache on the first sync after an upgrade, and
  /// only a known 0 means the frame is upright.
  final int? quarterTurns;

  const new({
    required this.id,
    required this.entryId,
    required this.uri,
    this.title = '',
    required this.photo,
    this.effectHome = '',
    this.effectLock = '',
    this.width = 0,
    this.height = 0,
    this.darkness = .5,
    this.rotationSeed,
    this.quarterTurns,
  });

  double? get aspectRatio => width > 0 && height > 0 ? width / height : null;

  /// Whether the baked frame is a quarter turn away from the photo's own
  /// orientation. An unknown marker reads as upright.
  bool get isRotated => (quarterTurns ?? 0) % 4 != 0;

  Map<String, Object?> toJsonMap() => {
    'id': id,
    'entryId': entryId,
    'uri': uri,
    'title': title,
    'photo': photo,
    'effectHome': effectHome,
    'effectLock': effectLock,
    'width': width,
    'height': height,
    'darkness': darkness,
    if (rotationSeed != null) 'rotationSeed': rotationSeed,
    if (quarterTurns != null) 'quarterTurns': quarterTurns! % 4,
  };

  static GroupedWallpaperSlot? tryFromJsonMap(Map<String, Object?> json) {
    final id = _slotInt(json['id']);
    final entryId = _slotInt(json['entryId']);
    final photo = _slotString(json['photo']);
    if (id == null || id < 0 || entryId == null || photo.isEmpty) return null;
    return GroupedWallpaperSlot(
      id: id,
      entryId: entryId,
      uri: _slotString(json['uri']),
      title: _slotString(json['title']),
      photo: photo,
      effectHome: _slotString(json['effectHome']),
      effectLock: _slotString(json['effectLock']),
      width: _slotInt(json['width']) ?? 0,
      height: _slotInt(json['height']) ?? 0,
      darkness: _slotDouble(json['darkness']) ?? .5,
      rotationSeed: _slotInt(json['rotationSeed']),
      quarterTurns: _slotTurns(json['quarterTurns']),
    );
  }

  static int? _slotTurns(Object? value) {
    final turns = _slotInt(value);
    return turns == null ? null : turns % 4;
  }

  static int? _slotInt(Object? value) => value is int ? value : (value is num ? value.toInt() : null);

  static double? _slotDouble(Object? value) => value is num ? value.toDouble().clamp(0.0, 1.0) : null;

  static String _slotString(Object? value) => value is String ? value : '';

  @override
  List<Object?> get props => [id, entryId, uri, title, photo, effectHome, effectLock, width, height, darkness, rotationSeed, quarterTurns];
}

/// One photo the wallpaper has shown, for the "recently shown" exclusion and for
/// the page to fall back on when the queue is empty.
///
/// Only metadata: the baked path belongs to a slot, and a later bake recycles that
/// slot, so a stored path would silently resolve to another photo.
@immutable
class GroupedWallpaperRecentEntry extends Equatable {
  final int entryId;
  final String uri;
  final String title;

  /// The group the photo belonged to, so "previous photo" never jumps into
  /// another group's history.
  final String groupId;

  const new({
    required this.entryId,
    this.uri = '',
    this.title = '',
    this.groupId = '',
  });

  Map<String, Object?> toJsonMap() => {
    'entryId': entryId,
    'uri': uri,
    'title': title,
    'groupId': groupId,
  };

  static GroupedWallpaperRecentEntry? tryFromJsonMap(Map<String, Object?> json) {
    final entryId = GroupedWallpaperSlot._slotInt(json['entryId']);
    if (entryId == null || entryId <= 0) return null;
    return GroupedWallpaperRecentEntry(
      entryId: entryId,
      uri: GroupedWallpaperSlot._slotString(json['uri']),
      title: GroupedWallpaperSlot._slotString(json['title']),
      groupId: GroupedWallpaperSlot._slotString(json['groupId']),
    );
  }

  @override
  List<Object?> get props => [entryId, uri, title, groupId];
}

/// One photo "previous" can step back to.
///
/// Only the id is kept: a slot is recycled, and the entry is read from the
/// group's range again when it is shown, so a deleted photo never blocks the
/// walk. The list is capped by the usage history limit.
@immutable
class GroupedWallpaperRewindEntry extends Equatable {
  final int entryId;

  const new({required this.entryId});

  Map<String, Object?> toJsonMap() => {'entryId': entryId};

  static GroupedWallpaperRewindEntry? tryFromJsonMap(Map<String, Object?> json) {
    final entryId = GroupedWallpaperSlot._slotInt(json['entryId']);
    if (entryId == null || entryId <= 0) return null;
    return GroupedWallpaperRewindEntry(entryId: entryId);
  }

  @override
  List<Object?> get props => [entryId];
}

/// One group of the rotation, as `state.json` carries it.
///
/// The notification switches groups natively, so it needs the ordered rotation
/// and the display names without asking the app; [name] is already localized
/// text, not the stored `@arbKey`, because the native side cannot resolve one.
@immutable
class GroupedWallpaperGroup extends Equatable {
  final String id;
  final int number;
  final String name;

  const new({
    required this.id,
    this.number = 0,
    this.name = '',
  });

  Map<String, Object?> toJsonMap() => {
    'id': id,
    'number': number,
    'name': name,
  };

  static GroupedWallpaperGroup? tryFromJsonMap(Map<String, Object?> json) {
    final id = GroupedWallpaperSlot._slotString(json['id']);
    if (id.isEmpty) return null;
    return GroupedWallpaperGroup(
      id: id,
      number: GroupedWallpaperSlot._slotInt(json['number']) ?? 0,
      name: GroupedWallpaperSlot._slotString(json['name']),
    );
  }

  @override
  List<Object?> get props => [id, number, name];
}

/// The single frame the lock screen draws.
///
/// Unlike the home queue, the lock surface has no neighbours: it advances only
/// with time, so there is nothing to promote and no texture to prewarm. [photo]
/// is the final file, with the lock effects already baked in, which is why it
/// carries no `effectHome`/`effectLock` split.
@immutable
class GroupedWallpaperLockFrame extends Equatable {
  final int entryId;
  final String uri;
  final String title;

  /// Photo path relative to the state root, lock effects included.
  final String photo;

  final int width;
  final int height;

  /// Average luminance of the frame, in `0..1`.
  final double darkness;

  /// When the frame was baked, so an effects or range edit re-bakes it.
  final int bakedAt;

  /// In-order position remembered for the next time-only advance.
  final int cursor;

  /// Highest entry id shown on this surface, for the "new photos first" order.
  final int newestEntryId;

  /// Whether [newestEntryId] was seeded from the source's id high-water.
  ///
  /// An unseeded frame carries the last shown photo's id, which makes "new
  /// photos first" walk the whole library in id order. False (the default for
  /// files written before the seed existed) asks the engine to re-seed once;
  /// true keeps the marker across same-group restarts so photos queued after
  /// setup are not swallowed.
  final bool markerSeeded;

  /// Photos this surface has shown, newest first.
  ///
  /// The lock screen has no queue, so "previous lock photo" in the view page
  /// walks this list instead of a baked neighbour.
  final List<GroupedWallpaperRecentEntry> recent;

  /// Deterministic seed of the random cycle this frame was picked in.
  ///
  /// The picker turns it into a permutation of the lock range; together with
  /// [cursor] it walks every photo once before the cycle starts over. Zero means
  /// a state written before the cycle existed, which re-seeds on the next pick.
  final int shuffleSeed;

  /// Size of the lock range the permutation in [shuffleSeed] was generated for.
  final int shuffleTotal;

  /// Seed of the decoy's one random rotation direction.
  ///
  /// Kept so re-baking the same photo for an effect change cannot flip it.
  final int? rotationSeed;

  /// Quarter turns applied to the baked lock frame, `0..3`, or null when the
  /// state was written before the marker existed.
  ///
  /// Like the home slot, the frame is surface-sized, so the view page needs the
  /// resolved value to describe the picture it is showing. Null triggers one
  /// re-resolution from the cache, exactly like the home slot.
  final int? quarterTurns;

  const new({
    required this.entryId,
    this.uri = '',
    this.title = '',
    required this.photo,
    this.width = 0,
    this.height = 0,
    this.darkness = .5,
    this.bakedAt = 0,
    this.cursor = 0,
    this.newestEntryId = 0,
    this.markerSeeded = false,
    this.recent = const [],
    this.shuffleSeed = 0,
    this.shuffleTotal = 0,
    this.rotationSeed,
    this.quarterTurns,
  });

  bool get isRotated => (quarterTurns ?? 0) % 4 != 0;

  Map<String, Object?> toJsonMap() => {
    'entryId': entryId,
    'uri': uri,
    'title': title,
    'photo': photo,
    'width': width,
    'height': height,
    'darkness': darkness,
    'bakedAt': bakedAt,
    'cursor': cursor,
    'newestEntryId': newestEntryId,
    'markerSeeded': markerSeeded,
    'recent': recent.map((entry) => entry.toJsonMap()).toList(),
    'shuffleSeed': shuffleSeed,
    'shuffleTotal': shuffleTotal,
    if (rotationSeed != null) 'rotationSeed': rotationSeed,
    if (quarterTurns != null) 'quarterTurns': quarterTurns! % 4,
  };

  static GroupedWallpaperLockFrame? tryFromJsonMap(Map<String, Object?> json) {
    final entryId = GroupedWallpaperSlot._slotInt(json['entryId']);
    final photo = GroupedWallpaperSlot._slotString(json['photo']);
    if (entryId == null || entryId <= 0 || photo.isEmpty) return null;
    final recent = <GroupedWallpaperRecentEntry>[];
    final seen = <int>{};
    final rawRecent = json['recent'];
    if (rawRecent is List) {
      for (final rawEntry in rawRecent) {
        if (rawEntry is! Map || recent.length >= GroupedWallpaperState.maxRecent) continue;
        final entry = GroupedWallpaperRecentEntry.tryFromJsonMap(rawEntry.map((key, value) => MapEntry(key.toString(), value)));
        if (entry != null && seen.add(entry.entryId)) recent.add(entry);
      }
    }
    return GroupedWallpaperLockFrame(
      entryId: entryId,
      uri: GroupedWallpaperSlot._slotString(json['uri']),
      title: GroupedWallpaperSlot._slotString(json['title']),
      photo: photo,
      width: GroupedWallpaperSlot._slotInt(json['width']) ?? 0,
      height: GroupedWallpaperSlot._slotInt(json['height']) ?? 0,
      darkness: GroupedWallpaperSlot._slotDouble(json['darkness']) ?? .5,
      bakedAt: GroupedWallpaperSlot._slotInt(json['bakedAt']) ?? 0,
      cursor: GroupedWallpaperSlot._slotInt(json['cursor']) ?? 0,
      newestEntryId: GroupedWallpaperSlot._slotInt(json['newestEntryId']) ?? 0,
      markerSeeded: json['markerSeeded'] == true,
      recent: List.unmodifiable(recent),
      shuffleSeed: GroupedWallpaperSlot._slotInt(json['shuffleSeed']) ?? 0,
      shuffleTotal: GroupedWallpaperSlot._slotInt(json['shuffleTotal']) ?? 0,
      rotationSeed: GroupedWallpaperSlot._slotInt(json['rotationSeed']),
      quarterTurns: GroupedWallpaperSlot._slotTurns(json['quarterTurns']),
    );
  }

  /// The same decoy with a different walk.
  ///
  /// "Previous lock photo" needs to drop records that can no longer be shown
  /// without re-baking the frame, so the bar stops offering a dead step.
  GroupedWallpaperLockFrame withRecent(List<GroupedWallpaperRecentEntry> recent) => GroupedWallpaperLockFrame(
    entryId: entryId,
    uri: uri,
    title: title,
    photo: photo,
    width: width,
    height: height,
    darkness: darkness,
    bakedAt: bakedAt,
    cursor: cursor,
    newestEntryId: newestEntryId,
    markerSeeded: markerSeeded,
    recent: recent,
    shuffleSeed: shuffleSeed,
    shuffleTotal: shuffleTotal,
    rotationSeed: rotationSeed,
    quarterTurns: quarterTurns,
  );

  @override
  List<Object?> get props => [entryId, uri, title, photo, width, height, darkness, bakedAt, cursor, newestEntryId, markerSeeded, recent, shuffleSeed, shuffleTotal, rotationSeed, quarterTurns];
}

/// Dart-owned `state.json` of the grouped wallpaper.
///
/// This is the contract between the Flutter engine and the native renderer: only
/// Dart writes it, and the native side writes [GroupedWallpaperRuntime] instead.
/// It also carries what the notification shows (group number, group name, entry,
/// count, status), so the service never has to ask the app for text it cannot
/// localize itself.
///
/// [previous] → [current] → [next] is the navigation queue. Both neighbours are
/// baked, so the renderer can step through the usage history in either direction
/// without waiting for a bake: a wallpaper tap promotes [next], the bar's
/// "previous" promotes [previous], and Dart refills what was left behind.
///
/// Parsing is deliberately tolerant: a state file written by another version, or
/// truncated by a crash, must leave the wallpaper on its placeholder instead of
/// crashing the service.
@immutable
class GroupedWallpaperState extends Equatable {
  /// v2 added the slot queue; v3 added the ordering metadata ([recent],
  /// [cursor], [newestEntryId]); v4 added the group id of a recent entry; v5
  /// added the rewind stack ([rewind], [rewindCursor]) and [navigated]; v6 made
  /// both neighbours explicit ([previous], [next]) so the native side can step
  /// through the records without baking; v7 added the single decoy frame the lock
  /// screen draws ([lock], [lockRangeId]). Older files are read with those at
  /// their defaults, so an upgrade never loses the frame on screen.
  /// [notification], [notificationActions], the [surfaceWidth] /
  /// [surfaceHeight] layout, [scrollEffect], [historyLimit], [switchLocked],
  /// [switchLockedGroupId], [groups], the slots' [GroupedWallpaperSlot.quarterTurns]
  /// and [markerSeeded] were added afterwards without a version bump: a file
  /// without them means "on" for the bar, "wallpaper actions" for its default
  /// set, "unknown" for the layout (which re-bakes once), "not resolved yet" for
  /// the rotation marker (which the engine re-resolves from its cache once) and
  /// "not seeded" for the new-photo marker (which the engine re-seeds once).
  /// A v4 file seeds [rewind] from [recent], so "previous" works right after the
  /// update.
  static const int currentVersion = 7;

  /// How many recently shown photos are remembered.
  ///
  /// The random ordering rejects them, so a group larger than this walks its
  /// whole library before repeating, while a small group repeats rather than
  /// blanking. Metadata only, so the cost is negligible.
  static const int maxRecent = 32;

  /// The single photo file a v1 state pointed at.
  static const String photoFileNameV1 = 'current.png';

  final int version;

  /// Bumped on every write, so the native side can tell a stale runtime apart.
  final int generation;

  final GroupedWallpaperStatus status;
  final String groupId;
  final int groupNumber;

  /// Display text, not the stored `@arbKey`: the native side cannot localize.
  final String groupName;

  /// Number of images the group currently resolves to.
  final int count;

  /// The slot on screen.
  final int current;

  /// The slot of the older history record, or `-1` when the walk reached its end.
  final int previous;

  /// The slot of the newer history record, or the freshly picked photo when the
  /// cursor is at the newest record. `-1` when the group cannot move forward.
  final int next;

  /// The baked neighbours ([previous], [current], [next]).
  ///
  /// Both directions are queued so the native side can step through the usage
  /// history without waiting for a bake: the bar and a wallpaper gesture only
  /// change which slot is drawn, and Dart refills the neighbour left behind.
  final List<GroupedWallpaperSlot> slots;

  /// Photos the wallpaper has shown, newest first.
  final List<GroupedWallpaperRecentEntry> recent;

  /// Photos "previous" can walk back through, newest first.
  ///
  /// It is the usage history as the wallpaper navigates it: a new photo goes to
  /// the front and resets [rewindCursor], while "previous"/"next" only move the
  /// cursor. It is capped by [historyLimit], so the walk never goes further back
  /// than the records the user keeps.
  final List<GroupedWallpaperRewindEntry> rewind;

  /// Position of the current photo in [rewind]; `0` is the newest.
  final int rewindCursor;

  /// Whether this state deliberately names the frame to draw.
  ///
  /// The native renderer keeps the slot on screen when a newer state still
  /// queues it after `current` (a promotion it made itself). A previous/next
  /// bake, a group change and a restarted walk all look the same in the queue,
  /// so [navigated] tells the renderer to honor the new `current` instead of
  /// keeping the old frame — and never to match the queued next by its recycled
  /// slot id.
  final bool navigated;

  /// Whether this state was parsed from a file written before the rewind stack.
  ///
  /// Not serialized: a write always produces a current state. It only tells the
  /// engine to rewrite `state.json` once, so the native bar sees `canPrevious`.
  final bool needsUpgrade;

  /// Position of the next pick within the group.
  ///
  /// For [GroupedWallpaperOrdering.inOrder] it is a date-order offset; for a
  /// random ordering it is the position in the permutation generated from
  /// [shuffleSeed], so advancing it walks every photo once.
  final int cursor;

  /// Deterministic seed of the current random cycle.
  ///
  /// Zero means the state predates the cycle (or a different ordering was just
  /// applied), so the next random pick starts a fresh permutation.
  final int shuffleSeed;

  /// Size of the group the permutation in [shuffleSeed] was generated for.
  ///
  /// A changed pool (an import, a deletion, a filter edit) invalidates the
  /// permutation, so the engine starts a new cycle instead of reusing offsets
  /// that now point at another photo.
  final int shuffleTotal;

  /// Highest entry id shown, so photos added afterwards are served first.
  final int newestEntryId;

  /// Whether [newestEntryId] was seeded from the source's id high-water.
  ///
  /// A state written by a build that did not seed it holds the last shown photo's
  /// id, so "new photos first" walks the whole library in id order. False asks
  /// the engine to re-seed once; true keeps a seeded marker across same-group
  /// restarts so photos queued after setup are not swallowed.
  final bool markerSeeded;

  /// Ordering the queue was baked with, for continuity across restarts.
  final GroupedWallpaperOrdering ordering;

  /// Gestures the renderer acts on without asking Dart.
  final GroupedWallpaperGestures gestures;

  /// Whether the user lets the wallpaper show its notification bar.
  ///
  /// It travels with the state because the service owns the bar: with this off it
  /// posts nothing and never promotes itself to a foreground service. It mirrors
  /// [notificationSurfaces] being non-empty and is kept for older native builds.
  final bool notification;

  /// Where the service may post the bar.
  ///
  /// None means no bar and no foreground service; one surface means the service
  /// posts only while that surface is showing, so the bar follows the keyguard.
  final Set<GroupedWallpaperNotificationSurface> notificationSurfaces;

  /// Which button set the bar shows while the phone is unlocked.
  ///
  /// It travels with the state because the bars are built natively from
  /// `state.json`; the lock screen always shows the group actions whatever this
  /// says, so the decoy can never be left for another group by a stray tap.
  final GroupedWallpaperNotificationActions notificationActions;

  /// The wallpaper surface this frame was baked for.
  ///
  /// The launcher changes it on rotation and when it updates its dimension hints;
  /// a frame baked for another surface would be stretched or cropped, so the
  /// engine re-bakes once when it differs. `0` means "written before this was
  /// recorded", which also re-bakes once.
  final int surfaceWidth;
  final int surfaceHeight;

  /// Whether the frames were baked with the home-screen scroll effect.
  ///
  /// It changes the width of every frame, so a mismatch with the current switch
  /// re-bakes once, exactly like a surface change.
  final bool scrollEffect;

  /// How many photos the usage history keeps; `0` turns recording off.
  ///
  /// It travels with the state because the notification owns the "previous"
  /// button: with recording off the bar greys it out instead of asking the app.
  final int historyLimit;

  /// How long a photo change fades, in milliseconds; `0` switches instantly.
  ///
  /// It travels with the state because the renderer animates on its own, without
  /// asking Dart, and it must respect both the user's choice and the system's
  /// animation switch.
  final int transitionMs;

  /// How many baked frames the renderer keeps on the GPU.
  ///
  /// It travels with the state because the renderer decodes and evicts frames on
  /// its own; the frame on screen is kept whatever this says, so the switch only
  /// trades memory for an instant tap.
  final GroupedWallpaperFrameRetention frameRetention;

  /// Whether the group-switch lock is on, so the bar greys its group buttons.
  ///
  /// It travels with the state because the notification is built natively from
  /// `state.json`: without the flag the bar would offer a switch the Dart side
  /// must refuse. The Dart lock service refreshes it when the lock changes, and
  /// every bake records the current value.
  final bool switchLocked;

  /// The group the lock was set on, or blank when nothing is locked.
  ///
  /// The bar compares it with the group on screen: a lock set on another group
  /// still protects switching, but the lock button then offers to lock the group
  /// actually showing instead of pretending it already is.
  final String switchLockedGroupId;

  /// The rotation the bar cycles, in display order.
  ///
  /// The notification switches groups natively so a tap changes the bar at once;
  /// it needs the enabled groups and their display names to do that without
  /// waking the app.
  final List<GroupedWallpaperGroup> groups;

  /// The single frame the lock screen draws, or null when its surface is not
  /// split from home.
  ///
  /// It is deliberately outside [slots]: the decoy advances only with time, so a
  /// second three-frame queue would double the memory and the bakes for a move
  /// the user cannot make.
  final GroupedWallpaperLockFrame? lock;

  /// The id of the range [lock] was baked from; empty when the surfaces are not
  /// split.
  ///
  /// The engine compares it with the plan's lock range id, so a range edit
  /// re-bakes the decoy even when the group's `updatedAt` did not move.
  final String lockRangeId;

  final int bakedAt;

  const new({
    this.version = currentVersion,
    this.generation = 0,
    required this.status,
    this.groupId = '',
    this.groupNumber = 0,
    this.groupName = '',
    this.count = 0,
    this.current = -1,
    this.previous = -1,
    this.next = -1,
    this.slots = const [],
    this.recent = const [],
    this.rewind = const [],
    this.rewindCursor = 0,
    this.navigated = false,
    this.needsUpgrade = false,
    this.cursor = 0,
    this.shuffleSeed = 0,
    this.shuffleTotal = 0,
    this.newestEntryId = 0,
    this.markerSeeded = false,
    this.ordering = GroupedWallpaperOrdering.defaultOrdering,
    this.gestures = const GroupedWallpaperGestures(),
    this.notification = true,
    this.notificationSurfaces = GroupedWallpaperNotificationSurface.all,
    this.notificationActions = GroupedWallpaperNotificationActions.defaultActions,
    this.surfaceWidth = 0,
    this.surfaceHeight = 0,
    this.scrollEffect = false,
    this.historyLimit = GroupedWallpaperHistoryLimit.defaultLimit,
    this.transitionMs = defaultGroupedWallpaperTransitionMs,
    this.frameRetention = GroupedWallpaperFrameRetention.defaultRetention,
    this.switchLocked = false,
    this.switchLockedGroupId = '',
    this.groups = const [],
    this.lock,
    this.lockRangeId = '',
    this.bakedAt = 0,
  });

  GroupedWallpaperSlot? slotById(int id) {
    for (final slot in slots) {
      if (slot.id == id) return slot;
    }
    return null;
  }

  GroupedWallpaperSlot? get currentSlot => slotById(current);

  GroupedWallpaperSlot? get previousSlot => slotById(previous);

  GroupedWallpaperSlot? get nextSlot => slotById(next);

  /// Whether the state points at a baked frame, whatever the status: a locked or
  /// turned-off group keeps showing the photo it stopped on.
  bool get hasPhoto => currentSlot != null;

  /// Whether "previous" would change the frame.
  ///
  /// It mirrors what the native side can do without Dart: the older neighbour
  /// must be baked and queued. A locked range still navigates (the lock protects
  /// editing, not the photos), while a turned-off or unavailable wallpaper has
  /// nothing to show.
  bool get canGoPrevious => hasPhoto && historyLimit > 0 && (status == GroupedWallpaperStatus.ready || status == GroupedWallpaperStatus.locked) && previous >= 0;

  /// Whether "next" would change the frame.
  bool get canGoNext => hasPhoto && (status == GroupedWallpaperStatus.ready || status == GroupedWallpaperStatus.locked) && next >= 0;

  /// How many slots are queued, current included.
  int get queueLength => [previous, current, next].where((id) => id >= 0).toSet().length;

  /// The state after the user deleted usage records of the playing group.
  ///
  /// Both walks that stand for the history are pruned: the home [rewind] stack
  /// and the lock decoy's [GroupedWallpaperLockFrame.recent]. The photo on
  /// screen stays as the anchor even when its record is gone, because the queue
  /// is positioned by it; a queued [previous] frame that names a deleted record
  /// is dropped so the bar cannot offer a step the history no longer holds.
  ///
  /// [homeEntryIds] and [lockEntryIds] are already scoped to this state's
  /// group by the caller. Returns the same instance when nothing matched, so a
  /// caller can skip the write.
  GroupedWallpaperState withoutHistoryRecords({Set<int> homeEntryIds = const {}, Set<int> lockEntryIds = const {}}) {
    if (homeEntryIds.isEmpty && lockEntryIds.isEmpty) return this;
    final currentHomeId = currentSlot?.entryId;
    final currentLockId = lock?.entryId;

    var nextRewind = rewind;
    var nextCursor = rewindCursor;
    if (homeEntryIds.isNotEmpty && rewind.isNotEmpty) {
      final cursorIndex = rewindCursor.clamp(0, rewind.length - 1);
      final anchorId = rewind[cursorIndex].entryId;
      final kept = [
        for (final record in rewind)
          if (!homeEntryIds.contains(record.entryId) || record.entryId == anchorId || record.entryId == currentHomeId) record,
      ];
      if (kept.length != rewind.length) {
        nextRewind = kept;
        final anchorIndex = kept.indexWhere((record) => record.entryId == anchorId);
        nextCursor = anchorIndex >= 0 ? anchorIndex : nextCursor.clamp(0, kept.isEmpty ? 0 : kept.length - 1);
      }
    }

    var nextPrevious = previous;
    if (nextPrevious >= 0) {
      final queued = slotById(nextPrevious);
      if (queued != null && homeEntryIds.contains(queued.entryId) && queued.entryId != currentHomeId) nextPrevious = -1;
    }

    var nextLock = lock;
    final lockFrame = lock;
    if (lockFrame != null && lockEntryIds.isNotEmpty) {
      final kept = [
        for (final record in lockFrame.recent)
          if (!lockEntryIds.contains(record.entryId) || record.entryId == currentLockId) record,
      ];
      if (kept.length != lockFrame.recent.length) nextLock = lockFrame.withRecent(kept);
    }

    if (nextRewind == rewind && nextCursor == rewindCursor && nextPrevious == previous && nextLock == lock) return this;
    return copyWith(rewind: nextRewind, rewindCursor: nextCursor, previous: nextPrevious, lock: nextLock);
  }

  int? get entryId => currentSlot?.entryId;

  String get entryTitle => currentSlot?.title ?? '';

  int get width => currentSlot?.width ?? 0;

  int get height => currentSlot?.height ?? 0;

  /// Whether the lock screen draws its own frame.
  bool get hasLock => lock != null;

  /// The image the lock screen draws from this state, as a root-relative path.
  ///
  /// A split group draws its decoy; a joined one draws the current photo with
  /// the lock effect. The pre-unlock snapshot copies exactly this file, so the
  /// boot-time lock screen shows what the unlocked one would.
  String? get lockScreenPhoto {
    final decoy = lock;
    if (decoy != null) return decoy.photo;
    final slot = currentSlot;
    if (slot == null) return null;
    return slot.effectLock.isNotEmpty ? slot.effectLock : slot.photo;
  }

  /// The entry of [lockScreenPhoto], or null when there is nothing to draw.
  int? get lockScreenEntryId => lock?.entryId ?? currentSlot?.entryId;

  int? get lockEntryId => lock?.entryId;

  String get lockTitle => lock?.title ?? '';

  /// Whether the state before anything was baked for [group]: the renderer shows
  /// its placeholder until the first sync.
  factory pending({required WallpaperGroup group, required String groupName, int generation = 0}) => GroupedWallpaperState(
    generation: generation,
    status: GroupedWallpaperStatus.unavailable,
    groupId: group.id,
    groupNumber: group.number,
    groupName: groupName,
  );

  GroupedWallpaperState copyWith({
    int? version,
    int? generation,
    GroupedWallpaperStatus? status,
    String? groupId,
    int? groupNumber,
    String? groupName,
    int? count,
    int? current,
    int? previous,
    int? next,
    List<GroupedWallpaperSlot>? slots,
    List<GroupedWallpaperRecentEntry>? recent,
    List<GroupedWallpaperRewindEntry>? rewind,
    int? rewindCursor,
    bool? navigated,
    bool? needsUpgrade,
    int? cursor,
    int? shuffleSeed,
    int? shuffleTotal,
    int? newestEntryId,
    bool? markerSeeded,
    GroupedWallpaperOrdering? ordering,
    GroupedWallpaperGestures? gestures,
    bool? notification,
    Set<GroupedWallpaperNotificationSurface>? notificationSurfaces,
    GroupedWallpaperNotificationActions? notificationActions,
    int? surfaceWidth,
    int? surfaceHeight,
    bool? scrollEffect,
    int? historyLimit,
    int? transitionMs,
    GroupedWallpaperFrameRetention? frameRetention,
    bool? switchLocked,
    String? switchLockedGroupId,
    List<GroupedWallpaperGroup>? groups,
    GroupedWallpaperLockFrame? lock,
    bool clearLock = false,
    String? lockRangeId,
    int? bakedAt,
  }) => GroupedWallpaperState(
    version: version ?? this.version,
    generation: generation ?? this.generation,
    status: status ?? this.status,
    groupId: groupId ?? this.groupId,
    groupNumber: groupNumber ?? this.groupNumber,
    groupName: groupName ?? this.groupName,
    count: count ?? this.count,
    current: current ?? this.current,
    previous: previous ?? this.previous,
    next: next ?? this.next,
    slots: slots ?? this.slots,
    recent: recent ?? this.recent,
    rewind: rewind ?? this.rewind,
    rewindCursor: rewindCursor ?? this.rewindCursor,
    navigated: navigated ?? this.navigated,
    needsUpgrade: needsUpgrade ?? this.needsUpgrade,
    cursor: cursor ?? this.cursor,
    shuffleSeed: shuffleSeed ?? this.shuffleSeed,
    shuffleTotal: shuffleTotal ?? this.shuffleTotal,
    newestEntryId: newestEntryId ?? this.newestEntryId,
    markerSeeded: markerSeeded ?? this.markerSeeded,
    ordering: ordering ?? this.ordering,
    gestures: gestures ?? this.gestures,
    notification: notification ?? this.notification,
    notificationSurfaces: notificationSurfaces ?? this.notificationSurfaces,
    notificationActions: notificationActions ?? this.notificationActions,
    surfaceWidth: surfaceWidth ?? this.surfaceWidth,
    surfaceHeight: surfaceHeight ?? this.surfaceHeight,
    scrollEffect: scrollEffect ?? this.scrollEffect,
    historyLimit: historyLimit ?? this.historyLimit,
    transitionMs: transitionMs ?? this.transitionMs,
    frameRetention: frameRetention ?? this.frameRetention,
    switchLocked: switchLocked ?? this.switchLocked,
    switchLockedGroupId: switchLockedGroupId ?? this.switchLockedGroupId,
    groups: groups ?? this.groups,
    lock: clearLock ? null : (lock ?? this.lock),
    lockRangeId: lockRangeId ?? this.lockRangeId,
    bakedAt: bakedAt ?? this.bakedAt,
  );

  /// [recent] with the current photo moved to the front, de-duplicated and
  /// capped at [maxRecent].
  ///
  /// Only the metadata is kept: the slot's photo path is reused by a later bake
  /// and would point at another image.
  static List<GroupedWallpaperRecentEntry> promoteRecent(
    List<GroupedWallpaperRecentEntry> recent,
    GroupedWallpaperSlot? slot, {
    String groupId = '',
  }) {
    if (slot == null) return recent;
    final metadata = GroupedWallpaperRecentEntry(entryId: slot.entryId, uri: slot.uri, title: slot.title, groupId: groupId);
    return [
      metadata,
      ...recent.where((existing) => existing.entryId != metadata.entryId),
    ].take(maxRecent).toList(growable: false);
  }

  Map<String, Object?> toJsonMap() => {
    'version': version,
    'generation': generation,
    'status': status.name,
    'groupId': groupId,
    'groupNumber': groupNumber,
    'groupName': groupName,
    'count': count,
    'current': current,
    'previous': previous,
    'next': next,
    'slots': slots.map((slot) => slot.toJsonMap()).toList(),
    'recent': recent.map((entry) => entry.toJsonMap()).toList(),
    'rewind': rewind.map((entry) => entry.toJsonMap()).toList(),
    'rewindCursor': rewindCursor,
    'canPrevious': canGoPrevious,
    'navigated': navigated,
    'cursor': cursor,
    'shuffleSeed': shuffleSeed,
    'shuffleTotal': shuffleTotal,
    'newestEntryId': newestEntryId,
    'markerSeeded': markerSeeded,
    'ordering': ordering.name,
    'gestures': gestures.toJsonMap(),
    'notification': notification,
    'notificationSurfaces': notificationSurfaces.map((surface) => surface.wireName).toList(),
    'notificationActions': notificationActions.name,
    'surfaceWidth': surfaceWidth,
    'surfaceHeight': surfaceHeight,
    'scrollEffect': scrollEffect,
    'historyLimit': historyLimit,
    'transitionMs': transitionMs,
    'frameRetention': frameRetention.name,
    'switchLocked': switchLocked,
    'switchLockedGroupId': switchLockedGroupId,
    'groups': groups.map((group) => group.toJsonMap()).toList(),
    'lock': lock?.toJsonMap(),
    'lockRangeId': lockRangeId,
    'bakedAt': bakedAt,
  };

  static GroupedWallpaperState? tryFromJsonMap(Map<String, Object?> json) {
    final version = _int(json['version']);
    final status = GroupedWallpaperStatus.tryParse(json['status']);
    if (status == null) return null;
    return switch (version) {
      1 => _fromV1(json, status),
      2 || 3 || 4 => _fromQueued(json, status, needsUpgrade: true),
      5 => _fromQueued(json, status, needsUpgrade: true),
      6 => _fromQueued(json, status, needsUpgrade: false),
      7 => _fromQueued(json, status, needsUpgrade: false),
      _ => null,
    };
  }

  /// v1 stored one baked photo (`current.png`) and no queue.
  static GroupedWallpaperState? _fromV1(Map<String, Object?> json, GroupedWallpaperStatus status) {
    final entryId = _int(json['entryId']);
    final photo = _string(json['photo']);
    final drawsFrame = status == GroupedWallpaperStatus.ready || status.keepsFrame;
    final hasFrame = drawsFrame && photo.isNotEmpty && entryId != null;
    return GroupedWallpaperState(
      needsUpgrade: true,
      generation: _int(json['generation']) ?? 0,
      status: status == GroupedWallpaperStatus.ready && !hasFrame ? GroupedWallpaperStatus.unavailable : status,
      groupId: _string(json['groupId']),
      groupNumber: _int(json['groupNumber']) ?? 0,
      groupName: _string(json['groupName']),
      count: _int(json['count']) ?? 0,
      current: hasFrame ? 0 : -1,
      slots: hasFrame
          ? [
              GroupedWallpaperSlot(
                id: 0,
                entryId: entryId,
                uri: '',
                title: _string(json['entryTitle']),
                photo: photo,
                width: _int(json['width']) ?? 0,
                height: _int(json['height']) ?? 0,
              ),
            ]
          : const [],
      bakedAt: _int(json['bakedAt']) ?? 0,
    );
  }

  static GroupedWallpaperState _fromQueued(Map<String, Object?> json, GroupedWallpaperStatus status, {required bool needsUpgrade}) {
    final slots = <GroupedWallpaperSlot>[];
    final seenIds = <int>{};
    final rawSlots = json['slots'];
    if (rawSlots is List) {
      for (final rawSlot in rawSlots) {
        if (rawSlot is! Map) continue;
        final slot = GroupedWallpaperSlot.tryFromJsonMap(rawSlot.map((key, value) => MapEntry(key.toString(), value)));
        if (slot != null && seenIds.add(slot.id)) slots.add(slot);
      }
    }
    final recent = <GroupedWallpaperRecentEntry>[];
    final seenRecent = <int>{};
    final rawRecent = json['recent'];
    if (rawRecent is List) {
      for (final rawEntry in rawRecent) {
        if (rawEntry is! Map || recent.length >= maxRecent) continue;
        final entry = GroupedWallpaperRecentEntry.tryFromJsonMap(rawEntry.map((key, value) => MapEntry(key.toString(), value)));
        if (entry != null && seenRecent.add(entry.entryId)) recent.add(entry);
      }
    }
    int readSlotId(Object? value) {
      final id = _int(value);
      return id != null && id >= 0 ? id : -1;
    }

    final groups = <GroupedWallpaperGroup>[];
    final seenGroups = <String>{};
    final rawGroups = json['groups'];
    if (rawGroups is List) {
      for (final rawGroup in rawGroups) {
        if (rawGroup is! Map) continue;
        final group = GroupedWallpaperGroup.tryFromJsonMap(rawGroup.map((key, value) => MapEntry(key.toString(), value)));
        if (group != null && seenGroups.add(group.id)) groups.add(group);
      }
    }

    final rawLock = json['lock'];
    final lock = rawLock is Map ? GroupedWallpaperLockFrame.tryFromJsonMap(rawLock.map((key, value) => MapEntry(key.toString(), value))) : null;

    // The limit bounds the walk, so it is read before the stack.
    final historyLimit = GroupedWallpaperHistoryLimit.sanitize(_int(json['historyLimit']) ?? GroupedWallpaperHistoryLimit.defaultLimit);
    final groupId = _string(json['groupId']);
    final rewind = <GroupedWallpaperRewindEntry>[];
    final seenRewind = <int>{};
    final hasRewind = json.containsKey('rewind');
    final rawRewind = json['rewind'];
    if (rawRewind is List) {
      for (final rawEntry in rawRewind) {
        if (rawEntry is! Map || rewind.length >= historyLimit) continue;
        final entry = GroupedWallpaperRewindEntry.tryFromJsonMap(rawEntry.map((key, value) => MapEntry(key.toString(), value)));
        if (entry != null && seenRewind.add(entry.entryId)) rewind.add(entry);
      }
    }
    if (!hasRewind && historyLimit > 0) {
      // A v4 file predates the stack: its recent list is already newest first,
      // so "previous" works on the first tap after the update.
      for (final entry in recent) {
        if (rewind.length >= historyLimit) break;
        if (entry.groupId.isNotEmpty && entry.groupId != groupId) continue;
        if (seenRewind.add(entry.entryId)) rewind.add(GroupedWallpaperRewindEntry(entryId: entry.entryId));
      }
    }
    final rewindCursor = (_int(json['rewindCursor']) ?? 0).clamp(0, rewind.isEmpty ? 0 : rewind.length - 1);

    // An absent list is a file from before the multi-select: the old boolean
    // meant both surfaces (or none).
    final parsedSurfaces = GroupedWallpaperNotificationSurface.tryParseList(json['notificationSurfaces']);
    final surfaces = parsedSurfaces ?? (json['notification'] != false ? GroupedWallpaperNotificationSurface.all : <GroupedWallpaperNotificationSurface>{});

    final state = GroupedWallpaperState(
      needsUpgrade: needsUpgrade,
      generation: _int(json['generation']) ?? 0,
      status: status,
      groupId: groupId,
      groupNumber: _int(json['groupNumber']) ?? 0,
      groupName: _string(json['groupName']),
      count: _int(json['count']) ?? 0,
      current: readSlotId(json['current']),
      previous: readSlotId(json['previous']),
      next: readSlotId(json['next']),
      slots: List.unmodifiable(slots),
      recent: List.unmodifiable(recent),
      rewind: List.unmodifiable(rewind),
      rewindCursor: rewindCursor,
      navigated: json['navigated'] == true,
      cursor: _int(json['cursor']) ?? 0,
      shuffleSeed: _int(json['shuffleSeed']) ?? 0,
      shuffleTotal: _int(json['shuffleTotal']) ?? 0,
      newestEntryId: _int(json['newestEntryId']) ?? 0,
      markerSeeded: json['markerSeeded'] == true,
      ordering: GroupedWallpaperOrdering.tryParse(json['ordering']),
      gestures: GroupedWallpaperGestures.fromJsonMap(_map(json['gestures']) ?? const {}),
      // Files written before the setting existed kept the bar on, which is what
      // those builds did. The surfaces key is the newer answer; the boolean is
      // still read for a file from a build before the multi-select.
      notification: surfaces.isNotEmpty,
      notificationSurfaces: surfaces,
      // Same rule for the default button set: those builds showed the wallpaper
      // actions while unlocked.
      notificationActions: GroupedWallpaperNotificationActions.tryParse(json['notificationActions']),
      // Absent means "unknown": the next run bakes once for the real layout.
      surfaceWidth: _int(json['surfaceWidth']) ?? 0,
      surfaceHeight: _int(json['surfaceHeight']) ?? 0,
      scrollEffect: json['scrollEffect'] == true,
      // Files written before the limit existed recorded everything, which is what
      // the store's default still does.
      historyLimit: historyLimit,
      // Absent means a file from before the animation existed: use the default.
      transitionMs: GroupedWallpaperTransition.fromDuration(json['transitionMs']).durationMs,
      // Same rule for the frame switch: older files kept every frame.
      frameRetention: GroupedWallpaperFrameRetention.tryParse(json['frameRetention']),
      switchLocked: json['switchLocked'] == true,
      switchLockedGroupId: _string(json['switchLockedGroupId']),
      groups: List.unmodifiable(groups),
      lock: lock,
      lockRangeId: _string(json['lockRangeId']),
      bakedAt: _int(json['bakedAt']) ?? 0,
    );
    // `ready` without a frame is a contradiction: show the placeholder instead
    // of claiming an image that is not there. `locked` and `disabled`
    // legitimately keep no frame when nothing was ever baked.
    if (state.status == GroupedWallpaperStatus.ready && !state.hasPhoto) {
      return state.copyWith(status: GroupedWallpaperStatus.unavailable);
    }
    return state;
  }

  static int? _int(Object? value) => value is int ? value : (value is num ? value.toInt() : null);

  static Map<String, Object?>? _map(Object? value) {
    if (value is! Map) return null;
    return value.map((key, value) => MapEntry(key.toString(), value));
  }

  static String _string(Object? value) => value is String ? value : '';

  @override
  List<Object?> get props => [
    version,
    generation,
    status,
    groupId,
    groupNumber,
    groupName,
    count,
    current,
    previous,
    next,
    slots,
    recent,
    rewind,
    rewindCursor,
    navigated,
    needsUpgrade,
    cursor,
    shuffleSeed,
    shuffleTotal,
    newestEntryId,
    markerSeeded,
    ordering,
    gestures,
    notification,
    notificationSurfaces.toList()..sort((a, b) => a.index.compareTo(b.index)),
    notificationActions,
    surfaceWidth,
    surfaceHeight,
    scrollEffect,
    historyLimit,
    transitionMs,
    frameRetention,
    switchLocked,
    switchLockedGroupId,
    groups,
    lock,
    lockRangeId,
    bakedAt,
  ];
}

/// Native-owned `runtime.json`.
///
/// The renderer may promote a slot before Dart has baked the freed one, so it
/// records what it is showing. A generation mismatch means the file predates the
/// latest [GroupedWallpaperState] and must be ignored.
@immutable
class GroupedWallpaperRuntime extends Equatable {
  final int generation;
  final int current;
  final int next;

  /// Whether the renderer promoted a slot and needs the freed one baked again.
  final bool refillRequested;

  const new({
    required this.generation,
    required this.current,
    required this.next,
    this.refillRequested = false,
  });

  static const empty = GroupedWallpaperRuntime(generation: -1, current: -1, next: -1);

  bool get hasCurrent => current >= 0;

  bool matches(GroupedWallpaperState state) => generation == state.generation;

  Map<String, Object?> toJsonMap() => {
    'generation': generation,
    'current': current,
    'next': next,
    'refillRequested': refillRequested,
  };

  static GroupedWallpaperRuntime? tryFromJsonMap(Map<String, Object?> json) {
    final generation = GroupedWallpaperState._int(json['generation']);
    if (generation == null) return null;
    return GroupedWallpaperRuntime(
      generation: generation,
      current: GroupedWallpaperState._int(json['current']) ?? -1,
      next: GroupedWallpaperState._int(json['next']) ?? -1,
      refillRequested: json['refillRequested'] == true,
    );
  }

  @override
  List<Object?> get props => [generation, current, next, refillRequested];
}

/// The frame the wallpaper engine is actually drawing.
///
/// The view page reads this as one snapshot instead of asking for the state and
/// the effect path separately: a promotion landing between the two calls would
/// describe one photo and show another. [state] has [GroupedWallpaperState.current]
/// moved to the slot on screen, and [photoPath] is the image that surface draws,
/// so a home/lock effect switch is reflected too.
@immutable
class GroupedWallpaperDisplayedFrame {
  final GroupedWallpaperState state;

  /// Absolute path of the image on screen, or null when nothing is baked.
  final String? photoPath;

  /// Whether the engine is drawing the lock screen, i.e. [photoPath] is the
  /// lock effect image.
  final bool lockScreen;

  /// The surface this snapshot describes.
  ///
  /// A split group draws different photos on the two surfaces, so the page asks
  /// for one of them explicitly instead of inferring it from [lockScreen], which
  /// only says which effect image of a home slot was used.
  final WallpaperSurface surface;

  const new({required this.state, this.photoPath, this.lockScreen = false, this.surface = WallpaperSurface.home});
}

/// The slot the native renderer is drawing, with the metadata of the state that
/// produced its id.
///
/// A slot id is only valid inside its generation: a later bake can recycle the
/// same id for another photo. The renderer sends the slot's own metadata, so the
/// app never has to resolve the id against a `state.json` written by another
/// generation (`recurrences.md` C1).
@immutable
class GroupedDisplayedSlot extends Equatable {
  final int slot;
  final bool lock;
  final WallpaperSurface surface;

  /// The renderer's `state.json` generation, or `-1` when it has no state.
  final int generation;

  /// The drawn slot's metadata; `entryId < 0` when the native side sent none.
  final int entryId;
  final String uri;
  final String title;
  final String photo;
  final String effectHome;
  final String effectLock;
  final int width;
  final int height;
  final int quarterTurns;

  const new({
    required this.slot,
    this.lock = false,
    this.surface = WallpaperSurface.home,
    this.generation = -1,
    this.entryId = -1,
    this.uri = '',
    this.title = '',
    this.photo = '',
    this.effectHome = '',
    this.effectLock = '',
    this.width = 0,
    this.height = 0,
    this.quarterTurns = 0,
  });

  bool get hasSlot => slot >= 0;

  /// Whether the renderer sent the drawn slot's metadata as well as its id.
  bool get hasSnapshot => hasSlot && entryId >= 0 && photo.isNotEmpty;

  /// The drawn slot as a state slot, or null when only the id came back.
  GroupedWallpaperSlot? toSlot() => hasSnapshot
      ? GroupedWallpaperSlot(
          id: slot,
          entryId: entryId,
          uri: uri,
          title: title,
          photo: photo,
          effectHome: effectHome,
          effectLock: effectLock,
          width: width,
          height: height,
          quarterTurns: quarterTurns,
        )
      : null;

  @override
  List<Object?> get props => [slot, lock, surface, generation, entryId, uri, title, photo, effectHome, effectLock, width, height, quarterTurns];
}

/// The state and slot a drawn frame describes.
///
/// The renderer's snapshot wins over resolving the id against [state]: the id is
/// only meaningful in the generation that produced it. When the native side sent
/// nothing (no engine runs), the baked `current` is the answer, and a pruned id
/// falls back to it too. A split lock reports no queue slot.
({GroupedWallpaperState state, GroupedWallpaperSlot? slot, bool lockScreen}) selectDisplayedSlot({
  required GroupedWallpaperState state,
  required GroupedDisplayedSlot? displayed,
}) {
  if (displayed == null) return (state: state, slot: state.currentSlot, lockScreen: false);
  // A caller asking for the home surface while the split decoy is on screen
  // cannot describe the lock photo: the baked current is the best answer left.
  if (displayed.surface.isLock) return (state: state, slot: state.currentSlot, lockScreen: false);
  final drawn = displayed.toSlot();
  if (drawn != null) {
    final slots = [
      ...state.slots.where((slot) => slot.id != drawn.id),
      drawn,
    ];
    return (state: state.copyWith(current: drawn.id, slots: slots), slot: drawn, lockScreen: displayed.lock);
  }
  final queued = state.slotById(displayed.slot);
  if (queued == null) return (state: state, slot: state.currentSlot, lockScreen: false);
  return (state: state.copyWith(current: queued.id), slot: queued, lockScreen: displayed.lock);
}
