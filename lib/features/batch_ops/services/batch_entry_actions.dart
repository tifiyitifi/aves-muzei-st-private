import 'dart:async';

import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_applied_change.dart';
import 'package:aves/features/batch_ops/services/batch_service.dart';
import 'package:aves/features/batch_ops/services/batch_transfer_sync.dart';
import 'package:aves/features/media_ops/media_op_outcome.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/catalog.dart';
import 'package:aves/model/entry/extensions/favourites.dart';
import 'package:aves/model/entry/extensions/location.dart';
import 'package:aves/model/entry/extensions/metadata_edition.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/services/common/image_op_events.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/services/media/enums.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

/// What one chain of Dart-side actions did to one entry.
@immutable
class BatchEntryActionResult {
  final bool success;

  /// Whether at least one action changed the file or its metadata.
  final bool changed;

  /// The entry as it is after placement. For a move or copy this is the new
  /// file; otherwise it is the source entry.
  final AvesEntry? entry;

  /// Whether the source is no longer in the collection it came from.
  final bool entryMayBeRemoved;

  /// Reversible changes in application order; undo walks them backwards.
  final List<BatchAppliedChange> changes;

  final String? message;

  const new({
    required this.success,
    this.changed = false,
    this.entry,
    this.entryMayBeRemoved = false,
    this.changes = const [],
    this.message,
  });

  const new failure({this.message}) : success = false, changed = false, entry = null, entryMayBeRemoved = false, changes = const [];

  const new noop() : success = true, changed = false, entry = null, entryMayBeRemoved = false, changes = const [], message = null;
}

/// Applies the file and metadata actions of a batch chain to one entry.
///
/// Pixel tools stay in the native engine: this class only owns the actions the
/// engine cannot do in a decode pipeline. It is deliberately context-free so a
/// batch run can use it after its sheet has closed; the caller asks for storage
/// permission before the run starts.
class BatchEntryActionsService {
  const new();

  /// Applies every non-process action in [actions], in stage order.
  ///
  /// The chain is applied to [entry]; a move or copy makes the new file the
  /// current target for the metadata actions, while the trash stage always acts
  /// on the original source.
  ///
  /// [resultIsProduct] says [entry] is an output this run just produced rather
  /// than the user's original. Undoing a placement then deletes the output
  /// instead of moving it back to the source folder.
  Future<BatchEntryActionResult> apply({
    required AvesEntry entry,
    required Iterable<BatchAction> actions,
    AvesEntry? source,
    bool resultIsProduct = false,
  }) async {
    final enabled = actions.where((action) => action.enabled && action.runsInDart).toList(growable: false);
    if (enabled.isEmpty) return const BatchEntryActionResult.noop();
    // The editor greys the trash row, but a saved preset can outlive the bin
    // setting. Refuse here so no caller can bypass the gate.
    if (enabled.any((action) => action.kind == BatchToolKind.fileTrash) && !settings.enableBin) {
      return const BatchEntryActionResult.failure(message: 'bin-disabled');
    }

    var current = entry;
    final changes = <BatchAppliedChange>[];
    var changed = false;
    var mayBeRemoved = false;
    try {
      for (final action in enabled.where((action) => action.stage == BatchActionStage.placement)) {
        final outcome = await _place(current, action, resultIsProduct: resultIsProduct, changes: changes);
        if (!outcome.success) return BatchEntryActionResult.failure(message: outcome.message);
        final next = outcome.entry;
        if (next != null) current = next;
        changed = true;
        if (action.kind == BatchToolKind.fileMove) mayBeRemoved = true;
      }
      for (final action in enabled.where((action) => action.stage == BatchActionStage.metadata)) {
        final applied = await _applyMetadata(current, action, changes, source: source);
        // null is a failure; false is a no-op such as a tag that is already
        // there, which must not fail the rest of the chain.
        if (applied == null) return const BatchEntryActionResult.failure(message: 'metadata');
        if (applied) changed = true;
      }
      if (enabled.any((action) => action.stage == BatchActionStage.trash)) {
        final outcome = await _trash(source ?? entry, changes);
        if (!outcome.success) return BatchEntryActionResult.failure(message: outcome.message);
        changed = true;
        mayBeRemoved = true;
      }
    } catch (error, stack) {
      batchLog.w('failed to apply batch actions to ${entry.uri}', error, stack);
      return const BatchEntryActionResult.failure();
    }
    return BatchEntryActionResult(
      success: true,
      changed: changed,
      entry: current,
      entryMayBeRemoved: mayBeRemoved,
      changes: List.unmodifiable(changes),
    );
  }

