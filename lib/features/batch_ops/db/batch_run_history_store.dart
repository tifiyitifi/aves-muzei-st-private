import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_run_history.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Owns the `batch_run_history` table.
///
/// The run history is the auto-saved counterpart of a preset: it is written when
/// an ad-hoc normal batch run starts, and pruned to the user's limit on every
/// write. It never touches a saved profile or a result row.
class BatchRunHistoryStore {
  final AppDatabase db;

  new(this.db);

  /// Records one run and drops everything beyond [limit].
  ///
  /// A zero limit is off: no row is written. The caller passes the selected
  /// image count, not the finished count, because the record belongs to the
  /// moment the run started.
  Future<void> record({
    required List<BatchAction> actions,
    required String sinkId,
    required int fileCount,
    required int limit,
    DateTime? now,
  }) async {
    final max = BatchRunHistoryLimit.sanitize(limit);
    if (max <= 0) return;
    final at = now ?? DateTime.now();
    await db.into(db.batchRunHistoryRows).insert(
      BatchRunHistoryRowsCompanion.insert(
        id: 'history-${at.microsecondsSinceEpoch}',
        actionsJson: encodeBatchActions(actions),
        // Kept for an older build that reads only the target; the sink is what
        // this build restores.
        target: sinkId == BatchSink.shareId ? 'shareCopy' : 'batchResults',
        sinkId: Value(sinkId),
        fileCount: fileCount,
        createdAt: at.millisecondsSinceEpoch,
      ),
      mode: InsertMode.insertOrReplace,
    );
    await prune(max);
  }

  /// The recorded runs, newest first.
  Future<List<BatchRunHistoryEntry>> list({int limit = BatchRunHistoryLimit.defaultLimit}) async {
    final max = BatchRunHistoryLimit.sanitize(limit);
    if (max <= 0) return const [];
    final query = db.select(db.batchRunHistoryRows)
      ..orderBy([
        (t) => OrderingTerm.desc(t.createdAt),
        (t) => OrderingTerm.desc(t.id),
      ])
      ..limit(max);
    return (await query.get()).map(BatchRunHistoryEntry.fromRow).toList(growable: false);
  }

  /// Drops the oldest rows until at most [limit] remain.
  Future<void> prune(int limit) async {
    final max = BatchRunHistoryLimit.sanitize(limit);
    if (max <= 0) return;
    await db.customStatement(
      'DELETE FROM batch_run_history WHERE id NOT IN ('
      'SELECT id FROM batch_run_history ORDER BY createdAt DESC, id DESC LIMIT ?)',
      [max],
    );
  }

  Future<void> clear() => db.delete(db.batchRunHistoryRows).go();

  Future<int> count() async {
    final count = db.batchRunHistoryRows.id.count();
    final query = db.selectOnly(db.batchRunHistoryRows)..addColumns([count]);
    return (await query.getSingle()).read(count) ?? 0;
  }
}
