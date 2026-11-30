import 'package:aves/features/logging/log.dart';
import 'package:aves/features/visible_range/model/range_shortcut.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/log.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

const AreaKeyLog _log = AreaKeyLog(visibleRangeLogKey);

/// The lock changes one launch must make, in order.
///
/// It is a value instead of a sequence of calls so the state machine can be
/// tested without a database: the same plan is then applied by
/// [applyRangeShortcutPlan].
@immutable
class RangeShortcutLaunchPlan extends Equatable {
  /// Unlocks the range before anything else. Only a shortcut authorized to
  /// switch an existing lock gets here.
  final bool unlock;

  /// Makes this group current; null keeps the current group.
  final String? selectGroupId;

  /// Clears a target group's own stale lock after selection, so a toggle that
  /// starts locked really ends unlocked.
  final bool unlockTarget;

  /// Locks the resulting group with this preset; null leaves it unlocked.
  final VisibleRangeLockPreset? lockPreset;

  const new({
    this.unlock = false,
    this.selectGroupId,
    this.unlockTarget = false,
    this.lockPreset,
  });

  bool get isEmpty => !unlock && selectGroupId == null && !unlockTarget && lockPreset == null;

  @override
  List<Object?> get props => [unlock, selectGroupId, unlockTarget, lockPreset];
}

/// Resolves what a shortcut launch does to the current range and lock.
///
/// The lock is global: while the current group is locked, the group pointer is
/// frozen and every entry point browses that group. A shortcut therefore never
/// switches away from a locked group unless its [RangeShortcutWhenLocked] policy
/// says `switchToThis` (authorized when the shortcut was configured), and the
/// `accept` behavior never changes an existing lock at all.
RangeShortcutLaunchPlan? planRangeShortcutLaunch(RangeShortcutSpec spec, VisibleRangeController controller) {
  if (!controller.initialized) return null;
  final target = controller.galleryGroupById(spec.groupId);
  // Group 0 is the unrestricted sentinel, a temporary group is session state
  // and a disabled group is not a browsing choice: none can be a stable
  // home-screen target.
  if (target == null || controller.isGroupZero(target.id) || target.isTemporary || !target.enabled) return null;

  final locked = controller.gallery.locked;
  final isCurrent = controller.currentGalleryGroupId == target.id;

  switch (spec.behavior) {
    case .accept:
      // A locked range is accepted as-is; an unlocked one just opens the
      // target without adding a lock.
      if (locked) return null;
      return RangeShortcutLaunchPlan(selectGroupId: target.id);

    case .lock:
      if (!locked) return RangeShortcutLaunchPlan(selectGroupId: target.id, lockPreset: spec.preset);
      // Already on the target: re-apply the shortcut's preset so editing it
      // takes effect on the next launch.
      if (isCurrent) return RangeShortcutLaunchPlan(lockPreset: spec.preset);
      if (spec.whenLocked == .keep) return null;
      return RangeShortcutLaunchPlan(unlock: true, selectGroupId: target.id, lockPreset: spec.preset);

    case .toggle:
      if (!locked) return RangeShortcutLaunchPlan(selectGroupId: target.id, lockPreset: spec.preset);
      // Locked on the target: the toggle's remaining job is to unlock it.
      if (isCurrent) return const RangeShortcutLaunchPlan(unlock: true);
      if (spec.whenLocked == .keep) return null;
      return RangeShortcutLaunchPlan(
        unlock: true,
        selectGroupId: target.id,
        // A toggle that starts locked must end unlocked even when the target
        // carried its own stale lock from an earlier state.
        unlockTarget: target.locked,
      );
  }
}

/// Applies [plan] through the controller, one persisted write at a time.
Future<void> applyRangeShortcutPlan(VisibleRangeController controller, RangeShortcutLaunchPlan plan) async {
  if (plan.isEmpty) return;
  if (plan.unlock) {
    await controller.unlock();
  }
  if (plan.selectGroupId != null) {
    await controller.selectGalleryGroup(plan.selectGroupId!);
  }
  if (plan.unlockTarget && controller.gallery.locked) {
    await controller.unlock();
  }
  if (plan.lockPreset != null) {
    await controller.lock(permissions: VisibleRangePermissions.of(plan.lockPreset!));
  }
}

/// Applies the range shortcut carried by an intent, never throwing.
///
/// A shortcut is an app entry point: a stale group, a corrupt payload or a
/// failed write must leave the normal launch intact instead of failing the home
/// setup. Failures are logged on the visible-range channel.
Future<void> applyRangeShortcutIntent(Map<String, Object?> intentData, {VisibleRangeController? controller}) async {
  final spec = RangeShortcutSpec.fromIntentData(intentData);
  if (spec == null) return;
  final target = controller ?? visibleRangeController;
  try {
    await target.init();
    final plan = planRangeShortcutLaunch(spec, target);
    if (plan == null) {
      _log.i('range shortcut ignored group=${spec.groupId} behavior=${spec.behavior.name} action=${spec.whenLocked.name}');
      return;
    }
    await applyRangeShortcutPlan(target, plan);
    _log.i('range shortcut applied group=${spec.groupId} behavior=${spec.behavior.name} action=${spec.whenLocked.name}');
  } catch (error, stack) {
    _log.e('failed to apply range shortcut group=${spec.groupId}', error, stack);
  }
}
