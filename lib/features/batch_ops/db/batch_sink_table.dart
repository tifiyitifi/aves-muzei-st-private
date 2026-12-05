import 'package:drift/drift.dart';

/// One named output container and its retention policy.
///
/// The four built-in rows (`results`, `share`, `wallpaper`, `none`) are seeded by
/// the migration and by [BatchSinkStore], so a run always has a sink to resolve
/// even before the settings page is opened. A user-created row is a normal album
/// the user explicitly lets the feature clean.
class BatchSinkRows extends Table {
  @override
  String get tableName => 'batch_sinks';

  TextColumn get id => text()();

  /// Empty for a built-in seed: the view resolves its localized label from [id].
  TextColumn get name => text().withDefault(const Constant(''))();

  /// MediaStore relative path below the primary storage root; empty for `none`.
  TextColumn get relativePath => text().named('relativePath').withDefault(const Constant(''))();

  TextColumn get namePattern => text().named('namePattern').withDefault(const Constant('{name}'))();

  /// Delete results older than this many days; `0` turns the rule off.
  IntColumn get retentionDays => integer().named('retentionDays').withDefault(const Constant(0))();

  /// Keep at most this many results, oldest first; `0` means unlimited.
  IntColumn get capacity => integer().withDefault(const Constant(0))();

  /// `BatchOutputTime.name`: `now` or `sourceModified`.
  TextColumn get outputTime => text().named('outputTime').withDefault(const Constant('now'))();

  BoolColumn get builtIn => boolean().named('builtIn').withDefault(const Constant(false))();

  IntColumn get createdAt => integer().named('createdAt')();

  IntColumn get updatedAt => integer().named('updatedAt')();

  @override
  Set<Column> get primaryKey => {id};
}
