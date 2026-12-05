import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/services/common/services.dart';
import 'package:collection/collection.dart';

/// Reads the global preset pool and the preset bound to each entry point.
///
/// Presets themselves are not partitioned: the pickers show every row, so a
/// preset added from any settings page is usable everywhere. A shortcut only
/// owns an id, which is what keeps the normal share action and the grouped
/// wallpaper pad starting from different chains by default.
class BatchPresetService {
  final AppDatabaseProvider? provider;
  final BatchSettings? settings;

  const new({this.provider, this.settings});

  AppDatabaseProvider get _provider => provider ?? getIt<AppDatabaseProvider>();

  BatchSettings get _settings => settings ?? batchSettings;

  /// Every preset, seeding the three defaults on first access.
  Future<List<BatchProfile>> profiles() async {
    await _settings.ensureLoaded();
    final store = BatchProfileStore(await _provider.open());
    await store.ensureAllSeeded();
    return store.getProfiles();
  }

  /// The preset [role] runs, migrating the old per-kind active flag once.
  Future<BatchProfile?> boundProfile(BatchProfileKind role) async {
    await _settings.ensureLoaded();
    final store = BatchProfileStore(await _provider.open());
    await store.ensureAllSeeded();
    final all = await store.getProfiles();
    if (!_settings.presetBindingsMigrated) {
      await _migrateBindings(store, all);
      await _settings.markPresetBindingsMigrated();
    }
    final boundId = _settings.boundPresetId(role);
    // A null binding is deliberate after the migration (the user deleted it).
    // A non-null id that no longer exists is stale (a row deleted elsewhere), so
    // fall back to the role's legacy/seed row instead of silently running with
    // an empty chain.
    if (boundId == null) return null;
    final bound = all.firstWhereOrNull((candidate) => candidate.id == boundId);
    if (bound != null) return bound;
    final fallback = await _roleDefault(role, store, all);
    if (fallback != null) await _settings.setBoundPresetId(role, fallback.id);
    return fallback;
  }

  Future<BatchProfile?> _roleDefault(BatchProfileKind role, BatchProfileStore store, List<BatchProfile> all) async {
    final rows = await store.getProfilesOf(role);
    final legacy = rows.where((profile) => profile.isActive).firstOrNull;
    if (legacy != null) return legacy;
    final seedId = BatchProfileStore.defaultIdFor(role);
    return all.firstWhereOrNull((profile) => profile.id == seedId) ?? rows.firstOrNull;
  }

  /// The actions a shortcut should run when it has no edge to edit.
  ///
  /// An empty chain is a real configuration now: with a non-`none` sink it copies
  /// the bytes, and the sink stamps the copy's time.
  Future<List<BatchAction>> boundActions(BatchProfileKind role) async {
    final profile = await boundProfile(role);
    return profile?.actions.where((action) => action.enabled).toList(growable: false) ?? const <BatchAction>[];
  }

  /// The output container the shortcut's bound preset writes into.
  Future<BatchSink> boundSink(BatchProfileKind role) async {
    final profile = await boundProfile(role);
    return batchSinkService.sinkForProfile(profile);
  }

  Future<void> bind(BatchProfileKind role, String id) async {
    await _settings.ensureLoaded();
    await _settings.setBoundPresetId(role, id);
  }

  /// The next preset serial for the default name, without consuming it.
  Future<int> peekNextSerial() async {
    await _settings.ensureLoaded();
    final store = BatchProfileStore(await _provider.open());
    return store.peekNextSerial(reuseGaps: _settings.presetSerialReuseGaps);
  }

  /// Claims the serial a saved preset stores.
  Future<int> claimNextSerial() async {
    await _settings.ensureLoaded();
    final store = BatchProfileStore(await _provider.open());
    return store.claimNextSerial(reuseGaps: _settings.presetSerialReuseGaps);
  }

  /// Deletes a preset and clears any shortcut still pointing at it.
  Future<void> deleteProfile(String id) async {
    await _settings.ensureLoaded();
    for (final role in BatchProfileKind.values) {
      if (_settings.boundPresetId(role) == id) {
        await _settings.setBoundPresetId(role, null);
      }
    }
    final store = BatchProfileStore(await _provider.open());
    await store.deleteProfile(id);
  }

  /// An install from before the global pool stored "active" on the row; the first
  /// read turns each role's old active row into that role's binding.
  Future<void> _migrateBindings(BatchProfileStore store, List<BatchProfile> all) async {
    for (final role in BatchProfileKind.values) {
      if (_settings.boundPresetId(role) != null) continue;
      final profile = await _roleDefault(role, store, all);
      if (profile != null) await _settings.setBoundPresetId(role, profile.id);
    }
  }
}

const batchPresetService = BatchPresetService();
