import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// Schema v25 -> v26 gives every output an identity: the four seeds, a `sinkId`
/// backfilled from the path/kind/target a row already carried, and the old share
/// retention folded into the share and wallpaper sinks.
void main() {
  setUpAll(ensureSqlite3Loaded);

  test('a v25 database gains the sinks and backfills every batch row', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('CREATE TABLE batch_results (id TEXT NOT NULL PRIMARY KEY, resultPath TEXT)');
          raw.execute('CREATE TABLE batch_profiles (id TEXT NOT NULL PRIMARY KEY, kind TEXT)');
          raw.execute('CREATE TABLE batch_run_history (id TEXT NOT NULL PRIMARY KEY, target TEXT)');
          raw.execute('CREATE TABLE appMeta (key TEXT NOT NULL PRIMARY KEY, value TEXT)');

          raw.execute("INSERT INTO batch_results (id, resultPath) VALUES ('share-row', '/storage/emulated/0/Pictures/aves_copied_to_share/a.jpg')");
          raw.execute("INSERT INTO batch_results (id, resultPath) VALUES ('results-row', '/storage/emulated/0/Pictures/aves_batch_results/b.jpg')");
          raw.execute("INSERT INTO batch_results (id, resultPath) VALUES ('other-row', '/storage/emulated/0/DCIM/c.jpg')");

          raw.execute("INSERT INTO batch_profiles (id, kind) VALUES ('p-share', 'share')");
          raw.execute("INSERT INTO batch_profiles (id, kind) VALUES ('p-wall', 'groupedWallpaper')");
          raw.execute("INSERT INTO batch_profiles (id, kind) VALUES ('p-batch', 'batch')");
          raw.execute("INSERT INTO batch_profiles (id, kind) VALUES ('p-triage', 'triage')");

          raw.execute("INSERT INTO batch_run_history (id, target) VALUES ('h-share', 'shareCopy')");
          raw.execute("INSERT INTO batch_run_history (id, target) VALUES ('h-batch', 'batchResults')");

          raw.execute("INSERT INTO appMeta (key, value) VALUES ('batch.shareRetentionDays', '1')");
          raw.execute('PRAGMA user_version = 25');
        },
      ),
    );
    addTearDown(db.close);

    // Force the connection open so the migration runs.
    await db.customSelect('SELECT 1').get();

    final version = (await db.customSelect('PRAGMA user_version').get()).single.data['user_version'];
    expect(version, 27);

    final sinks = {
      for (final row in await db.customSelect('SELECT id, retentionDays FROM batch_sinks').get()) row.data['id'] as String: row.data['retentionDays'] as int,
    };
    expect(sinks.keys, containsAll([BatchSink.resultsId, BatchSink.shareId, BatchSink.wallpaperId, BatchSink.noneId]));
    expect(sinks[BatchSink.shareId], 1);
    expect(sinks[BatchSink.wallpaperId], 1);

    Future<Map<String, String>> column(String table, String id, String column) async {
      final row = (await db.customSelect('SELECT id, sinkId, $column FROM $table WHERE id = ?', variables: [Variable.withString(id)]).get()).single;
      return {column: row.data[column] as String, 'sinkId': row.data['sinkId'] as String? ?? ''};
    }

    expect((await column('batch_results', 'share-row', 'resultPath'))['sinkId'], BatchSink.shareId);
    expect((await column('batch_results', 'results-row', 'resultPath'))['sinkId'], BatchSink.resultsId);
    expect((await column('batch_results', 'other-row', 'resultPath'))['sinkId'], '');

    expect((await column('batch_profiles', 'p-share', 'kind'))['sinkId'], BatchSink.shareId);
    expect((await column('batch_profiles', 'p-wall', 'kind'))['sinkId'], BatchSink.wallpaperId);
    expect((await column('batch_profiles', 'p-batch', 'kind'))['sinkId'], BatchSink.resultsId);
    expect((await column('batch_profiles', 'p-triage', 'kind'))['sinkId'], BatchSink.noneId);

    expect((await column('batch_run_history', 'h-share', 'target'))['sinkId'], BatchSink.shareId);
    expect((await column('batch_run_history', 'h-batch', 'target'))['sinkId'], BatchSink.resultsId);
  });
}
