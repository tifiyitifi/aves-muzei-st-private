import 'dart:async';

import 'package:aves/features/triage/model/triage_journal.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

/// The live state of one triage session: the pad, the undo window and the
/// counters the wheel shows.
///
/// The journal outlives the session. Every applied step is written to
/// [journal], so leaving the viewer or restarting the app does not lose the
/// ability to take the last moves back; the files an inverse targets are
/// resolved again when it runs, never trusted from memory.
class TriageSession extends ChangeNotifier {
  /// The pad snapshot the session runs. Only [updatePad] replaces it.
  TriagePad pad;
  final int undoLimit;
  bool autoAdvance;
  final TriageJournal? journal;

  final List<TriageStep> _history = [];
  final Map<String, int> _counts = {};

  bool _busy = false;
  bool _expanded = true;
  int _kept = 0;
  int _skipped = 0;

  new({
    required this.pad,
    this.undoLimit = 100,
    this.autoAdvance = true,
    this.journal,
    List<TriageStep> initialSteps = const [],
  }) {
    _history.addAll(initialSteps);
    _prune();
  }

  void updatePad(TriagePad value) {
    pad = value;
    notifyListeners();
  }

  bool get busy => _busy;

  bool get expanded => _expanded;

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

  /// The applied steps an undo-to-[target] would run, newest first.
  ///
  /// Stops before a newer step that has no inverse: skipping it would apply an
  /// older inverse to a file a newer action already changed.
  List<TriageStep> undoPlanTo(TriageStep target) {
    final plan = <TriageStep>[];
    for (final step in _history.reversed) {
      if (step.status != TriageStepStatus.applied) continue;
      if (!step.isUndoable) break;
      plan.add(step);
      if (step.id == target.id) break;
    }
    return List<TriageStep>.unmodifiable(plan);
  }

  /// Every applied step undo would take back, before the first blocked one.
  List<TriageStep> get undoPlan {
    final plan = <TriageStep>[];
    for (final step in _history.reversed) {
      if (step.status != TriageStepStatus.applied) continue;
      if (!step.isUndoable) break;
      plan.add(step);
    }
    return List<TriageStep>.unmodifiable(plan);
  }

  /// Whether the undo-to-[target] walk actually reaches it.
  bool canUndoThrough(TriageStep target) => undoPlanTo(target).lastOrNull?.id == target.id;

  int countForPreset(String presetId) => _counts[presetId] ?? 0;

  void setBusy(bool value) {
    if (_busy == value) return;
    _busy = value;
    notifyListeners();
  }

  void setAutoAdvance(bool value) {
    if (autoAdvance == value) return;
    autoAdvance = value;
    notifyListeners();
  }

  void setExpanded(bool value) {
    if (_expanded == value) return;
    _expanded = value;
    notifyListeners();
  }

  void record(TriageStep step) {
    _history.add(step);
    _bump(step.presetId);
    _prune();
    _persist();
    notifyListeners();
  }

  /// Counts a preset press that changed nothing (already in that folder,
  /// already tagged) without adding an undo step.
  void recordNoop(String presetId) {
    _bump(presetId);
    notifyListeners();
  }

  void markKept() {
    _kept++;
    notifyListeners();
  }

  void markSkipped() {
    _skipped++;
    notifyListeners();
  }

  void markUndone(TriageStep step) {
    final index = _history.indexWhere((value) => value.id == step.id);
    if (index == -1) return;
    _history[index] = _history[index].copyWith(status: TriageStepStatus.undone);
    _persist();
    notifyListeners();
  }

  /// Gives up the inverse of a step that can no longer be undone, so it stops
  /// blocking everything older than it.
  void forget(TriageStep step) {
    final index = _history.indexWhere((value) => value.id == step.id);
    if (index == -1 || _history[index].status != TriageStepStatus.applied) return;
    _history[index] = _history[index].copyWith(status: TriageStepStatus.discarded);
    _persist();
    notifyListeners();
  }

  void _bump(String presetId) {
    _counts.update(presetId, (value) => value + 1, ifAbsent: () => 1);
  }

  /// The oldest step leaves the window first, whether or not it was undone.
  void _prune() {
    while (_history.length > undoLimit) {
      _history.removeAt(0);
    }
  }

  void _persist() {
    final target = journal;
    if (target == null) return;
    // Fire and forget: the UI must not wait for a database write between two
    // taps, and the journal service serializes the writes itself.
    unawaited(target.save(List<TriageStep>.unmodifiable(_history)));
  }
}
