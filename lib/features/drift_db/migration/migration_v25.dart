import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Schema v24 -> v25: adopts upstream's unified entry mime/rotation names and
/// stores the date zone offset.
///
/// The fork's v24 databases carry `sourceMimeType`/`sourceRotationDegrees` (the
/// pre-upstream-merge model) and no `timeZoneOffsetMinutes`; upstream unified
/// the first two into the entry and added the offset columns. The renames and
/// adds are guarded, so a database that already went through muzei's own v5
/// (before the two lines were merged) upgrades cleanly too.
class MigrationV25 {
  final AppDatabase db;

  new(this.db);

  Future<void> run(Migrator m) async {
    final entryColumns = await _columns('entry');
    if (entryColumns.contains('sourceMimeType') && !entryColumns.contains('mimeType')) {
      await db.customStatement('ALTER TABLE entry RENAME COLUMN sourceMimeType TO mimeType');
    }
    if (entryColumns.contains('sourceRotationDegrees') && !entryColumns.contains('rotationDegrees')) {
      await db.customStatement('ALTER TABLE entry RENAME COLUMN sourceRotationDegrees TO rotationDegrees');
    }
    if (await _tableExists('dateTaken') && !(await _columns('dateTaken')).contains('timeZoneOffsetMinutes')) {
      await m.addColumn(db.dateTakenTable, db.dateTakenTable.timeZoneOffsetMinutes);
    }
    if (await _tableExists('metadata') && !(await _columns('metadata')).contains('timeZoneOffsetMinutes')) {
      await m.addColumn(db.metadataTable, db.metadataTable.timeZoneOffsetMinutes);
    }
  }

  Future<bool> _tableExists(String table) async {
    final rows = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name = ?", variables: [Variable.withString(table)]).get();
    return rows.isNotEmpty;
  }

  Future<Set<String>> _columns(String table) async {
    final rows = await db.customSelect('PRAGMA table_info($table)').get();
    return {for (final row in rows) row.data['name'] as String};
  }
}
