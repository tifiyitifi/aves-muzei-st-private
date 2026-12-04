import 'package:aves/features/session_restore/log.dart';
import 'package:aves/features/session_restore/session_restore_store.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User-chosen policy for the session-restore snapshot.
///
/// The snapshot itself is not a setting (see `0001-one-snapshot-blob-not-a-setting`):
/// this class stores only the switch and the staleness window that decide
/// whether an old snapshot is still worth reopening. The value is kept in
/// `SharedPreferences` next to the snapshot so the session feature remains
/// independent of the settings engine.
class SessionRestorePrefs extends ChangeNotifier {
  static const String enabledKey = 'session_restore.enabled';
  static const String maxAgeMinutesKey = 'session_restore.max_age_minutes';

  /// Restoring is opt-in: an accidental launcher tap must not reopen a page the
  /// user no longer remembers opening.
  static const bool defaultEnabled = false;

  /// The default matches Android's own task-stack reset window.
  static const int defaultMaxAgeMinutes = 30;

  /// A shorter window would make the restore unreliable after a quick switch.
  static const int minimumMaxAgeMinutes = 5;

  /// Stored value that disables age-based expiry.
  static const int never = -1;

  final Future<SharedPreferences> Function() _prefsProvider;

  /// Drops the stored snapshot when the switch is turned off, so a snapshot
  /// written while the feature was on cannot be reopened later by surprise.
  final Future<void> Function()? clearSnapshot;

  bool _enabled = defaultEnabled;
  int _maxAgeMinutes = defaultMaxAgeMinutes;
  bool _initialized = false;
  Future<void>? _initialization;

  new({
    Future<SharedPreferences> Function()? prefsProvider,
    this.clearSnapshot,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  bool get enabled => _enabled;

  int get maxAgeMinutes => _maxAgeMinutes;

  /// The configured window, or null when the user chose "never".
  Duration? get maxAge => _maxAgeMinutes == never ? null : Duration(minutes: _maxAgeMinutes);

  bool get remembersForever => _maxAgeMinutes == never;

  Future<void> init() => _initialization ??= _load();

  Future<void> _load() async {
    try {
      final prefs = await _prefsProvider();
      _enabled = prefs.getBool(enabledKey) ?? defaultEnabled;
      _maxAgeMinutes = normalize(prefs.getInt(maxAgeMinutesKey) ?? defaultMaxAgeMinutes);
    } catch (error, stack) {
      sessionRestoreLog.w('failed to read the session restore policy, using the defaults', error, stack);
      _enabled = defaultEnabled;
      _maxAgeMinutes = defaultMaxAgeMinutes;
    }
    _initialized = true;
    notifyListeners();
  }

  Future<void> setEnabled(bool value) async {
    if (!_initialized) await init();
    try {
      final prefs = await _prefsProvider();
      await prefs.setBool(enabledKey, value);
    } catch (error, stack) {
      sessionRestoreLog.w('failed to write the session restore switch', error, stack);
      return;
    }
    if (_enabled == value) return;
    _enabled = value;
    if (!value) {
      try {
        await clearSnapshot?.call();
      } catch (error, stack) {
        sessionRestoreLog.w('failed to clear the session restore snapshot after turning the switch off', error, stack);
      }
    }
    notifyListeners();
  }

  Future<void> setMaxAgeMinutes(int minutes) async {
    if (!_initialized) await init();
    final normalized = normalize(minutes);
    try {
      final prefs = await _prefsProvider();
      await prefs.setInt(maxAgeMinutesKey, normalized);
    } catch (error, stack) {
      sessionRestoreLog.w('failed to write the session restore window', error, stack);
      return;
    }
    if (_maxAgeMinutes == normalized) return;
    _maxAgeMinutes = normalized;
    notifyListeners();
  }

  /// Clamps a stored or entered value to the supported range.
  static int normalize(int minutes) {
    if (minutes == never) return never;
    return minutes < minimumMaxAgeMinutes ? minimumMaxAgeMinutes : minutes;
  }
}

final SessionRestorePrefs sessionRestorePrefs = SessionRestorePrefs(clearSnapshot: sessionRestoreStore.clear);
