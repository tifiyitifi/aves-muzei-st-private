import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/services/common/services.dart';

/// Reads the active preset of one [BatchProfileKind].
///
/// The three kinds are independent: the normal share shortcut reads `share`, the
/// grouped wallpaper pad reads `groupedWallpaper`, and neither can change the
/// other. A share-kind preset with no actions still means "copy with a fresh
/// date", which is the native byte-copy path.
class BatchPresetService {
  final AppDatabaseProvider? provider;

  const new({this.provider});

  AppDatabaseProvider get _provider => provider ?? getIt<AppDatabaseProvider>();

  Future<List<BatchProfile>> profiles(BatchProfileKind kind) async {
    final store = BatchProfileStore(await _provider.open());
    await store.ensureSeeded(kind);
    return store.getProfiles(kind);
  }

  Future<BatchProfile?> activeProfile(BatchProfileKind kind) async {
    final all = await profiles(kind);
    for (final profile in all) {
      if (profile.isActive) return profile;
    }
    return all.firstOrNull;
  }

  /// The actions a shortcut should run when it has no edge to edit.
  Future<List<BatchAction>> activeActions(BatchProfileKind kind) async {
    final profile = await activeProfile(kind);
    final actions = profile?.actions.where((action) => action.enabled).toList(growable: false) ?? const <BatchAction>[];
    if (actions.isNotEmpty) return actions;
    return switch (kind) {
      BatchProfileKind.batch => const <BatchAction>[],
      BatchProfileKind.share || BatchProfileKind.groupedWallpaper => [BatchActions.refreshTime()],
    };
  }
}

const batchPresetService = BatchPresetService();
