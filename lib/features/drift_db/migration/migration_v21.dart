import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Schema v20 -> v21: temporary visibility on a gallery group.
///
/// A group may now expire, may have been created only for that session, and may
/// point back at the group browsing returns to. The columns are additive, so a
/// row written by v20 reads as a permanent, non-transient group.
class MigrationV21 {
  final AppDatabase db;

  new(this.db);

  Future<void> run(Migrator m) async {
    final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'visible_ranges'").get();
    if (tables.isEmpty) return; // A chain from before the feature: onCreate builds it.

    await _addColumnIfMissing('expiresAt', 'INTEGER');
    await _addColumnIfMissing('transient', 'INTEGER NOT NULL DEFAULT 0');
    await _addColumnIfMissing('returnToGroupId', 'TEXT');
  }

  Future<void> _addColumnIfMissing(String column, String definition) async {
    final columns = await db.customSelect('PRAGMA table_info(visible_ranges)').get();
    if (columns.any((row) => row.read<String>('name') == column)) return;
    await db.customStatement('ALTER TABLE visible_ranges ADD COLUMN $column $definition');
  }
}
