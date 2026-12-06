import 'dart:async';
import 'dart:math';

import 'package:aves/features/batch_ops/db/batch_result_store.dart';
import 'package:aves/features/batch_ops/db/batch_sink_store.dart';
import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/model/tool_album_pins.dart';
import 'package:aves/features/batch_ops/services/batch_result_recorder.dart';
import 'package:aves/features/batch_ops/services/batch_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/batch_ops/services/batch_transfer_sync.dart';
import 'package:aves/features/collection_paging/summary/paged_summary_registry.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/media_ops/engine/media_op_prefs.dart';
import 'package:aves/features/media_ops/media_op_outcome.dart';
import 'package:aves/model/db/db.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/services/common/image_op_events.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/services/media/enums.dart';
import 'package:aves/services/media/media_edit_service.dart';
import 'package:aves/services/media/media_fetch_service.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:collection/collection.dart';

/// Records batch results and applies them back to their sources.
///
/// The run itself never touches an original. This service owns the only
/// destructive operations the feature has, and each one is driven by a recorded
/// row: a file in the results folder without a row is never replaced, moved or
/// deleted from here.
class BatchResultsService implements BatchResultRecorder {
  final AppDatabaseProvider? provider;
  final BatchService native;
  final MediaEditService? mediaEdit;
  final LocalMediaDb? db;
  final MediaFetchService? fetch;
  final BatchSettings? batchSettingsOverride;
  final MediaOpPrefs? mediaOpPrefsOverride;

  const new({
    this.provider,
    this.native = const BatchService(),
    this.mediaEdit,
    this.db,
    this.fetch,
    this.batchSettingsOverride,
    this.mediaOpPrefsOverride,
  });

  AppDatabaseProvider get _provider => provider ?? getIt<AppDatabaseProvider>();
  MediaEditService get _mediaEditService => mediaEdit ?? mediaEditService;
  LocalMediaDb get _localDb => db ?? localMediaDb;
  MediaFetchService get _fetchService => fetch ?? mediaFetchService;
  BatchSettings get _settings => batchSettingsOverride ?? batchSettings;
  MediaOpPrefs get _mediaOpPrefs => mediaOpPrefsOverride ?? mediaOpPrefs;

  Future<BatchResultStore> store() async => BatchResultStore(await _provider.open());

  /// Every output container, seeded, in display order.
  ///
  /// The results page groups its rows by this list, so it reads the sinks
  /// through the same service that owns the results rather than a global.
  Future<List<BatchSink>> sinks() async {
    final sinkStore = BatchSinkStore(await _provider.open());
    await sinkStore.ensureSeeded();
    return sinkStore.getSinks();
  }

  /// Reads one sink through the caller's database, so a test that injects a
  /// provider does not fall back to the process-wide one.
  Future<BatchSink> _resolveSink(String id) async {
    final sinkStore = BatchSinkStore(await _provider.open());
    final existing = await sinkStore.getSink(id);
    if (existing != null) return existing;
    await sinkStore.ensureSeeded();
    return await sinkStore.getSink(id) ?? BatchSink.none();
  }

  /// Absolute path of the results folder on primary storage.
  String get resultsDirectory => pContext.join(androidFileUtils.primaryStorage, batchResultsRelativeRoot);

  // -- recording --------------------------------------------------------------

