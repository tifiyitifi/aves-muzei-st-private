import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Schema v25 -> v26: named output sinks, per-sink cleanup and output time.
///
/// A run used to write either to the results folder or to the share folder, and
/// the folder path was the only fact distinguishing them. The sinks table makes
/// the output container an identity, so cleanup, the search assist and the
/// results page can scope a result by `sinkId` instead of by path. The backfill
/// keeps every existing row where it was: share results become `share`, results
/// rows become `results`, and a profile keeps the sink its entry point implied.
///
/// The old share retention setting is folded into the share and wallpaper sinks
/// once; the setting itself stays readable for one release as a fallback.
class MigrationV26 {
  final AppDatabase db;

  new(this.db);

  Future<void> run(Migrator m) async {
    if (!await _tableExists('batch_sinks')) {
      await m.createTable(db.batchSinkRows);
    }

    await _addColumnIfMissing('batch_results', 'sinkId', "TEXT NOT NULL DEFAULT ''");
    await _addColumnIfMissing('batch_profiles', 'sinkId', "TEXT NOT NULL DEFAULT 'results'");
    await _addColumnIfMissing('batch_run_history', 'sinkId', "TEXT NOT NULL DEFAULT 'results'");

    await _seedSinks();
    await _backfill();
    await _migrateShareRetention();

    await createNewIndexes(db);
  }

  /// Inserts the four seeds without overwriting a row.
  ///
  /// A fresh install runs `onCreate` instead of this migration, so the same
  /// seeding has to be callable from there; a retried upgrade must stay safe.
  static Future<void> seedSinks(AppDatabase db) async {
    for (final sink in BatchSink.seeds()) {
      await db.into(db.batchSinkRows).insert(
        BatchSinkRowsCompanion.insert(
          id: sink.id,
          name: Value(sink.name),
          relativePath: Value(sink.relativePath),
          namePattern: Value(sink.namePattern),
          retentionDays: Value(sink.retentionDays),
          capacity: Value(sink.capacity),
          outputTime: Value(sink.outputTime.name),
          builtIn: Value(sink.builtIn),
          createdAt: sink.createdAt.millisecondsSinceEpoch,
          updatedAt: sink.updatedAt.millisecondsSinceEpoch,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    }
  }

  Future<void> _seedSinks() => seedSinks(db);

  Future<void> _backfill() async {
    // Results: the absolute path the writer recorded is enough to place a row.
    // Both roots are compared lowercased and with a separator on each side, so
    // a source folder whose name merely starts the same is not matched.
    if (await _tableExists('batch_results')) {
      await db.customStatement(
        "UPDATE batch_results SET sinkId = ? WHERE sinkId = '' AND instr(lower(resultPath), ?) > 0",
        [BatchSink.shareId, '/pictures/aves_copied_to_share/'],
      );
      await db.customStatement(
        "UPDATE batch_results SET sinkId = ? WHERE sinkId = '' AND instr(lower(resultPath), ?) > 0",
        [BatchSink.resultsId, '/pictures/aves_batch_results/'],
      );
    }

    // Profiles: the kind that seeded a row used to imply its folder.
    if (await _tableExists('batch_profiles')) {
      await db.customStatement(
        'UPDATE batch_profiles SET sinkId = CASE kind '
        "WHEN 'share' THEN ? "
        "WHEN 'groupedWallpaper' THEN ? "
        "WHEN 'triage' THEN ? "
        'ELSE ? END',
        [BatchSink.shareId, BatchSink.wallpaperId, BatchSink.noneId, BatchSink.resultsId],
      );
    }

    // History: only the two old targets were ever recorded.
    if (await _tableExists('batch_run_history')) {
      await db.customStatement(
        "UPDATE batch_run_history SET sinkId = CASE target WHEN 'shareCopy' THEN ? ELSE ? END",
        [BatchSink.shareId, BatchSink.resultsId],
      );
    }
  }

  /// Carries the one shared retention choice over to both share sinks.
  ///
  /// The old setting tuned the one folder both shortcuts wrote to, so applying it
  /// to each sink keeps the observable cleanup unchanged. The value is written
  /// with a direct SQL update: `BatchSettings` reads `appMeta` and cannot be
  /// constructed inside a migration.
  Future<void> _migrateShareRetention() async {
    if (!await _tableExists('appMeta')) return;
    final rows = await db.customSelect(
      'SELECT value FROM appMeta WHERE key = ?',
      variables: [Variable.withString('batch.shareRetentionDays')],
    ).get();
    if (rows.isEmpty) return;
    final days = int.tryParse(rows.first.data['value'] as String? ?? '');
    if (days == null || !BatchSink.retentionDayOptions.contains(days)) return;
    for (final id in [BatchSink.shareId, BatchSink.wallpaperId]) {
      await db.customStatement(
        'UPDATE batch_sinks SET retentionDays = ? WHERE id = ?',
        [days, id],
      );
    }
  }

  Future<void> _addColumnIfMissing(String table, String column, String definition) async {
    if (!await _tableExists(table)) return;
    final columns = await db.customSelect('PRAGMA table_info($table)').get();
    if (columns.any((row) => row.read<String>('name') == column)) return;
    await db.customStatement('ALTER TABLE $table ADD COLUMN $column $definition');
  }

  Future<bool> _tableExists(String table) async {
    final rows = await db.customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?",
      variables: [Variable.withString(table)],
    ).get();
    return rows.isNotEmpty;
  }

  static Future<void> createNewIndexes(AppDatabase db) async {
    final rows = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'batch_results'").get();
    if (rows.isEmpty) return;
    await db.customStatement('CREATE INDEX IF NOT EXISTS idx_batch_results_sink ON batch_results (sinkId)');
  }
}
