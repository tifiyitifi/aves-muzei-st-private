import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// Schema v21 -> v22 adds the batch run history.
///
/// The table is additive: an existing install keeps its results and profiles and
/// only gains the list an ad-hoc run can be recovered from.
void main() {
  setUpAll(ensureSqlite3Loaded);

  test('a v21 database upgrades to v22 with the run history table and index', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('PRAGMA user_version = 21');
        },
      ),
    );
    addTearDown(db.close);

    await db.customSelect('SELECT 1').get();

    final version = (await db.customSelect('PRAGMA user_version').get()).single.data['user_version'];
    expect(version, db.schemaVersion);

    final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table'").get();
    final tableNames = {for (final row in tables) row.data['name'] as String};
    expect(tableNames, contains('batch_run_history'));

    final indexes = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'index'").get();
    final indexNames = {for (final row in indexes) row.data['name'] as String};
    expect(indexNames, contains('idx_batch_run_history_created_at'));
  });

  test('a fresh v22 database has the same table and index', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();

    final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table'").get();
    final tableNames = {for (final row in tables) row.data['name'] as String};
    expect(tableNames, contains('batch_run_history'));

    final indexes = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'index'").get();
    final indexNames = {for (final row in indexes) row.data['name'] as String};
    expect(indexNames, contains('idx_batch_run_history_created_at'));
  });
}
