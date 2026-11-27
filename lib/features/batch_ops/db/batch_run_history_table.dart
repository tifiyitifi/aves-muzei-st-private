import 'package:drift/drift.dart';

/// One action chain a normal batch run started with.
///
/// It is history, not a saved preset: the row exists so an unsaved configuration
/// can be recovered, and its label is derived from [createdAt] and [fileCount]
/// rather than stored, so it follows the current locale.
class BatchRunHistoryRows extends Table {
  @override
  String get tableName => 'batch_run_history';

  /// A microsecond timestamp, unique for one run.
  TextColumn get id => text()();

  TextColumn get actionsJson => text().named('actionsJson')();

  /// `BatchRunTarget.name`; only [BatchRunTarget.batchResults] is recorded today.
  TextColumn get target => text()();

  /// How many images the run was started on.
  IntColumn get fileCount => integer().named('fileCount')();

  IntColumn get createdAt => integer().named('createdAt')();

  @override
  Set<Column> get primaryKey => {id};
}
