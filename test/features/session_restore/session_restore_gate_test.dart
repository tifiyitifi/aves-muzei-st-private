import 'package:aves/features/session_restore/session_restore_gate.dart';
import 'package:aves/features/session_restore/session_restore_snapshot.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.fromMillisecondsSinceEpoch(1000000);
  const window = Duration(minutes: 30);

  SessionRestoreSnapshot snapshotAt(DateTime time) => SessionRestoreSnapshot(
    routeName: CollectionPage.routeName,
    savedAtMillis: time.millisecondsSinceEpoch,
  );

  group('decideSessionRestore', () {
    test('does not restore when the switch is off', () {
      expect(
        decideSessionRestore(
          enabled: false,
          snapshot: snapshotAt(now),
          now: now,
          maxAge: window,
        ),
        SessionRestoreDecision.disabled,
      );
    });

    test('the switch wins over an absent snapshot too', () {
      expect(
        decideSessionRestore(
          enabled: false,
          snapshot: null,
          now: now,
          maxAge: window,
        ),
        SessionRestoreDecision.disabled,
      );
    });

    test('reports no snapshot as absent when the switch is on', () {
      expect(
        decideSessionRestore(
          enabled: true,
          snapshot: null,
          now: now,
          maxAge: window,
        ),
        SessionRestoreDecision.absent,
      );
    });

    test('restores a fresh snapshot when the switch is on', () {
      expect(
        decideSessionRestore(
          enabled: true,
          snapshot: snapshotAt(now.subtract(const Duration(minutes: 5))),
          now: now,
          maxAge: window,
        ),
        SessionRestoreDecision.restore,
      );
    });

    test('discards an old snapshot when the switch is on', () {
      expect(
        decideSessionRestore(
          enabled: true,
          snapshot: snapshotAt(now.subtract(const Duration(minutes: 30))),
          now: now,
          maxAge: window,
        ),
        SessionRestoreDecision.stale,
      );
    });

    test('never keeps any age when the window is null', () {
      expect(
        decideSessionRestore(
          enabled: true,
          snapshot: snapshotAt(now.subtract(const Duration(days: 30))),
          now: now,
          maxAge: null,
        ),
        SessionRestoreDecision.restore,
      );
    });
  });
}
