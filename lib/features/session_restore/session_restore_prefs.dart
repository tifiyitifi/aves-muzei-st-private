import 'package:aves/features/session_restore/log.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User-chosen staleness window for the session-restore snapshot.
///
/// The snapshot itself is not a setting (see `0001-one-snapshot-blob-not-a-setting`):
/// this class stores only the policy that decides whether an old snapshot is
/// still worth reopening. The value is kept in `SharedPreferences` next to the
/// snapshot so the session feature remains independent of the settings engine.
class SessionRestorePrefs extends ChangeNotifier {
  static const String maxAgeMinutesKey = 'session_restore.max_age_minutes';

  /// The default matches Android's own task-stack reset window.
  static const int defaultMaxAgeMinutes = 30;

  /// A shorter window would make the restore unreliable after a quick switch.
  static const int minimumMaxAgeMinutes = 5;

  /// Stored value that disables age-based expiry.
  static const int never = -1;

  final Future<SharedPreferences> Function() _prefsProvider;

  int _maxAgeMinutes = defaultMaxAgeMinutes;
  bool _initialized = false;
  Future<void>? _initialization;

  new({Future<SharedPreferences> Function()? prefsProvider}) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  int get maxAgeMinutes => _maxAgeMinutes;

  /// The configured window, or null when the user chose "never".
  Duration? get maxAge => _maxAgeMinutes == never ? null : Duration(minutes: _maxAgeMinutes);

  bool get remembersForever => _maxAgeMinutes == never;

  Future<void> init() => _initialization ??= _load();

  Future<void> _load() async {
    try {
      final prefs = await _prefsProvider();
      _maxAgeMinutes = normalize(prefs.getInt(maxAgeMinutesKey) ?? defaultMaxAgeMinutes);
    } catch (error, stack) {
      sessionRestoreLog.w('failed to read the session restore window, using the default', error, stack);
      _maxAgeMinutes = defaultMaxAgeMinutes;
    }
    _initialized = true;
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

final SessionRestorePrefs sessionRestorePrefs = SessionRestorePrefs();
