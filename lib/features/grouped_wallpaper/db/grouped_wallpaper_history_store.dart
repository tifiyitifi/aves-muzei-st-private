import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_entry.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_limit.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:drift/drift.dart';

/// Persistence of the grouped wallpaper's usage history.
///
/// The history is written by the engine every time the photo on screen changes,
/// so the hot path is one upsert plus one prune in a transaction. Recording is
/// best-effort: the caller logs a failure instead of letting it cost the user
/// their wallpaper.
class GroupedWallpaperHistoryStore {
  final AppDatabase db;

  new(this.db);

  /// Records that [entryId] was shown in [groupId] on [surface] at [usedAt].
  ///
  /// The photo is de-duplicated per group and surface: showing it again only
  /// moves it to the front. After the write, the oldest rows beyond [limit] are
  /// dropped, so a lowered limit takes effect on the next shown photo rather
  /// than deleting anything now.
  Future<void> record({
    required int entryId,
    required String groupId,
    required String groupName,
    required int groupNumber,
    required int usedAt,
    required int limit,
    required WallpaperSurface surface,
  }) async {
    if (entryId <= 0) return;
    final max = GroupedWallpaperHistoryLimit.sanitize(limit);
    if (max <= 0) return;
    await db.transaction(() async {
      // One atomic upsert on the (entryId, groupId, surface) key. A read-then-
      // write would let the UI and the background isolate both see "no row" and
      // make one of them fail its insert on the unique constraint.
      await db
          .into(db.groupedWallpaperHistoryRows)
          .insert(
            GroupedWallpaperHistoryRowsCompanion.insert(
              entryId: entryId,
              groupId: groupId,
              usedAt: usedAt,
              groupName: Value(groupName),
              groupNumber: Value(groupNumber),
              surface: Value(surface.name),
            ),
            onConflict: DoUpdate(
              (old) => GroupedWallpaperHistoryRowsCompanion(
                groupName: Value(groupName),
                groupNumber: Value(groupNumber),
                usedAt: Value(usedAt),
              ),
              // The row is de-duplicated by this key, not by the autoincrement
              // id, so the conflict target has to name it.
              target: [
                db.groupedWallpaperHistoryRows.entryId,
                db.groupedWallpaperHistoryRows.groupId,
                db.groupedWallpaperHistoryRows.surface,
              ],
            ),
          );
      // Keep the newest `max` rows. `id` breaks ties so two photos shown in the
      // same millisecond still prune deterministically.
      await db.customStatement(
        'DELETE FROM grouped_wallpaper_history WHERE id NOT IN ('
        'SELECT id FROM grouped_wallpaper_history ORDER BY usedAt DESC, id DESC LIMIT ?)',
        [max],
      );
    });
  }

  /// The recorded photos, newest first.
  ///
  /// [groupIds] narrows the list to those groups; `null` means every group,
  /// including rows a deleted group left behind, while an empty set matches no
  /// row. [surfaces] narrows the list to those screens; `null` means both, while
  /// an empty set matches no row. [limit] caps the read, which is all a
  /// "previous lock photo" lookup needs.
  Future<List<GroupedWallpaperHistoryEntry>> load({Set<String>? groupIds, Set<WallpaperSurface>? surfaces, int? limit}) async {
    if (groupIds != null && groupIds.isEmpty) return const [];
    if (surfaces != null && surfaces.isEmpty) return const [];
    final query = db.select(db.groupedWallpaperHistoryRows)
      ..orderBy([
        (t) => OrderingTerm.desc(t.usedAt),
        (t) => OrderingTerm.desc(t.id),
      ]);
    if (groupIds != null) query.where((t) => t.groupId.isIn(groupIds));
    if (surfaces != null) query.where((t) => t.surface.isIn([for (final surface in surfaces) surface.name]));
    if (limit != null && limit > 0) query.limit(limit);
    return [for (final row in await query.get()) _toEntry(row)];
  }

