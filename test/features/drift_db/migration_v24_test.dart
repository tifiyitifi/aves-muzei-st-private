import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// Schema v23 -> v24: a group gains the enabled flag without becoming hidden.
void main() {
  setUpAll(ensureSqlite3Loaded);

  AppDatabase upgrade() {
    return AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE visible_ranges ('
            'id TEXT NOT NULL PRIMARY KEY, '
            'scope TEXT NOT NULL, '
            'kind TEXT NOT NULL, '
            'ownerId TEXT NOT NULL, '
            "name TEXT NOT NULL DEFAULT '', "
            'position INTEGER NOT NULL DEFAULT 0, '
            "baseName TEXT NOT NULL DEFAULT '', "
            "basePresetId TEXT NOT NULL DEFAULT '', "
            "baseFilters TEXT NOT NULL DEFAULT '[]', "
            'baseActive INTEGER NOT NULL DEFAULT 1, '
            'baseSurfaces INTEGER NOT NULL DEFAULT 0, '
            "orderMode TEXT NOT NULL DEFAULT 'intersectFirst', "
            'locked INTEGER NOT NULL DEFAULT 0, '
            'permissions TEXT, '
            'expiresAt INTEGER, '
            'transient INTEGER NOT NULL DEFAULT 0, '
            'returnToGroupId TEXT, '
            'createdAt INTEGER NOT NULL, '
            'updatedAt INTEGER NOT NULL)',
          );
          raw.execute(
            'CREATE TABLE visible_range_rules ('
            'id TEXT NOT NULL PRIMARY KEY, '
            'rangeId TEXT NOT NULL, '
            'kind TEXT NOT NULL, '
            'position INTEGER NOT NULL DEFAULT 0, '
            "label TEXT NOT NULL DEFAULT '', "
            "description TEXT NOT NULL DEFAULT '', "
            "filters TEXT NOT NULL DEFAULT '[]', "
            'active INTEGER NOT NULL DEFAULT 1, '
            'surfaces INTEGER NOT NULL DEFAULT 0)',
          );
          raw.execute(
            'INSERT INTO visible_ranges (id, scope, kind, ownerId, name, position, locked, createdAt, updatedAt) '
            "VALUES ('gallery', 'gallery', 'group', 'gallery', 'My group', 0, 0, 1, 1)",
          );
          raw.execute('PRAGMA user_version = 23');
        },
      ),
    );
  }

  test('a v23 group gains the enabled flag as true', () async {
    final db = upgrade();
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();

    final columns = {for (final row in await db.customSelect('PRAGMA table_info(visible_ranges)').get()) row.read<String>('name')};
    expect(columns, contains('enabled'));

    final row = await db.customSelect("SELECT * FROM visible_ranges WHERE id = 'gallery'").getSingle();
    expect(row.read<int>('enabled'), 1);

    final range = await VisibleRangeStore(db).loadRange(scope: VisibleRangeScope.gallery, ownerId: 'gallery');
    expect(range, isNotNull);
    expect(range!.enabled, isTrue);
  });

  test('replaying the migration on an already-enabled table does not add the column twice', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) {
          raw.execute(
            'CREATE TABLE visible_ranges ('
            'id TEXT NOT NULL PRIMARY KEY, '
            'scope TEXT NOT NULL, '
            'kind TEXT NOT NULL, '
            'ownerId TEXT NOT NULL, '
            "name TEXT NOT NULL DEFAULT '', "
            'position INTEGER NOT NULL DEFAULT 0, '
            "orderMode TEXT NOT NULL DEFAULT 'intersectFirst', "
            'enabled INTEGER NOT NULL DEFAULT 1, '
            'locked INTEGER NOT NULL DEFAULT 0, '
            'createdAt INTEGER NOT NULL, '
            'updatedAt INTEGER NOT NULL)',
          );
          raw.execute('PRAGMA user_version = 23');
        },
      ),
    );
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    final columns = await db.customSelect('PRAGMA table_info(visible_ranges)').get();
    expect(columns.where((row) => row.read<String>('name') == 'enabled'), hasLength(1));
  });
}
