import 'package:aves/features/triage/model/triage_action.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/model/triage_session.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TriageStep step(
    String id, {
    TriageAction? inverse,
    TriageAction action = const TriageAction(kind: TriageActionKind.keep),
  }) {
    return TriageStep(
      id: id,
      entryUri: 'uri:$id',
      entryName: id,
      action: action,
      inverse: inverse,
      createdAt: DateTime(2026),
    );
  }

  TriageButton button(TriageAction action) => TriageButton(id: 'button', action: action);

  test('undo takes the newest step first', () {
    final session = TriageSession(pad: const TriagePad(id: 'p', buttons: []));
    addTearDown(session.dispose);

    final first = step('first', inverse: TriageAction.moveTo('/a'));
    final second = step('second', inverse: TriageAction.moveTo('/b'));
    session.record(first, button(TriageAction.moveTo('/a')));
    session.record(second, button(TriageAction.moveTo('/b')));

    expect(session.lastApplied, second);
    session.markUndone(second);
    expect(session.lastApplied, first);
  });

  test('the undo window keeps only the configured number of steps', () {
    final session = TriageSession(pad: const TriagePad(id: 'p', buttons: []), undoLimit: 2);
    addTearDown(session.dispose);

    for (final id in ['one', 'two', 'three']) {
      session.record(step(id, inverse: TriageAction.moveTo('/$id')), button(TriageAction.keep()));
    }

    expect(session.history.length, 2);
    expect(session.history.map((value) => value.id), ['three', 'two']);
    expect(session.lastApplied?.id, 'three');
  });

  test('keep and skip advance the counters without adding an undo step', () {
    final session = TriageSession(pad: const TriagePad(id: 'p', buttons: []));
    addTearDown(session.dispose);

    final keepButton = button(TriageAction.keep());
    final skipButton = button(TriageAction.skip());
    session.markKept(keepButton);
    session.markKept(keepButton);
    session.markSkipped(skipButton);

    expect(session.kept, 2);
    expect(session.skipped, 1);
    expect(session.history, isEmpty);
    expect(session.countFor(keepButton.action), 2);
    expect(session.countFor(skipButton.action), 1);
  });

  test('an undone step leaves the undo stack but stays in the history', () {
    final session = TriageSession(pad: const TriagePad(id: 'p', buttons: []));
    addTearDown(session.dispose);

    final action = TriageAction.addTag('Travel');
    final tagStep = step('tag', inverse: TriageAction.restoreTags({'old'}), action: action);
    session.record(tagStep, button(action));

    expect(session.appliedCount, 1);
    expect(session.undoableCount, 1);

    session.markUndone(tagStep);

    expect(session.appliedCount, 0);
    expect(session.undoableCount, 0);
    expect(session.history.single.status, TriageStepStatus.undone);
    expect(session.lastApplied, isNull);
  });

  test('a newer step without an inverse blocks undo', () {
    final session = TriageSession(pad: const TriagePad(id: 'p', buttons: []));
    addTearDown(session.dispose);

    session.record(step('undoable', inverse: TriageAction.moveTo('/a')), button(TriageAction.moveTo('/a')));
    final blocked = step('blocked');
    session.record(blocked, button(TriageAction.keep()));

    expect(session.lastApplied, blocked);
    expect(session.lastApplied?.isUndoable, isFalse);
  });

  test('a no-op action is counted but adds no history', () {
    final session = TriageSession(pad: const TriagePad(id: 'p', buttons: []));
    addTearDown(session.dispose);

    final action = TriageAction.setRating(5);
    session.recordNoop(button(action));

    expect(session.history, isEmpty);
    expect(session.countFor(action), 1);
  });
}
