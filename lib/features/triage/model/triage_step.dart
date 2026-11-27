import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_applied_change.dart';
import 'package:equatable/equatable.dart';

enum TriageStepStatus {
  applied,
  undone,

  /// The user gave up the inverse, usually because the file it targeted is gone.
  /// The row stays visible but no longer blocks older steps.
  discarded,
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

  /// The journal keeps the chain and the inverse plan, so a step written in one
  /// session can still be undone in the next one.
  Map<String, Object?> toJson() => {
    'id': id,
    'presetId': presetId,
    'presetName': presetName,
    'entryUri': entryUri,
    if (entryPath != null) 'entryPath': entryPath,
    'entryName': entryName,
    'actions': [for (final action in actions) action.toJson()],
    'changes': [for (final change in changes) change.toJson()],
    if (resultUri != null) 'resultUri': resultUri,
    if (resultPath != null) 'resultPath': resultPath,
    'createdAt': createdAt.toIso8601String(),
    'status': status.name,
  };

  static TriageStep? tryFromJson(Map<Object?, Object?> json) {
    final id = json['id'] as String?;
    final entryUri = json['entryUri'] as String?;
    if (id == null || id.isEmpty || entryUri == null || entryUri.isEmpty) return null;
    final rawActions = json['actions'];
    final actions = <BatchAction>[];
    if (rawActions is Iterable) {
      for (final value in rawActions) {
        if (value is! Map) continue;
        final action = BatchAction.tryFromJson(value.cast<String, Object?>());
        if (action != null) actions.add(action);
      }
    }
    final rawChanges = json['changes'];
    final changes = <BatchAppliedChange>[];
    if (rawChanges is Iterable) {
      for (final value in rawChanges) {
        if (value is! Map) continue;
        final change = BatchAppliedChange.tryFromJson(value);
        if (change != null) changes.add(change);
      }
    }
    final rawStatus = json['status'] as String?;
    return TriageStep(
      id: id,
      presetId: json['presetId'] as String? ?? '',
      presetName: json['presetName'] as String? ?? '',
      entryUri: entryUri,
      entryPath: json['entryPath'] as String?,
      entryName: json['entryName'] as String? ?? '',
      actions: List.unmodifiable(actions),
      changes: List.unmodifiable(changes),
      resultUri: json['resultUri'] as String?,
      resultPath: json['resultPath'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      status: TriageStepStatus.values.firstWhere((value) => value.name == rawStatus, orElse: () => TriageStepStatus.applied),
    );
  }

  @override
  List<Object?> get props => [id, presetId, entryUri, entryName, resultUri, resultPath, createdAt, status];
}
