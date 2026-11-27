import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Schema v21 -> v22: the batch run history.
///
/// An ad-hoc normal batch configuration is worth keeping even when the user did
/// not save it as a preset. The table is additive, so every existing result and
/// profile row keeps its meaning.
class MigrationV22 {
  final AppDatabase db;

  new(this.db);

  Future<void> run(Migrator m) async {
    await m.createTable(db.batchRunHistoryRows);
    await createNewIndexes(db);
  }

  static Future<void> createNewIndexes(AppDatabase db) async {
    await db.customStatement('CREATE INDEX IF NOT EXISTS idx_batch_run_history_created_at ON batch_run_history (createdAt)');
  }
}
