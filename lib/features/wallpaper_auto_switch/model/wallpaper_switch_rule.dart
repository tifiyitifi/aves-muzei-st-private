import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// How a rule treats the group-switch lock.
///
/// The lock is a casual guard, never a security boundary (see
/// `WallpaperLockService`), so a rule the user deliberately authorized may lift
/// it. [respect] is the default: an automatic switch that the lock would refuse
/// simply does not happen.
enum WallpaperSwitchLockPolicy {
  respect,
  ignore;

  static WallpaperSwitchLockPolicy parse(Object? value) {
    for (final policy in values) {
      if (policy.name == value) return policy;
    }
    return respect;
  }
}

/// One automatic group switch: a target group plus every condition that must
/// hold at the same time.
///
/// The rule is a preset, not a schedule entry: conditions are AND-ed, the first
/// enabled rule in list order wins, and saving a rule never changes whether other
/// rules are active. `enabled` is what makes it act, so a rule can be kept,
/// reviewed and parked without being deleted.
@immutable
class WallpaperSwitchRule extends Equatable {
  final String id;

  /// User text; empty falls back to the target group's own name.
  final String name;
  final String targetGroupId;
  final List<WallpaperSwitchCondition> conditions;
  final WallpaperSwitchLockPolicy lockPolicy;

  /// The PIN generation the user proved when choosing [WallpaperSwitchLockPolicy.ignore].
  ///
  /// A stored PIN is never written here: only the generation counter it was
  /// checked against. Changing the PIN bumps the counter, which silently
  /// withdraws every standing authorization.
  final int lockAuthorizedGeneration;
  final bool enabled;
  final int position;
  final int createdAt;
  final int updatedAt;

  const new({
    required this.id,
    required this.targetGroupId,
    this.name = '',
    this.conditions = const [],
    this.lockPolicy = WallpaperSwitchLockPolicy.respect,
    this.lockAuthorizedGeneration = 0,
    this.enabled = false,
    this.position = 0,
    this.createdAt = 0,
    this.updatedAt = 0,
  });

  /// Whether at least one condition is actually required.
  ///
  /// A rule with none never matches: an always-true row would silently pin the
  /// wallpaper to one group, which is the opposite of a triggered switch.
  bool get hasRequiredConditions => conditions.any((condition) => condition.enabled);

  /// Whether every enabled condition holds for [moment].
  bool matches(WallpaperSwitchMoment moment) {
    if (!enabled || !hasRequiredConditions) return false;
    for (final condition in conditions) {
      if (!condition.enabled) continue;
      if (!condition.matches(moment)) return false;
    }
    return true;
  }

  /// Whether [lockGeneration] still honors the PIN this rule was authorized with.
  bool isLockAuthorized(int lockGeneration) => lockPolicy == WallpaperSwitchLockPolicy.ignore && lockAuthorizedGeneration > 0 && lockAuthorizedGeneration == lockGeneration;

  WallpaperSwitchRule copyWith({
    String? name,
    String? targetGroupId,
    List<WallpaperSwitchCondition>? conditions,
    WallpaperSwitchLockPolicy? lockPolicy,
    int? lockAuthorizedGeneration,
    bool? enabled,
    int? position,
    int? updatedAt,
  }) => WallpaperSwitchRule(
    id: id,
    name: name ?? this.name,
    targetGroupId: targetGroupId ?? this.targetGroupId,
    conditions: conditions ?? this.conditions,
    lockPolicy: lockPolicy ?? this.lockPolicy,
    lockAuthorizedGeneration: lockAuthorizedGeneration ?? this.lockAuthorizedGeneration,
    enabled: enabled ?? this.enabled,
    position: position ?? this.position,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'target': targetGroupId,
    'conditions': [for (final condition in conditions) condition.toJson()],
    'lock': lockPolicy.name,
    'lockAuthorized': lockAuthorizedGeneration,
    'enabled': enabled,
    'position': position,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
  };

