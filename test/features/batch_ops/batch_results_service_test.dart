import 'dart:typed_data';

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_result_recorder.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/services/batch_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/drift_db/drift_local_media_db.dart';
import 'package:aves/features/media_ops/engine/media_op_prefs.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/services/common/image_op_events.dart';
import 'package:aves/services/media/enums.dart';
import 'package:aves/services/media/media_edit_service.dart';
import 'package:aves/services/media/media_fetch_service.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../common.dart';

const _sourceUri = 'content://media/1';
const _sourceDir = '/storage/emulated/0/DCIM';
const _resultsDir = '/storage/emulated/0/Pictures/aves_batch_results';
const _shareDir = '/storage/emulated/0/Pictures/aves_copied_to_share';

/// Batch results are recorded, superseded and applied without touching storage
/// in the test: the native and media-edit services are faked, the row bookkeeping
/// and the app's entry table are real.
void main() {
  setUpAll(() async {
    await setUpAllServices();
  });

  tearDownAll(() async {
    await tearDownAllServices();
  });

  late AppDatabase db;
  late AppDatabaseProvider provider;
  late DriftLocalMediaDb mediaDb;
  late BatchSettings batchSettings;
  late _FakeEntryStore store;
  late _FakeMediaEdit mediaEdit;
  late _FakeBatchService native;
  late _FakeMediaFetch fetch;
  late BatchResultsService service;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    provider = AppDatabaseProvider(injected: db);
    mediaDb = DriftLocalMediaDb(database: db);
    await mediaDb.init();
    batchSettings = BatchSettings(provider: provider);
    await batchSettings.ensureLoaded();

    store = _FakeEntryStore();
    mediaEdit = _FakeMediaEdit(store);
    native = _FakeBatchService();
    fetch = _FakeMediaFetch(store);
    service = BatchResultsService(
      provider: provider,
      native: native,
      mediaEdit: mediaEdit,
      db: mediaDb,
      fetch: fetch,
      batchSettingsOverride: batchSettings,
    );

    final source = _entry(1, _sourceUri, '$_sourceDir/1.jpg');
    await mediaDb.insertEntries({source});
    store.entries[source.uri] = source;
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> record({
    String resultUri = 'content://media/200',
    String resultPath = '$_resultsDir/1.jpg',
    String resultName = '1.jpg',
    String output = batchResultsRelativeRoot,
    int index = 0,
    String jobId = 'job',
  }) async {
    await service.record(
      BatchRecordedItem(
        jobId: jobId,
        index: index,
        item: const BatchItem(entryId: 1, uri: _sourceUri, displayName: '1.jpg', mimeType: 'image/jpeg'),
        actions: [BatchActions.rotate()],
        resultUri: resultUri,
        resultPath: resultPath,
        resultName: resultName,
        resultSize: 100,
        resultMimeType: 'image/jpeg',
        outputRelativePath: output,
      ),
    );
  }

  test('records a result with its source and the actions that produced it', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record();

    final rows = await (await service.store()).getResults();
    expect(rows, hasLength(1));
    final row = rows.single;
    expect(row.sourceUri, _sourceUri);
    expect(row.sourceDirectory, _sourceDir);
    expect(row.resultUri, 'content://media/200');
    expect(row.resultPath, '$_resultsDir/1.jpg');
    expect(row.resultFileName, '1.jpg');
    expect(row.resultSizeBytes, 100);
    expect(row.status, BatchResultStatus.pending);
    expect(decodeBatchActions(row.actionsJson).single.kind, BatchToolKind.rotate);
  });

  test('ignores a run that writes outside the results folder', () async {
    await record(output: 'Pictures/aves_copied_to_share_batch');
    expect(await (await service.store()).getResults(), isEmpty);
  });

  test('records a copy & share run in the same table', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_shareDir/1_20260101_120000.jpg');
    await record(
      output: batchShareRelativeRoot,
      resultUri: 'content://media/200',
      resultPath: '$_shareDir/1_20260101_120000.jpg',
      resultName: '1_20260101_120000.jpg',
    );

    final rows = await (await service.store()).getResults();
    expect(rows, hasLength(1));
    expect(rows.single.isShareCopyResult, isTrue);
    expect(rows.single.resultPath, '$_shareDir/1_20260101_120000.jpg');
    // A share copy keeps its dated name: there is no plain name to free.
    expect(mediaEdit.renames, isEmpty);
    expect(native.deleted, isEmpty);
  });

  test('a share result can be replaced with its source', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_shareDir/1_20260101_120000.jpg');
    await record(
      output: batchShareRelativeRoot,
      resultUri: 'content://media/200',
      resultPath: '$_shareDir/1_20260101_120000.jpg',
      resultName: '1_20260101_120000.jpg',
    );
    final row = (await (await service.store()).getResults()).single;

    final outcome = await service.replaceWithSource([row]);

    expect(outcome.replaced, 1);
    expect(native.replaced.single.value, 'content://media/200');
    expect(await (await service.store()).getResults(), isEmpty);
  });

  test('a share result can be moved back to the source folder', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_shareDir/1_20260101_120000.jpg');
    await record(
      output: batchShareRelativeRoot,
      resultUri: 'content://media/200',
      resultPath: '$_shareDir/1_20260101_120000.jpg',
      resultName: '1_20260101_120000.jpg',
    );
    final row = (await (await service.store()).getResults()).single;

    final moved = await service.moveBack([row]);

    expect(moved, 1);
    expect(mediaEdit.moves.single.keys, [_sourceDir]);
    expect(mediaEdit.lastConflict, NameConflictStrategy.rename);
    expect(await (await service.store()).getResults(), isEmpty);
  });

  test('a skipped move keeps the result row', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_shareDir/1_20260101_120000.jpg');
    await record(
      output: batchShareRelativeRoot,
      resultUri: 'content://media/200',
      resultPath: '$_shareDir/1_20260101_120000.jpg',
      resultName: '1_20260101_120000.jpg',
    );
    final row = (await (await service.store()).getResults()).single;

    // The source already lives in the destination: the native side reports a
    // skipped move, which is not a file that actually moved.
    mediaEdit.moveSkips = true;
    final moved = await service.moveBack([row]);

    expect(moved, 0);
    expect(await (await service.store()).getResults(), hasLength(1));
  });

  test('a share run does not supersede a batch result of the same source', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record(resultUri: 'content://media/200', resultPath: '$_resultsDir/1.jpg');
    store.entries['content://media/201'] = _entry(201, 'content://media/201', '$_shareDir/1_20260101_120000.jpg');
    await record(
      output: batchShareRelativeRoot,
      resultUri: 'content://media/201',
      resultPath: '$_shareDir/1_20260101_120000.jpg',
      resultName: '1_20260101_120000.jpg',
      index: 1,
    );

    final rows = await (await service.store()).getResults();
    expect(rows, hasLength(2));
    expect(rows.where((row) => row.isShareCopyResult), hasLength(1));
    // The batch row still owns its plain name; the share run touched nothing.
    expect(rows.firstWhere((row) => !row.isShareCopyResult).resultFileName, '1.jpg');
    expect(mediaEdit.renames, isEmpty);
    expect(native.deleted, isEmpty);
  });

  test('prunes a share row whose copy disappeared', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_shareDir/1_20260101_120000.jpg');
    await record(
      output: batchShareRelativeRoot,
      resultUri: 'content://media/200',
      resultPath: '$_shareDir/1_20260101_120000.jpg',
      resultName: '1_20260101_120000.jpg',
    );
    store.entries.remove('content://media/200');

    expect(await service.markInvalidResults(), 1);
    // The row is history now: it keeps the record but no longer counts.
    final rows = await (await service.store()).getResults();
    expect(rows.single.valid, isFalse);
    expect(await (await service.store()).getPending(), isEmpty);
  });

  test('entriesForResults falls back to the platform for a copy the scanner has not indexed', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_shareDir/1_20260101_120000.jpg');
    await record(
      output: batchShareRelativeRoot,
      resultUri: 'content://media/200',
      resultPath: '$_shareDir/1_20260101_120000.jpg',
      resultName: '1_20260101_120000.jpg',
    );
    final row = (await (await service.store()).getResults()).single;

    // Only the platform (not the app's table) knows the fresh copy.
    expect(await mediaDb.loadEntriesByUris({row.resultUri}), isEmpty);
    final entries = await service.entriesForResults([row]);
    expect(entries[row.resultUri]?.uri, row.resultUri);
  });

  test('replace-previous parks and deletes the older result, then frees its name', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record(resultUri: 'content://media/200', resultName: '1.jpg');

    // The second write collides with the first, so MediaStore named it `1 (1).jpg`.
    store.entries['content://media/201'] = _entry(201, 'content://media/201', '$_resultsDir/1 (1).jpg');
    await record(resultUri: 'content://media/201', resultPath: '$_resultsDir/1 (1).jpg', resultName: '1 (1).jpg', index: 1);

    final rows = await (await service.store()).getResults();
    expect(rows, hasLength(1));
    expect(rows.single.resultFileName, '1.jpg');
    // The rename gave the file a new MediaStore id; the row follows it.
    expect(rows.single.resultUri, startsWith('content://media/9'));

    expect(mediaEdit.renames.map((entry) => entry.value), containsAll(['1-to-remove.jpg', '1.jpg']));
    expect(native.deleted, hasLength(1), reason: 'the parked file is consumed');
  });

  test('keep-versions leaves both results pending', () async {
    await batchSettings.setResultMode(BatchResultMode.keepVersions);
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record(resultUri: 'content://media/200', resultName: '1.jpg');
    store.entries['content://media/201'] = _entry(201, 'content://media/201', '$_resultsDir/1_20260101.jpg');
    await record(resultUri: 'content://media/201', resultName: '1_20260101.jpg', index: 1);

    final rows = await (await service.store()).getResults();
    expect(rows, hasLength(2));
    expect(mediaEdit.renames, isEmpty);
    expect(native.deleted, isEmpty);
  });

  test('replaces a source once when keep-versions left several results', () async {
    await batchSettings.setResultMode(BatchResultMode.keepVersions);
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record(resultUri: 'content://media/200', resultName: '1.jpg');
    store.entries['content://media/201'] = _entry(201, 'content://media/201', '$_resultsDir/1_20260101.jpg');
    await record(resultUri: 'content://media/201', resultPath: '$_resultsDir/1_20260101.jpg', resultName: '1_20260101.jpg', index: 1);

    final rows = await (await service.store()).getResults();
    expect(rows, hasLength(2));

    // Oldest first on purpose: the service must resolve by timestamp, not by
    // the order the caller happens to pass.
    final outcome = await service.replaceWithSource(rows.reversed);

    expect(outcome.replaced, 1);
    expect(native.replaced, hasLength(1));
    expect(native.replaced.single.value, 'content://media/201', reason: 'the newest result wins');
    final remaining = await (await service.store()).getResults();
    expect(remaining.map((row) => row.resultUri), ['content://media/200'], reason: 'the older version stays pending');
  });

  test('replacing a source consumes its result and keeps the row count honest', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record();
    final row = (await (await service.store()).getResults()).single;

    final outcome = await service.replaceWithSource([row]);

    expect(outcome.replaced, 1);
    expect(outcome.cleanupPending, 0);
    expect(native.requestedAccess, [_sourceUri], reason: 'write access is requested before the first write');
    expect(native.replaced.single.key, _sourceUri);
    expect(native.replaced.single.value, 'content://media/200');
    expect(await (await service.store()).getResults(), isEmpty);
  });

  test('a replacement respects the stored permission-prompt preference', () async {
    final denied = _DeniedPromptPrefs();
    final deniedService = BatchResultsService(
      provider: provider,
      native: native,
      mediaEdit: mediaEdit,
      db: mediaDb,
      fetch: fetch,
      batchSettingsOverride: batchSettings,
      mediaOpPrefsOverride: denied,
    );
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record();
    final row = (await (await deniedService.store()).getResults()).single;

    await deniedService.replaceWithSource([row]);

    expect(native.lastAllowPrompt, isFalse, reason: 'a declined prompt must not be raised again');
  });

  test('a failed replacement keeps the result pending', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record();
    final row = (await (await service.store()).getResults()).single;
    native.replaceSucceeds = false;

    final outcome = await service.replaceWithSource([row]);
    expect(outcome.replaced, 0);
    expect(outcome.cleanupPending, 0);
    expect(await (await service.store()).getResults(), hasLength(1));
  });

  test('a source that cannot be refreshed keeps the result row', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record();
    final row = (await (await service.store()).getResults()).single;
    fetch.failing = true;

    // The source bytes were replaced; an unreadable row must not turn that into
    // a lost result with no action left to take.
    final outcome = await service.replaceWithSource([row]);
    expect(outcome.replaced, 1);
    expect(await (await service.store()).getResults(), hasLength(1));
  });

  test('a replacement whose cleanup fails still counts as replaced', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record();
    final row = (await (await service.store()).getResults()).single;
    native.cleanupFails = true;

    // The bytes are already in the source, so the run is not a failure. The row
    // survives because its leftover file is what still needs attention.
    final outcome = await service.replaceWithSource([row]);
    expect(outcome.replaced, 1);
    expect(outcome.cleanupPending, 1);
    expect(await (await service.store()).getResults(), hasLength(1));
  });

  test('moving back uses the source folder and renames on conflict', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record();
    final row = (await (await service.store()).getResults()).single;

    final moved = await service.moveBack([row]);

    expect(moved, 1);
    expect(mediaEdit.moves.single.keys.single, _sourceDir);
    expect(mediaEdit.lastConflict, NameConflictStrategy.rename);
    expect(await (await service.store()).getResults(), isEmpty);
  });

  test('prunes rows whose result file disappeared', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record();
    store.entries.remove('content://media/200');

    expect(await service.markInvalidResults(), 1);
    final rows = await (await service.store()).getResults();
    expect(rows.single.valid, isFalse);
    expect(await (await service.store()).getPending(), isEmpty);
  });

  test('asks the platform before pruning a fresh result', () async {
    // Written seconds ago, so the scanner has not indexed it yet: the app's
    // table cannot answer, and the platform must be asked before the row is
    // treated as missing. The platform entry is the same file, so it matches.
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg')..sizeBytes = 100;
    await record();

    expect(await service.markInvalidResults(), 0);
    expect(await (await service.store()).getPending(), hasLength(1));
  });

  test('leaves both files when the superseded result cannot be parked', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record(resultUri: 'content://media/200', resultName: '1.jpg');

    mediaEdit.renameSucceeds = false;
    store.entries['content://media/201'] = _entry(201, 'content://media/201', '$_resultsDir/1 (1).jpg');
    await record(resultUri: 'content://media/201', resultPath: '$_resultsDir/1 (1).jpg', resultName: '1 (1).jpg', index: 1);

    // Parking never happened, so nothing may be deleted: the old result keeps
    // its plain name and the new one stays under the suffixed name.
    final paths = store.entries.values.map((entry) => entry.path).toList(growable: false);
    expect(paths, containsAll(['$_resultsDir/1.jpg', '$_resultsDir/1 (1).jpg']));
    expect(native.deleted, isEmpty);
    expect(await (await service.store()).getResults(), hasLength(2));
  });

  test('leaves both files when the superseded result cannot be deleted', () async {
    store.entries['content://media/200'] = _entry(200, 'content://media/200', '$_resultsDir/1.jpg');
    await record(resultUri: 'content://media/200', resultName: '1.jpg');

    native.deleteSucceeds = false;
    store.entries['content://media/201'] = _entry(201, 'content://media/201', '$_resultsDir/1 (1).jpg');
    await record(resultUri: 'content://media/201', resultPath: '$_resultsDir/1 (1).jpg', resultName: '1 (1).jpg', index: 1);

    // The parked copy survived, so the newer result still took the plain name.
    // Both files and both rows stay: a half-finished cleanup loses nothing.
    final paths = store.entries.values.map((entry) => entry.path).toList(growable: false);
    expect(paths, containsAll(['$_resultsDir/1-to-remove.jpg', '$_resultsDir/1.jpg']));
    final rows = await (await service.store()).getResults();
    expect(rows, hasLength(2));
    expect(native.deleted, hasLength(1), reason: 'the delete was attempted, not skipped');
  });

  test('deletes parked files left by an interrupted cleanup', () async {
    // The parked name carries the source base, and a recorded result proves the
    // file was written by the app rather than by the user.
    await record(resultName: '1.jpg');
    final parked = _entry(300, 'content://media/300', '$_resultsDir/1-to-remove.jpg');
    final result = _entry(301, 'content://media/301', '$_resultsDir/2.jpg');
    await mediaDb.insertEntries({parked, result});

    expect(await service.pruneSupersededFiles(), 1);

    expect(native.deleted, [parked.uri]);
    final remaining = await mediaDb.loadEntries(directory: service.resultsDirectory);
    expect(remaining.map((entry) => entry.path), [result.path]);
  });

  test('leaves a user file whose name only looks parked', () async {
    final user = _entry(310, 'content://media/310', '$_resultsDir/holiday-to-remove.jpg');
    await mediaDb.insertEntries({user});

    expect(await service.pruneSupersededFiles(), 0);
    expect(native.deleted, isEmpty);
    final remaining = await mediaDb.loadEntries(directory: service.resultsDirectory);
    expect(remaining.map((entry) => entry.path), [user.path]);
  });
}

