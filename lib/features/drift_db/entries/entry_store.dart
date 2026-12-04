import 'dart:typed_data';

import 'package:aves/features/collection_paging/query/collection_window_predicate.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/db_helpers.dart';
import 'package:aves/features/drift_db/entries/section_header.dart';
import 'package:aves/features/logging/log.dart';
import 'package:aves/features/logging/log_keys.dart';
import 'package:aves/features/stacking/model/stack_grouping.dart';
import 'package:aves/model/db/db.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/model/metadata/trash.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/ref/mime_types.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves_model/aves_model.dart';
import 'package:collection/collection.dart';
import 'package:drift/drift.dart';

const _log = AreaKeyLog(LogKeys.db);

/// Owns the `entry` table: CRUD, directory/origin loading, live search and
/// duplicate detection. Drift types never leave this store.
class EntryStore {
  static const _table = 'entry';
  static const _insertSliceMaxCount = 10000; // number of entries
  static const _rebuildSliceMaxCount = 5000; // number of rows per index rebuild slice

  /// Physical name of the maintained directory column (pinned via
  /// `.named('directory')` in `EntriesTable`, mirroring the legacy camelCase
  /// pins for raw-map access).
  static const String directoryColumn = 'directory';

  static const String _pathColumn = 'path';
  static const String _uriColumn = 'uri';

  /// Physical names of the maintained stack index columns (pinned via `.named`
  /// in `EntriesTable`, see `MigrationV4`).
  static const String baseNameColumn = 'baseName';
  static const String stackKeyColumn = 'stackKey';

  final AppDatabase db;

  /// In-flight burst-key rebuild, so concurrent views share a single pass.
  Future<void>? _rebuild;

  new(this.db);

  Future<int> maxId() async {
    final rows = await db.customSelect('SELECT MAX(id) AS maxId FROM $_table').get();
    return (rows.firstOrNull?.data['maxId'] as int?) ?? 0;
  }

  Future<void> clear() async {
    final count = await db.delete(db.entriesTable).go();
    _log.d('$runtimeType clear deleted $count rows');
  }

  Future<Set<AvesEntry>> load({int? origin, String? directory}) async {
    final variables = <Variable>[];
    var where = '';
    if (origin != null) {
      where = 'origin = ?';
      variables.add(Variable(origin));
    }

    final entries = <AvesEntry>{};
    if (directory != null) {
      final separator = pContext.separator;
      if (!directory.endsWith(separator)) {
        directory = '$directory$separator';
      }

      where = '${where.isNotEmpty ? '$where AND ' : ''}path LIKE ?';
      variables.add(Variable('$directory%'));
      final rows = await db.customSelect('SELECT * FROM $_table WHERE $where', variables: variables).get();

      final dirLength = directory.length;
      for (final row in rows) {
        // skip entries in subfolders
        final path = row.data['path'] as String?;
        if (path != null && !path.substring(dirLength).contains(separator)) {
          entries.add(AvesEntry.fromMap(row.data));
        }
      }
    } else {
      final rows = where.isNotEmpty ? await db.customSelect('SELECT * FROM $_table WHERE $where', variables: variables).get() : await selectAllRows(db, _table);
      for (final row in rows) {
        entries.add(AvesEntry.fromMap(row.data));
      }
    }

    return entries;
  }

  Future<Set<AvesEntry>> loadByIds(Set<int> ids) => selectByIds(db, _table, ids, AvesEntry.fromMap);

  /// Loads entries by URI, in chunks. Lets entry-free (paged) sources resolve
  /// a bounded set of URIs — e.g. a user selection to delete.
  Future<Set<AvesEntry>> loadByUris(Set<String> uris) async {
    final result = <AvesEntry>{};
    if (uris.isEmpty) return result;
    for (final slice in uris.slices(500)) {
      final variables = slice.map((_) => '?').join(',');
      final rows = await db.customSelect('SELECT * FROM $_table WHERE uri IN ($variables)', variables: [for (final uri in slice) Variable(uri)]).get();
      for (final row in rows) {
        result.add(AvesEntry.fromMap(row.data));
      }
    }
    return result;
  }

  /// Media-store ids whose file lives under one of [directories], for the
  /// obsolete sweep. Compared by prefix rather than `LIKE`, because `_` and `%`
  /// are wildcards in a path.
  Future<Set<int>> mediaStoreContentIdsUnder(Set<String> directories) async {
    final prefixes = {
      for (final directory in directories)
        if (directory.isNotEmpty) directory.endsWith(pContext.separator) ? directory : '$directory${pContext.separator}',
    };
    if (prefixes.isEmpty) return {};
    final conditions = prefixes.map((_) => 'substr(path, 1, ?) = ?').join(' OR ');
    final rows = await db.customSelect(
      'SELECT contentId FROM $_table WHERE contentId IS NOT NULL AND origin = ? AND ($conditions)',
      variables: [
        Variable.withInt(EntryOrigins.mediaStoreContent),
        for (final prefix in prefixes) ...[Variable.withInt(prefix.length), Variable.withString(prefix)],
      ],
    ).get();
    return {for (final row in rows) row.data['contentId'] as int};
  }

  /// Loads entries by MediaStore content id, in chunks. Used to resolve a
  /// bounded set of changed/deleted items (sync, delete) without loading the
  /// collection.
  Future<Set<AvesEntry>> loadByContentIds(Set<int> ids) async {
    final result = <AvesEntry>{};
    if (ids.isEmpty) return result;
    for (final slice in ids.slices(500)) {
      final rows = await db.customSelect('SELECT * FROM $_table WHERE contentId IN (${slice.join(',')})').get();
      for (final row in rows) {
        result.add(AvesEntry.fromMap(row.data));
      }
    }
    return result;
  }

  /// Counts entries missing catalog metadata rows (the catalog backlog),
  /// optionally limited to [predicate]'s scope.
  ///
  /// Mirrors the legacy `catalogEntriesTest` (`!entry.isCatalogued`): any entry
  /// without a metadata row counts, trashed or not, so the scope's own trash
  /// clause is deliberately not applied (see [_backlogWhere]).
  Future<int> countUncatalogued([CollectionWindowPredicate predicate = const CollectionWindowPredicate()]) async {
    final where = _backlogWhere(predicate, conditions: ['m.id IS NULL'], variables: const []);
    final rows = await db.customSelect(
      'SELECT COUNT(*) AS n ${_from(predicate, metadata: true)} WHERE ${where.conditions.join(' AND ')}',
      variables: where.variables,
    ).get();
    return (rows.firstOrNull?.data['n'] as int?) ?? 0;
  }

  /// Keyset page over entries missing metadata rows, for the background
  /// catalog worker, in album-then-id order. [after] is exclusive (pass
  /// [backlogStart] to begin); reruns skip finished rows, so an interrupted run
  /// resumes instead of restarting.
  ///
  /// [predicate] limits the page to one scope, so a view can be catalogued
  /// before the rest of the library.
  Future<List<BacklogCursor>> loadUncataloguedEntryIds({CollectionWindowPredicate predicate = const CollectionWindowPredicate(), required BacklogCursor after, required int limit}) async {
    if (limit <= 0) return [];
    final cursor = _afterCursor(after);
    final where = _backlogWhere(predicate, conditions: ['m.id IS NULL', cursor.condition], variables: cursor.variables);
    final rows = await db.customSelect(
      'SELECT $_cursorColumns ${_from(predicate, metadata: true)} WHERE ${where.conditions.join(' AND ')} ORDER BY $_cursorOrder LIMIT ?',
      variables: [...where.variables, Variable(limit)],
    ).get();
    return _cursorsOf(rows);
  }

