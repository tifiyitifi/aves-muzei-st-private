import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Owns the `batch_results` table.
///
/// The store only knows rows: which file a row points at, which source it came
/// from, and whether it is still waiting for a decision. File operations belong
/// to `BatchResultsService`, so a row can be inspected without touching storage.
class BatchResultStore {
  final AppDatabase db;

  new(this.db);

  Future<List<BatchResult>> getResults() async {
    final query = db.select(db.batchResultRows)..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return _mapRows(await query.get());
  }

  /// Rows that still describe their file, newest first, for the action surfaces.
  Future<List<BatchResult>> getValidResults() async {
    final query = db.select(db.batchResultRows)
      ..where((t) => t.valid.equals(true))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return _mapRows(await query.get());
  }

  Future<List<BatchResult>> getPending() async {
    final query = db.select(db.batchResultRows)
      ..where((t) => t.status.equals(BatchResultStatus.pending.name) & t.valid.equals(true))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return _mapRows(await query.get());
  }

  /// Older pending results of [sourceUri], newest first, excluding [exceptId].
  ///
  /// Used by the replace-previous mode to decide what the new result supersedes.
  /// A [sinkId] scopes the lookup to one output container, so a batch run never
  /// parks a share copy of the same source (and the reverse).
  Future<List<BatchResult>> getPendingBySource(String sourceUri, {String? exceptId, String? sinkId}) async {
    final query = db.select(db.batchResultRows)
      ..where((t) {
        var base = t.sourceUri.equals(sourceUri) & t.status.equals(BatchResultStatus.pending.name);
        if (sinkId != null) base = base & t.sinkId.equals(sinkId);
        return exceptId == null ? base : base & t.id.equals(exceptId).not();
      })
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return _mapRows(await query.get());
  }

  /// Every recorded result of one sink, oldest first.
  ///
  /// Cleanup walks this order so the capacity rule drops the oldest first.
  Future<List<BatchResult>> getBySink(String sinkId) async {
    final query = db.select(db.batchResultRows)
      ..where((t) => t.sinkId.equals(sinkId))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)]);
    return _mapRows(await query.get());
  }

  Future<int> countBySink(String sinkId) async {
    final count = db.batchResultRows.id.count();
    final query = db.selectOnly(db.batchResultRows)
      ..addColumns([count])
      ..where(db.batchResultRows.sinkId.equals(sinkId));
    return (await query.getSingle()).read(count) ?? 0;
  }

  /// Rows of one sink that still describe their file and still count.
  Future<List<BatchResult>> getValidBySink(String sinkId) async {
    final query = db.select(db.batchResultRows)
      ..where((t) => t.sinkId.equals(sinkId) & t.valid.equals(true) & t.status.equals(BatchResultStatus.pending.name))
      ..orderBy([(t) => OrderingTerm.asc(t.createdAt), (t) => OrderingTerm.asc(t.id)]);
    return _mapRows(await query.get());
  }

  /// Invalid rows of one sink, newest first, for the history view.
  Future<List<BatchResult>> getInvalidBySink(String sinkId) async {
    final query = db.select(db.batchResultRows)
      ..where((t) => t.sinkId.equals(sinkId) & t.valid.equals(false))
      ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]);
    return _mapRows(await query.get());
  }

  Future<int> countInvalidBySink(String sinkId) async {
    final count = db.batchResultRows.id.count();
    final query = db.selectOnly(db.batchResultRows)
      ..addColumns([count])
      ..where(db.batchResultRows.sinkId.equals(sinkId) & db.batchResultRows.valid.equals(false));
    return (await query.getSingle()).read(count) ?? 0;
  }

  /// Marks rows as no longer describing their file, keeping them as history.
  Future<void> markInvalid(Iterable<String> ids) async {
    final list = ids.toList(growable: false);
    if (list.isEmpty) return;
    await (db.update(db.batchResultRows)..where((t) => t.id.isIn(list))).write(const BatchResultRowsCompanion(valid: Value(false)));
  }

  /// Removes every invalid row; the files are already gone or foreign.
  Future<int> clearInvalid() async {
    final deleted = await (db.delete(db.batchResultRows)..where((t) => t.valid.equals(false))).go();
    return deleted;
  }

  Future<void> insertResult(BatchResult result) async {
    await db.into(db.batchResultRows).insert(
      BatchResultRowsCompanion.insert(
        id: result.id,
        jobId: result.jobId,
        sourceEntryId: Value(result.sourceEntryId),
        sourceUri: result.sourceUri,
        sourcePath: Value(result.sourcePath),
        sourceDirectory: Value(result.sourceDirectory),
        sourceName: result.sourceName,
        resultUri: result.resultUri,
        resultPath: Value(result.resultPath),
        resultFileName: result.resultFileName,
        resultMimeType: Value(result.resultMimeType),
        resultSizeBytes: Value(result.resultSizeBytes),
        resultModifiedAt: Value(result.resultModifiedAt),
        outputKind: Value(result.outputKind.name),
        valid: Value(result.valid),
        actionsJson: Value(result.actionsJson),
        createdAt: result.createdAt.millisecondsSinceEpoch,
        status: Value(result.status.name),
        sinkId: Value(result.sinkId),
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  /// Rewrites where a result lives after a rename or move changed its uri.
  Future<void> updateResultLocation(
    String id, {
    required String uri,
    required String path,
    required String fileName,
    required String mimeType,
    required int sizeBytes,
    int? modifiedAt,
  }) async {
    await (db.update(db.batchResultRows)..where((t) => t.id.equals(id))).write(
      BatchResultRowsCompanion(
        resultUri: Value(uri),
        resultPath: Value(path),
        resultFileName: Value(fileName),
        resultMimeType: Value(mimeType),
        resultSizeBytes: Value(sizeBytes),
        resultModifiedAt: modifiedAt == null ? const Value.absent() : Value(modifiedAt),
      ),
    );
  }

  Future<void> deleteResults(Iterable<String> ids) async {
    final list = ids.toList(growable: false);
    if (list.isEmpty) return;
    await (db.delete(db.batchResultRows)..where((t) => t.id.isIn(list))).go();
  }

  List<BatchResult> _mapRows(List<BatchResultRow> rows) => rows.map(BatchResult.fromRow).toList(growable: false);
}
