import 'package:aves/features/session_restore/log.dart';
import 'package:aves/features/session_restore/session_restore_snapshot.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _log = sessionRestoreLog;

/// Persists the one snapshot the next cold start may reopen.
class SessionRestoreStore {
  static const String snapshotKey = 'session_restore.snapshot';

  final Future<SharedPreferences> Function() _prefsProvider;

  new({Future<SharedPreferences> Function()? prefsProvider}) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  Future<SessionRestoreSnapshot?> load() async {
    try {
      final prefs = await _prefsProvider();
      final raw = prefs.getString(snapshotKey);
      final snapshot = SessionRestoreSnapshot.tryFromJsonString(raw);
      if (raw != null && snapshot == null) {
        // An empty or malformed blob is treated as absent, but the reason must
        // reach the session channel: otherwise a failed restore looks exactly
        // like a launch with no snapshot at all.
        _log.w('discarding an unreadable session restore snapshot');
      }
      return snapshot;
    } catch (error, stack) {
      _log.w('failed to load the session restore snapshot', error, stack);
      return null;
    }
  }

  Future<void> save(SessionRestoreSnapshot snapshot) async {
    if (!snapshot.isValid) return;
    try {
      final prefs = await _prefsProvider();
      await prefs.setString(snapshotKey, snapshot.toJsonString());
    } catch (error, stack) {
      _log.w('failed to save the session restore snapshot', error, stack);
    }
  }

  Future<void> clear() async {
    try {
      final prefs = await _prefsProvider();
      await prefs.remove(snapshotKey);
    } catch (error, stack) {
      _log.w('failed to clear the session restore snapshot', error, stack);
    }
  }
}

final SessionRestoreStore sessionRestoreStore = SessionRestoreStore();