  /// Keyset page over GPS entries missing address rows (the locate backlog).
  ///
  /// Same coordinate test as `AvesEntry.hasGps`: a row counts when either
  /// coordinate is non-zero, so entries without a metadata row at all are
  /// skipped here (they surface through [loadUncataloguedEntryIds] first).
  Future<List<BacklogCursor>> loadUnaddressedGpsIds({CollectionWindowPredicate predicate = const CollectionWindowPredicate(), required BacklogCursor after, required int limit}) async {
    if (limit <= 0) return [];
    final cursor = _afterCursor(after);
    final where = _backlogWhere(
      predicate,
      conditions: ['a.id IS NULL', '(COALESCE(m.latitude, 0) != 0 OR COALESCE(m.longitude, 0) != 0)', cursor.condition],
      variables: cursor.variables,
    );
    final rows = await db.customSelect(
      'SELECT $_cursorColumns ${_from(predicate, metadata: true, address: true)} WHERE ${where.conditions.join(' AND ')} ORDER BY $_cursorOrder LIMIT ?',
      variables: [...where.variables, Variable(limit)],
    ).get();
    return _cursorsOf(rows);
  }

  /// Keyset page over GPS entries missing *fine* addresses (the locate-places
  /// backlog).
  ///
  /// Unlike [loadUnaddressedGpsIds] (country pass: rows with no address row at
  /// all), this also selects country-only rows (`locality` and `adminArea`
  /// both null, as written by `setCountry`), which still need full reverse
  /// geocoding. Memory-side `hasFineAddress` additionally treats long
  /// `countryName`s as fine; such rows are selected here but no-op inside
  /// `locatePlace`, so the pass stays idempotent.
  Future<List<BacklogCursor>> loadUnlocatedGpsIds({CollectionWindowPredicate predicate = const CollectionWindowPredicate(), required BacklogCursor after, required int limit}) async {
    if (limit <= 0) return [];
    final cursor = _afterCursor(after);
    final where = _backlogWhere(
      predicate,
      conditions: ['(a.id IS NULL OR (a.locality IS NULL AND a.adminArea IS NULL))', '(COALESCE(m.latitude, 0) != 0 OR COALESCE(m.longitude, 0) != 0)', cursor.condition],
      variables: cursor.variables,
    );
    final rows = await db.customSelect(
      'SELECT $_cursorColumns ${_from(predicate, metadata: true, address: true)} WHERE ${where.conditions.join(' AND ')} ORDER BY $_cursorOrder LIMIT ?',
      variables: [...where.variables, Variable(limit)],
    ).get();
    return _cursorsOf(rows);
  }

  /// The sweep's ordering: the album bucket first (an empty string for a null
  /// directory, matching the maintained column), then the id. Album order keeps
  /// a sweep from leaving an album half catalogued, and gives a resumed run a
  /// natural place to continue.
  static const String _cursorOrder = "COALESCE(e.directory, ''), e.id";

  /// The cursor's own columns, aliased to match the sweep's ordering.
  static const String _cursorColumns = "e.id AS id, COALESCE(e.directory, '') AS dir";

  /// The exclusive keyset test of [after], as a condition plus its variables.
  static ({String condition, List<Variable> variables}) _afterCursor(BacklogCursor after) => (
        condition: "(COALESCE(e.directory, '') > ? OR (COALESCE(e.directory, '') = ? AND e.id > ?))",
        variables: [Variable(after.directory), Variable(after.directory), Variable(after.id)],
      );

  static List<BacklogCursor> _cursorsOf(List<QueryRow> rows) => [
        for (final row in rows) (directory: row.data['dir'] as String, id: row.data['id'] as int),
      ];

  /// Composes a backlog query's own conditions with the scope's filter atoms.
  ///
  /// The backlog deliberately ignores the scope's trash clause: the legacy
  /// `analyze` catalogues trashed entries too, and a scoped pass must not change
  /// what the unscoped pass would have done.
  ({List<String> conditions, List<Variable> variables}) _backlogWhere(CollectionWindowPredicate predicate, {required List<String> conditions, required List<Variable> variables}) {
    final result = <String>[...conditions];
    final vars = <Variable>[...variables];
    for (final fragment in predicate.conjunction) {
      result.add(fragment.sql);
      vars.addAll(fragment.variables);
    }
    return (conditions: result, variables: vars);
  }

  /// Count, total size and most recent `bestDate` of the entries matching
  /// [predicate].
  ///
  /// One query, so a filter tile (album group, dynamic album, ...) can show its
  /// aggregate without materializing its entries. `bestDate` is the same
  /// expression the window ordering uses.
  Future<({int count, int sizeBytes, int maxBestDate})> aggregate({required CollectionWindowPredicate predicate}) async {
    final where = _windowWhere(predicate: predicate);
    final from = _from(predicate, dateTaken: true);
    final rows = await db.customSelect(
      'SELECT COUNT(*) AS n, COALESCE(SUM(e.sizeBytes), 0) AS s, MAX($bestDateExpression) AS md $from ${where.sql}',
      variables: where.variables,
    ).get();
    final data = rows.firstOrNull?.data;
    return (
      count: (data?['n'] as int?) ?? 0,
      sizeBytes: (data?['s'] as int?) ?? 0,
      maxBestDate: (data?['md'] as int?) ?? 0,
    );
  }

  /// Counts the entries matching the window predicate.
  ///
  /// Built on the same [_windowWhere] predicate as [loadWindow], so the total
  /// reported to the UI always matches the rows a full walk would return. Only
  /// the tables the predicate actually reads are joined, so the whole-library
  /// probe stays a single-table scan.
  Future<int> count({CollectionWindowPredicate predicate = const CollectionWindowPredicate()}) async {
    final where = _windowWhere(predicate: predicate);
    final rows = await db.customSelect('SELECT COUNT(*) AS n ${_from(predicate)} ${where.sql}', variables: where.variables).get();
    return (rows.firstOrNull?.data['n'] as int?) ?? 0;
  }

  /// Counts the rows matching [predicate] that have no usable date.
  Future<int> countUndated({CollectionWindowPredicate predicate = const CollectionWindowPredicate()}) async {
    final where = _windowWhere(predicate: predicate, dateIsNull: true);
    final rows = await db.customSelect('SELECT COUNT(*) AS n ${_from(predicate, dateTaken: true)} ${where.sql}', variables: where.variables).get();
    return (rows.firstOrNull?.data['n'] as int?) ?? 0;
  }

  /// Counts every row the folder [directory] holds, whatever the current view
  /// shows.
  ///
  /// A whole-folder rename moves what the folder contains, while the album tile
  /// counts what the view shows, so the two are only comparable when this side
  /// ignores every scope predicate (visible range, hidden filters, locked
  /// vaults). Equality uses SQLite's default BINARY collation, which keeps two
  /// folders differing only in case apart.
  Future<int> countInDirectory(String directory) async {
    final rows = await db.customSelect(
      'SELECT COUNT(*) AS n FROM $_table WHERE $directoryColumn = ?',
      variables: [Variable(directory)],
    ).get();
    return (rows.firstOrNull?.data['n'] as int?) ?? 0;
  }

