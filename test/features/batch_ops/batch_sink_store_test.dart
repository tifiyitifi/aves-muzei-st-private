import 'package:aves/features/batch_ops/db/batch_sink_store.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// The sink table owns the named outputs; a seed is restorable but a policy the
/// user edited is never overwritten by a later seed pass.
void main() {
  setUpAll(ensureSqlite3Loaded);

  late AppDatabase db;
  late BatchSinkStore store;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    store = BatchSinkStore(db);
  });

  tearDown(() => db.close());

  test('seeds every built-in once and keeps an edited policy', () async {
    await store.ensureSeeded();
    await store.updatePolicy(BatchSink.shareId, retentionDays: 1, capacity: 50, outputTime: BatchOutputTime.sourceModified);
    await store.ensureSeeded();

    final sinks = await store.getSinks();
    expect(sinks.map((sink) => sink.id), [BatchSink.resultsId, BatchSink.shareId, BatchSink.wallpaperId, BatchSink.noneId]);

    final share = await store.getSink(BatchSink.shareId);
    expect(share?.retentionDays, 1);
    expect(share?.capacity, 50);
    expect(share?.outputTime, BatchOutputTime.sourceModified);
  });

  test('saves and deletes a user sink after the seeds', () async {
    await store.ensureSeeded();
    final now = DateTime(2026);
    final custom = BatchSink(
      id: 'sink-1',
      name: 'Exports',
      relativePath: 'Pictures/exports',
      namePattern: '{name}',
      createdAt: now,
      updatedAt: now,
    );
    await store.save(custom);

    expect((await store.getSinks()).last.id, 'sink-1');
    expect((await store.getSink('sink-1'))?.name, 'Exports');

    await store.deleteSink('sink-1');
    expect(await store.getSink('sink-1'), isNull);
  });

  test('an absent id resolves to null at the store level', () async {
    await store.ensureSeeded();
    expect(await store.getSink('missing'), isNull);
  });
}
