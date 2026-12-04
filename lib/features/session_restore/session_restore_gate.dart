import 'package:aves/features/session_restore/session_restore_snapshot.dart';

/// What a plain launch should do with the stored session snapshot.
enum SessionRestoreDecision {
  /// Restore is on and the snapshot is recent enough.
  restore,

  /// No snapshot was stored.
  absent,

  /// Restore is off; the snapshot must not be reopened.
  disabled,

  /// The snapshot is older than the configured window.
  stale,
}

/// Decides a plain launch from the switch, the snapshot and the window.
///
/// It is pure so the policy can be pinned without the app widget. The switch is
/// checked first: turning restore off must win over any snapshot, including one
/// that would still be fresh.
SessionRestoreDecision decideSessionRestore({
  required bool enabled,
  required SessionRestoreSnapshot? snapshot,
  required DateTime now,
  required Duration? maxAge,
}) {
  if (!enabled) return SessionRestoreDecision.disabled;
  if (snapshot == null) return SessionRestoreDecision.absent;
  return snapshot.isFresh(now, maxAge) ? SessionRestoreDecision.restore : SessionRestoreDecision.stale;
}
