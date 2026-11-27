import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_store.dart';

/// Persistence of the triage undo journal in the generic `appMeta` table.
///
/// The journal is a fork-owned state, not an upstream setting, so it does not
/// belong in the settings engine. It is capped by `triage.undoLimit`, which
/// keeps the stored JSON small enough for one row.
class TriageHistoryStore {
  static const String keyHistory = 'triage.history.v1';

  final AppDatabase db;

  new(this.db);

  AppMetaStore get _meta => AppMetaStore(db);

  Future<String?> readHistoryJson() async => (await _meta.read({keyHistory}))[keyHistory];

  Future<void> writeHistoryJson(String json) => _meta.write({keyHistory: json});
}