  Future<({bool success, AvesEntry? entry, String? message})> _place(
    AvesEntry entry,
    BatchAction action, {
    required bool resultIsProduct,
    required List<BatchAppliedChange> changes,
  }) async {
    final relative = action.settings['relativePath'] as String?;
    if (relative == null || relative.trim().isEmpty) return (success: false, entry: null, message: 'no-destination');
    final destination = pContext.join(androidFileUtils.primaryStorage, relative.trim());
    final copy = action.kind == BatchToolKind.fileCopy;
    // Moving a file to the folder it is already in is already done. Counting it
    // as a no-op keeps a batch of mixed sources from failing on the ones that
    // are already sorted.
    if (!copy && destination == entry.directory) {
      return (success: true, entry: entry, message: null);
    }
    final previousDirectory = entry.directory;
    final ops = <MoveOpEvent>[];
    await for (final event in mediaEditService.move(
      opId: mediaEditService.newOpId,
      entriesByDestination: {
        destination: {entry},
      },
      copy: copy,
      nameConflictStrategy: NameConflictStrategy.rename,
    )) {
      ops.add(event);
    }
    await recordMediaOpOutcome(ops);
    final op = ops.where((event) => event.success && !event.deleted && !event.skipped).firstOrNull;
    if (op == null) return (success: false, entry: null, message: 'move');
    await syncAfterTransfer({op}, {entry}, copy: copy);
    final newUri = op.newFields['uri'] as String? ?? entry.uri;
    final next =
        await resolveTransferredEntry(newUri) ??
        entry.copyWith(
          id: copy ? localMediaDb.nextId : entry.id,
          uri: newUri,
          path: op.newFields['path'] as String?,
          sourceTitle: op.newFields['title'] as String?,
          contentId: op.newFields['contentId'] as int?,
          dateAddedSecs: op.newFields['dateAddedSecs'] as int?,
          dateModifiedMillis: op.newFields['dateModifiedMillis'] as int?,
        );
    final change = placementChange(
      copy: copy,
      resultIsProduct: resultIsProduct,
      newUri: next.uri,
      previousDirectory: previousDirectory,
    );
    if (change != null) changes.add(change);
    return (success: true, entry: next, message: null);
  }

  Future<({bool success, AvesEntry? entry, String? message})> _trash(AvesEntry entry, List<BatchAppliedChange> changes) async {
    final previousDirectory = entry.directory;
    final ops = <MoveOpEvent>[];
    await for (final event in mediaEditService.move(
      opId: mediaEditService.newOpId,
      entriesByDestination: {
        AndroidFileUtils.trashDirPath: {entry},
      },
      copy: false,
      nameConflictStrategy: NameConflictStrategy.rename,
    )) {
      ops.add(event);
    }
    await recordMediaOpOutcome(ops);
    final op = ops.where((event) => event.success && !event.deleted && !event.skipped).firstOrNull;
    if (op == null) return (success: false, entry: null, message: 'trash');
    await syncAfterTransfer({op}, {entry}, copy: false);
    final newUri = op.newFields['uri'] as String? ?? entry.uri;
    final trashed =
        await resolveTransferredEntry(newUri) ??
        entry.copyWith(
          uri: newUri,
          path: op.newFields['path'] as String?,
        );
    if (previousDirectory != null && previousDirectory.isNotEmpty) {
      changes.add(BatchAppliedChange.restoreFromBin(trashed.uri, previousDirectory));
    }
    return (success: true, entry: trashed, message: null);
  }