AvesEntry _entry(int id, String uri, String path) {
  return AvesEntry(
    id: id,
    uri: uri,
    path: path,
    contentId: id,
    pageId: null,
    mimeType: 'image/jpeg',
    width: 10,
    height: 20,
    rotationDegrees: 0,
    sizeBytes: 5,
    sourceTitle: '$id',
    dateAddedSecs: 1,
    dateModifiedMillis: 2,
    sourceDateTakenMillis: 3,
    durationMillis: 0,
    trashed: false,
    origin: EntryOrigins.mediaStoreContent,
  );
}

class _FakeEntryStore {
  final Map<String, AvesEntry> entries = {};
  int _nextId = 900;

  String nextUri() => 'content://media/${_nextId++}';
}

class _FakeMediaFetch extends Fake implements MediaFetchService {
  final _FakeEntryStore store;
  bool failing = false;

  new(this.store);

  @override
  Future<AvesEntry?> getEntry(String uri, String? mimeType, {bool allowUnsized = false}) async {
    if (failing) throw StateError('media store unavailable');
    return store.entries[uri];
  }
}

class _FakeMediaEdit extends Fake implements MediaEditService {
  final _FakeEntryStore store;

  new(this.store);

  final List<MapEntry<AvesEntry, String>> renames = [];
  final List<Map<String, Iterable<AvesEntry>>> moves = [];
  NameConflictStrategy? lastConflict;
  bool renameSucceeds = true;
  bool moveSkips = false;

