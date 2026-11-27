import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_applied_change.dart';
import 'package:aves/features/triage/model/triage_layout.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/model/triage_session.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const pad = TriagePad(id: 'p', layout: TriagePadLayout(), slots: ['triage-1', 'triage-2', 'triage-3']);

  TriageStep step(String id, {List<BatchAppliedChange> changes = const []}) {
    return TriageStep(
      id: id,
      presetId: 'triage-1',
      presetName: 'one',
      entryUri: 'uri:$id',
      entryName: id,
      actions: const [BatchAction(kind: BatchToolKind.fileMove)],
      changes: changes,
      createdAt: DateTime(2026),
    );
  }

  test('undo takes the newest step first', () {
    final session = TriageSession(pad: pad);
    addTearDown(session.dispose);

    final first = step('first', changes: [BatchAppliedChange.moveBack('uri:first', '/a')]);
    final second = step('second', changes: [BatchAppliedChange.moveBack('uri:second', '/b')]);
    session.record(first);
    session.record(second);

    expect(session.lastApplied, second);
    session.markUndone(second);
    expect(session.lastApplied, first);
  });

  test('the undo window keeps only the configured number of steps', () {
    final session = TriageSession(pad: pad, undoLimit: 2);
    addTearDown(session.dispose);

    for (final id in ['one', 'two', 'three']) {
      session.record(step(id, changes: [BatchAppliedChange.moveBack('uri:$id', '/$id')]));
    }

    expect(session.history.length, 2);
    expect(session.history.map((value) => value.id), ['three', 'two']);
    expect(session.lastApplied?.id, 'three');
  });

  test('keep and skip advance the counters without adding an undo step', () {
    final session = TriageSession(pad: pad);
    addTearDown(session.dispose);

    session.markKept();
    session.markKept();
    session.markSkipped();

    expect(session.kept, 2);
    expect(session.skipped, 1);
    expect(session.history, isEmpty);
  });

  test('an undone step leaves the undo stack but stays in the history', () {
    final session = TriageSession(pad: pad);
    addTearDown(session.dispose);

    final tagStep = step('tag', changes: [BatchAppliedChange.restoreTags('uri:tag', {'old'})]);
    session.record(tagStep);

    expect(session.appliedCount, 1);
    expect(session.undoableCount, 1);

    session.markUndone(tagStep);

    expect(session.appliedCount, 0);
    expect(session.undoableCount, 0);
    expect(session.history.single.status, TriageStepStatus.undone);
    expect(session.lastApplied, isNull);
  });

  test('a newer step without a change blocks undo', () {
    final session = TriageSession(pad: pad);
    addTearDown(session.dispose);

    session.record(step('undoable', changes: [BatchAppliedChange.moveBack('uri:undoable', '/a')]));
    final blocked = step('blocked');
    session.record(blocked);

    expect(session.lastApplied, blocked);
    expect(session.lastApplied?.isUndoable, isFalse);
  });

  test('a no-op preset is counted but adds no history', () {
    final session = TriageSession(pad: pad);
    addTearDown(session.dispose);

    session.recordNoop('triage-2');

    expect(session.history, isEmpty);
    expect(session.countForPreset('triage-2'), 1);
  });

  test('the pad snapshot survives a slot count change', () {
    final resized = pad.copyWith(layout: const TriagePadLayout(rings: 2, slotsPerRing: 3));
    expect(resized.slots.length, 6);
    expect(resized.slots.take(3), ['triage-1', 'triage-2', 'triage-3']);
    expect(resized.slots.skip(3), everyElement(''));
  });
}
