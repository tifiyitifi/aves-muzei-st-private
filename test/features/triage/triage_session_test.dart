import 'dart:convert';

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_applied_change.dart';
import 'package:aves/features/triage/model/triage_journal.dart';
import 'package:aves/features/triage/model/triage_layout.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/model/triage_session.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeJournal implements TriageJournal {
  final List<List<TriageStep>> saves = [];

  @override
  Future<void> save(List<TriageStep> steps) async => saves.add(List<TriageStep>.of(steps));
}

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

  TriageStep undoable(String id) => step(id, changes: [BatchAppliedChange.moveBack('uri:$id', '/$id')]);

  test('undo takes the newest step first', () {
    final session = TriageSession(pad: pad);
    addTearDown(session.dispose);

    final first = undoable('first');
    final second = undoable('second');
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
      session.record(undoable(id));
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

    session.record(undoable('undoable'));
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

  test('an applied step is written to the journal', () {
    final journal = _FakeJournal();
    final session = TriageSession(pad: pad, journal: journal);
    addTearDown(session.dispose);

    session.record(undoable('one'));
    session.markUndone(journal.saves.single.single);

    expect(journal.saves.first.map((value) => value.id), ['one']);
    expect(journal.saves.last.single.status, TriageStepStatus.undone);
  });

  test('the journal keeps only the configured number of steps', () {
    final initial = [for (final id in ['one', 'two', 'three']) undoable(id)];
    final session = TriageSession(pad: pad, undoLimit: 2, initialSteps: initial);
    addTearDown(session.dispose);

    expect(session.history.map((value) => value.id), ['three', 'two']);
  });

  test('the undo plan walks from the newest step down to the chosen one', () {
    final session = TriageSession(pad: pad);
    addTearDown(session.dispose);

    final first = undoable('first');
    final second = undoable('second');
    final third = undoable('third');
    session.record(first);
    session.record(second);
    session.record(third);

    expect(session.undoPlanTo(first).map((value) => value.id), ['third', 'second', 'first']);
    expect(session.undoPlan.map((value) => value.id), ['third', 'second', 'first']);
    expect(session.canUndoThrough(second), isTrue);
    expect(session.canUndoThrough(first), isTrue);
  });

  test('the undo plan stops before a step without an inverse', () {
    final session = TriageSession(pad: pad);
    addTearDown(session.dispose);

    final older = undoable('older');
    session.record(older);
    session.record(step('blocked'));
    session.record(undoable('newest'));

    expect(session.undoPlanTo(older).map((value) => value.id), ['newest']);
    expect(session.canUndoThrough(older), isFalse);
  });

  test('a forgotten step stops blocking older steps', () {
    final session = TriageSession(pad: pad);
    addTearDown(session.dispose);

    final older = undoable('older');
    final blocked = step('blocked');
    session.record(older);
    session.record(blocked);

    expect(session.canUndoThrough(older), isFalse);
    session.forget(blocked);

    expect(session.lastApplied, older);
    expect(session.canUndoThrough(older), isTrue);
    expect(session.history.first.status, TriageStepStatus.discarded);
  });

  test('a step round-trips through its JSON', () {
    final original = TriageStep(
      id: 's1',
      presetId: 'triage-1',
      presetName: 'one',
      entryUri: 'content://media/1',
      entryName: 'a.jpg',
      actions: const [BatchAction(kind: BatchToolKind.fileMove)],
      changes: [
        BatchAppliedChange.moveBack('content://media/1', '/DCIM'),
        BatchAppliedChange.restoreTags('content://media/1', {'old'}),
        BatchAppliedChange.deleteFile('content://media/2'),
      ],
      resultUri: 'content://media/2',
      createdAt: DateTime(2026, 11, 28, 10, 30),
    );

    final decoded = TriageStep.tryFromJson(jsonDecode(jsonEncode(original.toJson())) as Map<String, Object?>);

    expect(decoded, isNotNull);
    expect(decoded!.presetName, 'one');
    expect(decoded.entryUri, 'content://media/1');
    expect(decoded.resultUri, 'content://media/2');
    expect(decoded.actions.single.kind, BatchToolKind.fileMove);
    expect(decoded.changes.map((change) => change.kind), [
      BatchAppliedChangeKind.moveBack,
      BatchAppliedChangeKind.restoreTags,
      BatchAppliedChangeKind.deleteFile,
    ]);
    expect(decoded.changes[1].tags, {'old'});
    expect(decoded.changes[2].uri, 'content://media/2');
    expect(decoded.createdAt, original.createdAt);
    expect(decoded.status, TriageStepStatus.applied);
  });

  test('the pad snapshot survives a slot count change', () {
    final resized = pad.copyWith(layout: const TriagePadLayout(ringSlots: [3, 3]));
    expect(resized.slots.length, 6);
    expect(resized.slots.take(3), ['triage-1', 'triage-2', 'triage-3']);
    expect(resized.slots.skip(3), everyElement(''));
  });
}