  /// Whether any row lives in a subdirectory of [directory].
  Future<bool> hasSubdirectoryEntries(String directory) async {
    if (directory.isEmpty) return false;
    final prefix = directory.endsWith(pContext.separator) ? directory : '$directory${pContext.separator}';
    final rows = await db.customSelect(
      'SELECT 1 AS n FROM $_table WHERE substr($_pathColumn, 1, ?) = ? AND $directoryColumn != ? LIMIT 1',
      variables: [Variable.withInt(prefix.length), Variable.withString(prefix), Variable.withString(directory)],
    ).get();
    return rows.isNotEmpty;
  }

  /// Rewrites the location of every row under [oldDirectory] to [newDirectory],
  /// answering how many rows changed.
  ///
  /// A native rename has already moved the files; this carries the database
  /// over so the rows keep their id, which is what favourites, covers, pins and
  /// bookmarks are keyed on. `path`, `directory` and the burst `stackKey` are
  /// prefixes of the folder, so they follow the same substitution. `uri` is
  /// rewritten only for `file:` rows: a MediaStore URI is the row's identity
  /// rather than a path, and a SAF document id is not a path this layer can
  /// rewrite.
  ///
  /// Both arguments are album paths without a trailing separator. The columns
  /// are derived (`_toRowMap`), so a second run matches no row and is a no-op.
  Future<int> renameDirectoryPrefix({required String oldDirectory, required String newDirectory}) async {
    if (oldDirectory.isEmpty || newDirectory.isEmpty || oldDirectory == newDirectory) return 0;
    final oldWithSeparator = '$oldDirectory${pContext.separator}';
    final newWithSeparator = '$newDirectory${pContext.separator}';
    final oldLength = oldWithSeparator.length;
    // A `file:` URI is the same path in percent-encoded form (the platform
    // builds it with `Uri.fromFile`), so the prefix is encoded before comparing.
    final oldUriPrefix = Uri.file(oldWithSeparator).toString();
    final newUriPrefix = Uri.file(newWithSeparator).toString();
    final uriPrefixLength = oldUriPrefix.length;

    final rows = await db.customUpdate(
      'UPDATE $_table SET '
      // `/a/b/c.jpg` -> `/new/c.jpg`
      '$_pathColumn = ? || substr($_pathColumn, ?), '
      // `/a/b` -> `/new`, `/a/b/sub` -> `/new/sub`
      '$directoryColumn = ? || substr($directoryColumn, ?), '
      // `stackKey` is `<directory>/<burst key>`, i.e. the same prefix as `path`
      '$stackKeyColumn = CASE WHEN $stackKeyColumn IS NULL THEN NULL ELSE ? || substr($stackKeyColumn, ?) END, '
      '$_uriColumn = CASE WHEN substr($_uriColumn, 1, ?) = ? THEN ? || substr($_uriColumn, ?) ELSE $_uriColumn END '
      'WHERE substr($_pathColumn, 1, ?) = ?',
      variables: [
        Variable(newWithSeparator), Variable(oldLength + 1),
        Variable(newDirectory), Variable(oldLength),
        Variable(newWithSeparator), Variable(oldLength + 1),
        Variable(uriPrefixLength), Variable(oldUriPrefix), Variable(newUriPrefix), Variable(uriPrefixLength + 1),
        Variable(oldLength), Variable(oldWithSeparator),
      ],
    );
    _log.d('$runtimeType renamed $rows rows from $oldDirectory to $newDirectory');
    return rows;
  }

  /// Loads one window of entries in collection order.
  ///
  /// `bestDate` mirrors `AvesEntry.bestDate`: the catalogued date first, then
  /// the source date, then the modification date. Secondary ordering is
  /// deterministic (`title`, then `id`) but only approximates the in-memory
  /// natural sort, which SQLite cannot express; items whose primary keys tie
  /// may sit in a different adjacency than in the legacy full-load path.
  ///
  /// The optional section predicates ([directoryEquals], [dateFromMillis] /
  /// [dateToMillis], [ratingEquals]) restrict the window to one section; they
  /// extend the same [_windowWhere] predicate, so section windows always agree
  /// with [loadSectionHeaders] and [count].
  Future<List<AvesEntry>> loadWindow({
    CollectionWindowPredicate predicate = const CollectionWindowPredicate(),
    String? directoryEquals,
    bool directoryEqualsNull = false,
    int? dateFromMillis,
    int? dateToMillis,
    int? ratingEquals,
    bool dateIsNull = false,
    required SortFactor sort,
    required bool reverse,
    required int limit,
    required int offset,
  }) async {
    if (limit <= 0) return [];
    final where = _windowWhere(
      predicate: predicate,
      directoryEquals: directoryEquals,
      directoryEqualsNull: directoryEqualsNull,
      dateFromMillis: dateFromMillis,
      dateToMillis: dateToMillis,
      ratingEquals: ratingEquals,
      dateIsNull: dateIsNull,
    );
    final key = _sortKey(sort);
    if (key == null) throw UnimplementedError('window loading is not defined for chip sorts: $sort');
    final joinMetadata = key.any((k) => k.expr.contains('m.')) || ratingEquals != null;
    final orderBy = 'ORDER BY ${key.map((k) => '${k.expr} ${_dir(descDefault: k.descDefault, reverse: reverse)}').join(', ')}';
    final from = _from(predicate, dateTaken: true, metadata: joinMetadata);
    final rows = await db.customSelect(
      'SELECT e.*, dt.dateMillis AS dateMillis, dt.timeZoneOffsetMinutes AS dateTimeZoneOffset, t.path AS trashPath, t.dateMillis AS trashDateMillis $from LEFT JOIN trash t ON t.id = e.id ${where.sql} $orderBy LIMIT ? OFFSET ?',
      variables: [...where.variables, Variable(limit), Variable(offset < 0 ? 0 : offset)],
    ).get();
    return [for (final row in rows) _entryFromWindowRow(row.data)];
  }

  /// One keyset page of the rows matching [predicate], in id order.
  ///
  /// A whole-scope walk (the stats aggregate) needs every row exactly once, but
  /// cannot hold them: id order is the only order a keyset can follow without an
  /// offset scan, so [afterId] is exclusive and pass 0 to start. Rows carry what
  /// a window row carries, so an entry built here equals a windowed one.
  Future<List<AvesEntry>> loadWalkWindow({
    required CollectionWindowPredicate predicate,
    required int afterId,
    required int limit,
  }) async {
    if (limit <= 0) return [];
    final where = _windowWhere(predicate: predicate);
    final rows = await db.customSelect(
      'SELECT e.*, dt.dateMillis AS dateMillis, dt.timeZoneOffsetMinutes AS dateTimeZoneOffset ${_from(predicate, dateTaken: true)} ${where.sql} AND e.id > ? ORDER BY e.id LIMIT ?',
      variables: [...where.variables, Variable(afterId), Variable(limit)],
    ).get();
    return [for (final row in rows) _entryFromWindowRow(row.data)];
  }

