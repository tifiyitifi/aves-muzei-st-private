import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// Schema v24 -> v25: the entry mime/rotation columns take upstream's names,
/// and the two stored dates gain a time zone offset.
void main() {
  setUpAll(ensureSqlite3Loaded);

  test('a v24 database upgrades to v25 renaming mime/rotation and adding the offsets', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          // Only the tables v25 touches are needed; the migration neither reads
          // nor validates the rest.
          raw.execute('CREATE TABLE entry (id INTEGER NOT NULL PRIMARY KEY, sourceMimeType TEXT, sourceRotationDegrees INTEGER)');
          raw.execute('CREATE TABLE dateTaken (id INTEGER NOT NULL PRIMARY KEY, dateMillis INTEGER)');
          raw.execute('CREATE TABLE metadata (id INTEGER NOT NULL PRIMARY KEY, dateMillis INTEGER, flags INTEGER)');
          raw.execute("INSERT INTO entry (id, sourceMimeType, sourceRotationDegrees) VALUES (1, 'image/heic', 90)");
          raw.execute('INSERT INTO dateTaken (id, dateMillis) VALUES (1, 1234)');
          raw.execute('INSERT INTO metadata (id, dateMillis, flags) VALUES (1, 1234, 0)');
          raw.execute('PRAGMA user_version = 24');
        },
      ),
    );
    addTearDown(db.close);

    // Force the connection open so the migration runs.
    await db.customSelect('SELECT 1').get();

    final version = (await db.customSelect('PRAGMA user_version').get()).single.data['user_version'];
    expect(version, 26);

    final entryColumns = (await db.customSelect('PRAGMA table_info(entry)').get()).map((r) => r.data['name']).toSet();
    expect(entryColumns, containsAll(<String>['mimeType', 'rotationDegrees']));
    expect(entryColumns, isNot(contains('sourceMimeType')));
    expect(entryColumns, isNot(contains('sourceRotationDegrees')));

    // The rename keeps the values.
    final entry = (await db.customSelect('SELECT mimeType, rotationDegrees FROM entry WHERE id = 1').get()).single.data;
    expect((entry['mimeType'], entry['rotationDegrees']), ('image/heic', 90));

    for (final table in <String>['dateTaken', 'metadata']) {
      final columns = (await db.customSelect('PRAGMA table_info($table)').get()).map((r) => r.data['name']).toSet();
      expect(columns, contains('timeZoneOffsetMinutes'), reason: 'table=$table');
    }
  });
}