  /// Returns null on failure, false when the value was already what the action
  /// asked for, true when it changed.
  Future<bool?> _applyMetadata(AvesEntry entry, BatchAction action, List<BatchAppliedChange> changes, {AvesEntry? source}) async {
    switch (action.kind) {
      case BatchToolKind.tagAdd:
      case BatchToolKind.tagRemove:
        final tag = (action.settings['tag'] as String? ?? '').trim();
        if (tag.isEmpty) return null;
        final previous = Set<String>.from(entry.tags);
        final next = Set<String>.from(previous);
        if (action.kind == BatchToolKind.tagAdd) {
          next.add(tag);
        } else {
          next.remove(tag);
        }
        if (setEquals(previous, next)) return false;
        final applied = await _refresh(entry, await entry.editTags(next));
        if (applied) changes.add(BatchAppliedChange.restoreTags(entry.uri, previous));
        return applied ? true : null;
      case BatchToolKind.rating:
        final rating = (action.settings['rating'] as num?)?.toInt();
        if (entry.rating == rating) return false;
        final previous = entry.rating;
        final applied = await _refresh(entry, await entry.editRating(rating));
        if (applied) changes.add(BatchAppliedChange.restoreRating(entry.uri, previous));
        return applied ? true : null;
      case BatchToolKind.favourite:
        final desired = action.settings['value'] != false;
        final previous = entry.isFavourite;
        if (previous == desired) return false;
        if (desired) {
          await entry.addToFavourites();
        } else {
          await entry.removeFromFavourites();
        }
        changes.add(BatchAppliedChange.restoreFavourite(entry.uri, previous));
        return true;
      case BatchToolKind.refreshSourceTime:
        // The action is about the original, even when the chain also produced a
        // result: stamping the output would misname the action.
        final target = source ?? entry;
        final previous = target.dateModifiedMillis;
        final now = DateTime.now().millisecondsSinceEpoch;
        if (previous == now) return false;
        final applied = await const BatchService().setModifiedTime(uri: target.uri, modifiedMillis: now);
        if (!applied) return null;
        target.dateModifiedMillis = now;
        // The native write already changed the MediaStore row; mirroring it in the
        // app's table keeps the current page from showing the old date until the
        // next scan.
        try {
          await localMediaDb.updateEntry(target.id, target);
        } catch (error, stack) {
          batchLog.w('failed to persist the refreshed time of ${target.uri}', error, stack);
        }
        if (previous != null && previous > 0) {
          changes.add(BatchAppliedChange.restoreModifiedTime(target.uri, previous));
        }
        return true;
      case BatchToolKind.fileMove:
      case BatchToolKind.fileCopy:
      case BatchToolKind.fileTrash:
      case BatchToolKind.recipe:
      case BatchToolKind.filter:
      case BatchToolKind.adjust:
      case BatchToolKind.rotate:
      case BatchToolKind.flip:
      case BatchToolKind.crop:
      case BatchToolKind.resize:
      case BatchToolKind.convert:
      case BatchToolKind.footer:
      case BatchToolKind.footerTrim:
      case BatchToolKind.refreshTime:
      case BatchToolKind.copyName:
      case BatchToolKind.output:
        return false;
    }
  }

  Future<bool> _refresh(AvesEntry entry, Set<EntryDataType> dataTypes) async {
    if (dataTypes.isEmpty) return false;
    await entry.refresh(background: false, persist: true, dataTypes: dataTypes);
    await entry.catalog(
      background: false,
      force: dataTypes.contains(EntryDataType.catalog),
      persistSourceFields: true,
    );
    await entry.locate(
      background: false,
      force: dataTypes.contains(EntryDataType.address),
      geocoderLocale: settings.avesLocale,
    );
    // `refresh(persistSourceFields: true)` already writes the row; this is a safety net for
    // an entry that a source refresh has not persisted yet. A missing row must
    // not turn a successful metadata write into a failed step.
    try {
      await localMediaDb.updateEntry(entry.id, entry);
    } catch (error, stack) {
      batchLog.w('failed to persist metadata for ${entry.uri}', error, stack);
    }
    return true;
  }

  /// Absolute directory a `relativePath` setting points at.
  String? destinationDirectory(BatchAction action) {
    final relative = (action.settings['relativePath'] as String? ?? '').trim();
    return relative.isEmpty ? null : pContext.join(androidFileUtils.primaryStorage, relative);
  }

  /// Absolute directory an album output action points at.
  String? outputDirectory(BatchAction action) {
    final relative = action.outputRelativePath;
    return relative.isEmpty ? null : pContext.join(androidFileUtils.primaryStorage, relative);
  }
}

/// The inverse of one placement, independent of the platform.
///
/// A source move returns to its folder; a copy and a produced output are ours to
/// delete. A source without a directory has no reliable inverse, so the step is
/// recorded as non-undoable rather than guessing.
@visibleForTesting
BatchAppliedChange? placementChange({
  required bool copy,
  required bool resultIsProduct,
  required String newUri,
  required String? previousDirectory,
}) {
  if (resultIsProduct || copy) return BatchAppliedChange.deleteFile(newUri);
  if (previousDirectory != null && previousDirectory.isNotEmpty) {
    return BatchAppliedChange.moveBack(newUri, previousDirectory);
  }
  return null;
}

const batchEntryActionsService = BatchEntryActionsService();
