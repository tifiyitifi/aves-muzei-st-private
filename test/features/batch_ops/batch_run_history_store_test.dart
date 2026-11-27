import 'package:aves/features/batch_ops/db/batch_run_history_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_run_history.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// The run history is the auto-saved counterpart of a preset: a row per ad-hoc
/// normal run, newest first, pruned to the user's limit.
void main() {
  setUpAll(ensureSqlite3Loaded);

  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  BatchRunHistoryStore store() => BatchRunHistoryStore(db);

  test('only an ad-hoc normal batch run is recorded', () {
    expect(shouldRecordBatchRunHistory(target: BatchRunTarget.batchResults, fromSavedPreset: false), isTrue);
    expect(shouldRecordBatchRunHistory(target: BatchRunTarget.batchResults, fromSavedPreset: true), isFalse);
    expect(shouldRecordBatchRunHistory(target: BatchRunTarget.shareCopy, fromSavedPreset: false), isFalse);
    expect(shouldRecordBatchRunHistory(target: BatchRunTarget.shareCopy, fromSavedPreset: true), isFalse);
  });

  test('records a run and lists it newest first', () async {
    final first = DateTime(2026, 1, 1, 10);
    final second = DateTime(2026, 1, 1, 11);
    await store().record(actions: [BatchActions.refreshTime()], target: BatchRunTarget.batchResults, fileCount: 3, limit: 10, now: first);
    await store().record(actions: [BatchActions.copyName()], target: BatchRunTarget.batchResults, fileCount: 8, limit: 10, now: second);

    final rows = await store().list(limit: 10);

    expect(rows, hasLength(2));
    expect(rows.first.createdAt, second);
    expect(rows.first.fileCount, 8);
    expect(rows.first.actions.single.kind, BatchToolKind.copyName);
    expect(rows.last.createdAt, first);
  });

  test('prunes the oldest rows beyond the limit', () async {
    for (var i = 0; i < 5; i++) {
      await store().record(
        actions: [BatchActions.refreshTime()],
        target: BatchRunTarget.batchResults,
        fileCount: i,
        limit: 3,
        now: DateTime(2026, 1, 1, i),
      );
    }

    final rows = await store().list(limit: 10);

    expect(rows.map((row) => row.fileCount), [4, 3, 2]);
    expect(await store().count(), 3);
  });

  test('a zero limit turns recording off without deleting old rows', () async {
    await store().record(
      actions: [BatchActions.refreshTime()],
      target: BatchRunTarget.batchResults,
      fileCount: 1,
      limit: 10,
      now: DateTime(2026, 1, 1),
    );

    await store().record(
      actions: [BatchActions.copyName()],
      target: BatchRunTarget.batchResults,
      fileCount: 2,
      limit: 0,
      now: DateTime(2026, 1, 2),
    );

    final rows = await store().list(limit: 10);
    expect(rows, hasLength(1));
    expect(rows.single.fileCount, 1);
  });

  test('clear removes every row', () async {
    await store().record(
      actions: [BatchActions.refreshTime()],
      target: BatchRunTarget.batchResults,
      fileCount: 1,
      limit: BatchRunHistoryLimit.defaultLimit,
      now: DateTime(2026, 1, 1),
    );

    await store().clear();

    expect(await store().count(), 0);
  });
}