  /// Sort key of the collection order: one expression per key part, each with
  /// its default direction.
  ///
  /// Both [loadWindow]'s ORDER BY and [countBefore]'s tuple comparison build
  /// from this single definition, so an entry's index can never drift from the
  /// row order the UI pages through. Every key is *uniformly* directed (all
  /// parts share `descDefault`), which is what makes the row-value comparison
  /// in [countBefore] valid.
  ///
  /// Null for the chip sorts, which have no window ordering.
  static List<({String expr, bool descDefault})>? _sortKey(SortFactor sort) => switch (sort) {
        SortFactor.date => const [
            (expr: bestDateExpression, descDefault: true),
            (expr: 'e.title', descDefault: true),
            (expr: 'e.id', descDefault: true),
          ],
        SortFactor.albumItemName || SortFactor.path => const [
            (expr: 'e.path', descDefault: false),
            (expr: 'e.id', descDefault: false),
          ],
        SortFactor.rating => const [
            (expr: 'COALESCE(m.rating, 0)', descDefault: true),
            (expr: bestDateExpression, descDefault: true),
            (expr: 'e.id', descDefault: true),
          ],
        SortFactor.size => const [
            (expr: 'COALESCE(e.sizeBytes, 0)', descDefault: true),
            (expr: bestDateExpression, descDefault: true),
            (expr: 'e.id', descDefault: true),
          ],
        SortFactor.duration => const [
            (expr: 'COALESCE(e.durationMillis, 0)', descDefault: true),
            (expr: bestDateExpression, descDefault: true),
            (expr: 'e.id', descDefault: true),
          ],
        SortFactor.trashDate => const [
            // The bin's natural order. `t.dateMillis` is the deletion time; a
            // row missing it (an old orphan) falls back to the shooting date.
            (expr: 'COALESCE(t.dateMillis, $bestDateExpression)', descDefault: true),
            (expr: 'e.id', descDefault: true),
          ],
        SortFactor.chipName || SortFactor.count => null,
        // Random has no keyset-comparable column, but a seeded hash of the id is
        // a stable total order: the same window order across pages, and a new
        // order whenever the user re-randomises (`collectionSortRandomSeed`).
        SortFactor.random => [
            (expr: '((e.id * (${settings.collectionSortRandomSeed} * 2 + 1) * 1103515245) & 2147483647)', descDefault: false),
            (expr: 'e.id', descDefault: false),
          ],
      };

  /// Global index of the entry with [id] in the collection order of
  /// [predicate]: how many rows sort strictly before it. -1 when [id] is not in
  /// the view (or [sort] has no window ordering).
  ///
  /// Lets a viewer open on an entry without loading a single window: the target
  /// is located with the same expressions [loadWindow] orders by, in one count.
  Future<int> countBefore({
    required CollectionWindowPredicate predicate,
    required int id,
    required SortFactor sort,
    required bool reverse,
  }) async {
    final key = _sortKey(sort);
    if (key == null) return -1;

    // The entry must belong to the view for its index to mean anything.
    final inView = CollectionWindowPredicate(
      conjunction: [
        ...predicate.conjunction,
        (sql: 'e.id = ?', variables: [Variable(id)], requires: const <WindowTable>{}),
      ],
      trashedOnly: predicate.trashedOnly,
    );
    if (await count(predicate: inView) == 0) return -1;

    final joinMetadata = key.any((k) => k.expr.contains('m.'));
    final joinTrash = key.any((k) => k.expr.contains('t.'));
    final from = '${_from(predicate, dateTaken: true, metadata: joinMetadata)}${joinTrash ? ' LEFT JOIN trash t ON t.id = e.id' : ''}';
    final where = _windowWhere(predicate: predicate);
    final exprs = key.map((k) => k.expr).join(', ');
    final descending = _dir(descDefault: key.first.descDefault, reverse: reverse) == 'DESC';
    final targetWhere = where.sql.replaceFirst('WHERE ', 'WHERE e.id = ? AND ');
    final rows = await db.customSelect(
      'SELECT COUNT(*) AS n $from ${where.sql} AND (($exprs) ${descending ? '>' : '<'} (SELECT $exprs $from $targetWhere))',
      // Positional order: outer WHERE, then the subquery's id, then its WHERE.
      variables: [...where.variables, Variable(id), ...where.variables],
    ).get();
    return (rows.firstOrNull?.data['n'] as int?) ?? 0;
  }

  /// `ASC`/`DESC` for a sort whose default direction is [descDefault],
  /// flipped when the collection is reversed (a whole-list reversal).
  static String _dir({required bool descDefault, required bool reverse}) => (descDefault != reverse) ? 'DESC' : 'ASC';

  AvesEntry _entryFromWindowRow(Map<String, Object?> data) {
    final entry = AvesEntry.fromMap(data);
    // Same source as `CollectionSource._savedDates`: the catalogued date.
    entry.setCatalogDate(data['dateMillis'] as int?, data['dateTimeZoneOffset'] as int?);
    // Trash rows carry their restore details so bin actions keep working on
    // windowed entries without a separate lookup.
    final trashPath = data['trashPath'] as String?;
    final trashDateMillis = data['trashDateMillis'] as int?;
    if (trashPath != null && trashDateMillis != null) {
      entry.trashDetails = TrashDetails(id: entry.id, path: trashPath, dateMillis: trashDateMillis);
    }
    return entry;
  }

  /// Loads one header per group of the window predicate, in display order.
  ///
  /// `month`/`day` use the Gregorian calendar via `strftime` on the device
  /// local time (same basis as `dateTimeFromMillis`). Non-Gregorian calendars
  /// resolve in the slice instead: it computes bucket boundaries with
  /// `calendar.ops` and issues bounded `COUNT` queries per bucket, so SQL
  /// never needs to understand those calendars.
  Future<List<SectionHeader>> loadSectionHeaders({
    CollectionWindowPredicate predicate = const CollectionWindowPredicate(),
    required SectionGrouping grouping,
    required bool reverse,
  }) async {
    final where = _windowWhere(predicate: predicate);
    switch (grouping) {
      case SectionGrouping.album:
        // `IS NULL` first: legacy sorts a null directory as `''` (first in
        // ASC, last after a whole-list reversal), while SQLite would sort
        // NULLs first in both directions.
        final dir = reverse ? 'DESC' : 'ASC';
        final rows = await db.customSelect(
          'SELECT e.directory AS k, COUNT(*) AS n ${_from(predicate)} ${where.sql} GROUP BY e.directory ORDER BY e.directory IS NULL, e.directory $dir',
          variables: where.variables,
        ).get();
        return [for (final row in rows) SectionHeader.album(directory: row.data['k'] as String?, count: (row.data['n'] as int?) ?? 0)];
      case SectionGrouping.month:
      case SectionGrouping.day:
        // `bestDateIfSetExpression`, not the `0`-falling-back `bestDateExpression`:
        // an entry without a usable date has no month/day, and grouping it with
        // that fallback would invent a 1970 bucket. Those rows get their own
        // section instead of being dropped, so the header count still matches
        // the total the lens reports.
        const bestDateSecs = '$bestDateIfSetExpression / 1000';
        final parts = grouping == SectionGrouping.month ? "strftime('%Y', $bestDateSecs, 'unixepoch', 'localtime') AS y, strftime('%m', $bestDateSecs, 'unixepoch', 'localtime') AS m" : "strftime('%Y', $bestDateSecs, 'unixepoch', 'localtime') AS y, strftime('%m', $bestDateSecs, 'unixepoch', 'localtime') AS m, strftime('%d', $bestDateSecs, 'unixepoch', 'localtime') AS d";
        final dir = reverse ? 'ASC' : 'DESC';
        final rows = await db.customSelect(
          'SELECT $parts, COUNT(*) AS n ${_from(predicate, dateTaken: true)} ${where.sql} AND $bestDateIfSetExpression IS NOT NULL GROUP BY y, m${grouping == SectionGrouping.day ? ', d' : ''} ORDER BY y $dir, m $dir${grouping == SectionGrouping.day ? ', d $dir' : ''}',
          variables: where.variables,
        ).get();
        final headers = [
          for (final row in rows)
            if (grouping == SectionGrouping.month)
              SectionHeader.month(year: int.parse(row.data['y'] as String), month: int.parse(row.data['m'] as String), count: (row.data['n'] as int?) ?? 0)
            else
              SectionHeader.day(year: int.parse(row.data['y'] as String), month: int.parse(row.data['m'] as String), day: int.parse(row.data['d'] as String), count: (row.data['n'] as int?) ?? 0),
        ];
        // The catch-all follows the collection order's timeline edge: last when
        // dates descend (newest first), first when they ascend. Keeping it on
        // that edge is what makes its rows' global indexes agree with
        // `countEntriesBefore`, which orders the same undated rows by the same
        // date expression.
        final undated = await countUndated(predicate: predicate);
        if (undated > 0) {
          final noDate = SectionHeader.noDate(count: undated);
          if (reverse) {
            headers.insert(0, noDate);
          } else {
            headers.add(noDate);
          }
        }
        return headers;
      case SectionGrouping.rating:
        final rows = await db.customSelect(
          'SELECT COALESCE(m.rating, 0) AS k, COUNT(*) AS n ${_from(predicate, metadata: true)} ${where.sql} GROUP BY k ORDER BY k ${reverse ? 'ASC' : 'DESC'}',
          variables: where.variables,
        ).get();
        return [for (final row in rows) SectionHeader.rating(rating: (row.data['k'] as int?) ?? 0, count: (row.data['n'] as int?) ?? 0)];
      case SectionGrouping.single:
        return [SectionHeader.single(count: await count(predicate: predicate))];
      case SectionGrouping.noDate:
        final undated = await countUndated(predicate: predicate);
        return undated > 0 ? [SectionHeader.noDate(count: undated)] : const [];
    }
  }

