import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/entries/entry_store.dart';
import 'package:drift/drift.dart';

/// Schema v3 -> v4: adds the stack index columns to `entry`.
///
/// `baseName` is the file name without its extension, which SQLite cannot derive
/// from `path` (no reverse `instr`); `stackKey` is the burst group key; and
/// `stackTileId` points the members of a stack at the row that shows, so the
/// paged view hides them without a per-row group lookup.
class MigrationV4 {
  final AppDatabase db;

  new(this.db);

  static const List<String> _indexes = [
    'CREATE INDEX IF NOT EXISTS idx_entry_stackKey ON entry(stackKey)',
    'CREATE INDEX IF NOT EXISTS idx_entry_directory_baseName ON entry(directory, baseName)',
    // The tile id is mostly NULL; the index is what makes both the "does this
    // library have stacks" probe and the member lookup cheap.
    'CREATE INDEX IF NOT EXISTS idx_entry_stackTileId ON entry(stackTileId)',
  ];

  /// Creates the v4 indexes on a fresh database (called from `onCreate`).
  static Future<void> createNewIndexes(AppDatabase db) async {
    for (final statement in _indexes) {
      await db.customStatement(statement);
    }
  }

  Future<void> run(Migrator m) async {
    await m.addColumn(db.entriesTable, db.entriesTable.baseName);
    await m.addColumn(db.entriesTable, db.entriesTable.stackKey);
    await m.addColumn(db.entriesTable, db.entriesTable.stackTileId);
    // The backfill also settles every group once, because a tile is a
    // group-level decision.
    await EntryStore(db).backfillStackIndex();
    await createNewIndexes(db);
  }
}
