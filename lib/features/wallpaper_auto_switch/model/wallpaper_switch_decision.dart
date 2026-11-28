import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// What the decision needs to know about one wallpaper group.
@immutable
class WallpaperSwitchGroupFact extends Equatable {
  final String id;
  final bool enabled;
  final bool current;

  const new({required this.id, required this.enabled, required this.current});

  @override
  List<Object?> get props => [id, enabled, current];
}

/// Why a matched (or searched) rule is not applied now.
///
/// A skip is not an error: every value is a condition that may become true
/// later, so the next evaluation simply asks again.
enum WallpaperSwitchSkip {
  /// The user's master switch is off.
  masterOff,

  /// The grouped wallpaper itself is turned off.
  wallpaperDisabled,

  /// No enabled rule matched.
  noMatch,

  /// The matching rule already consumed its edge and the user may have picked
  /// another group since.
  edgeConsumed,

  /// The target group no longer exists.
  targetMissing,

  /// The target group is disabled, so it cannot become current.
  targetDisabled,

  /// The group-switch lock protects another group and the rule respects it.
  groupLocked,

  /// The rule ignores the lock, but the PIN changed after it was authorized.
  lockAuthorizationStale,

  /// The wallpaper page has unsaved edits; applying now would fight the user.
  pageDraft,

  /// The device clock or a stored value is unusable.
  invalid,
}

/// The outcome of one evaluation: the rule that matched, and what stands in the
/// way of applying it.
@immutable
class WallpaperSwitchDecision extends Equatable {
  final WallpaperSwitchRule? rule;
  final WallpaperSwitchSkip? skip;

  /// The matched rule already names the current group, so the edge is consumed
  /// without a bake.
  final bool alreadyCurrent;

  const new({this.rule, this.skip, this.alreadyCurrent = false});

  /// Whether the caller should switch the group.
  bool get applies => rule != null && skip == null && !alreadyCurrent;

  /// Whether the edge must be recorded even though nothing is baked.
  ///
  /// An applied rule is recorded by the caller after the switch; this covers the
  /// "already there" case. A skip deliberately records nothing, so unlocking the
  /// group or fixing the target lets the same edge try again.
  bool get consumesEdge => rule != null && skip == null;

  @override
  List<Object?> get props => [rule, skip, alreadyCurrent];
}

/// Picks the rule that should be showing now.
///
/// Pure on purpose: the ordering, the edge trigger and every guard are decided
/// here, so the service only performs the side effects the decision names.
WallpaperSwitchDecision decideWallpaperSwitch({
  required List<WallpaperSwitchRule> rules,
  required WallpaperAutoSwitchState state,
  required WallpaperSwitchMoment moment,
  required List<WallpaperSwitchGroupFact> groups,
  required bool masterEnabled,
  required bool wallpaperDisabled,
  required bool groupSwitchLocked,
  required String? lockedGroupId,
  required int lockGeneration,
  required bool pageDraftDirty,
  bool force = false,
}) {
  if (!masterEnabled) return const WallpaperSwitchDecision(skip: WallpaperSwitchSkip.masterOff);
  if (wallpaperDisabled) return const WallpaperSwitchDecision(skip: WallpaperSwitchSkip.wallpaperDisabled);

  final ordered = [...rules]..sort((a, b) => a.position.compareTo(b.position));
  WallpaperSwitchRule? matched;
  for (final rule in ordered) {
    if (rule.enabled && rule.matches(moment)) {
      matched = rule;
      break;
    }
  }
  if (matched == null) return const WallpaperSwitchDecision(skip: WallpaperSwitchSkip.noMatch);
  if (!force && state.lastMatchedRuleId == matched.id) {
    return WallpaperSwitchDecision(rule: matched, skip: WallpaperSwitchSkip.edgeConsumed);
  }

  WallpaperSwitchGroupFact? target;
  for (final group in groups) {
    if (group.id == matched.targetGroupId) {
      target = group;
      break;
    }
  }
  if (target == null) return WallpaperSwitchDecision(rule: matched, skip: WallpaperSwitchSkip.targetMissing);
  if (!target.enabled) return WallpaperSwitchDecision(rule: matched, skip: WallpaperSwitchSkip.targetDisabled);

  if (groupSwitchLocked && lockedGroupId != target.id) {
    if (matched.lockPolicy == WallpaperSwitchLockPolicy.respect) {
      return WallpaperSwitchDecision(rule: matched, skip: WallpaperSwitchSkip.groupLocked);
    }
    if (!matched.isLockAuthorized(lockGeneration)) {
      return WallpaperSwitchDecision(rule: matched, skip: WallpaperSwitchSkip.lockAuthorizationStale);
    }
  }

  if (pageDraftDirty) return WallpaperSwitchDecision(rule: matched, skip: WallpaperSwitchSkip.pageDraft);

  return WallpaperSwitchDecision(rule: matched, alreadyCurrent: target.current);
}

/// The first rule whose conditions hold, ignoring every other guard.
///
/// Used by the page's live hints ("this rule matches, but the lock blocks it")
/// and by the tests; the real run always goes through [decideWallpaperSwitch].
WallpaperSwitchRule? matchWallpaperSwitchRule(List<WallpaperSwitchRule> rules, WallpaperSwitchMoment moment) {
  final ordered = [...rules]..sort((a, b) => a.position.compareTo(b.position));
  for (final rule in ordered) {
    if (rule.enabled && rule.matches(moment)) return rule;
  }
  return null;
}
