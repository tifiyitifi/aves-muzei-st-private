import 'package:aves/features/batch_ops/db/batch_sink_store.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/utils/android_file_utils.dart';

/// Resolves the output containers of the batch feature.
///
/// This is the thin composition seam: the store owns rows, the cleanup service
/// owns files, and this service turns an id into the sink a run, a preset or a
/// search condition needs. A missing id resolves to the `none` sink rather than
/// failing a run: the identity that was deleted is the user's choice, and an
/// empty chain with `none` simply does nothing.
class BatchSinkService {
  final AppDatabaseProvider? provider;

  const new({this.provider});

  AppDatabaseProvider get _provider => provider ?? getIt<AppDatabaseProvider>();

  Future<BatchSinkStore> store() async => BatchSinkStore(await _provider.open());

  /// The sink [id] names, seeding the built-ins only when the row is missing.
  Future<BatchSink> resolve(String id) async {
    final sinkStore = await store();
    final existing = await sinkStore.getSink(id);
    if (existing != null) return existing;
    await sinkStore.ensureSeeded();
    return await sinkStore.getSink(id) ?? BatchSink.none();
  }

  /// Every sink, built-ins first in their declared order.
  Future<List<BatchSink>> sinks() async {
    final sinkStore = await store();
    await sinkStore.ensureSeeded();
    return sinkStore.getSinks();
  }

  /// The sink a shortcut of [kind] runs when its preset carries none.
  Future<BatchSink> defaultSinkFor(BatchProfileKind kind) => resolve(BatchSink.defaultIdForKind(kind.name));

  /// The sink a preset names, falling back to the kind's default.
  Future<BatchSink> sinkForProfile(BatchProfile? profile) async {
    final id = profile?.sinkId;
    if (id != null && id.isNotEmpty) return resolve(id);
    return defaultSinkFor(profile?.kind ?? BatchProfileKind.batch);
  }

  /// Absolute folder of [sink] on primary storage; empty for the `none` sink.
  String directoryOf(BatchSink sink) => absoluteDirectory(sink);

  static String absoluteDirectory(BatchSink sink) =>
      sink.relativePath.isEmpty ? '' : pContext.join(androidFileUtils.primaryStorage, sink.relativePath);

  /// Whether [path] lies inside the absolute [directory].
  ///
  /// Separators and case are normalized because MediaStore may hand back either
  /// on the same storage. An empty directory matches nothing.
  static bool isUnderDirectory(String path, String directory) {
    if (path.isEmpty || directory.isEmpty) return false;
    final normalizedPath = path.replaceAll(r'\', '/').toLowerCase();
    final normalizedDirectory = directory.replaceAll(r'\', '/').toLowerCase();
    return normalizedPath == normalizedDirectory || normalizedPath.startsWith('$normalizedDirectory/');
  }
}

const batchSinkService = BatchSinkService();
