import 'package:aves/features/session_restore/session_restore_prefs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SessionRestorePrefs', () {
    test('defaults to thirty minutes', () async {
      final prefs = SessionRestorePrefs();
      await prefs.init();
      expect(prefs.maxAgeMinutes, SessionRestorePrefs.defaultMaxAgeMinutes);
      expect(prefs.maxAge, const Duration(minutes: 30));
      expect(prefs.remembersForever, isFalse);
    });

    test('clamps an entered value below five minutes', () async {
      final prefs = SessionRestorePrefs();
      await prefs.init();
      await prefs.setMaxAgeMinutes(2);
      expect(prefs.maxAgeMinutes, SessionRestorePrefs.minimumMaxAgeMinutes);
    });

    test('round-trips a custom window', () async {
      final prefs = SessionRestorePrefs();
      await prefs.init();
      await prefs.setMaxAgeMinutes(7 * 60);
      expect(prefs.maxAge, const Duration(hours: 7));

      final reloaded = SessionRestorePrefs();
      await reloaded.init();
      expect(reloaded.maxAgeMinutes, 7 * 60);
    });

    test('never disables age-based expiry', () async {
      final prefs = SessionRestorePrefs();
      await prefs.init();
      await prefs.setMaxAgeMinutes(SessionRestorePrefs.never);
      expect(prefs.maxAge, isNull);
      expect(prefs.remembersForever, isTrue);
    });

    test('notifies listeners when the value changes', () async {
      final prefs = SessionRestorePrefs();
      await prefs.init();
      var notified = 0;
      prefs.addListener(() => notified++);
      await prefs.setMaxAgeMinutes(15);
      await prefs.setMaxAgeMinutes(15);
      expect(notified, 1);
    });
  });
}
