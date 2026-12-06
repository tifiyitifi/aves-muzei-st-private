import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Schema v26 -> v27: the result's identity and its cleanup validity.
///
/// Cleanup used to delete a row together with its file, so a moved-away result
/// simply disappeared from the history. A row now remembers the file's
/// modification time and whether it still matches: a same-named replacement is
/// marked invalid instead of deleted, and invalid rows no longer count toward
/// the sink's capacity. The output kind separates a sink result from an album
/// copy/move, which records but is never cleaned.
///
/// Every statement is guarded: an older fixture may lack the table, and a
/// retried upgrade may already have the column.
class MigrationV27 {
  final AppDatabase db;

  new(this.db);

  Future<void> run(Migrator m) async {
    await _addColumnIfMissing('batch_results', 'resultModifiedAt', 'INTEGER NOT NULL DEFAULT 0');
    await _addColumnIfMissing('batch_results', 'outputKind', "TEXT NOT NULL DEFAULT 'sink'");
    await _addColumnIfMissing('batch_results', 'valid', 'BOOLEAN NOT NULL DEFAULT 1');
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
}
