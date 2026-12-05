import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:equatable/equatable.dart';

/// Size limits of the run history.
///
/// `0` turns recording off without deleting what is already there; the user can
/// still clear the list from the settings page.
abstract final class BatchRunHistoryLimit {
  /// How many runs are remembered when the user never chose a number.
  static const int defaultLimit = 100;

  /// The largest number the user may set.
  static const int maxLimit = 1000;

  static int sanitize(int value) => value.clamp(0, maxLimit);
}

/// One unsaved configuration a normal batch run started with.
class BatchRunHistoryEntry extends Equatable {
  final String id;
  final String actionsJson;

  /// The output container the run used; replay restores it.
  final String sinkId;

  final int fileCount;
  final DateTime createdAt;

  const new({
    required this.id,
    required this.actionsJson,
    required this.sinkId,
    required this.fileCount,
    required this.createdAt,
  });

  factory fromRow(BatchRunHistoryRow row) => BatchRunHistoryEntry(
        id: row.id,
        actionsJson: row.actionsJson,
        // A row from before sinks existed still names its old target.
        sinkId: row.sinkId.isNotEmpty ? row.sinkId : (row.target == 'shareCopy' ? BatchSink.shareId : BatchSink.resultsId),
        fileCount: row.fileCount,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
      );

  List<BatchAction> get actions => decodeBatchActions(actionsJson);

  @override
  List<Object?> get props => [id, actionsJson, sinkId, fileCount, createdAt];
}