  @override
  Future<void> record(BatchRecordedItem recorded) async {
    final absolute = recorded.resultPath;
    final album = recorded.outputKind.isAlbum;

    // The sink is the identity for a sink result. A caller from before the
    // schema (a test, or an in-flight run across an upgrade) can still name only
    // the old folder; resolve that to the matching seed so no row is lost.
    // An album placement is not a sink: it keeps its reserved id and is never
    // cleaned.
    var sinkId = recorded.sinkId;
    BatchSink? sink;
    if (!album) {
      if (sinkId.isEmpty) {
        final output = recorded.outputRelativePath;
        final outputIsShare = output != null && isBatchShareRelativePath(output);
        final outputIsBatch = output != null && isBatchResultsRelativePath(output);
        if (!outputIsShare && !outputIsBatch) return;
        sinkId = outputIsShare ? BatchSink.shareId : BatchSink.resultsId;
      }

      sink = await _resolveSink(sinkId);
      if (sink.isNone) return;
      // A result is only recorded when it landed in the sink it claims: a file the
      // native writer put elsewhere is not this container's to clean.
      final directory = BatchSinkService.absoluteDirectory(sink);
      if (directory.isNotEmpty && absolute != null && absolute.isNotEmpty && !BatchSinkService.isUnderDirectory(absolute, directory)) return;
    }
    final isTemporary = sink?.isTemporary ?? false;

    await _settings.ensureLoaded();
    final source = await _resolveEntry(recorded.item.uri);
    final fileName = recorded.resultName ?? (absolute != null && absolute.isNotEmpty ? pContext.basename(absolute) : recorded.item.displayName);
    final result = BatchResult(
      id: '${recorded.jobId}-${recorded.index}',
      jobId: recorded.jobId,
      sourceEntryId: recorded.item.entryId,
      sourceUri: recorded.item.uri,
      sourcePath: source?.path ?? '',
      sourceDirectory: source?.directory ?? '',
      sourceName: recorded.item.displayName,
      resultUri: recorded.resultUri,
      resultPath: absolute ?? '',
      resultFileName: fileName,
      resultMimeType: recorded.resultMimeType ?? '',
      resultSizeBytes: recorded.resultSize ?? 0,
      resultModifiedAt: recorded.resultModifiedAt ?? 0,
      outputKind: recorded.outputKind,
      valid: true,
      actionsJson: encodeBatchActions(recorded.actions),
      createdAt: DateTime.now(),
      status: BatchResultStatus.pending,
      sinkId: album ? sinkId : sink!.id,
    );

    final resultStore = await store();
    await resultStore.insertResult(result);
    if (album) return;
    // A temporary sink has a dated name and no plain name to free; superseding
    // would delete a previous share output the user may still be about to send.
    if (!isTemporary && _settings.resultMode == BatchResultMode.replacePrevious) {
      await _supersedeOlder(result, resultStore);
    }
    if (!isTemporary) await _pinResultsFolderOnce();
  }

  /// Frees the plain name for [keep] by parking and deleting the result it
  /// supersedes.
  ///
  /// The old file is renamed to `<name>-to-remove` first, so the new result can
  /// take `<name>` without a MediaStore `(1)` suffix; only then is the parked
  /// file deleted. A failure at any step leaves both files in place. Only rows of
  /// the same sink are candidates: a batch run must never park or delete a share
  /// copy of the same source (and the reverse).
  Future<void> _supersedeOlder(BatchResult keep, BatchResultStore resultStore) async {
    final older = await resultStore.getPendingBySource(keep.sourceUri, exceptId: keep.id, sinkId: keep.sinkId);
    if (older.isEmpty) return;

    final base = keep.sourceBaseName;
    final keepExtension = _extensionOf(keep.resultFileName);

    for (final old in older) {
      final entry = await _resolveEntry(old.resultUri);
      if (entry == null) {
        await resultStore.deleteResults([old.id]);
        continue;
      }
      final oldExtension = _extensionOf(old.resultFileName);
      final parkedName = '$base$batchResultSupersededSuffix${oldExtension.isEmpty ? '' : '.$oldExtension'}';
      final parked = await _rename(entry, parkedName);
      if (parked == null) {
        // Without the rename the old file still owns the plain name. Deleting
        // it here would lose the only copy of that version, so both files and
        // both rows stay for the next run to reconcile.
        batchLog.w('failed to park superseded result ${entry.uri}; keeping both files');
        continue;
      }
      final deleted = await native.deleteResult(parked.uri);
      if (!deleted) {
        batchLog.w('failed to delete superseded result ${parked.uri}');
        continue;
      }
      await _localDb.removeIds({parked.id});
      await resultStore.deleteResults([old.id]);
    }

    final desiredName = keepExtension.isEmpty ? base : '$base.$keepExtension';
    final current = await _resolveEntry(keep.resultUri);
    if (current == null) return;
    if (_fileNameOf(current) == desiredName) return;
    final renamed = await _rename(current, desiredName);
    if (renamed == null) return;
    await resultStore.updateResultLocation(
      keep.id,
      uri: renamed.uri,
      path: renamed.path ?? '',
      fileName: _fileNameOf(renamed),
      mimeType: renamed.mimeType,
      sizeBytes: renamed.sizeBytes ?? 0,
    );
  }

