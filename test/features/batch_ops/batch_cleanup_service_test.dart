import 'package:aves/features/batch_ops/db/batch_result_store.dart';
import 'package:aves/features/batch_ops/db/batch_sink_store.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_cleanup_service.dart';
import 'package:aves/features/batch_ops/services/batch_service.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/drift_db/drift_local_media_db.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../common.dart';
import '../../helpers/sqlite3_loader.dart';

/// Cleanup is a sink policy: age OR capacity, oldest first, only the files the
/// sink recorded, and a failed delete keeps the row for the next pass.
void main() {
  setUpAll(() async {
    await setUpAllServices();
    ensureSqlite3Loaded();
  });

  tearDownAll(tearDownAllServices);

  late AppDatabase db;
  late AppDatabaseProvider provider;
  late DriftLocalMediaDb mediaDb;
  late BatchResultStore results;
  late BatchSinkStore sinks;
  late _FakeBatchService native;
  late BatchCleanupService cleanup;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    provider = AppDatabaseProvider(injected: db);
    mediaDb = DriftLocalMediaDb(database: db);
    await mediaDb.init();
    results = BatchResultStore(db);
    sinks = BatchSinkStore(db);
    await sinks.ensureSeeded();
    native = _FakeBatchService();
    cleanup = BatchCleanupService(provider: provider, native: native, db: mediaDb);
  });

  tearDown(() => db.close());

  BatchSink sink(String id, {int days = 7, int capacity = 0}) {
    final seed = BatchSink.seeds().firstWhere((sink) => sink.id == id);
    return seed.copyWith(retentionDays: days, capacity: capacity);
  }

  Future<void> insert({
    required String id,
    required BatchSink sink,
    required DateTime createdAt,
    String? path,
  }) async {
    final directory = batchSinkService.directoryOf(sink);
    await results.insertResult(
      BatchResult(
        id: id,
        jobId: 'job',
        sourceEntryId: 1,
        sourceUri: 'content://media/1',
        sourcePath: '',
        sourceDirectory: '',
        sourceName: 'a.jpg',
        resultUri: 'content://media/$id',
        resultPath: path ?? '$directory/$id.jpg',
        resultFileName: '$id.jpg',
        resultMimeType: 'image/jpeg',
        resultSizeBytes: 10,
        actionsJson: '[]',
        createdAt: createdAt,
        status: BatchResultStatus.pending,
        sinkId: sink.id,
      ),
    );
  }

  test('deletes a result older than the window and keeps one exactly at the cutoff', () async {
    final share = sink(BatchSink.shareId);
    final now = DateTime(2026, 1, 10);
    await insert(id: 'old', sink: share, createdAt: DateTime(2026, 1, 2));
    await insert(id: 'edge', sink: share, createdAt: DateTime(2026, 1, 3));
    await insert(id: 'new', sink: share, createdAt: DateTime(2026, 1, 9));

    final removed = await cleanup.pruneSink(share, now: now);

    expect(removed, 1);
    expect(native.deleted, ['content://media/old']);
    expect((await results.getValidBySink(share.id)).map((row) => row.id), ['edge', 'new']);
  });

  test('drops the oldest rows beyond the capacity', () async {
    final share = sink(BatchSink.shareId, days: 0, capacity: 2);
    for (var day = 1; day <= 3; day++) {
      await insert(id: 'row-$day', sink: share, createdAt: DateTime(2026, 1, day));
    }

    final removed = await cleanup.pruneSink(share, now: DateTime(2026, 1, 10));

    expect(removed, 1);
    expect(native.deleted, ['content://media/row-1']);
    expect((await results.getValidBySink(share.id)).map((row) => row.id), ['row-2', 'row-3']);
  });

  test('age and capacity are an OR, never an AND', () async {
    final share = sink(BatchSink.shareId, days: 7, capacity: 1);
    await insert(id: 'row-1', sink: share, createdAt: DateTime(2026, 1, 1));
    await insert(id: 'row-2', sink: share, createdAt: DateTime(2026, 1, 8));
    await insert(id: 'row-3', sink: share, createdAt: DateTime(2026, 1, 9));

    final removed = await cleanup.pruneSink(share, now: DateTime(2026, 1, 10));

    // row-1 is both over age and the oldest; row-2 is only over capacity.
    expect(removed, 2);
    expect(native.deleted, ['content://media/row-1', 'content://media/row-2']);
  });

  test('two sinks sharing a folder do not clean each other', () async {
    final share = sink(BatchSink.shareId);
    final wallpaper = sink(BatchSink.wallpaperId);
    await insert(id: 'share-1', sink: share, createdAt: DateTime(2026, 1, 1));
    await insert(id: 'wall-1', sink: wallpaper, createdAt: DateTime(2026, 1, 1));

    final removed = await cleanup.pruneSink(share, now: DateTime(2026, 1, 10));

    expect(removed, 1);
    expect(native.deleted, ['content://media/share-1']);
    expect((await results.getValidBySink(wallpaper.id)).single.id, 'wall-1');
  });

  test('a result that no longer lies directly under the sink is skipped', () async {
    final share = sink(BatchSink.shareId);
    await insert(id: 'outside', sink: share, createdAt: DateTime(2026, 1, 1), path: '/storage/emulated/0/DCIM/outside.jpg');

    final removed = await cleanup.pruneSink(share, now: DateTime(2026, 1, 10));

    expect(removed, 0);
    expect(native.deleted, isEmpty);
    expect(await results.getValidBySink(share.id), isEmpty);
    expect((await results.getInvalidBySink(share.id)).single.id, 'outside');
  });

  test('a failed delete keeps the row for the next pass', () async {
    final share = sink(BatchSink.shareId);
    native.succeed = false;
    await insert(id: 'old', sink: share, createdAt: DateTime(2026, 1, 1));

    final removed = await cleanup.pruneSink(share, now: DateTime(2026, 1, 10));

    expect(removed, 0);
    expect((await results.getValidBySink(share.id)).single.id, 'old');
  });

  test('a sink without a rule and the none sink are no-ops', () async {
    final resultsSink = sink(BatchSink.resultsId, days: 0, capacity: 0);
    await insert(id: 'keep', sink: resultsSink, createdAt: DateTime(2026, 1, 1));

    expect(await cleanup.pruneSink(resultsSink, now: DateTime(2026, 1, 10)), 0);
    expect(await cleanup.pruneSink(BatchSink.none(), now: DateTime(2026, 1, 10)), 0);
    expect(native.deleted, isEmpty);
    expect((await results.getValidBySink(resultsSink.id)).single.id, 'keep');
  });

  test('a same-named replacement is marked invalid instead of deleted', () async {
    final share = sink(BatchSink.shareId);
    await insert(id: 'old', sink: share, createdAt: DateTime(2026, 1, 1));
    // The copy is gone and another file took its uri with another size: the row
    // no longer describes it, so cleanup must never delete the new content.
    await mediaDb.insertEntries({_fakeEntry(200, 'content://media/old', '${batchSinkService.directoryOf(share)}/old.jpg', sizeBytes: 999)});

    final removed = await cleanup.pruneSink(share, now: DateTime(2026, 1, 10));

    expect(removed, 0);
    expect(native.deleted, isEmpty);
    expect(await results.getValidBySink(share.id), isEmpty);
    expect((await results.getInvalidBySink(share.id)).single.id, 'old');
  });

  test('invalid rows do not count toward capacity', () async {
    final share = sink(BatchSink.shareId, days: 0, capacity: 1);
    await insert(id: 'history', sink: share, createdAt: DateTime(2026, 1, 1));
    await results.markInvalid(['history']);
    await insert(id: 'keep', sink: share, createdAt: DateTime(2026, 1, 2));

    final removed = await cleanup.pruneSink(share, now: DateTime(2026, 1, 10));

    // 1 valid row + 1 invalid row against a capacity of 1: nothing is over.
    expect(removed, 0);
    expect(native.deleted, isEmpty);
  });

  test('a cleaned result stays as invalid history', () async {
    final share = sink(BatchSink.shareId);
    await insert(id: 'old', sink: share, createdAt: DateTime(2026, 1, 1));

    expect(await cleanup.pruneSink(share, now: DateTime(2026, 1, 10)), 1);

    expect(await results.getValidBySink(share.id), isEmpty);
    expect((await results.getInvalidBySink(share.id)).single.id, 'old');
    expect(await cleanup.countInvalidForSink(share), 1);
  });

  test('clearing the invalid history removes only those rows', () async {
    final share = sink(BatchSink.shareId, days: 0, capacity: 0);
    await insert(id: 'keep', sink: share, createdAt: DateTime(2026, 1, 2));
    await insert(id: 'gone', sink: share, createdAt: DateTime(2026, 1, 1));
    await results.markInvalid(['gone']);

    expect(await cleanup.clearInvalid(), 1);
    expect((await results.getBySink(share.id)).single.id, 'keep');
  });
}

AvesEntry _fakeEntry(int id, String uri, String path, {required int sizeBytes}) => AvesEntry(
      id: id,
      uri: uri,
      path: path,
      contentId: id,
      pageId: null,
      mimeType: 'image/jpeg',
      width: 10,
      height: 20,
      rotationDegrees: 0,
      sizeBytes: sizeBytes,
      sourceTitle: '$id',
      dateAddedSecs: 1,
      dateModifiedMillis: 2,
      sourceDateTakenMillis: 3,
      durationMillis: 0,
      trashed: false,
      origin: EntryOrigins.mediaStoreContent,
    );

class _FakeBatchService extends BatchService {
  final List<String> deleted = [];
  bool succeed = true;

  @override
  Future<bool> deleteResult(String resultUri) async {
    if (!succeed) return false;
    deleted.add(resultUri);
    return true;
  }
}

