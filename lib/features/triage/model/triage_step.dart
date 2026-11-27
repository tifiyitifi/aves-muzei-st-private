import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_applied_change.dart';
import 'package:equatable/equatable.dart';

enum TriageStepStatus {
  applied,
  undone,
}

/// One applied preset, with everything needed to take it back.
///
/// [changes] is empty when the platform could not describe a reliable inverse
/// (for example a content URI with no source directory). The step still shows in
/// the history; it simply cannot be undone, and the pad warns about it.
class TriageStep extends Equatable {
  final String id;
  final String presetId;
  final String presetName;

  /// Identity of the file when the preset was applied.
  final String entryUri;
  final String? entryPath;
  final String entryName;

  /// The concrete chain that ran, kept so the history can explain the step even
  /// after the preset is renamed or deleted.
  final List<BatchAction> actions;
  final List<BatchAppliedChange> changes;

  /// Where the file ended up, when the chain moved or produced one.
  final String? resultUri;
  final String? resultPath;

  final DateTime createdAt;
  final TriageStepStatus status;

  const new({
    required this.id,
    required this.presetId,
    required this.presetName,
    required this.entryUri,
    required this.entryName,
    required this.actions,
    required this.changes,
    required this.createdAt,
    this.entryPath,
    this.resultUri,
    this.resultPath,
    this.status = TriageStepStatus.applied,
  });

  static int _sequence = 0;

  static String newId() => 's${DateTime.now().microsecondsSinceEpoch}_${_sequence++}';

  bool get isUndoable => changes.isNotEmpty && status == TriageStepStatus.applied;

  TriageStep copyWith({TriageStepStatus? status}) => TriageStep(
    id: id,
    presetId: presetId,
    presetName: presetName,
    entryUri: entryUri,
    entryPath: entryPath,
    entryName: entryName,
    actions: actions,
    changes: changes,
    resultUri: resultUri,
    resultPath: resultPath,
    createdAt: createdAt,
    status: status ?? this.status,
  );

  @override
  List<Object?> get props => [id, presetId, entryUri, entryName, resultUri, resultPath, createdAt, status];
}