  /// Pins the results folder once per install that predates the default pins.
  ///
  /// A user who unpins it later is not overruled: the claim marker is written
  /// before the pin, so only the first successful run ever adds it. Installs
  /// whose pin list started from the fresh-install defaults already had the
  /// folder pinned, so the auto-pin stays out of their way.
  Future<void> _pinResultsFolderOnce() async {
    try {
      if (!await _settings.claimResultsPin()) return;
      if (!shouldAutoPinResults(hasStoredPins: settings.hasConfiguredPinnedFilters, fromDefaults: settings.pinnedFiltersFromDefaults)) return;
      final filter = StoredAlbumFilter(resultsDirectory, null);
      settings.pinnedFilters = {...settings.pinnedFilters, filter};
    } catch (error, stack) {
      batchLog.w('failed to pin the batch results folder', error, stack);
    }
  }

  // -- applying ---------------------------------------------------------------

  /// Overwrites each source with its newest recorded result.
  ///
  /// Returns how many sources were replaced and how many results still need
  /// cleanup. A result whose replacement failed stays pending, so the user can
  /// retry or move it back instead. A source whose bytes changed but whose
  /// result file could not be cleaned up is counted as replaced and also as
  /// pending cleanup: the row stays so the leftover can be retried. Write access
  /// to the sources is requested once, before the first write.
  ///
  /// Keep-versions can leave several pending results for one source. The source
  /// is written once, with the newest result: applying them in turn would let an
  /// older edit win and consume every row in the process.
  Future<({int replaced, int cleanupPending})> replaceWithSource(Iterable<BatchResult> results) async {
    final targets = _newestResultPerSource(results);
    if (targets.isEmpty) return (replaced: 0, cleanupPending: 0);
    await _requestWriteAccess(targets);

    final resultStore = await store();
    var replaced = 0;
    var cleanupPending = 0;
    for (final result in targets) {
      final outcome = await native.replaceWithResult(sourceUri: result.sourceUri, resultUri: result.resultUri);
      if (outcome == BatchReplaceOutcome.failed) continue;
      replaced++;
      final cleanupFailed = outcome == BatchReplaceOutcome.replacedCleanupFailed;
      if (cleanupFailed) {
        // The bytes are already in place. Keeping the row is what lets the user
        // retry the cleanup instead of losing track of the leftover file.
        batchLog.w('replaced ${result.sourceUri} but failed to clean up ${result.resultUri}');
        cleanupPending++;
      }
      try {
        await _refreshSource(result);
      } catch (error, stack) {
        // The bytes are already replaced. Keep the row so the user can retry or
        // move the result back instead of losing track of what was consumed.
        batchLog.w('failed to refresh source ${result.sourceUri} after replacement', error, stack);
        continue;
      }
      if (cleanupFailed) continue;
      await resultStore.deleteResults([result.id]);
    }
    if (replaced > 0) unawaited(reloadPagedSummaries());
    return (replaced: replaced, cleanupPending: cleanupPending);
  }

  /// One result per source, the newest one.
  ///
  /// The results page can hand over every pending row, including several versions
  /// of the same source in keep-versions mode; a source must only be written once
  /// per request. An unordered input therefore resolves by timestamp instead of
  /// by list position.
  static List<BatchResult> _newestResultPerSource(Iterable<BatchResult> results) {
    final bySource = <String, BatchResult>{};
    for (final result in results) {
      if (!result.canReplaceSource) continue;
      final current = bySource[result.sourceUri];
      if (current == null || result.createdAt.isAfter(current.createdAt)) {
        bySource[result.sourceUri] = result;
      }
    }
    return bySource.values.toList(growable: false);
  }

  /// Asks for write access to every source at once.
  ///
  /// The MediaStore caps one request at 2000 URIs, so a larger selection is
  /// chunked. A denial is not treated as a failure: files the app owns can still
  /// be written, and the per-item result reports the rest.
  Future<void> _requestWriteAccess(List<BatchResult> results) async {
    const chunkSize = 2000;
    final mimeByUri = <String, String>{};
    for (final result in results) {
      final entry = await _resolveEntry(result.sourceUri);
      mimeByUri[result.sourceUri] = entry?.mimeType ?? 'image/*';
    }
    final uris = mimeByUri.keys.toList(growable: false);
    for (var start = 0; start < uris.length; start += chunkSize) {
      final chunk = uris.sublist(start, min(start + chunkSize, uris.length));
      await native.requestWriteAccess(uris: chunk, mimeTypes: [for (final uri in chunk) mimeByUri[uri]!], allowPrompt: _mediaOpPrefs.allowPermissionPrompt);
    }
  }