  /// The display aspect ratio of every row the predicate and the section bounds
  /// admit, in collection order, as a compact channel.
  ///
  /// The mosaic layout packs a *whole section*, so it needs every ratio at once —
  /// but not the rows: four bytes each keeps a million within a few MB, where the
  /// entries themselves would not fit. The layout's row packing (the shared
  /// `MosaicSectionLayoutBuilder.computeMosaicRows`) runs over this list
  /// unchanged.
  ///
  /// `Float32List` rounds, where the in-memory getter does not; the layout works
  /// in pixels, so the precision is far below what it can show.
  Future<Float32List> loadRatioChannel({
    required CollectionWindowPredicate predicate,
    String? directoryEquals,
    bool directoryEqualsNull = false,
    int? dateFromMillis,
    int? dateToMillis,
    int? ratingEquals,
    bool dateIsNull = false,
    required SortFactor sort,
    required bool reverse,
  }) async {
    final key = _sortKey(sort);
    if (key == null) throw UnimplementedError('ratio channels are not defined for chip sorts: $sort');
    final where = _windowWhere(
      predicate: predicate,
      directoryEquals: directoryEquals,
      directoryEqualsNull: directoryEqualsNull,
      dateFromMillis: dateFromMillis,
      dateToMillis: dateToMillis,
      ratingEquals: ratingEquals,
      dateIsNull: dateIsNull,
    );
    final orderBy = 'ORDER BY ${key.map((k) => '${k.expr} ${_dir(descDefault: k.descDefault, reverse: reverse)}').join(', ')}';
    final joinTrash = key.any((k) => k.expr.contains('t.'));
    final from = '${_from(predicate, dateTaken: true, metadata: true)}${joinTrash ? ' LEFT JOIN trash t ON t.id = e.id' : ''}';
    final rows = await db.customSelect(
      'SELECT $displayAspectRatioExpression AS ratio $from ${where.sql} $orderBy',
      variables: where.variables,
    ).get();
    final ratios = Float32List(rows.length);
    for (var i = 0; i < rows.length; i++) {
      ratios[i] = (rows[i].data['ratio'] as num?)?.toDouble() ?? 1;
    }
    return ratios;
  }

  /// The local-time day of a row, as an SQLite day key (`YYYY-MM-DD`).
  ///
  /// Built from [bestDateIfSetExpression], so an entry without a usable date has
  /// no day at all: the legacy calendar grouping drops those rows (it groups by
  /// `dateOnly(bestDate)` and keeps the non-null keys).
  static const String _dayKey = "strftime('%Y-%m-%d', $bestDateIfSetExpression / 1000, 'unixepoch', 'localtime')";

  /// The `YYYY-MM-DD` key of a day, matching [_dayKey].
  static String dayKeyOf(DateTime day) => '${day.year.toString().padLeft(4, '0')}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';

  /// Number of days holding matching entries: the calendar projection's total.
  Future<int> countDays({required CollectionWindowPredicate predicate}) async {
    final where = _windowWhere(predicate: predicate);
    final rows = await db.customSelect(
      'SELECT COUNT(DISTINCT $_dayKey) AS n ${_from(predicate, dateTaken: true)} ${where.sql} AND $bestDateIfSetExpression IS NOT NULL',
      variables: where.variables,
    ).get();
    return (rows.firstOrNull?.data['n'] as int?) ?? 0;
  }

  /// One row per day, in day order, carrying the day's representative entry.
  ///
  /// The representative mirrors the legacy date stack: the day's entries sorted
  /// by their date, so the first is the oldest — and the newest when the view is
  /// reversed. SQLite returns the bare columns from the row that produced the
  /// aggregate, which is exactly that member.
  Future<List<AvesEntry>> loadDayWindow({
    required CollectionWindowPredicate predicate,
    int? dateFromMillis,
    int? dateToMillis,
    required bool reverse,
    required int limit,
    required int offset,
  }) async {
    if (limit <= 0) return [];
    final where = _windowWhere(predicate: predicate, dateFromMillis: dateFromMillis, dateToMillis: dateToMillis);
    final dir = reverse ? 'ASC' : 'DESC';
    final from = _from(predicate, dateTaken: true);
    final rows = await db.customSelect(
      'SELECT e.*, dt.dateMillis AS dateMillis, dt.timeZoneOffsetMinutes AS dateTimeZoneOffset, t.path AS trashPath, t.dateMillis AS trashDateMillis, '
      '${reverse ? 'MAX' : 'MIN'}($bestDateIfSetExpression) AS dayMillis '
      '$from LEFT JOIN trash t ON t.id = e.id '
      '${where.sql} AND $bestDateIfSetExpression IS NOT NULL '
      'GROUP BY $_dayKey ORDER BY dayMillis $dir, e.id $dir LIMIT ? OFFSET ?',
      variables: [...where.variables, Variable(limit), Variable(offset < 0 ? 0 : offset)],
    ).get();
    return [for (final row in rows) _entryFromWindowRow(row.data)];
  }

