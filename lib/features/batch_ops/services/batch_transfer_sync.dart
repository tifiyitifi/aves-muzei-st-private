import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/services/common/image_op_events.dart';
import 'package:aves/services/common/services.dart';

/// Points the app's media rows at what a native move, copy or rename changed.
///
/// The MediaStore is already updated when this runs; without it a moved file
/// would keep serving a path that no longer exists. Shared by the batch result
/// service and the per-entry action runner so a file operation has exactly one
/// row-synchronisation rule.
Future<void> syncAfterTransfer(
  Set<MoveOpEvent> ops,
  Set<AvesEntry> sources, {
  required bool copy,
}) async {
  final byUri = {for (final entry in sources) entry.uri: entry};
  final inserts = <AvesEntry>{};
  final updates = <int, AvesEntry>{};
  final removals = <int>{};
  for (final op in ops) {
    final newUri = op.newFields['uri'] as String?;
    if (newUri == null) continue;
    AvesEntry? entry;
    try {
      entry = await mediaFetchService.getEntry(newUri, null);
    } catch (error, stack) {
      batchLog.w('failed to read the transferred entry $newUri', error, stack);
    }
    if (entry == null) continue;
    final source = byUri[op.uri];
    if (!copy && source != null && source.uri == newUri) {
      // The volume kept the id and only the path or name changed.
      entry.id = source.id;
      updates[source.id] = entry;
      continue;
    }
    entry
      ..origin = EntryOrigins.mediaStoreContent
      ..id = localMediaDb.nextId;
    inserts.add(entry);
    if (!copy && source != null) removals.add(source.id);
  }
  for (final update in updates.entries) {
    await localMediaDb.updateEntry(update.key, update.value);
  }
  if (inserts.isNotEmpty) {
    await localMediaDb.insertEntries(inserts);
  }
  if (removals.isNotEmpty) {
    await localMediaDb.removeIds(removals);
  }
}

/// Reads one entry back after a transfer, falling back to the platform.
Future<AvesEntry?> resolveTransferredEntry(String uri) async {
  if (uri.isEmpty) return null;
  try {
    final rows = await localMediaDb.loadEntriesByUris({uri});
    if (rows.isNotEmpty) return rows.first;
  } catch (error, stack) {
    batchLog.w('failed to look up $uri locally', error, stack);
  }
  try {
    return await mediaFetchService.getEntry(uri, null);
  } catch (error, stack) {
    batchLog.w('failed to read entry $uri', error, stack);
    return null;
  }
}
