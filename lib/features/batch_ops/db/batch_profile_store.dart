import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_store.dart';
import 'package:collection/collection.dart';
import 'package:drift/drift.dart';

/// Owns the `batch_profiles` table.
///
/// The table is one global preset pool: every picker lists all rows, so a preset
/// added from any settings page is immediately available to the batch sheet. The
/// `kind` column only records which entry point seeded the row; the shortcut
/// bindings live in `BatchSettings`.
///
/// The normal batch seed is empty ("choose the actions"), while the share and
/// grouped wallpaper seeds also start empty: with a share sink an empty chain is
/// already "copy the bytes", and the sink stamps the copy's time.
class BatchProfileStore {
  /// Stable id of the seeded default profile.
  static const String defaultProfileId = 'default';

  static String defaultIdFor(BatchProfileKind kind) => kind == BatchProfileKind.batch ? defaultProfileId : '$defaultProfileId-${kind.name}';

  /// The sink a fresh kind starts with.
  static String defaultSinkIdFor(BatchProfileKind kind) => BatchSink.defaultIdForKind(kind.name);

  /// The action chain a fresh kind starts from.
  static String defaultActionsJsonFor(BatchProfileKind kind) => switch (kind) {
    BatchProfileKind.batch => '[]',
    BatchProfileKind.triage => encodeBatchActions([BatchActions.moveTo(triageSeedRelativePath(1))]),
    BatchProfileKind.share || BatchProfileKind.groupedWallpaper => '[]',
  };

  /// The three move buckets a fresh sorting pad binds.
  static const List<String> triageSeedIds = ['triage-1', 'triage-2', 'triage-3'];

  /// High-water mark of the preset serials, kept in `appMeta` so a deleted
  /// preset does not let the next one reuse its number in monotonic mode.
  static const String presetSerialNextKey = 'batch.presetSerialNext';

  /// The move target of one triage seed, relative to the primary storage root.
  static String triageSeedRelativePath(int bucket) => 'Pictures/aves_batch_results/sample move $bucket';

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
        sinkId: Value(defaultSinkIdFor(kind)),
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
    if (existing.isNotEmpty) {
      await _upgradeTriageSeeds(existing);
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    for (var index = 0; index < triageSeedIds.length; index++) {
      final bucket = index + 1;
      await db.into(db.batchProfileRows).insert(
        BatchProfileRowsCompanion.insert(
          id: triageSeedIds[index],
          // Empty means "the localized sample-move label"; the id tells the
          // three buckets apart in the view.
          name: '',
          actionsJson: Value(encodeBatchActions([BatchActions.moveTo(triageSeedRelativePath(bucket))])),
          kind: Value(BatchProfileKind.triage.name),
          sinkId: const Value(BatchSink.noneId),
          sortOrder: Value(index),
          isActive: const Value(false),
          createdAt: now,
          updatedAt: now,
        ),
        mode: InsertMode.insertOrReplace,
      );
    }
  }

  /// Renames an untouched old triage seed (`1/2/3` moving into `.../1`) to the
  /// explicit `sample move` label and folder. A row the user renamed or retargeted
  /// is left alone, and the old folders on disk are never moved.
  Future<void> _upgradeTriageSeeds(List<BatchProfileRow> rows) async {
    for (var index = 0; index < triageSeedIds.length; index++) {
      final bucket = index + 1;
      final row = rows.firstWhereOrNull((candidate) => candidate.id == triageSeedIds[index]);
      if (row == null) continue;
      final oldActions = encodeBatchActions([BatchActions.moveTo('Pictures/aves_batch_results/$bucket')]);
      if (row.actionsJson != oldActions) continue;
      if (row.name.isNotEmpty && row.name != '$bucket') continue;
      await (db.update(db.batchProfileRows)..where((t) => t.id.equals(row.id))).write(
        BatchProfileRowsCompanion(
          name: const Value(''),
          actionsJson: Value(encodeBatchActions([BatchActions.moveTo(triageSeedRelativePath(bucket))])),
          updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
        ),
      );
    }
  }

  /// The share kinds used to be seeded with a refresh-time-only chain before the
  /// sink itself became the copy. Only the untouched seeded row is upgraded: a
  /// profile the user saved is never rewritten.
  ///
  /// The old chain is recognised both as the empty list (pre-refresh seed) and as
  /// the single refresh-time action (the seed this change replaces), so an
  /// upgrade from either build converges on "empty chain + the kind's sink".
  Future<void> _upgradeSeededDefault(BatchProfileKind kind, BatchProfileRow existing) async {
    if (existing.id != defaultIdFor(kind)) return;
    final legacyRefresh = encodeBatchActions([BatchActions.refreshTime()]);
    final isSeedChain = existing.actionsJson == '[]' || existing.actionsJson == legacyRefresh;
    final expectedActions = defaultActionsJsonFor(kind);
    final expectedSink = defaultSinkIdFor(kind);
    if (!isSeedChain && existing.actionsJson != expectedActions) return;
    if (isSeedChain && existing.actionsJson == expectedActions && existing.sinkId == expectedSink) return;
    await (db.update(db.batchProfileRows)..where((t) => t.id.equals(existing.id))).write(
      BatchProfileRowsCompanion(
        actionsJson: isSeedChain ? Value(expectedActions) : const Value.absent(),
        sinkId: Value(expectedSink),
        updatedAt: Value(DateTime.now().millisecondsSinceEpoch),
      ),
    );
  }

  /// The serial the next user-created preset would take, without consuming it.
  Future<int> peekNextSerial({required bool reuseGaps}) => _nextSerial(reuseGaps: reuseGaps, consume: false);

  /// Claims the next serial, advancing the monotonic high-water when needed.
  ///
  /// Gap-filling returns the lowest free number but still keeps the high-water
  /// at least `max + 1`, so switching back to monotonic never reuses a number.
  Future<int> claimNextSerial({required bool reuseGaps}) => _nextSerial(reuseGaps: reuseGaps, consume: true);

  Future<int> _nextSerial({required bool reuseGaps, required bool consume}) async {
    final rows = await db.select(db.batchProfileRows).get();
    final serials = <int>{
      for (final row in rows)
        if (row.serial > 0) row.serial,
    };
    var maxExisting = 0;
    for (final serial in serials) {
      if (serial > maxExisting) maxExisting = serial;
    }
    final meta = AppMetaStore(db);
    final raw = (await meta.read({presetSerialNextKey}))[presetSerialNextKey];
    final stored = int.tryParse(raw ?? '');
    var highWater = stored == null || stored <= maxExisting ? maxExisting + 1 : stored;

    if (reuseGaps) {
      var candidate = 1;
      while (serials.contains(candidate)) {
        candidate++;
      }
      if (consume) {
        if (highWater < candidate + 1) highWater = candidate + 1;
        await meta.write({presetSerialNextKey: '$highWater'});
      }
      return candidate;
    }

    if (consume) await meta.write({presetSerialNextKey: '${highWater + 1}'});
    return highWater;
  }

  Future<void> saveProfile(BatchProfile profile) async {
    await db.into(db.batchProfileRows).insert(
      BatchProfileRowsCompanion.insert(
        id: profile.id,
        name: profile.name,
        description: Value(profile.description),
        serial: Value(profile.serial),
        actionsJson: Value(profile.actionsJson),
        kind: Value(profile.kind.name),
        sinkId: Value(profile.sinkId),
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
