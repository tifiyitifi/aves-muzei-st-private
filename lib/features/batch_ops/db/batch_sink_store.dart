import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Owns the `batch_sinks` table.
///
/// The store only knows rows. Resolving a sink's absolute folder, deleting its
/// files and formatting its label belong to the service and the view, so a sink
/// can be read without touching storage.
class BatchSinkStore {
  final AppDatabase db;

  new(this.db);

  static const List<String> seedOrder = [
    BatchSink.resultsId,
    BatchSink.shareId,
    BatchSink.wallpaperId,
    BatchSink.noneId,
  ];

  /// Inserts every missing seed without touching a row the user edited.
  ///
  /// Seeding is idempotent and additive: a deleted seed is restored (a run needs
  /// its identity), while a built-in row that exists keeps its policy.
  Future<void> ensureSeeded() async {
    for (final sink in BatchSink.seeds()) {
      await db.into(db.batchSinkRows).insert(
        BatchSinkRowsCompanion.insert(
          id: sink.id,
          name: Value(sink.name),
          relativePath: Value(sink.relativePath),
          namePattern: Value(sink.namePattern),
          retentionDays: Value(sink.retentionDays),
          capacity: Value(sink.capacity),
          outputTime: Value(sink.outputTime.name),
          builtIn: Value(sink.builtIn),
          createdAt: sink.createdAt.millisecondsSinceEpoch,
          updatedAt: sink.updatedAt.millisecondsSinceEpoch,
        ),
        mode: InsertMode.insertOrIgnore,
      );
    }
  }

  Future<List<BatchSink>> getSinks() async {
    final rows = (await db.select(db.batchSinkRows).get()).map(BatchSink.fromRow).toList(growable: false);
    return _sorted(rows);
  }

  Future<BatchSink?> getSink(String id) async {
    final row = await (db.select(db.batchSinkRows)..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : BatchSink.fromRow(row);
  }

  Future<void> save(BatchSink sink) async {
    await db.into(db.batchSinkRows).insert(
      BatchSinkRowsCompanion.insert(
        id: sink.id,
        name: Value(sink.name),
        relativePath: Value(sink.relativePath),
        namePattern: Value(sink.namePattern),
        retentionDays: Value(sink.retentionDays),
        capacity: Value(sink.capacity),
        outputTime: Value(sink.outputTime.name),
        builtIn: Value(sink.builtIn),
        createdAt: sink.createdAt.millisecondsSinceEpoch,
        updatedAt: sink.updatedAt.millisecondsSinceEpoch,
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  /// Stores a built-in row's policy without rewriting its identity.
  Future<void> updatePolicy(
    String id, {
    required int retentionDays,
    required int capacity,
    required BatchOutputTime outputTime,
  }) async {
    await (db.update(db.batchSinkRows)..where((t) => t.id.equals(id))).write(
      BatchSinkRowsCompanion(
        retentionDays: Value(retentionDays),
        capacity: Value(capacity),
        outputTime: Value(outputTime.name),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> deleteSink(String id) async {
    await (db.delete(db.batchSinkRows)..where((t) => t.id.equals(id))).go();
  }

  /// Seeds first in their fixed order, then user sinks by creation time.
  List<BatchSink> _sorted(List<BatchSink> sinks) {
    final byId = {for (final sink in sinks) sink.id: sink};
    final result = <BatchSink>[];
    for (final id in seedOrder) {
      final sink = byId.remove(id);
      if (sink != null) result.add(sink);
    }
    final custom = byId.values.toList()
      ..sort((a, b) {
        final byCreated = a.createdAt.compareTo(b.createdAt);
        return byCreated != 0 ? byCreated : a.id.compareTo(b.id);
      });
    return [...result, ...custom];
  }
}
