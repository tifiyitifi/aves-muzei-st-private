import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Schema v22 -> v23: a preset gets a description and a serial.
///
/// Both columns are additive. Existing rows keep their name, chain and origin;
/// the description stays empty (the view falls back to the creation time) and a
/// user-created preset receives a serial in creation order. Seeded rows keep
/// serial `0`, so the first user preset is always `1`.
class MigrationV23 {
  /// Seed ids are frozen here on purpose: a migration must not follow a live
  /// constant that a later change could rename.
  static const Set<String> _seedIds = {
    'default',
    'default-share',
    'default-groupedWallpaper',
    'triage-1',
    'triage-2',
    'triage-3',
  };

  final AppDatabase db;

  new(this.db);

  Future<void> run(Migrator m) async {
    final columns = await _columns();
    if (columns.isEmpty) return;
    final hasSerial = columns.contains('serial');
    if (!columns.contains('description')) {
      await m.addColumn(db.batchProfileRows, db.batchProfileRows.description);
    }
    if (!hasSerial) {
      await m.addColumn(db.batchProfileRows, db.batchProfileRows.serial);
    }
    await _backfillSerials(alreadyHadSerial: hasSerial);
  }

  Future<Set<String>> _columns() async {
    final table = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'batch_profiles'").get();
    if (table.isEmpty) return const {};
    final info = await db.customSelect('PRAGMA table_info(batch_profiles)').get();
    return {for (final row in info) row.data['name'] as String};
  }

  /// A test that replays the migration chain on a v9 database creates the batch
  /// table with the current definition in v17, so the columns may already exist.
  /// Backfill only when the table is still unnumbered; a real v23 row keeps its
  /// serial even if the migration is replayed.
  Future<void> _backfillSerials({required bool alreadyHadSerial}) async {
    if (alreadyHadSerial) {
      final numbered = await db.customSelect('SELECT COUNT(*) AS count FROM batch_profiles WHERE serial > 0').getSingle();
      if ((numbered.data['count'] as int) > 0) return;
    }
    final rows = await db.customSelect('SELECT id FROM batch_profiles ORDER BY createdAt, id').get();
    var serial = 1;
    for (final row in rows) {
      final id = row.data['id'] as String;
      if (_seedIds.contains(id)) continue;
      await db.customStatement('UPDATE batch_profiles SET serial = ? WHERE id = ?', [serial++, id]);
    }
  }
}
