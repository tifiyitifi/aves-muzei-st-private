import 'dart:convert';

import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// What a range shortcut does to the lock when it opens.
///
/// The lock is the global visible-range lock: locking the current group freezes
/// the group pointer, so every other entry point keeps browsing the same range.
enum RangeShortcutBehavior {
  /// Locks the target range on open.
  lock,

  /// Flips the lock on open: unlocked becomes locked, locked becomes unlocked.
  toggle,

  /// Opens the target range without forcing a lock. A lock that is already on
  /// is kept, so the shortcut never reveals content outside it.
  accept;

  static RangeShortcutBehavior? parse(String? value) {
    for (final behavior in values) {
      if (behavior.name == value) return behavior;
    }
    return null;
  }
}

/// What a shortcut does when the gallery is already locked to another group.
enum RangeShortcutWhenLocked {
  /// Moves the lock to this shortcut's range. Authorized once when configured.
  switchToThis,

  /// Keeps the existing locked range and ignores this shortcut's target.
  keep;

  static RangeShortcutWhenLocked? parse(String? value) {
    for (final whenLocked in values) {
      if (whenLocked.name == value) return whenLocked;
    }
    return null;
  }
}

/// The configuration a home-screen shortcut carries in its pinned intent.
///
/// It lives in the shortcut itself, not in a database row: Android stores the
/// intent with the pinned shortcut, so one group owns one shortcut, a re-create
/// updates it in place, and deleting the group leaves a stale shortcut that a
/// launch simply ignores.
@immutable
class RangeShortcutSpec extends Equatable {
  /// Bumped when the intent payload changes shape. An unknown version is
  /// ignored rather than interpreted with the wrong field meanings.
  static const int schemaVersion = 1;

  /// Intent extra holding [toJsonString].
  static const String intentKey = 'rangeShortcut';

  /// Intent extra holding [shortcutId].
  static const String intentIdKey = 'rangeShortcutId';

  /// Must match `RangeShortcutHandler.SHORTCUT_ID_PREFIX`.
  static const String _idPrefix = 'aves_range_';

  /// The gallery group the shortcut opens.
  final String groupId;

  final RangeShortcutBehavior behavior;

  /// Permissions used when the shortcut adds a lock.
  ///
  /// It belongs to the shortcut, so it neither follows the page's remembered
  /// preset nor the session's unlocked state.
  final VisibleRangeLockPreset preset;

  /// What to do when another range is already locked on open.
  final RangeShortcutWhenLocked whenLocked;

  const new({
    required this.groupId,
    this.behavior = RangeShortcutBehavior.lock,
    this.preset = VisibleRangeLockPreset.readOnly,
    this.whenLocked = RangeShortcutWhenLocked.keep,
  });

  /// Stable pinned-shortcut id for [groupId].
  ///
  /// A group owns one shortcut, so re-creating the same group updates the
  /// pinned entry instead of stacking duplicates.
  static String shortcutIdFor(String groupId) => '$_idPrefix$groupId';

  String get shortcutId => shortcutIdFor(groupId);

  /// Whether this shortcut may move or remove an existing lock.
  ///
  /// Such a shortcut needs the visible-range PIN once when it is configured; a
  /// later launch is already authorized and does not ask again.
  bool get canSwitchExistingLock => behavior == .toggle || (behavior == .lock && whenLocked == .switchToThis);

  Map<String, Object?> toMap() => {
    'v': schemaVersion,
    'groupId': groupId,
    'behavior': behavior.name,
    'preset': preset.name,
    'whenLocked': whenLocked.name,
  };

  String toJsonString() => jsonEncode(toMap());

  /// Parses the pinned intent payload, or null when any field is unknown.
  ///
  /// A malformed shortcut must not move the lock, so a missing version, an
  /// unknown enum or an empty group id all resolve to "ignore".
  static RangeShortcutSpec? fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      return null;
    }
    if (decoded is! Map) return null;
    final map = decoded.cast<String, Object?>();
    if (map['v'] != schemaVersion) return null;
    final groupId = map['groupId'];
    final behavior = RangeShortcutBehavior.parse(map['behavior'] is String ? map['behavior'] as String : null);
    final preset = _parsePreset(map['preset'] is String ? map['preset'] as String : null);
    final whenLocked = RangeShortcutWhenLocked.parse(map['whenLocked'] is String ? map['whenLocked'] as String : null);
    if (groupId is! String || groupId.isEmpty || behavior == null || preset == null || whenLocked == null) return null;
    return RangeShortcutSpec(
      groupId: groupId,
      behavior: behavior,
      preset: preset,
      whenLocked: whenLocked,
    );
  }

  /// Reads the spec out of the intent data the platform forwarded.
  static RangeShortcutSpec? fromIntentData(Map<String, Object?> intentData) {
    final raw = intentData[intentKey];
    return raw is String ? fromJsonString(raw) : null;
  }

  static VisibleRangeLockPreset? _parsePreset(String? value) {
    for (final preset in VisibleRangeLockPreset.values) {
      if (preset.name == value) return preset;
    }
    return null;
  }

  @override
  List<Object?> get props => [groupId, behavior, preset, whenLocked];
}

/// Whether configuring [spec] needs the visible-range PIN once.
///
/// Only a shortcut that can move or remove an existing lock needs it: the check
/// gates the configuration, not every launch.
bool rangeShortcutNeedsPin(RangeShortcutSpec spec) => spec.canSwitchExistingLock;
