import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:drift/drift.dart';

/// Owns the `batch_profiles` table.
///
/// The table is one global preset pool: every picker lists all rows, so a preset
/// added from any settings page is immediately available to the batch sheet. The
/// `kind` column only records which entry point seeded the row; the shortcut
/// bindings live in `BatchSettings`.
///
/// The normal batch seed is empty ("choose the actions"), while the share and
/// grouped wallpaper seeds start from refresh-time-only because their shortcuts
/// are a no-op copy with a fresh date.
class BatchProfileStore {
  /// Stable id of the seeded default profile.
  static const String defaultProfileId = 'default';

  static String defaultIdFor(BatchProfileKind kind) => kind == BatchProfileKind.batch ? defaultProfileId : '$defaultProfileId-${kind.name}';

  /// The action chain a fresh kind starts from.
  static String defaultActionsJsonFor(BatchProfileKind kind) => switch (kind) {
    BatchProfileKind.batch => '[]',
    BatchProfileKind.triage => encodeBatchActions([BatchActions.moveTo('Pictures/aves_batch_results/1')]),
    BatchProfileKind.share || BatchProfileKind.groupedWallpaper => encodeBatchActions([BatchActions.refreshTime()]),
  };

  /// The three move buckets a fresh sorting pad binds.
  static const List<String> triageSeedIds = ['triage-1', 'triage-2', 'triage-3'];

  final AppDatabase db;

  new(this.db);

  /// Every preset, in the order the pickers show them.
  Future<List<BatchProfile>> getProfiles() async {
    final query = db.select(db.batchProfileRows)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
        (t) => OrderingTerm.asc(t.id),
      ]);
    return (await query.get()).map(BatchProfile.fromRow).toList(growable: false);
  }

  /// Rows seeded by one entry point, used only to migrate the old per-kind
  /// active flag into a binding.
  Future<List<BatchProfile>> getProfilesOf(BatchProfileKind kind) async {
    final query = db.select(db.batchProfileRows)
      ..where((t) => t.kind.equals(kind.name))
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.createdAt),
      ]);
    return (await query.get()).map(BatchProfile.fromRow).toList(growable: false);
  }

  /// Seeds every entry point's default once, so the first picker that opens
  /// already shows the full pool.
  Future<void> ensureAllSeeded() async {
    for (final kind in BatchProfileKind.values) {
      await ensureSeeded(kind);
    }
  }

  /// Seeds the default profile once per kind.
  Future<void> ensureSeeded(BatchProfileKind kind) async {
    if (kind == BatchProfileKind.triage) {
      await _ensureTriageSeeded();
      return;
    }
    final existing = await (db.select(db.batchProfileRows)..where((t) => t.kind.equals(kind.name))..limit(1)).getSingleOrNull();
    if (existing != null) {
      await _upgradeSeededDefault(kind, existing);
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.into(db.batchProfileRows).insert(
      BatchProfileRowsCompanion.insert(
        id: defaultIdFor(kind),
        // Empty means "the localized default name"; the view resolves it from the
        // id so the database never stores a translated string.
        name: '',
        actionsJson: Value(defaultActionsJsonFor(kind)),
        kind: Value(kind.name),
        sortOrder: Value(kind.index),
        // Legacy: the binding is what selects a preset now. Keep the seed marked
        // so an old install can migrate its active row on first read.
        isActive: const Value(true),
        createdAt: now,
        updatedAt: now,
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  /// Seeds the three move buckets a fresh sorting pad binds.
  ///
  /// Seeding is all-or-nothing: once a triage row exists, a deleted bucket is
  /// the user's choice and is not resurrected on the next settings read.
  Future<void> _ensureTriageSeeded() async {
    final existing = await (db.select(db.batchProfileRows)..where((t) => t.kind.equals(BatchProfileKind.triage.name))).get();
    if (existing.isNotEmpty) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (var index = 0; index < triageSeedIds.length; index++) {
      final bucket = index + 1;
      await db.into(db.batchProfileRows).insert(
        BatchProfileRowsCompanion.insert(
          id: triageSeedIds[index],
          name: '$bucket',
          actionsJson: Value(encodeBatchActions([BatchActions.moveTo('Pictures/aves_batch_results/$bucket')])),
          kind: Value(BatchProfileKind.triage.name),
          sortOrder: Value(index),
          isActive: const Value(false),
          createdAt: now,
          updatedAt: now,
        ),
        mode: InsertMode.insertOrReplace,
      );
    }
  }

  /// The share kinds used to be seeded with an empty chain before their preset
  /// became the pad/share shortcut. Only the untouched seeded row is upgraded;
  /// a profile the user saved is never rewritten.
  Future<void> _upgradeSeededDefault(BatchProfileKind kind, BatchProfileRow existing) async {
    if (kind == BatchProfileKind.batch) return;
    if (existing.id != defaultIdFor(kind) || existing.actionsJson != '[]') return;
    await (db.update(db.batchProfileRows)..where((t) => t.id.equals(existing.id))).write(
      BatchProfileRowsCompanion(
        actionsJson: Value(defaultActionsJsonFor(kind)),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  Future<void> saveProfile(BatchProfile profile) async {
    await db.into(db.batchProfileRows).insert(
      BatchProfileRowsCompanion.insert(
        id: profile.id,
        name: profile.name,
        actionsJson: Value(profile.actionsJson),
        kind: Value(profile.kind.name),
        sortOrder: Value(profile.sortOrder),
        isActive: Value(profile.isActive),
        createdAt: profile.createdAt.millisecondsSinceEpoch,
        updatedAt: profile.updatedAt.millisecondsSinceEpoch,
      ),
      mode: InsertMode.insertOrReplace,
    );
  }

  Future<void> deleteProfile(String id) async {
    await (db.delete(db.batchProfileRows)..where((t) => t.id.equals(id))).go();
  }
}
