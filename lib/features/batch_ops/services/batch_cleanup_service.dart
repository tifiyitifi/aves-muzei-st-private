import 'package:aves/features/batch_ops/db/batch_result_store.dart';
import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_service.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/model/db/db.dart';
import 'package:aves/services/common/services.dart';
import 'package:collection/collection.dart';

/// Applies a sink's retention policy to the results it wrote.
///
/// Cleanup is a property of the container, not an action: a sink with no rule
/// only records (a record folder), and a sink with a rule records and prunes (a
/// temporary share folder). The service never deletes a source, and it only
/// touches a file whose row says it is a direct child of that sink's folder — a
/// result the user moved elsewhere, or a file another app created there, is left
/// alone.
class BatchCleanupService {
  final AppDatabaseProvider? provider;
  final BatchService native;
  final LocalMediaDb? db;

  const new({
    this.provider,
    this.native = const BatchService(),
    this.db,
  });

  AppDatabaseProvider get _provider => provider ?? getIt<AppDatabaseProvider>();
  LocalMediaDb get _localDb => db ?? localMediaDb;

  /// Deletes the results [sink] no longer keeps and returns how many.
  ///
  /// Only rows that still describe their file count: an applied, invalid or
  /// album row is history and never pushes a valid result out. A row is a
  /// candidate when it is older than the retention window OR older than the
  /// newest [BatchSink.capacity] valid rows. A row exactly at the cutoff is
  /// kept. A same-named replacement fails the size/time check and is marked
  /// invalid instead of deleted; a successful delete also marks the row
  /// invalid, so the history survives and the capacity is freed.
  Future<int> pruneSink(BatchSink sink, {DateTime? now}) async {
    if (sink.isNone || !sink.hasRetention) return 0;
    final directory = batchSinkService.directoryOf(sink);
    if (directory.isEmpty) return 0;

    var removed = 0;
    try {
      final store = BatchResultStore(await _provider.open());
      final rows = (await store.getBySink(sink.id)).where((row) => row.countsForCleanup).toList(growable: false);
      if (rows.isEmpty) return 0;

      final at = now ?? DateTime.now();
      final cutoff = sink.retentionDays > 0 ? at.subtract(Duration(days: sink.retentionDays)).millisecondsSinceEpoch : null;
      // Rows are oldest first, so the first `overflow` rows are the oldest.
      final overflow = sink.capacity > 0 && rows.length > sink.capacity ? rows.length - sink.capacity : 0;

      for (var index = 0; index < rows.length; index++) {
        final row = rows[index];
        final overAge = cutoff != null && row.createdAt.millisecondsSinceEpoch < cutoff;
        final overCapacity = index < overflow;
        if (!overAge && !overCapacity) continue;
        if (!ownsResult(row, directory)) {
          batchLog.w('marking a result outside its sink folder invalid: ${row.resultUri}');
          await store.markInvalid([row.id]);
          continue;
        }
        final entry = (await _localDb.loadEntriesByUris({row.resultUri})).firstOrNull;
        // An entry the scanner has not indexed yet counts as valid: a fresh
        // result must still be cleaned, and the row's own size/time check is
        // only possible once it is known.
        if (entry != null && !row.matchesFile(sizeBytes: entry.sizeBytes ?? 0, modifiedAt: entry.dateModifiedMillis ?? 0)) {
          batchLog.w('marking a replaced result invalid: ${row.resultUri}');
          await store.markInvalid([row.id]);
          continue;
        }
        if (!await native.deleteResult(row.resultUri)) {
          batchLog.w('failed to delete an expired result ${row.resultUri}');
          continue;
        }
        await store.markInvalid([row.id]);
        await _forgetLocalEntry(row.resultUri);
        removed++;
      }
    } catch (error, stack) {
      // Housekeeping must never block the run or the settings page it precedes.
      batchLog.w('failed to prune sink ${sink.id}', error, stack);
    }
    return removed;
  }

  /// Runs every sink's policy. The record-only sinks return zero immediately.
  Future<int> pruneAll({DateTime? now}) async {
    var removed = 0;
    try {
      final sinks = await batchSinkService.sinks();
      for (final sink in sinks) {
        if (!sink.hasRetention) continue;
        removed += await pruneSink(sink, now: now);
      }
    } catch (error, stack) {
      batchLog.w('failed to prune the batch sinks', error, stack);
    }
    return removed;
  }

  Future<int> countForSink(BatchSink sink) async {
    try {
      final store = BatchResultStore(await _provider.open());
      return (await store.getValidBySink(sink.id)).length;
    } catch (error, stack) {
      batchLog.w('failed to count sink ${sink.id}', error, stack);
      return 0;
    }
  }

  /// Invalid rows the sink keeps as history.
  Future<int> countInvalidForSink(BatchSink sink) async {
    try {
      final store = BatchResultStore(await _provider.open());
      return await store.countInvalidBySink(sink.id);
    } catch (error, stack) {
      batchLog.w('failed to count invalid rows of sink ${sink.id}', error, stack);
      return 0;
    }
  }

  /// Drops every invalid row of every sink. Files are already gone or foreign.
  Future<int> clearInvalid() async {
    try {
      final store = BatchResultStore(await _provider.open());
      return await store.clearInvalid();
    } catch (error, stack) {
      batchLog.w('failed to clear invalid batch results', error, stack);
      return 0;
    }
  }

  /// Total bytes the sink still records, for the settings page.
  Future<int> sizeForSink(BatchSink sink) async {
    try {
      final store = BatchResultStore(await _provider.open());
      final rows = await store.getValidBySink(sink.id);
      return rows.fold<int>(0, (total, row) => total + row.resultSizeBytes);
    } catch (error, stack) {
      batchLog.w('failed to size sink ${sink.id}', error, stack);
      return 0;
    }
  }

  /// Whether [row] is a direct child of the sink's absolute [directory].
  ///
  /// The direct-child rule keeps a nested user folder from being swept: a result
  /// moved one level down is no longer the sink's file, even if its path still
  /// starts with the folder.
  static bool ownsResult(BatchResult row, String directory) {
    if (row.resultPath.isEmpty || directory.isEmpty) return false;
    if (!BatchSinkService.isUnderDirectory(row.resultPath, directory)) return false;
    final normalizedPath = row.resultPath.replaceAll(r'\', '/');
    final normalizedDirectory = directory.replaceAll(r'\', '/');
    final prefixLength = normalizedDirectory.endsWith('/') ? normalizedDirectory.length : normalizedDirectory.length + 1;
    if (normalizedPath.length <= prefixLength) return false;
    return !normalizedPath.substring(prefixLength).contains('/');
  }

  Future<void> _forgetLocalEntry(String uri) async {
    try {
      final entries = await _localDb.loadEntriesByUris({uri});
      if (entries.isEmpty) return;
      await _localDb.removeIds({for (final entry in entries) entry.id});
    } catch (error, stack) {
      // The file is gone; a stale app row is repaired by the next scan.
      batchLog.w('failed to forget a deleted result $uri', error, stack);
    }
  }
}

const batchCleanupService = BatchCleanupService();
