import 'package:aves/features/triage/model/triage_action.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

/// The live state of one sorting session: the pad, the undo window and the
/// counters the pad shows.
///
/// The session is deliberately not persisted: the journal is the user's safety
/// net while they are sorting, and a step that survives a restart could no
/// longer be verified against files another app may have moved. Persisting the
/// journal is a later decision, not an accident of this model.
class TriageSession extends ChangeNotifier {
  /// The pad snapshot the session runs. Only [updatePad] replaces it.
  TriagePad pad;
  final int undoLimit;

  final List<TriageStep> _history = [];
  final Map<String, int> _counts = {};

  bool _busy = false;
  int _kept = 0;
  int _skipped = 0;

  new({required this.pad, this.undoLimit = 100});

  /// Replaces the pad snapshot, for a session that was started before its pad
  /// was configured. The history and the undo window are untouched.
  void updatePad(TriagePad value) {
    pad = value;
    notifyListeners();
  }

  bool get busy => _busy;

  bool get hasDecisions => _history.isNotEmpty || _kept > 0 || _skipped > 0;

  int get kept => _kept;

  int get skipped => _skipped;

  int get appliedCount => _history.where((step) => step.status == TriageStepStatus.applied).length;

  int get undoableCount => _history.where((step) => step.isUndoable).length;

  /// Newest first, for the history sheet.
  List<TriageStep> get history => List.unmodifiable(_history.reversed);

  /// The step the next undo would take back, if any.
  ///
  /// Strict LIFO: a newer step that cannot be undone blocks older ones instead
  /// of letting the file states drift apart.
  TriageStep? get lastApplied => _history.reversed.firstWhereOrNull((step) => step.status == TriageStepStatus.applied);

  int countFor(TriageAction action) => _counts[action.signature] ?? 0;

  void setBusy(bool value) {
    if (_busy == value) return;
    _busy = value;
    notifyListeners();
  }

  void record(TriageStep step, TriageButton button) {
    _history.add(step);
    _bump(button.action);
    _prune();
    notifyListeners();
  }

  /// Counts an action that changed nothing (already in that state, already in
  /// that folder) without adding an undo step.
  void recordNoop(TriageButton button) {
    _bump(button.action);
    notifyListeners();
  }

  void markKept(TriageButton? button) {
    _kept++;
    if (button != null) _bump(button.action);
    notifyListeners();
  }

  void markSkipped(TriageButton? button) {
    _skipped++;
    if (button != null) _bump(button.action);
    notifyListeners();
  }

  void markUndone(TriageStep step) {
    final index = _history.indexWhere((value) => value.id == step.id);
    if (index == -1) return;
    _history[index] = _history[index].copyWith(status: TriageStepStatus.undone);
    notifyListeners();
  }

  void _bump(TriageAction action) {
    _counts.update(action.signature, (value) => value + 1, ifAbsent: () => 1);
  }

  /// The oldest step leaves the window first, whether or not it was undone:
  /// the window bounds the history the user can still act on.
  void _prune() {
    while (_history.length > undoLimit) {
      _history.removeAt(0);
    }
  }
}