  /// Month headers of the calendar projection, each counting the *days* it holds
  /// rather than the entries, so its counts match the day rows.
  Future<List<SectionHeader>> loadDaySectionHeaders({
    required CollectionWindowPredicate predicate,
    required bool reverse,
  }) async {
    final where = _windowWhere(predicate: predicate);
    const bestDateSecs = '$bestDateIfSetExpression / 1000';
    final dir = reverse ? 'ASC' : 'DESC';
    final rows = await db.customSelect(
      "SELECT strftime('%Y', $bestDateSecs, 'unixepoch', 'localtime') AS y, "
      "strftime('%m', $bestDateSecs, 'unixepoch', 'localtime') AS m, "
      'COUNT(DISTINCT $_dayKey) AS n '
      '${_from(predicate, dateTaken: true)} ${where.sql} AND $bestDateIfSetExpression IS NOT NULL '
      'GROUP BY y, m ORDER BY y $dir, m $dir',
      variables: where.variables,
    ).get();
    return [
      for (final row in rows)
        SectionHeader.month(year: int.parse(row.data['y'] as String), month: int.parse(row.data['m'] as String), count: (row.data['n'] as int?) ?? 0),
    ];
  }

  /// Row index of the entry with [id] in the calendar projection: how many days
  /// sort strictly before the entry's day. -1 when [id] is not in the view.
  Future<int> countDaysBefore({
    required CollectionWindowPredicate predicate,
    required int id,
    required bool reverse,
  }) async {
    final inView = CollectionWindowPredicate(
      conjunction: [
        ...predicate.conjunction,
        (sql: 'e.id = ?', variables: [Variable(id)], requires: const <WindowTable>{}),
      ],
      trashedOnly: predicate.trashedOnly,
    );
    // A day count, not an entry count: an undated entry is in the view but in no
    // day, so it has no row index to report.
    if (await countDays(predicate: inView) == 0) return -1;

    final where = _windowWhere(predicate: predicate);
    final from = _from(predicate, dateTaken: true);
    // The day order is descending unless the whole list is reversed, so a day
    // *before* the target is the newer one.
    final comparison = reverse ? '<' : '>';
    final targetWhere = where.sql.replaceFirst('WHERE ', 'WHERE e.id = ? AND ');
    final rows = await db.customSelect(
      'SELECT COUNT(DISTINCT $_dayKey) AS n $from ${where.sql} AND $bestDateIfSetExpression IS NOT NULL '
      'AND $_dayKey $comparison (SELECT $_dayKey $from $targetWhere)',
      variables: [...where.variables, Variable(id), ...where.variables],
    ).get();
    return (rows.firstOrNull?.data['n'] as int?) ?? 0;
  }

  /// The entries of each of [days], keyed by the day, in the legacy stack order
  /// (the day's entries by date, so the representative comes first).
  ///
  /// Here rather than in `stackTileId` because a day stack is a property of the
  /// calendar layout, not of the persisted stack index: it must not hide rows
  /// from any other view.
  Future<Map<DateTime, List<AvesEntry>>> loadDayMembers({
    required CollectionWindowPredicate predicate,
    required Set<DateTime> days,
    required bool reverse,
  }) async {
    if (days.isEmpty) return const {};
    final keys = [for (final day in days) dayKeyOf(day)];
    final placeholders = keys.map((_) => '?').join(',');
    final where = _windowWhere(predicate: predicate);
    final rows = await db.customSelect(
      'SELECT e.*, dt.dateMillis AS dateMillis, dt.timeZoneOffsetMinutes AS dateTimeZoneOffset, t.path AS trashPath, t.dateMillis AS trashDateMillis, $_dayKey AS dayKey '
      '${_from(predicate, dateTaken: true)} LEFT JOIN trash t ON t.id = e.id '
      '${where.sql} AND $_dayKey IN ($placeholders) '
      'ORDER BY dayKey, $bestDateIfSetExpression ${reverse ? 'DESC' : 'ASC'}',
      variables: [...where.variables, for (final key in keys) Variable(key)],
    ).get();
    final members = <DateTime, List<AvesEntry>>{};
    for (final row in rows) {
      final day = _dayOfKey(row.data['dayKey'] as String);
      members.putIfAbsent(day, () => []).add(_entryFromWindowRow(row.data));
    }
    return members;
  }

  /// The day behind a `YYYY-MM-DD` key of [dayKeyOf], as a local date.
  static DateTime _dayOfKey(String key) {
    final parts = key.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
  }

  /// `FROM` clause for the standard window aliases, joining only the tables the
  /// predicate or the query needs (`dt`/`m`/`a`).
  String _from(CollectionWindowPredicate predicate, {bool dateTaken = false, bool metadata = false, bool address = false}) {    final requires = predicate.requires;
    final buffer = StringBuffer('FROM $_table e');
    if (dateTaken || requires.contains(WindowTable.dateTaken)) buffer.write(' LEFT JOIN dateTaken dt ON dt.id = e.id');
    if (metadata || requires.contains(WindowTable.metadata)) buffer.write(' LEFT JOIN metadata m ON m.id = e.id');
    if (address || requires.contains(WindowTable.address)) buffer.write(' LEFT JOIN address a ON a.id = e.id');
    return buffer.toString();
  }

  /// Shared predicate for [count], [loadWindow] and [loadSectionHeaders].
  ///
  /// Composes the trash scope, the compiled filter atoms and the optional
  /// section bounds with `AND`. The stored-album atom already restricts to
  /// direct children (`e.directory = ?`), matching the maintained `directory`
  /// column and the album section grouping.
  ({String sql, List<Variable> variables}) _windowWhere({
    required CollectionWindowPredicate predicate,
    String? directoryEquals,
    bool directoryEqualsNull = false,
    int? dateFromMillis,
    int? dateToMillis,
    int? ratingEquals,
    bool dateIsNull = false,
  }) {
    final conditions = <String>[predicate.trashedOnly ? 'e.trashed != 0' : 'e.trashed = 0'];
    final variables = <Variable>[];
    for (final fragment in predicate.conjunction) {
      conditions.add(fragment.sql);
      variables.addAll(fragment.variables);
    }
    if (directoryEqualsNull) {
      conditions.add('e.directory IS NULL');
    } else if (directoryEquals != null) {
      conditions.add('e.directory = ?');
      variables.add(Variable(directoryEquals));
    }
    if (dateIsNull) {
      conditions.add('$bestDateIfSetExpression IS NULL');
    } else if (dateFromMillis != null || dateToMillis != null) {
      const bestDate = bestDateExpression;
      if (dateFromMillis != null) {
        conditions.add('$bestDate >= ?');
        variables.add(Variable(dateFromMillis));
      }
      if (dateToMillis != null) {
        conditions.add('$bestDate < ?');
        variables.add(Variable(dateToMillis));
      }
    }
    if (ratingEquals != null) {
      conditions.add('COALESCE(m.rating, 0) = ?');
      variables.add(Variable(ratingEquals));
    }
    return (sql: 'WHERE ${conditions.join(' AND ')}', variables: variables);
  }

  Future<void> insertAll(Set<AvesEntry> entries) async {
    if (entries.isEmpty) return;
    final stopwatch = Stopwatch()..start();
    var inserted = 0;
    // slice entries to avoid memory issues
    for (final slice in entries.slices(_insertSliceMaxCount)) {
      _log.d('$runtimeType inserting slice of [${inserted + 1}, ${inserted + slice.length}] entries');
      await db.batch((batch) {
        for (final entry in slice) {
          // A file reported twice must not take a second row (see
          // `MigrationV16`), and `INSERT OR REPLACE` would go further and delete
          // the row the second report collides with, taking the id favourites,
          // covers and pins are keyed on. A rejected duplicate is a no-op.
          batchInsertIgnore(batch, db.entriesTable, _toRowMap(entry));
        }
      });
      inserted += slice.length;
    }
    await reindexStacks(entries);
    _log.d('$runtimeType insert complete in ${stopwatch.elapsed.inMilliseconds}ms for ${entries.length} entries');
  }