  /// The distinct entry ids that match a usage condition.
  ///
  /// The search assist resolves the condition into a snapshot, so the returned
  /// set is deduplicated and the caller can serialize it into the filter. An
  /// empty [groupIds] means every group, including records a deleted group left
  /// behind; an empty [surfaces] means both surfaces.
  Future<Set<int>> entryIdsFor({Iterable<String> groupIds = const [], Iterable<WallpaperSurface> surfaces = const []}) async {
    final query = db.select(db.groupedWallpaperHistoryRows);
    if (groupIds.isNotEmpty) query.where((t) => t.groupId.isIn(groupIds.toList()));
    final selectedSurfaces = surfaces.isEmpty ? WallpaperSurface.values : surfaces;
    query.where((t) => t.surface.isIn([for (final surface in selectedSurfaces) surface.name]));
    final rows = await query.get();
    return {for (final row in rows) row.entryId};
  }

  /// Counts matching records; the set semantics match [load].
  Future<int> count({Set<String>? groupIds, Set<WallpaperSurface>? surfaces}) async {
    if (groupIds != null && groupIds.isEmpty) return 0;
    if (surfaces != null && surfaces.isEmpty) return 0;
    final count = db.groupedWallpaperHistoryRows.id.count();
    final query = db.selectOnly(db.groupedWallpaperHistoryRows)..addColumns([count]);
    if (groupIds != null) query.where(db.groupedWallpaperHistoryRows.groupId.isIn(groupIds));
    if (surfaces != null) query.where(db.groupedWallpaperHistoryRows.surface.isIn([for (final surface in surfaces) surface.name]));
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  /// Per-group record counts under the chosen screens, including deleted groups
  /// that still have rows. The content sheet reads this once per surface change
  /// instead of issuing one query per listed group.
  Future<Map<String, int>> countsByGroup({Set<WallpaperSurface>? surfaces}) async {
    if (surfaces != null && surfaces.isEmpty) return const {};
    final count = db.groupedWallpaperHistoryRows.id.count();
    final query = db.selectOnly(db.groupedWallpaperHistoryRows)
      ..addColumns([db.groupedWallpaperHistoryRows.groupId, count])
      ..groupBy([db.groupedWallpaperHistoryRows.groupId]);
    if (surfaces != null) query.where(db.groupedWallpaperHistoryRows.surface.isIn([for (final surface in surfaces) surface.name]));
    final rows = await query.get();
    final counts = <String, int>{};
    for (final row in rows) {
      final groupId = row.read(db.groupedWallpaperHistoryRows.groupId);
      if (groupId != null) counts[groupId] = row.read(count) ?? 0;
    }
    return counts;
  }

  /// Deletes the records of [groupId], or every group when it is null.
  Future<void> clear({String? groupId}) {
    final query = db.delete(db.groupedWallpaperHistoryRows);
    if (groupId != null) query.where((t) => t.groupId.equals(groupId));
    return query.go();
  }

  /// Deletes exactly the records named by [records].
  ///
  /// Only history rows go: the photos stay in the library. Rows are grouped by
  /// their `(groupId, surface)` scope and deleted in bounded chunks, so a large
  /// selection cannot exceed SQLite's bound-variable limit. Returns the number
  /// of rows actually removed.
  Future<int> deleteRecords(Iterable<GroupedWallpaperHistoryEntry> records) async {
    final byScope = <({String groupId, WallpaperSurface surface}), Set<int>>{};
    for (final record in records) {
      (byScope[(groupId: record.groupId, surface: record.surface)] ??= <int>{}).add(record.entryId);
    }
    if (byScope.isEmpty) return 0;
    const chunkSize = 400;
    var deleted = 0;
    await db.transaction(() async {
      for (final scope in byScope.entries) {
        final ids = scope.value.toList(growable: false);
        for (var start = 0; start < ids.length; start += chunkSize) {
          final end = start + chunkSize < ids.length ? start + chunkSize : ids.length;
          final query = db.delete(db.groupedWallpaperHistoryRows)
            ..where(
              (t) => t.groupId.equals(scope.key.groupId) & t.surface.equals(scope.key.surface.name) & t.entryId.isIn(ids.sublist(start, end)),
            );
          deleted += await query.go();
        }
      }
    });
    return deleted;
  }

  static GroupedWallpaperHistoryEntry _toEntry(GroupedWallpaperHistoryRow row) => GroupedWallpaperHistoryEntry(
    entryId: row.entryId,
    groupId: row.groupId,
    groupName: row.groupName,
    groupNumber: row.groupNumber,
    surface: WallpaperSurface.parse(row.surface),
    usedAt: row.usedAt,
  );
}
