import 'package:aves/features/batch_ops/model/batch_applied_change.dart';
import 'package:aves/features/batch_ops/services/batch_placement_permissions.dart';
import 'package:aves/features/batch_ops/services/batch_service.dart';
import 'package:aves/features/batch_ops/services/batch_transfer_sync.dart';
import 'package:aves/features/triage/log.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/favourites.dart';
import 'package:aves/model/entry/extensions/metadata_edition.dart';
import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/services/common/image_op_events.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/viewer/action/entry_action_delegate.dart';
import 'package:aves_model/aves_model.dart';
import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';

class TriageUndoResult {
  final bool success;
  final String? message;

  const new({required this.success, this.message});

  const new failure([this.message]) : success = false;
}

/// Takes one applied step back.
///
/// The entry is resolved from the URI the step recorded *after* the action, not
/// from the in-memory entry: a move changes the MediaStore identity, and the
/// source row the wheel started with may no longer describe the file. LIFO is
/// the caller's contract, so the undo never has to reconcile two newer steps
/// that touched the same file.
class TriageUndoService {
  final BatchService native;

  const new({this.native = const BatchService()});

  Future<TriageUndoResult> undo({
    required BuildContext context,
    required TriageStep step,
    required CollectionLens? collection,
  }) async {
    if (step.changes.isEmpty) return const TriageUndoResult.failure();

    // A move back and a bin restore write to a directory, so ask once before
    // walking the inverse list. A failure here leaves every change untouched.
    final destinations = step.changes
        .where((change) => change.kind == BatchAppliedChangeKind.moveBack || change.kind == BatchAppliedChangeKind.restoreFromBin)
        .map((change) => change.directory)
        .nonNulls
        .toSet();
    final targets = <AvesEntry>{};
    for (final change in step.changes) {
      final entry = await _resolveEntry(change.entryUri, collection);
      if (entry != null) targets.add(entry);
    }
    if (destinations.isNotEmpty && targets.isNotEmpty) {
      if (!await batchPlacementPermissions.ensure(context, destinationDirectories: destinations, entries: targets, includeOrigins: false)) {
        return const TriageUndoResult.failure();
      }
      if (!context.mounted) return const TriageUndoResult.failure();
    }

    for (final change in step.changes.reversed) {
      final ok = await _applyChange(context: context, change: change, collection: collection);
      if (!ok) {
        triageLog.w('failed to undo ${step.presetId}: ${change.kind.name}');
        return const TriageUndoResult.failure();
      }
    }
    return const TriageUndoResult(success: true);
  }

  Future<bool> _applyChange({
    required BuildContext context,
    required BatchAppliedChange change,
    required CollectionLens? collection,
  }) async {
    switch (change.kind) {
      case BatchAppliedChangeKind.deleteFile:
        final uri = change.uri;
        if (uri == null || uri.isEmpty) return false;
        final deleted = await native.deleteResult(uri);
        if (!deleted) return false;
        final rows = await localMediaDb.loadEntriesByUris({uri});
        if (rows.isNotEmpty) await localMediaDb.removeIds(rows.map((entry) => entry.id).toSet());
        return true;
      case BatchAppliedChangeKind.moveBack:
      case BatchAppliedChangeKind.restoreFromBin:
        final entry = await _resolveEntry(change.entryUri, collection);
        final destination = change.directory;
        if (entry == null || destination == null || destination.isEmpty) return false;
        if (entry.directory == destination) return true;
        return _move(
          context: context,
          collection: collection,
          entry: entry,
          destination: destination,
          moveType: change.kind == BatchAppliedChangeKind.restoreFromBin ? MoveType.fromBin : MoveType.move,
        );
      case BatchAppliedChangeKind.restoreTags:
        final entry = await _resolveEntry(change.entryUri, collection);
        if (entry == null) return false;
        final delegate = EntryActionDelegate(entry, entry, collection);
        return delegate.edit(
          context,
          entry,
          () => entry.editTags(change.tags ?? const <String>{}),
          quiet: true,
          shouldCheckUndatedItems: false,
        );
      case BatchAppliedChangeKind.restoreRating:
        final entry = await _resolveEntry(change.entryUri, collection);
        if (entry == null) return false;
        final delegate = EntryActionDelegate(entry, entry, collection);
        return delegate.edit(
          context,
          entry,
          () => entry.editRating(change.rating),
          quiet: true,
          shouldCheckUndatedItems: false,
        );
      case BatchAppliedChangeKind.restoreFavourite:
        final entry = await _resolveEntry(change.entryUri, collection);
        if (entry == null) return false;
        if (change.favourite == true) {
          await entry.addToFavourites();
        } else {
          await entry.removeFromFavourites();
        }
        return true;
      case BatchAppliedChangeKind.restoreModifiedTime:
        final uri = change.entryUri;
        final millis = change.modifiedMillis;
        if (uri == null || uri.isEmpty || millis == null) return false;
        final restored = await native.setModifiedTime(uri: uri, modifiedMillis: millis);
        if (!restored) return false;
        final entries = await localMediaDb.loadEntriesByUris({uri});
        for (final entry in entries) {
          entry.dateModifiedMillis = millis;
          await localMediaDb.updateEntry(entry.id, entry);
        }
        return true;
    }
  }

  Future<bool> _move({
    required BuildContext context,
    required CollectionLens? collection,
    required AvesEntry entry,
    required String destination,
    required MoveType moveType,
  }) async {
    MoveOpEvent? moved;
    final delegate = EntryActionDelegate(entry, entry, collection);
    final completed = await delegate.doQuickMove(
      context,
      moveType: moveType,
      entriesByDestination: {
        destination: {entry},
      },
      hideShowAction: true,
      cleanupEmptySourceDirectories: false,
      quiet: true,
      onOpsProcessed: (processed) {
        moved = processed.firstWhereOrNull((op) => op.success && !op.deleted && !op.skipped);
      },
    );
    return completed && moved != null;
  }

  Future<AvesEntry?> _resolveEntry(String? uri, CollectionLens? collection) async {
    if (uri == null || uri.isEmpty) return null;
    final resolved = await resolveTransferredEntry(uri);
    if (resolved != null) return resolved;
    return collection?.sortedEntries.firstWhereOrNull((entry) => entry.uri == uri);
  }
}
