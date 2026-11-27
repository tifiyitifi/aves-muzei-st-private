import 'package:aves/features/triage/model/triage_step.dart';

/// Where a session writes its undo journal.
///
/// The session owns the order and the window; it hands the whole list to this
/// port after every change so the persistence layer never has to know which step
/// was added or marked undone.
abstract interface class TriageJournal {
  Future<void> save(List<TriageStep> steps);
}