  @override
  String get newOpId => 'op';

  @override
  Future<void> cancelFileOp(String opId) async {}

  @override
  Stream<ImageOpEvent> delete({String? opId, required Iterable<AvesEntry> entries}) => const Stream.empty();

  @override
  Stream<ExportOpEvent> export(
    Iterable<AvesEntry> entries, {
    required EntryConvertOptions options,
    required String destinationAlbum,
    required NameConflictStrategy nameConflictStrategy,
  }) => const Stream.empty();

  @override
  Future<Map<String, Object?>> captureFrame(
    AvesEntry entry, {
    required String desiredName,
    required Map<String, Object> exif,
    required Uint8List bytes,
    required String destinationAlbum,
    required NameConflictStrategy nameConflictStrategy,
  }) async => {};

  @override
  Stream<MoveOpEvent> rename({String? opId, required Map<AvesEntry, String> entriesToNewName}) async* {
    for (final entry in entriesToNewName.entries) {
      renames.add(MapEntry(entry.key, entry.value));
      if (!renameSucceeds) {
        yield MoveOpEvent(success: false, skipped: false, uri: entry.key.uri, newFields: const {}, deleted: false);
        continue;
      }
      final newUri = store.nextUri();
      final directory = entry.key.directory ?? _resultsDir;
      final renamed = entry.key.copyWith(uri: newUri, path: '$directory/${entry.value}');
      store.entries.remove(entry.key.uri);
      store.entries[newUri] = renamed;
      yield MoveOpEvent(
        success: true,
        skipped: false,
        uri: entry.key.uri,
        newFields: {'uri': newUri, 'path': renamed.path},
        deleted: false,
      );
    }
  }