  /// Moves each result into the directory its source came from.
  ///
  /// Name conflicts are renamed, never overwritten: this action is the
  /// non-destructive alternative to [replaceWithSource]. Returns how many files
  /// moved.
  Future<int> moveBack(Iterable<BatchResult> results) async {
    final candidates = results.where((result) => result.canMoveBack).toList(growable: false);
    if (candidates.isEmpty) return 0;

    final byDirectory = <String, Set<AvesEntry>>{};
    final resultByUri = <String, BatchResult>{};
    for (final result in candidates) {
      final entry = await _resolveEntry(result.resultUri);
      if (entry == null) continue;
      byDirectory.putIfAbsent(result.sourceDirectory, () => {}).add(entry);
      resultByUri[entry.uri] = result;
    }
    if (byDirectory.isEmpty) return 0;

    final processed = <MoveOpEvent>[];
    await for (final event in _mediaEditService.move(
      opId: _mediaEditService.newOpId,
      entriesByDestination: byDirectory,
      copy: false,
      nameConflictStrategy: NameConflictStrategy.rename,
    )) {
      processed.add(event);
    }
    await recordMediaOpOutcome(processed, prefs: _mediaOpPrefs);
    // A skipped move reports `success` because nothing had to change; it must not
    // be treated as moved, or the result row is deleted while the file stays put.
    final success = processed.where((event) => event.success && !event.deleted && !event.skipped).toSet();
    if (success.isEmpty) return 0;

    await _syncAfterTransfer(success, byDirectory.values.expand((entries) => entries).toSet(), copy: false);

    final movedUris = success.map((event) => event.uri).toSet();
    final movedRows = resultByUri.entries.where((entry) => movedUris.contains(entry.key)).map((entry) => entry.value).toList(growable: false);
    final resultStore = await store();
    await resultStore.deleteResults(movedRows.map((result) => result.id));
    unawaited(reloadPagedSummaries());
    return movedRows.length;
  }

  /// Points the app's rows at what the native operation changed.
  ///
  /// The shared helper owns the rule so a file operation applied from the batch
  /// sheet and from a sorting pad cannot drift apart.
  Future<void> _syncAfterTransfer(Set<MoveOpEvent> ops, Set<AvesEntry> sources, {required bool copy}) {
    return syncAfterTransfer(ops, sources, copy: copy);
  }

  Future<void> _refreshSource(BatchResult result) async {
    final fresh = await _fetchService.getEntry(result.sourceUri, null);
    if (fresh == null) return;
    final local = await _localDb.loadEntriesByUris({result.sourceUri});
    final existing = local.firstOrNull;
    if (existing != null) {
      fresh.id = existing.id;
      await _localDb.updateEntry(existing.id, fresh);
      return;
    }
    if (result.sourceEntryId != null) {
      fresh.id = result.sourceEntryId!;
      await _localDb.updateEntry(result.sourceEntryId!, fresh);
      return;
    }
    fresh
      ..origin = EntryOrigins.mediaStoreContent
      ..id = _localDb.nextId;
    await _localDb.insertEntries({fresh});
  }

  // -- housekeeping -----------------------------------------------------------

  /// Marks rows whose result file no longer matches the row.
  ///
  /// Deleting or replacing a result from the album is normal browsing, so the
  /// row stops offering actions for a file that is gone; it stays as history
  /// instead of being deleted, and no longer counts toward the sink's cleanup.
  /// A same-named replacement is foreign content and is never deleted.
  /// Existence and identity are asked from the MediaStore, not from the app's
  /// table, so a freshly written result the scanner has not indexed yet is not
  /// mistaken for a missing one.
  Future<int> markInvalidResults() async {
    final resultStore = await store();
    final pending = await resultStore.getPending();
    if (pending.isEmpty) return 0;

    final uris = pending.map((result) => result.resultUri).toSet();
    final known = {for (final entry in await _localDb.loadEntriesByUris(uris)) entry.uri: entry};
    final invalid = <String>[];
    for (final result in pending) {
      final entry = known[result.resultUri];
      if (entry != null) {
        if (!result.matchesFile(sizeBytes: entry.sizeBytes ?? 0, modifiedAt: entry.dateModifiedMillis ?? 0)) invalid.add(result.id);
        continue;
      }
      final resolved = await _resolveEntry(result.resultUri);
      if (resolved == null) {
        invalid.add(result.id);
      } else if (!result.matchesFile(sizeBytes: resolved.sizeBytes ?? 0, modifiedAt: resolved.dateModifiedMillis ?? 0)) {
        invalid.add(result.id);
      }
    }
    if (invalid.isEmpty) return 0;
    await resultStore.markInvalid(invalid);
    return invalid.length;
  }