  Future<void> update(int id, AvesEntry entry) async {
    // A move changes the row's group, so the *previous* group has to be
    // reindexed as well.
    final oldRows = await db.customSelect('SELECT path FROM $_table WHERE id = ?', variables: [Variable(id)]).get();
    final oldPath = oldRows.firstOrNull?.data['path'] as String?;
    await db.batch((batch) {
      batch.deleteWhere(db.entriesTable, (t) => t.id.equals(id));
      batchInsertReplace(batch, db.entriesTable, _toRowMap(entry));
    });
    await reindexPaths([oldPath, entry.path]);
  }

  /// Row map for writes: the upstream serializer plus the maintained
  /// `directory`, `baseName` and `stackKey` columns (see `MigrationV3`/`V4`).
  ///
  /// `stackTileId` is deliberately absent: which member of a group shows is
  /// settled over the whole group by [reindexStacks].
  Map<String, Object?> _toRowMap(AvesEntry entry) {
    final directory = directoryOf(entry.path);
    final baseName = StackGrouping.baseNameOf(entry.path);
    return {
      ...entry.toDatabaseMap(),
      directoryColumn: directory,
      baseNameColumn: baseName,
      stackKeyColumn: StackGrouping.stackKeyOf(directory: directory, baseName: baseName, patterns: burstPatterns.toList()),
    };
  }

  /// The burst patterns stack keys are built from.
  Set<String> get burstPatterns => settings.collectionBurstPatterns;

  /// The paths of the rows [ids], read before a caller deletes them.
  ///
  /// A delete is the one change the write path cannot see afterwards — the rows
  /// carry their group identity — so the captured paths are fed back to
  /// [reindexPaths] to settle the groups that lose a row.
  Future<List<String?>> pathsOf(Set<int> ids) async {
    final paths = <String?>[];
    for (final slice in ids.slices(500)) {
      final placeholders = slice.map((_) => '?').join(',');
      final rows = await db.customSelect(
        'SELECT path FROM $_table WHERE id IN ($placeholders)',
        variables: [for (final id in slice) Variable(id)],
      ).get();
      paths.addAll([for (final row in rows) row.data['path'] as String?]);
    }
    return paths;
  }

  /// Recomputes the stack tiles of the groups [entries] belong to.
  ///
  /// Called right after a write batch, and after a delete through [pathsOf]:
  /// which member of a group shows is a group-level decision, so inserting a
  /// burst frame, moving an entry between groups, or deleting the row that held
  /// the tile can hand the tile to another row.
  Future<void> reindexStacks(Iterable<AvesEntry> entries) => reindexPaths(entries.map((entry) => entry.path));

  /// [reindexStacks] over paths, for callers that only have paths.
  Future<void> reindexPaths(Iterable<String?> paths) async {
    final keys = <String>{};
    final pairs = <(String?, String?)>{};
    for (final path in paths) {
      final directory = directoryOf(path);
      final baseName = StackGrouping.baseNameOf(path);
      final key = StackGrouping.stackKeyOf(directory: directory, baseName: baseName, patterns: burstPatterns.toList());
      if (key != null) {
        keys.add(key);
      } else {
        pairs.add((directory, baseName));
      }
    }
    for (final key in keys) {
      await _applyGroupTiles(await _burstGroupRows(key), hasBurstKey: true);
    }
    for (final pair in pairs) {
      await _applyGroupTiles(await _directoryPairRows(pair.$1, pair.$2), hasBurstKey: false);
    }
  }

  /// Fills the stack index for rows written before it existed (legacy imports,
  /// pre-v4 writes), then settles every group.
  ///
  /// `baseName` and `stackKey` cannot be derived in SQL, so the rows are read in
  /// bounded chunks and rewritten in place. Used by `MigrationV4` and by the
  /// legacy import, which copies rows that predate the maintained columns.
  Future<void> backfillStackIndex() async {
    const chunkSize = 500;
    while (true) {
      final rows = await db.customSelect('SELECT id, path FROM $_table WHERE baseName IS NULL AND path IS NOT NULL LIMIT $chunkSize').get();
      if (rows.isEmpty) break;
      await db.batch((batch) {
        for (final row in rows) {
          final path = row.data['path'] as String;
          final directory = directoryOf(path);
          final baseName = StackGrouping.baseNameOf(path);
          batch.update(
            db.entriesTable,
            EntriesTableCompanion(
              baseName: Value(baseName),
              stackKey: Value(StackGrouping.stackKeyOf(directory: directory, baseName: baseName, patterns: burstPatterns.toList())),
            ),
            where: (t) => t.id.equals(row.data['id'] as int),
          );
        }
      });
    }
    await reindexAllStacks();
  }

  /// Recomputes every stack group in the table (used by `MigrationV4`).
  Future<void> reindexAllStacks() async {
    final keys = await db.customSelect('SELECT DISTINCT stackKey FROM $_table WHERE stackKey IS NOT NULL').get();
    for (final row in keys) {
      await _applyGroupTiles(await _burstGroupRows(row.data['stackKey'] as String), hasBurstKey: true);
    }
    // Rows without a burst key can still form a developed-raw pair, and only
    // those two mime groups can.
    final mimes = [...MimeTypes.rawImages, ...MimeTypes.developedRawImages];
    final placeholders = mimes.map((_) => '?').join(',');
    final pairs = await db.customSelect(
      'SELECT DISTINCT e.directory AS directory, e.baseName AS baseName FROM $_table e '
      'LEFT JOIN metadata m ON m.id = e.id '
      'WHERE e.stackKey IS NULL AND e.baseName IS NOT NULL AND COALESCE(m.mimeType, e.mimeType) IN ($placeholders)',
      variables: [for (final mime in mimes) Variable(mime)],
    ).get();
    for (final row in pairs) {
      await _applyGroupTiles(await _directoryPairRows(row.data['directory'] as String?, row.data['baseName'] as String?), hasBurstKey: false);
    }
  }

  /// Recomputes every row's burst key after the configured patterns changed, then
  /// settles the tiles again.
  ///
  /// A row's key depends only on its own name, but a change of patterns can
  /// reshape every group, so this is a full rewrite. It runs in bounded slices,
  /// skips rows whose key stands, and serializes concurrent callers (every paged
  /// view asks for it) onto one pass.
  Future<void> rebuildStackKeys() {
    final running = _rebuild;
    if (running != null) return running;
    return _rebuild = _doRebuildStackKeys().whenComplete(() => _rebuild = null);
  }

  Future<void> _doRebuildStackKeys() async {
    final patterns = burstPatterns.toList();
    var lastId = 0;
    var changed = false;
    while (true) {
      final rows = await db.customSelect(
        'SELECT id, path, $stackKeyColumn AS stackKey FROM $_table WHERE id > ? ORDER BY id LIMIT $_rebuildSliceMaxCount',
        variables: [Variable(lastId)],
      ).get();
      if (rows.isEmpty) break;
      lastId = rows.last.data['id'] as int;
      final updates = <int, String?>{};
      for (final row in rows) {
        final path = row.data['path'] as String?;
        final key = StackGrouping.stackKeyOf(directory: directoryOf(path), baseName: StackGrouping.baseNameOf(path), patterns: patterns);
        final id = row.data['id'] as int;
        if (key != row.data['stackKey']) {
          updates[id] = key;
        }
      }
      if (updates.isEmpty) continue;
      changed = true;
      await db.batch((batch) {
        updates.forEach((id, key) {
          batch.update(db.entriesTable, EntriesTableCompanion(stackKey: Value(key)), where: (t) => t.id.equals(id));
        });
      });
    }
    if (!changed) return;
    // Group shapes changed, so every tile is settled from scratch: a row that
    // left a group must not keep pointing at a member that stayed behind.
    await db.update(db.entriesTable).write(const EntriesTableCompanion(stackTileId: Value(null)));
    await reindexAllStacks();
  }

