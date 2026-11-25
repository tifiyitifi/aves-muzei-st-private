import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/model/visible_range_pin.dart';

/// Ranges owned by another surface, registered with the visible-range feature.
///
/// The gallery owns exactly one range; wallpaper groups own one range each. The
/// pin sheet and the write-back list must reach both without the visible-range
/// feature importing the grouped-wallpaper one, so the composition root sets a
/// source on `VisibleRangeController`.
abstract interface class VisibleRangeTargetSource {
  /// Extra pin targets in display order (wallpaper groups `1..n`), each already
  /// flagged when its range refuses edits.
  Future<List<VisibleRangePinTarget>> loadPinTargets();

  /// Whether writes to these targets are kept as an unsaved draft.
  ///
  /// The pin sheet tells the user when a group write still needs saving; the
  /// gallery range always persists immediately.
  bool get targetsAreDraft => false;

  /// Creates a data-only group whose first condition pool is [pool].
  ///
  /// The caller builds the pool with a temporary id; the owner allocates the
  /// group id, rewrites the pool and its rules, and commits both in one write.
  /// The new group is neither current nor enabled, so it only holds data until
  /// the user chooses it on the owner's page. Returns null when the group set is
  /// locked, so the caller can count the target as skipped.
  Future<VisibleRangePinTarget?> createDataGroup(VisibleRangeNewGroup group, VisibleRange pool);

  /// The range with [rangeId], or null when it is unknown.
  Future<VisibleRange?> loadRange(String rangeId);

  /// Persists a range owned by this source.
  Future<void> saveRange(VisibleRange range);
}
