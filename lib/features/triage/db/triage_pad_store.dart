import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_store.dart';

/// Persistence of the sorting pads in the generic `appMeta` table.
///
/// Pads are a fork-owned configuration, not an upstream setting, so they do not
/// belong in the settings engine that can be switched between v1 and v2. The
/// table already exists, which lets the feature ship without a schema migration;
/// a dedicated table becomes worthwhile only if pads grow history of their own.
class TriagePadStore {
  static const String keyPads = 'triage.pads.v1';
  static const String keyDefaultPadId = 'triage.defaultPadId';
  static const String keyUndoLimit = 'triage.undoLimit';

  /// The global auto-advance switch from before per-button advance.
  ///
  /// Read-only now: it seeds the flags of a pad that was saved without them, and
  /// it stays in the store so an older build can still read its last value.
  static const String keyLegacyAutoAdvance = 'triage.autoAdvance';

  final AppDatabase db;

  new(this.db);

  AppMetaStore get _meta => AppMetaStore(db);

  Future<String?> readPadsJson() async => (await _meta.read({keyPads}))[keyPads];

  Future<void> writePadsJson(String json) => _meta.write({keyPads: json});

  Future<String?> readDefaultPadId() async => (await _meta.read({keyDefaultPadId}))[keyDefaultPadId];

  Future<void> writeDefaultPadId(String id) => _meta.write({keyDefaultPadId: id});

  Future<int?> readUndoLimit() async {
    final raw = (await _meta.read({keyUndoLimit}))[keyUndoLimit];
    return raw == null ? null : int.tryParse(raw);
  }

  Future<void> writeUndoLimit(int value) => _meta.write({keyUndoLimit: '$value'});

  Future<bool?> readLegacyAutoAdvance() async {
    final raw = (await _meta.read({keyLegacyAutoAdvance}))[keyLegacyAutoAdvance];
    return raw == null ? null : raw == 'true';
  }
}
