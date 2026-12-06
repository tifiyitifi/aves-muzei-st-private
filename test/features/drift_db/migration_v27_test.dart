import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// Schema v26 -> v27 adds the result identity and cleanup validity: a row keeps
/// the file's modification time and output kind, and a file that no longer
/// matches is marked invalid instead of being deleted from the history.
void main() {
  setUpAll(ensureSqlite3Loaded);

  test('a v26 database gains the result identity columns with safe defaults', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE batch_results ('
            'id TEXT NOT NULL PRIMARY KEY, jobId TEXT NOT NULL, sourceUri TEXT NOT NULL, sourceName TEXT NOT NULL, '
            'resultUri TEXT NOT NULL, resultFileName TEXT NOT NULL, createdAt INTEGER NOT NULL)',
          );
          raw.execute(
            'INSERT INTO batch_results (id, jobId, sourceUri, sourceName, resultUri, resultFileName, createdAt) '
            "VALUES ('row-1', 'job', 'content://media/1', 'a.jpg', 'content://media/2', 'a.jpg', 1)",
          );
          raw.execute('PRAGMA user_version = 26');
        },
      ),
    );
    addTearDown(db.close);

    await db.customSelect('SELECT 1').get();

    final version = (await db.customSelect('PRAGMA user_version').get()).single.data['user_version'];
    expect(version, 27);

    final row = (await db.customSelect("SELECT valid, outputKind, resultModifiedAt FROM batch_results WHERE id = 'row-1'").get()).single;
    expect(row.data['valid'], 1);
    expect(row.data['outputKind'], 'sink');
    expect(row.data['resultModifiedAt'], 0);
  });

  test('an old database without batch_results still upgrades', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw.execute('PRAGMA user_version = 26'),
      ),
    );
    addTearDown(db.close);

    await db.customSelect('SELECT 1').get();

    final version = (await db.customSelect('PRAGMA user_version').get()).single.data['user_version'];
    expect(version, 27);
    // The guarded statements created nothing, so the table is still absent.
    final tables = await db.customSelect("SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'batch_results'").get();
    expect(tables, isEmpty);
    expect(await db.customSelect('SELECT 1').get(), isNotEmpty);
  });
}
