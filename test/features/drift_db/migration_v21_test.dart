import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// Schema v20 -> v21: a permanent group gains the temporary-session columns with
/// defaults that keep it permanent and non-transient.
void main() {
  setUpAll(ensureSqlite3Loaded);

  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(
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
            "VALUES ('gallery', 'gallery', 'group', 'gallery', 'My group', 0, 1, 1, 1)",
          );
          raw.execute('PRAGMA user_version = 20');
        },
      ),
    );
    addTearDown(db.close);
    // Force the connection open so the upgrade runs before the assertions.
    await db.customSelect('SELECT 1').get();
  });

  test('a v20 group gains the temporary columns as permanent defaults', () async {
    final columns = {for (final row in await db.customSelect('PRAGMA table_info(visible_ranges)').get()) row.read<String>('name')};
    expect(columns, containsAll(['expiresAt', 'transient', 'returnToGroupId']));

    final row = await db.customSelect("SELECT * FROM visible_ranges WHERE id = 'gallery'").getSingle();
    expect(row.read<int?>('expiresAt'), isNull);
    expect(row.read<int>('transient'), 0);
    expect(row.read<String?>('returnToGroupId'), isNull);

    final range = await VisibleRangeStore(db).loadRange(scope: VisibleRangeScope.gallery, ownerId: 'gallery');
    expect(range, isNotNull);
    expect(range!.name, 'My group');
    expect(range.isTemporary, isFalse);
    expect(range.locked, isTrue);
  });
}
