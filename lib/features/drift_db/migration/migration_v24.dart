import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Schema v23 -> v24: a visible-range group can be disabled without losing it.
///
/// The column is additive and defaults to `1`, so every group written by an
/// older build stays visible and applied after the upgrade. A disabled group is
/// hidden from the browsing page and the save targets, not deleted.
class MigrationV24 {
  final AppDatabase db;

  new(this.db);

  Future<void> run(Migrator m) async {
    final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'visible_ranges'").get();
    if (tables.isEmpty) return; // A chain from before the feature: onCreate builds it.

    await _addColumnIfMissing('enabled', 'INTEGER NOT NULL DEFAULT 1');
  }

  Future<void> _addColumnIfMissing(String column, String definition) async {
    final columns = await db.customSelect('PRAGMA table_info(visible_ranges)').get();
    if (columns.any((row) => row.read<String>('name') == column)) return;
    await db.customStatement('ALTER TABLE visible_ranges ADD COLUMN $column $definition');
  }
}
