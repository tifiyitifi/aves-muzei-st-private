import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Schema v4 -> v5: adds the time zone offset to the two stored dates.
///
/// Upstream now keeps the offset beside `dateMillis` (`DateAndZone`) so a
/// custom date never depends on the device zone at read time. Rows written
/// before v5 keep a NULL offset, which is the "device zone applies" case.
class MigrationV5 {
  final AppDatabase db;

  new(this.db);

  Future<void> run(Migrator m) async {
    // Upstream unified the source/catalogued mime and rotation into the entry
    // model, so the physical columns follow the same names. Older drift
    // databases created by this fork still carry the `source*` names; fresh
    // ones (and the migration tests, which build the current schema) already
    // have the new ones, so rename only when needed.
    final columns = (await db.customSelect('PRAGMA table_info(entry)').get()).map((row) => row.data['name']).toSet();
    if (columns.contains('sourceMimeType') && !columns.contains('mimeType')) {
      await db.customStatement('ALTER TABLE entry RENAME COLUMN sourceMimeType TO mimeType');
    }
    if (columns.contains('sourceRotationDegrees') && !columns.contains('rotationDegrees')) {
      await db.customStatement('ALTER TABLE entry RENAME COLUMN sourceRotationDegrees TO rotationDegrees');
    }
    await m.addColumn(db.dateTakenTable, db.dateTakenTable.timeZoneOffsetMinutes);
    await m.addColumn(db.metadataTable, db.metadataTable.timeZoneOffsetMinutes);
  }
}
