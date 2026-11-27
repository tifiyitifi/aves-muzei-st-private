import 'package:aves/features/triage/model/triage_action.dart';
import 'package:equatable/equatable.dart';

enum TriageStepStatus {
  applied,
  undone,
}

/// One applied sorting decision, with the information needed to take it back.
///
/// [inverse] is null when the platform could not tell us how to reverse the
/// action (for example a move out of a content URI without a directory). The
/// step still shows in the history; it simply cannot be undone.
class TriageStep extends Equatable {
  final String id;

  /// Identity of the file when the action was applied.
  final String entryUri;
  final String? entryPath;
  final String entryName;

  final TriageAction action;
  final TriageAction? inverse;

  /// Where the file went, when the action moved it.
  final String? resultUri;
  final String? resultPath;

  final DateTime createdAt;
  final TriageStepStatus status;

  const new({
    required this.id,
    required this.entryUri,
    required this.entryName,
    required this.action,
    required this.createdAt,
    this.entryPath,
    this.inverse,
    this.resultUri,
    this.resultPath,
    this.status = TriageStepStatus.applied,
  });

  static int _sequence = 0;

  static String newId() => 's${DateTime.now().microsecondsSinceEpoch}_${_sequence++}';

  bool get isUndoable => inverse != null && status == TriageStepStatus.applied;

  TriageStep copyWith({TriageStepStatus? status}) => TriageStep(
    id: id,
    entryUri: entryUri,
    entryPath: entryPath,
    entryName: entryName,
    action: action,
    inverse: inverse,
    resultUri: resultUri,
    resultPath: resultPath,
    createdAt: createdAt,
    status: status ?? this.status,
  );

  @override
  List<Object?> get props => [id, entryUri, entryPath, entryName, action, inverse, resultUri, resultPath, createdAt, status];
}