  /// Whether any entry hides behind a stack tile.
  Future<bool> hasStacks() async {
    final rows = await db.customSelect('SELECT 1 FROM $_table WHERE stackTileId IS NOT NULL LIMIT 1').get();
    return rows.isNotEmpty;
  }

  /// The stacks the tiles [ids] show, keyed by the tile's id.
  ///
  /// A hidden member points at its tile through `stackTileId`, so one indexed
  /// lookup covers burst frames and hidden raw siblings alike. Each list starts
  /// with the tile and is ordered the way the legacy stack shows it: a burst by
  /// natural name, a developed image before its raws.
  Future<Map<int, List<AvesEntry>>> loadStackMembers(Set<int> ids) async {
    if (ids.isEmpty) return const {};
    final placeholders = ids.map((_) => '?').join(',');
    final rows = await db.customSelect(
      'SELECT e.*, COALESCE(m.mimeType, e.mimeType) AS stackMime FROM $_table e '
      'LEFT JOIN metadata m ON m.id = e.id '
      'WHERE e.id IN ($placeholders) OR e.stackTileId IN ($placeholders)',
      variables: [for (final id in ids) Variable(id), for (final id in ids) Variable(id)],
    ).get();
    final byTile = <int, List<({AvesEntry entry, String? mimeType, bool isBurst})>>{};
    for (final row in rows) {
      final entry = AvesEntry.fromMap(row.data);
      final tileId = (row.data['stackTileId'] as int?) ?? entry.id;
      byTile
          .putIfAbsent(tileId, () => [])
          .add((entry: entry, mimeType: row.data['stackMime'] as String?, isBurst: row.data['stackKey'] != null));
    }
    final stacks = <int, List<AvesEntry>>{};
    byTile.forEach((tileId, group) {
      // A lone row is not a stack.
      if (group.length < 2) return;
      final sorted = List.of(group);
      if (group.first.isBurst) {
        sorted.sort((a, b) => StackGrouping.compareNames(pathA: a.entry.path, pathB: b.entry.path));
      } else {
        sorted.sort((a, b) {
          final c = _developedRank(b.mimeType).compareTo(_developedRank(a.mimeType));
          return c != 0 ? c : StackGrouping.compareNames(pathA: a.entry.path, pathB: b.entry.path);
        });
      }
      stacks[tileId] = [for (final row in sorted) row.entry];
    });
    return stacks;
  }

  static int _developedRank(String? mimeType) => mimeType != null && MimeTypes.developedRawImages.contains(mimeType) ? 1 : 0;

  /// Rows of one burst group, with the mime type the stack policy reads.
  Future<List<StackRow>> _burstGroupRows(String stackKey) => _groupRows('e.stackKey = ?', [Variable(stackKey)]);

  /// Rows sharing a directory and base name: the developed-raw pairing.
  Future<List<StackRow>> _directoryPairRows(String? directory, String? baseName) {
    if (baseName == null) return Future.value(const <StackRow>[]);
    return _groupRows(
      '${directory == null ? 'e.directory IS NULL' : 'e.directory = ?'} AND e.baseName = ?',
      [if (directory != null) Variable(directory), Variable(baseName)],
    );
  }

  /// Rows of one stack group, with the mime type the stack policy reads.
  Future<List<StackRow>> _groupRows(String where, List<Variable> variables) async {
    final rows = await db.customSelect(
      'SELECT e.id AS id, e.path AS path, COALESCE(m.mimeType, e.mimeType) AS mimeType '
      'FROM $_table e LEFT JOIN metadata m ON m.id = e.id WHERE $where',
      variables: variables,
    ).get();
    return [
      for (final row in rows)
        (id: row.data['id'] as int, path: row.data['path'] as String?, mimeType: row.data['mimeType'] as String?),
    ];
  }

  /// Writes `stackTileId` for the rows of one group.
  Future<void> _applyGroupTiles(List<StackRow> rows, {required bool hasBurstKey}) async {
    if (rows.isEmpty) return;
    final tiles = StackGrouping.tileIds(rows, hasBurstKey: hasBurstKey);
    final selfShowing = <int>[];
    final membersByTile = <int, List<int>>{};
    for (final row in rows) {
      final tileId = tiles[row.id];
      if (tileId == null) {
        selfShowing.add(row.id);
      } else {
        membersByTile.putIfAbsent(tileId, () => []).add(row.id);
      }
    }
    await db.batch((batch) {
      if (selfShowing.isNotEmpty) {
        batch.update(db.entriesTable, const EntriesTableCompanion(stackTileId: Value(null)), where: (t) => t.id.isIn(selfShowing));
      }
      membersByTile.forEach((tileId, ids) {
        batch.update(db.entriesTable, EntriesTableCompanion(stackTileId: Value(tileId)), where: (t) => t.id.isIn(ids));
      });
    });
  }

  /// Raw single-level parent directory of [path], or null for path-less rows.
  ///
  /// This is the exact value `AvesEntry.directory` feeds to `entryDirRepo`
  /// (before filesystem disambiguation), so header keys and row grouping agree.
  static String? directoryOf(String? path) => path == null ? null : pContext.dirname(path);

  Future<Set<AvesEntry>> searchLive(String query, {int? limit}) async {
    final variables = <Variable>[Variable('%$query%'), Variable('%$query%'), const Variable(0)];
    final limitClause = limit != null ? ' LIMIT ?' : '';
    if (limit != null) variables.add(Variable(limit));
    final rows = await db.customSelect(
      'SELECT * FROM $_table WHERE (title LIKE ? OR path LIKE ?) AND trashed = ? ORDER BY sourceDateTakenMillis DESC$limitClause',
      variables: variables,
    ).get();
    return rows.map((row) => AvesEntry.fromMap(row.data)).toSet();
  }

  Future<Set<AvesEntry>> searchDuplicates(int origin, Set<AvesEntry>? entries) async {
    var where = 'origin = ? AND trashed = ?';
    final variables = <Variable>[Variable(origin), const Variable(0)];
    if (entries != null) {
      where += ' AND contentId IN (${entries.map((v) => v.contentId).join(',')})';
    }
    final rows = await db.customSelect(
      'SELECT *, MAX(id) AS id FROM $_table WHERE $where GROUP BY contentId HAVING COUNT(id) > 1',
      variables: variables,
    ).get();
    final duplicates = rows.map((row) => AvesEntry.fromMap(row.data)).toSet();
    if (duplicates.isNotEmpty) {
      _log.d('$runtimeType found duplicates=$duplicates');
    }
    // returns most recent duplicate for each duplicated content ID
    return duplicates;
  }

  void deleteInBatch(Batch batch, int id) {
    batch.deleteWhere(db.entriesTable, (t) => t.id.equals(id));
  }
}
