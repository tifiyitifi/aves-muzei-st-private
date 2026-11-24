import 'package:flutter/foundation.dart';

/// Surfaces "the wallpaper did not change" inside the app.
///
/// The engine keeps the frame already on screen for an empty group or a failed
/// sync, so neither is visible on the wallpaper. Without an explanation the
/// action looks broken; this notice lets the wallpaper page say once why nothing
/// changed.
///
/// The dedupe is per **no-change episode**: every group is reported once, and a
/// sync loop, an interval run or switching back to a group already explained in
/// this episode stays quiet. A successful bake ends the episode, so the next
/// empty or failed group — or a group that was fixed and regressed — is explained
/// again.
class GroupedWallpaperEmptyNotice extends ChangeNotifier {
  final Set<String> _reportedGroupIds = {};
  String? _groupId;
  String? _groupName;
  bool _failed = false;

  /// Whether a dialog is waiting to be shown.
  bool get isPending => _groupId != null;

  /// The name of the group to show in the dialog, or null when none waits.
  String? get groupName => _groupId == null ? null : _groupName;

  /// Whether this episode was a sync failure rather than an empty group.
  bool get isFailure => _failed;

  /// Records that [groupId] produced no new photo, empty or failed.
  void report({required String groupId, required String groupName, bool failed = false}) {
    if (!_reportedGroupIds.add(groupId)) return;
    _groupId = groupId;
    _groupName = groupName;
    _failed = failed;
    notifyListeners();
  }

  /// Marks the pending explanation as shown; the group stays reported.
  void dismiss() {
    if (_groupId == null) return;
    _groupId = null;
    _groupName = null;
    _failed = false;
    notifyListeners();
  }

  /// A non-empty bake ended the episode, so later empty groups explain themselves.
  void clearEpisode() {
    _reportedGroupIds.clear();
    if (_groupId == null) return;
    _groupId = null;
    _groupName = null;
    _failed = false;
    notifyListeners();
  }
}

/// The process-wide notice, like the restore notice.
final groupedWallpaperEmptyNotice = GroupedWallpaperEmptyNotice();
