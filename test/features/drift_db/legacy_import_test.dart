import 'dart:io';

import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_store.dart';
import 'package:aves/features/drift_db/migration/legacy_import.dart';
import 'package:aves/features/drift_db/migration/legacy_import_progress.dart';
import 'package:aves/features/drift_db/migration/legacy_import_state_store.dart';
import 'package:aves/features/logging/log.dart';
import 'package:aves/features/logging/log_keys.dart';
import 'package:aves/model/db/db_sqflite_schema.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/ref/bursts.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../common.dart';
import '../../helpers/sqlite3_loader.dart';

void main() {
  setUpAll(() async {
    // The import now backfills the stack index, which reads the burst settings;
    // the shared services also force the POSIX path context the app uses.
    await setUpAllServices();
    ensureSqlite3Loaded();
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  tearDownAll(tearDownAllServices);

  late Directory tempDir;
  late String legacyPath;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('aves_drift_import_test');
    legacyPath = p.join(tempDir.path, LegacyImport.legacyDbFileName);
  });

  tearDown(() async {
    if (tempDir.existsSync()) await tempDir.delete(recursive: true);
  });

  Future<void> seedLegacy({int entryCount = 1, int coverCount = 1, int dynamicAlbumCount = 1, int vaultCount = 1}) async {
    final legacy = await databaseFactory.openDatabase(
      legacyPath,
      options: OpenDatabaseOptions(
        version: 16,
        onCreate: (db, version) async {
          await SqfliteLocalMediaDbSchema.createLatestVersion(db);
          // Simulate the v16 physical shape the importer targets: the entry
          // columns renamed upstream, and the metadata columns it merges from.
          await db.execute('ALTER TABLE entry RENAME COLUMN mimeType TO sourceMimeType');
          await db.execute('ALTER TABLE entry RENAME COLUMN rotationDegrees TO sourceRotationDegrees');
          await db.execute('ALTER TABLE metadata ADD COLUMN mimeType TEXT');
          await db.execute('ALTER TABLE metadata ADD COLUMN rotationDegrees INTEGER');
        },
      ),
    );
    final filterJson = StoredAlbumFilter('/album', null).toJsonString();
    for (var id = 1; id <= entryCount; id++) {
      await legacy.insert('entry', {
        'id': id,
        'contentId': 100 + id,
        'uri': 'content://$id',
        'path': '/album/$id.jpg',
        'sourceMimeType': 'image/jpeg',
        'width': 10,
        'height': 20,
        'sourceRotationDegrees': 0,
        'sizeBytes': 5,
        'title': 'title$id',
        'dateAddedSecs': 1,
        'dateModifiedMillis': 2,
        'sourceDateTakenMillis': 3,
        'durationMillis': 0,
        'trashed': 0,
        'origin': 0,
      });
    }
    await legacy.insert('favourites', {'id': 1});
    await legacy.insert('metadata', {'id': 1, 'mimeType': 'image/heic', 'dateMillis': 3, 'flags': 0, 'rotationDegrees': 90, 'rating': 4});
    await legacy.insert('dateTaken', {'id': 1, 'dateMillis': 3});
    for (var i = 0; i < coverCount; i++) {
      await legacy.insert('covers', {'filter': StoredAlbumFilter('/cover$i', null).toJsonString(), 'entryId': i + 1, 'packageName': null, 'color': null});
    }
    for (var i = 0; i < dynamicAlbumCount; i++) {
      await legacy.insert('dynamicAlbums', {'name': 'dyn$i', 'filter': filterJson});
    }
    for (var i = 0; i < vaultCount; i++) {
      await legacy.insert('vaults', {'name': 'v$i', 'autoLock': 1, 'useBin': 0, 'lockType': 'system'});
    }
    await legacy.insert('trash', {'id': 1, 'path': '/trash/1', 'dateMillis': 9});
    await legacy.insert('videoPlayback', {'id': 1, 'resumeTimeMillis': 42});
    await legacy.insert('debug', {'message': 'log'});
    await legacy.close();
  }

  Future<int> count(AppDatabase db, String table) async {
    final rows = await db.customSelect('SELECT COUNT(*) AS c FROM $table').get();
    return rows.first.data['c'] as int? ?? 0;
  }

  Future<LegacyImportStatus> status(AppDatabase db) => LegacyImportStateStore(AppMetaStore(db)).read().then((s) => s.status);

  test('imports every legacy table, keeps a backup, and is idempotent', () async {
    await seedLegacy();

    final db = AppDatabase(NativeDatabase.memory());
    await LegacyImport(db, AppMetaStore(db)).runIfNeeded(legacyPath: legacyPath);

    for (final table in <String>['entry', 'favourites', 'metadata', 'dateTaken', 'covers', 'dynamicAlbums', 'vaults', 'trash', 'videoPlayback', 'debug']) {
      expect(await count(db, table), 1, reason: 'table=$table');
    }
    expect(await status(db), LegacyImportStatus.done);

    // v16 entry columns are renamed on copy, and the metadata mime/rotation win.
    final imported = (await db.customSelect('SELECT mimeType, rotationDegrees FROM entry WHERE id = 1').get()).single.data;
    expect(imported['mimeType'], 'image/heic');
    expect(imported['rotationDegrees'], 90);

    // legacy file renamed to the rollback backup, not deleted
    expect(File(legacyPath).existsSync(), isFalse);
    expect(File(p.join(tempDir.path, LegacyImport.importedBackupFileName)).existsSync(), isTrue);

    // second run is a no-op
    await LegacyImport(db, AppMetaStore(db)).runIfNeeded(legacyPath: legacyPath);
    expect(await count(db, 'entry'), 1);

    await db.close();
  });

  test('fresh install without a legacy file just marks the import done', () async {
    final db = AppDatabase(NativeDatabase.memory());
    await LegacyImport(db, AppMetaStore(db)).runIfNeeded(legacyPath: legacyPath);

    expect(await status(db), LegacyImportStatus.done);
    expect(await count(db, 'entry'), 0);

    await db.close();
  });

  test('resumes from the last committed chunk after an interruption', () async {
    await seedLegacy(entryCount: 5);

    final db = AppDatabase(NativeDatabase.memory());
    final importer = LegacyImport(db, AppMetaStore(db), chunkSize: 2, staleMs: 0, pollInterval: Duration.zero);

    // Fail after the first committed chunk, as a crash would.
    var calls = 0;
    await expectLater(
      importer.runIfNeeded(
        legacyPath: legacyPath,
        onProgress: (progress) {
          calls++;
          if (calls >= 2) throw StateError('simulated interruption');
        },
      ),
      throwsA(isA<StateError>()),
    );

    final interrupted = await LegacyImportStateStore(AppMetaStore(db)).read();
    expect(interrupted.status, LegacyImportStatus.running);
    expect(interrupted.copiedRows, 2);
    expect(interrupted.totalRows, 14); // 5 entries + one row in each of the 9 other populated tables

    // A new run takes over the stale state and finishes without duplicating.
    await LegacyImport(db, AppMetaStore(db), chunkSize: 2, staleMs: 0, pollInterval: Duration.zero).runIfNeeded(legacyPath: legacyPath);

    expect(await status(db), LegacyImportStatus.done);
    expect(await count(db, 'entry'), 5);
    expect(File(p.join(tempDir.path, LegacyImport.importedBackupFileName)).existsSync(), isTrue);

    await db.close();
  });

  test('a second actor waits while another owns the import', () async {
    await seedLegacy();

    final db = AppDatabase(NativeDatabase.memory());
    final state = LegacyImportStateStore(AppMetaStore(db));

    // Simulate another actor already importing, with a fresh heartbeat.
    await db.transaction(() async {
      await state.takeWriteLock();
      await state.writeClaim(owner: 'other', nowMs: DateTime.now().millisecondsSinceEpoch);
    });

    final seen = <LegacyImportProgress>[];
    final future = LegacyImport(db, AppMetaStore(db), pollInterval: const Duration(milliseconds: 10)).runIfNeeded(
      legacyPath: legacyPath,
      onProgress: seen.add,
    );

    // Let this actor observe the busy state, then finish the other import.
    await Future.delayed(const Duration(milliseconds: 50));
    await db.transaction(() async {
      await state.takeWriteLock();
      await state.writeDone();
    });
    await future;

    // The waiter never imported anything itself.
    expect(await count(db, 'entry'), 0);
    expect(seen, isNotEmpty);
    expect(await status(db), LegacyImportStatus.done);

    await db.close();
  });

  test('reconciles a verification mismatch from a clean slate', () async {
    await seedLegacy(entryCount: 2);

    final db = AppDatabase(NativeDatabase.memory());
    // A stray row makes the drift count differ from the legacy source, which the
    // old code turned into an opaque error on every launch.
    await db.customStatement('INSERT INTO entry(id) VALUES (999)');

    final messages = <String>[];
    Log.setSink((key, level, message, error, stackTrace) => messages.add('$message'));
    Log.setEnabled(LogKeys.db, true);
    try {
      await LegacyImport(db, AppMetaStore(db)).runIfNeeded(legacyPath: legacyPath);
    } finally {
      Log.reset();
    }

    expect(await status(db), LegacyImportStatus.done);
    // The stray row is gone and the legacy rows are intact.
    expect(await count(db, 'entry'), 2);
    expect(
      (await db.customSelect('SELECT id FROM entry ORDER BY id').get()).map((r) => r.data['id']),
      [1, 2],
    );
    // The mismatch is reported with a row-level diff, not just two counts.
    expect(messages.any((m) => m.contains('mismatch') && m.contains('extraIds=[999]')), isTrue);

    await db.close();
  });

  test('progress is monotonic and reaches the total', () async {
    await seedLegacy(entryCount: 5);

    final db = AppDatabase(NativeDatabase.memory());
    final seen = <LegacyImportProgress>[];
    await LegacyImport(db, AppMetaStore(db), chunkSize: 2).runIfNeeded(
      legacyPath: legacyPath,
      onProgress: seen.add,
    );

    final copied = seen.map((p) => p.copiedRows).toList();
    expect(copied, equals(List.of(copied)..sort()), reason: 'progress must never go backwards');
    expect(copied.last, seen.last.totalRows);
    expect(seen.last.totalRows, 14);

    await db.close();
  });

  test('a corrupt persisted cursor restarts instead of bricking the import', () async {
    await seedLegacy(entryCount: 3);

    final db = AppDatabase(NativeDatabase.memory());
    final state = LegacyImportStateStore(AppMetaStore(db));
    // A resumable state whose cursor was hand-edited/corrupted: a plain
    // `int.parse` used to throw on every launch, failing the import forever.
    await db.transaction(() async {
      await state.takeWriteLock();
      await state.writeClaim(owner: 'other', nowMs: 0);
      await state.writeCounting(owner: 'other', totalRows: 12, nowMs: 0);
      await state.writeProgress(copiedRows: 0, tableIndex: 0, cursor: 'not-an-int', nowMs: 0);
    });

    final messages = <String>[];
    Log.setSink((key, level, message, error, stackTrace) => messages.add('$message'));
    Log.setEnabled(LogKeys.db, true);
    try {
      await LegacyImport(db, AppMetaStore(db), staleMs: 0, pollInterval: Duration.zero).runIfNeeded(legacyPath: legacyPath);
    } finally {
      Log.reset();
    }

    expect(await status(db), LegacyImportStatus.done);
    expect(await count(db, 'entry'), 3);
    expect(messages.any((m) => m.contains('corrupt legacy import cursor')), isTrue);

    await db.close();
  });

  test('duplicate media-store rows collapse to the oldest row instead of failing', () async {
    final legacy = await databaseFactory.openDatabase(
      legacyPath,
      options: OpenDatabaseOptions(
        version: 16,
        onCreate: (db, version) => SqfliteLocalMediaDbSchema.createLatestVersion(db),
      ),
    );
    // The same media-store file reported twice: the target's partial unique
    // index on (contentId, mimeType, origin) used to turn the second
    // `INSERT OR REPLACE` into a silent delete, and verification then failed on
    // every launch.
    for (final (id, name) in [(1, 'a'), (2, 'b')]) {
      await legacy.insert('entry', {
        'id': id,
        'contentId': 500,
        'uri': 'content://$id',
        'path': '/album/$name.jpg',
        'mimeType': 'image/jpeg',
        'width': 10,
        'height': 20,
        'rotationDegrees': 0,
        'sizeBytes': 5,
        'title': name,
        'dateAddedSecs': 1,
        'dateModifiedMillis': 2,
        'sourceDateTakenMillis': 3,
        'durationMillis': 0,
        'trashed': 0,
        'origin': EntryOrigins.mediaStoreContent,
      });
    }
    await legacy.close();

    final db = AppDatabase(NativeDatabase.memory());
    await LegacyImport(db, AppMetaStore(db)).runIfNeeded(legacyPath: legacyPath);

    expect(await status(db), LegacyImportStatus.done);
    expect(await count(db, 'entry'), 1);
    expect((await db.customSelect('SELECT id FROM entry').get()).single.data['id'], 1);

    await db.close();
  });

  test('backfills the stack index for imported burst rows', () async {
    settings.collectionBurstPatterns = {BurstPatterns.samsung};
    addTearDown(() => settings.collectionBurstPatterns = <String>{});

    final legacy = await databaseFactory.openDatabase(
      legacyPath,
      options: OpenDatabaseOptions(
        version: 16,
        onCreate: (db, version) => SqfliteLocalMediaDbSchema.createLatestVersion(db),
      ),
    );
    for (final (id, name) in [(1, '20151021_072800_001'), (2, '20151021_072800_002')]) {
      await legacy.insert('entry', {
        'id': id,
        'contentId': 600 + id,
        'uri': 'content://$id',
        'path': '/album/$name.jpg',
        'mimeType': 'image/jpeg',
        'width': 10,
        'height': 20,
        'rotationDegrees': 0,
        'sizeBytes': 5,
        'title': name,
        'dateAddedSecs': 1,
        'dateModifiedMillis': 2,
        'sourceDateTakenMillis': 3,
        'durationMillis': 0,
        'trashed': 0,
        'origin': EntryOrigins.mediaStoreContent,
      });
    }
    await legacy.close();

    final db = AppDatabase(NativeDatabase.memory());
    await LegacyImport(db, AppMetaStore(db)).runIfNeeded(legacyPath: legacyPath);

    final rows = await db.customSelect('SELECT id, baseName, stackKey, stackTileId FROM entry ORDER BY id').get();
    expect(rows.map((row) => row.data['baseName']), ['20151021_072800_001', '20151021_072800_002']);
    expect(rows.map((row) => row.data['stackKey']).toSet(), {'/album/20151021_072800'});
    expect(rows[0].data['stackTileId'], isNull, reason: 'the first frame shows');
    expect(rows[1].data['stackTileId'], 1, reason: 'the second frame hides behind the first');

    await db.close();
  });

  test('chunks the text-keyed tables instead of loading them whole', () async {
    await seedLegacy(entryCount: 1, coverCount: 5, dynamicAlbumCount: 3, vaultCount: 2);

    final db = AppDatabase(NativeDatabase.memory());
    final seen = <LegacyImportProgress>[];
    await LegacyImport(db, AppMetaStore(db), chunkSize: 1).runIfNeeded(legacyPath: legacyPath, onProgress: seen.add);

    expect(await status(db), LegacyImportStatus.done);
    expect(await count(db, 'covers'), 5);
    expect(await count(db, 'dynamicAlbums'), 3);
    expect(await count(db, 'vaults'), 2);

    final copied = seen.map((p) => p.copiedRows).toList();
    expect(copied, equals(List.of(copied)..sort()), reason: 'progress must never go backwards');
    expect(copied.last, seen.last.totalRows);

    await db.close();
  });
}
