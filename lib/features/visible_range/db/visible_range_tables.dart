import 'package:drift/drift.dart';

/// Catalog of reusable **group templates**. "Unrestricted" is represented by a
/// group with no source condition and is never a row here.
///
/// A template materializes a gallery group with one source condition; editing a
/// template never rewrites a group behind the user's back. The table is kept for
/// one release after the group refactor so a rollback can still read it.
class VisibleRangePresetRows extends Table {
  @override
  String get tableName => 'visible_range_presets';

  TextColumn get id => text()();

  TextColumn get name => text()();

  /// Free-form user note, e.g. when and from what the base was pinned.
  TextColumn get description => text().withDefault(const Constant(''))();

  /// JSON array of `CollectionFilter.toJsonMap()` bodies, AND-ed together.
  TextColumn get filters => text().withDefault(const Constant('[]'))();

  /// Built-in presets are read-only and re-addable through the "re-add default
  /// restrictions" action.
  BoolColumn get builtin => boolean().withDefault(const Constant(false))();

  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// One visibility range: a group (or the scope-wide outside pool) plus its
/// source/restriction/supplement rule sets.
///
/// `scope` is `gallery` or `wallpaper`. A gallery scope has N mutually exclusive
/// groups plus one `outside` row shared by all of them; a wallpaper scope has one
/// group per `WallpaperGroup`. The two scopes are stored side by side but never
/// share a row, so the wallpaper engine can evolve without moving gallery data.
class VisibleRangeRows extends Table {
  @override
  String get tableName => 'visible_ranges';

  TextColumn get id => text()();

  TextColumn get scope => text()();

  /// `group` (a selectable group) or `outside` (the scope-wide pool). The
  /// outside pool has no source role and is not offered as a browsable group.
  TextColumn get kind => text().withDefault(const Constant('group'))();

  /// Owner of the range: the group id, or `gallery.outside` for the outside
  /// pool. Wallpaper groups keep owning exactly one pool.
  TextColumn get ownerId => text().named('ownerId')();

  /// Group name. Empty means the scope's default label; a value starting with
  /// `@` is an ARB key, anything else is user text.
  TextColumn get name => text().withDefault(const Constant(''))();

  /// Display order inside the scope; the group number is derived from it.
  IntColumn get position => integer().withDefault(const Constant(0))();

  /// Legacy v18 base snapshot, read only by the v19 migration.
  ///
  /// The base became a `source` rule in v19; the columns stay one release so a
  /// rollback can still read the old shape. New writes leave them at their
  /// defaults.
  TextColumn get baseName => text().named('baseName').withDefault(const Constant(''))();

  /// Legacy v18 preset reference. See [baseName].
  TextColumn get basePresetId => text().named('basePresetId').withDefault(const Constant(''))();

  /// Legacy v18 base filters. See [baseName].
  TextColumn get baseFilters => text().named('baseFilters').withDefault(const Constant('[]'))();

  /// Legacy v18 base switch. See [baseName].
  BoolColumn get baseActive => boolean().named('baseActive').withDefault(const Constant(true))();

  /// Legacy v18 base surface marks. See [baseName].
  IntColumn get baseSurfaces => integer().named('baseSurfaces').withDefault(const Constant(0))();

  /// `intersectFirst` (restrictions before supplements) or `unionFirst`
  /// (supplements before restrictions).
  TextColumn get orderMode => text().named('orderMode').withDefault(const Constant('intersectFirst'))();

  /// Whether the group is listed and applied. A disabled group is kept as data.
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();

  BoolColumn get locked => boolean().withDefault(const Constant(false))();

  /// JSON of `VisibleRangePermissions`; null means the default (read-only with
  /// sharing allowed).
  TextColumn get permissions => text().nullable()();

  /// Absolute end of a temporary visibility session, or null when the group is
  /// not on a clock.
  IntColumn get expiresAt => integer().named('expiresAt').nullable()();

  /// Whether the group was created for one temporary session and is deleted
  /// when that session ends.
  BoolColumn get transient => boolean().withDefault(const Constant(false))();

  /// Group browsing returns to when the temporary session ends.
  TextColumn get returnToGroupId => text().named('returnToGroupId').nullable()();

  IntColumn get createdAt => integer().named('createdAt')();

  IntColumn get updatedAt => integer().named('updatedAt')();

  @override
  Set<Column> get primaryKey => {id};
}

/// One rule of a visible range. `kind` is `source` (OR between rules),
/// `restriction` (AND) or `supplement` (OR); a rule's own filters are AND-ed
/// together.
class VisibleRangeRuleRows extends Table {
  @override
  String get tableName => 'visible_range_rules';

  TextColumn get id => text()();

  TextColumn get rangeId => text().named('rangeId')();

  TextColumn get kind => text()();

  IntColumn get position => integer().withDefault(const Constant(0))();

  TextColumn get label => text().withDefault(const Constant(''))();

  /// Free-form user note, e.g. when and from what the rule was pinned.
  TextColumn get description => text().withDefault(const Constant(''))();

  /// JSON array of filter bodies.
  TextColumn get filters => text().withDefault(const Constant('[]'))();

  /// Whether the rule takes part in the gallery range.
  ///
  /// Wallpaper groups store their switch in [surfaces] instead: a condition is
  /// enabled on a surface by marking it, so this column is always true there.
  BoolColumn get active => boolean().withDefault(const Constant(true))();

  /// Which wallpaper surfaces use this rule, as a bit mask (`1` home, `2` lock).
  ///
  /// `0` is a condition kept in the pool but used by neither surface: the page
  /// still lists it so it can be switched back on.
  IntColumn get surfaces => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// One target the user has applied to a media set ("take out").
///
/// Rule ids are global and never reused, so remembering the id is enough to
/// point back at the rule later; a base has no id of its own, hence the
/// `base.<rangeId>` form. The table is the write-back menu's source: it lists
/// exactly the targets the user has ever opened a media set with, and a target
/// stays listed after a write-back so it can be updated again.
class VisibleRangeRuleUsageRows extends Table {
  @override
  String get tableName => 'visible_range_rule_usage';

  /// `rule.<ruleId>` or `base.<rangeId>`.
  TextColumn get id => text()();

  TextColumn get rangeId => text().named('rangeId')();

  /// Rule id, or empty for a legacy base target.
  TextColumn get targetId => text().named('targetId').withDefault(const Constant(''))();

  /// `base` (the source section), `restriction` or `supplement`.
  TextColumn get kind => text()();

  IntColumn get usedAt => integer().named('usedAt')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Small key/value state owned by the visible-range feature: the current
/// gallery range id, temporary-unlock flags, the one-time seed marker.
class VisibleRangeKeyValues extends Table {
  @override
  String get tableName => 'visible_range_state';

  TextColumn get key => text()();

  TextColumn get value => text().nullable()();

  @override
  Set<Column> get primaryKey => {key};
}