  @override
  Stream<MoveOpEvent> move({
    String? opId,
    required Map<String, Iterable<AvesEntry>> entriesByDestination,
    required bool copy,
    required NameConflictStrategy nameConflictStrategy,
  }) async* {
    moves.add(entriesByDestination);
    lastConflict = nameConflictStrategy;
    for (final destination in entriesByDestination.entries) {
      for (final entry in destination.value) {
        if (moveSkips) {
          yield MoveOpEvent(success: true, skipped: true, uri: entry.uri, newFields: const {}, deleted: false);
          continue;
        }
        final newUri = store.nextUri();
        final name = (entry.path ?? entry.uri).split('/').last;
        final moved = entry.copyWith(uri: newUri, path: '${destination.key}/$name');
        store.entries.remove(entry.uri);
        store.entries[newUri] = moved;
        yield MoveOpEvent(
          success: true,
          skipped: false,
          uri: entry.uri,
          newFields: {'uri': newUri, 'path': moved.path},
          deleted: false,
        );
      }
    }
  }
}

class _DeniedPromptPrefs extends Fake implements MediaOpPrefs {
  @override
  bool get allowPermissionPrompt => false;
}

class _FakeBatchService extends Fake implements BatchService {
  final List<MapEntry<String, String>> replaced = [];
  final List<String> deleted = [];
  final List<String> requestedAccess = [];
  bool? lastAllowPrompt;
  bool replaceSucceeds = true;
  bool cleanupFails = false;
  bool deleteSucceeds = true;

  @override
  Stream<BatchEvent> run(BatchJob job) => const Stream.empty();

  @override
  Future<void> cancel(String jobId) async {}

  @override
  Future<BatchReplaceOutcome> replaceWithResult({required String sourceUri, required String resultUri}) async {
    replaced.add(MapEntry(sourceUri, resultUri));
    if (!replaceSucceeds) return BatchReplaceOutcome.failed;
    return cleanupFails ? BatchReplaceOutcome.replacedCleanupFailed : BatchReplaceOutcome.replaced;
  }

  @override
  Future<bool> deleteResult(String resultUri) async {
    deleted.add(resultUri);
    return deleteSucceeds;
  }

  @override
  Future<bool> requestWriteAccess({required List<String> uris, required List<String> mimeTypes, required bool allowPrompt}) async {
    requestedAccess.addAll(uris);
    lastAllowPrompt = allowPrompt;
    return true;
  }
}