  static WallpaperSwitchRule? tryFromJson(Object? raw, {required int fallbackPosition}) {
    if (raw is! Map) return null;
    final map = raw.map((key, value) => MapEntry(key.toString(), value));
    final id = map['id'];
    final target = map['target'];
    if (id is! String || id.isEmpty || target is! String || target.isEmpty) return null;
    final rawConditions = map['conditions'];
    final conditions = <WallpaperSwitchCondition>[];
    if (rawConditions is List) {
      for (final item in rawConditions) {
        final condition = WallpaperSwitchCondition.tryFromJson(item);
        if (condition != null) conditions.add(condition);
      }
    }
    int asInt(Object? value, int fallback) => value is num ? value.toInt() : fallback;
    return WallpaperSwitchRule(
      id: id,
      name: map['name'] is String ? map['name']! as String : '',
      targetGroupId: target,
      conditions: conditions,
      lockPolicy: WallpaperSwitchLockPolicy.parse(map['lock']),
      lockAuthorizedGeneration: asInt(map['lockAuthorized'], 0),
      enabled: map['enabled'] == true,
      position: asInt(map['position'], fallbackPosition),
      createdAt: asInt(map['createdAt'], 0),
      updatedAt: asInt(map['updatedAt'], 0),
    );
  }

  @override
  List<Object?> get props => [id, name, targetGroupId, conditions, lockPolicy, lockAuthorizedGeneration, enabled, position, createdAt, updatedAt];
}

/// Which rule the engine applied last, so a still-matching rule is not
/// re-asserted over a group the user picked by hand.
///
/// This is the edge trigger's memory: it is cleared when no rule matches, so a
/// rule that stops and later starts matching switches again.
@immutable
class WallpaperAutoSwitchState extends Equatable {
  /// The rule whose edge was consumed, or null.
  final String? lastMatchedRuleId;

  /// The rule an earlier run actually applied, and when.
  ///
  /// Kept apart from [lastMatchedRuleId]: a rule can be matched and already be
  /// the current group, which consumes the edge without a switch.
  final String? lastAppliedRuleId;
  final int? lastAppliedAt;

  const new({this.lastMatchedRuleId, this.lastAppliedRuleId, this.lastAppliedAt});

  static const empty = WallpaperAutoSwitchState();

  WallpaperAutoSwitchState copyWith({
    String? lastMatchedRuleId,
    bool clearLastMatched = false,
    String? lastAppliedRuleId,
    int? lastAppliedAt,
  }) => WallpaperAutoSwitchState(
    lastMatchedRuleId: clearLastMatched ? null : (lastMatchedRuleId ?? this.lastMatchedRuleId),
    lastAppliedRuleId: lastAppliedRuleId ?? this.lastAppliedRuleId,
    lastAppliedAt: lastAppliedAt ?? this.lastAppliedAt,
  );

  Map<String, Object?> toJson() => {
    if (lastMatchedRuleId != null) 'lastMatched': lastMatchedRuleId,
    if (lastAppliedRuleId != null) 'lastApplied': lastAppliedRuleId,
    if (lastAppliedAt != null) 'lastAppliedAt': lastAppliedAt,
  };

  static WallpaperAutoSwitchState fromJson(Object? raw) {
    if (raw is! Map) return empty;
    final map = raw.map((key, value) => MapEntry(key.toString(), value));
    String? read(String key) => map[key] is String && (map[key]! as String).isNotEmpty ? map[key]! as String : null;
    final appliedAt = map['lastAppliedAt'];
    return WallpaperAutoSwitchState(
      lastMatchedRuleId: read('lastMatched'),
      lastAppliedRuleId: read('lastApplied'),
      lastAppliedAt: appliedAt is num ? appliedAt.toInt() : null,
    );
  }

  @override
  List<Object?> get props => [lastMatchedRuleId, lastAppliedRuleId, lastAppliedAt];
}