  /// App entries for the recorded results, with a platform fallback.
  ///
  /// The results page needs an [AvesEntry] to build a thumbnail. A copy written
  /// seconds ago (and every share copy until the scanner catches up) is not in
  /// the app's table yet, so ask the MediaStore for that URI instead of showing a
  /// broken-image placeholder.
  Future<Map<String, AvesEntry>> entriesForResults(Iterable<BatchResult> results) async {
    final uris = results.map((result) => result.resultUri).where((uri) => uri.isNotEmpty).toSet();
    if (uris.isEmpty) return const {};
    final byUri = {for (final entry in await _localDb.loadEntriesByUris(uris)) entry.uri: entry};
    for (final result in results) {
      if (result.resultUri.isEmpty || byUri.containsKey(result.resultUri)) continue;
      final entry = await _resolveEntry(result.resultUri);
      if (entry != null) byUri[result.resultUri] = entry;
    }
    return byUri;
  }

  /// Removes parked `-to-remove` files left behind by an interrupted cleanup.
  ///
  /// They are rows in the results folder, so they are found from the app's own
  /// entry table rather than by walking storage. The name alone is not proof:
  /// [_supersedeOlder] names a parked file `<source base><suffix>[.<ext>]`, so
  /// the base must also belong to a recorded result. A user's own
  /// `holiday-to-remove.jpg` is never deleted just because it looks parked.
  Future<int> pruneSupersededFiles() async {
    final entries = await _localDb.loadEntries(directory: resultsDirectory);
    if (entries.isEmpty) return 0;
    final knownBases = {for (final result in await (await store()).getResults()) result.sourceBaseName};
    final leftovers = entries.where((entry) => knownBases.contains(_parkedBaseName(_fileNameOf(entry)))).toList(growable: false);
    if (leftovers.isEmpty) return 0;
    var removed = 0;
    for (final entry in leftovers) {
      if (!await native.deleteResult(entry.uri)) continue;
      removed++;
      await _localDb.removeIds({entry.id});
    }
    return removed;
  }

  // -- lookups ----------------------------------------------------------------

  Future<AvesEntry?> _resolveEntry(String uri) async {
    if (uri.isEmpty) return null;
    try {
      final local = await _localDb.loadEntriesByUris({uri});
      final hit = local.firstOrNull;
      if (hit != null) return hit;
    } catch (error, stack) {
      batchLog.w('failed to look up $uri locally', error, stack);
    }
    try {
      return await _fetchService.getEntry(uri, null);
    } catch (error, stack) {
      batchLog.w('failed to read entry $uri', error, stack);
      return null;
    }
  }

  Future<AvesEntry?> _rename(AvesEntry entry, String name) async {
    final ops = await _mediaEditService.rename(opId: _mediaEditService.newOpId, entriesToNewName: {entry: name}).toList();
    await recordMediaOpOutcome(ops, prefs: _mediaOpPrefs);
    final op = ops.where((event) => event.success && !event.deleted && !event.skipped).firstOrNull;
    if (op == null) return null;
    await _syncAfterTransfer({op}, {entry}, copy: false);
    final newUri = op.newFields['uri'] as String? ?? entry.uri;
    return _resolveEntry(newUri);
  }

  String _fileNameOf(AvesEntry entry) {
    final path = entry.path;
    if (path != null && path.isNotEmpty) return pContext.basename(path);
    return entry.bestTitle ?? '';
  }

  /// The source base name of a parked `<base><suffix>[.<ext>]` name, or null.
  ///
  /// The suffix has to sit right before the extension (or end the name), so a
  /// longer user name that merely contains the marker is not treated as parked.
  static String? _parkedBaseName(String fileName) {
    final suffixIndex = fileName.toLowerCase().lastIndexOf(batchResultSupersededSuffix);
    if (suffixIndex <= 0) return null;
    final after = fileName.substring(suffixIndex + batchResultSupersededSuffix.length);
    if (after.isNotEmpty && !after.startsWith('.')) return null;
    return fileName.substring(0, suffixIndex);
  }

  String _extensionOf(String fileName) {
    final index = fileName.lastIndexOf('.');
    return index <= 0 || index == fileName.length - 1 ? '' : fileName.substring(index + 1);
  }
}

const batchResultsService = BatchResultsService();
