import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// Schema v22 -> v23 adds a preset description and serial.
///
/// The migration is additive; user-created presets get a serial in creation
/// order, while the seeded rows keep `0` so the first user preset is `1`.
void main() {
  setUpAll(ensureSqlite3Loaded);

  test('a v22 database upgrades to v23 with the preset columns and serials', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('PRAGMA user_version = 22');
          raw.execute('''
            CREATE TABLE batch_profiles (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              actionsJson TEXT NOT NULL DEFAULT '[]',
              kind TEXT NOT NULL DEFAULT 'batch',
              sortOrder INTEGER NOT NULL DEFAULT 0,
              isActive INTEGER NOT NULL DEFAULT 0,
              createdAt INTEGER NOT NULL,
              updatedAt INTEGER NOT NULL
            )
          ''');
          raw.execute("INSERT INTO batch_profiles VALUES ('default', '', '[]', 'batch', 0, 1, 100, 100)");
          raw.execute("INSERT INTO batch_profiles VALUES ('triage-1', '1', '[]', 'triage', 1, 0, 150, 150)");
          raw.execute("INSERT INTO batch_profiles VALUES ('preset-a', 'A', '[]', 'batch', 2, 0, 200, 200)");
          raw.execute("INSERT INTO batch_profiles VALUES ('preset-b', 'B', '[]', 'share', 3, 0, 300, 300)");
        },
      ),
    );
    addTearDown(db.close);

    await db.customSelect('SELECT 1').get();

    final version = (await db.customSelect('PRAGMA user_version').get()).single.data['user_version'];
    expect(version, db.schemaVersion);

    final columns = await db.customSelect('PRAGMA table_info(batch_profiles)').get();
    final names = {for (final row in columns) row.data['name'] as String};
    expect(names, containsAll(['description', 'serial']));

    final rows = {
      for (final row in await db.customSelect('SELECT id, description, serial FROM batch_profiles ORDER BY createdAt').get())
        row.data['id'] as String: row.data,
    };
    expect(rows['default']!['serial'], 0);
    expect(rows['triage-1']!['serial'], 0);
    expect(rows['preset-a']!['serial'], 1);
    expect(rows['preset-b']!['serial'], 2);
    expect(rows.values.every((row) => row['description'] == ''), isTrue);
  });

  test('a replayed chain that already has the columns does not add them twice', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute('PRAGMA user_version = 22');
          raw.execute('''
            CREATE TABLE batch_profiles (
              id TEXT NOT NULL PRIMARY KEY,
              name TEXT NOT NULL,
              description TEXT NOT NULL DEFAULT '',
              serial INTEGER NOT NULL DEFAULT 0,
              actionsJson TEXT NOT NULL DEFAULT '[]',
              kind TEXT NOT NULL DEFAULT 'batch',
              sortOrder INTEGER NOT NULL DEFAULT 0,
              isActive INTEGER NOT NULL DEFAULT 0,
              createdAt INTEGER NOT NULL,
              updatedAt INTEGER NOT NULL
            )
          ''');
          raw.execute("INSERT INTO batch_profiles VALUES ('default', '', '', 0, '[]', 'batch', 0, 1, 100, 100)");
          raw.execute("INSERT INTO batch_profiles VALUES ('preset-a', 'A', '', 0, '[]', 'batch', 1, 0, 200, 200)");
        },
      ),
    );
    addTearDown(db.close);

    await db.customSelect('SELECT 1').get();

    final serial = (await db.customSelect("SELECT serial FROM batch_profiles WHERE id = 'preset-a'").getSingle()).data['serial'];
    expect(serial, 1);
  });

  test('a fresh database has the same batch columns', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();

    expect(db.schemaVersion, greaterThanOrEqualTo(23));
    final columns = await db.customSelect('PRAGMA table_info(batch_profiles)').get();
    final names = {for (final row in columns) row.data['name'] as String};
    expect(names, containsAll(['description', 'serial']));
  });
}
