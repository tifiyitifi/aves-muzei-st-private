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

  /// The legacy `BatchRunTarget.name` the row was written with.
  TextColumn get target => text()();

  /// The output container the run used; the history restores it on replay.
  TextColumn get sinkId => text().named('sinkId').withDefault(const Constant('results'))();

  /// How many images the run was started on.
  IntColumn get fileCount => integer().named('fileCount')();

  IntColumn get createdAt => integer().named('createdAt')();

  @override
  Set<Column> get primaryKey => {id};
}
