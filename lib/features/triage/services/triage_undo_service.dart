import 'package:aves/features/triage/log.dart';
import 'package:aves/features/triage/model/triage_action.dart';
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
/// source row the pad started with may no longer describe the file. LIFO is the
/// caller's contract, so the undo never has to reconcile two newer steps that
/// touched the same file.
class TriageUndoService {
  const new();

  Future<TriageUndoResult> undo({
    required BuildContext context,
    required TriageStep step,
    required CollectionLens? collection,
  }) async {
    final inverse = step.inverse;
    if (inverse == null) return const TriageUndoResult.failure();

    final entry = await _resolveEntry(step, collection);
    if (entry == null) {
      triageLog.w('cannot undo ${step.action.kind.name}: ${step.resultUri ?? step.entryUri} is gone');
      return const TriageUndoResult.failure();
    }

    final delegate = EntryActionDelegate(entry, entry, collection);
    switch (inverse.kind) {
      case .moveTo || .restoreFromBin:
        final destination = inverse.target ?? '';
        if (destination.isEmpty) return const TriageUndoResult.failure();
        if (entry.directory == destination) return const TriageUndoResult(success: true);
        return _move(
          context: context,
          delegate: delegate,
          entry: entry,
          destination: destination,
          moveType: inverse.kind == TriageActionKind.restoreFromBin ? MoveType.fromBin : MoveType.move,
        );
      case .restoreTags:
        final ok = await delegate.edit(context, entry, () => entry.editTags(inverse.tags ?? const <String>{}), quiet: true, shouldCheckUndatedItems: false);
        return TriageUndoResult(success: ok);
      case .restoreRating:
        final ok = await delegate.edit(context, entry, () => entry.editRating(inverse.rating), quiet: true, shouldCheckUndatedItems: false);
        return TriageUndoResult(success: ok);
      case .restoreFavourite:
        final desired = inverse.favourite ?? false;
        if (desired) {
          await entry.addToFavourites();
        } else {
          await entry.removeFromFavourites();
        }
        return const TriageUndoResult(success: true);
      case .addTag || .removeTag || .setRating || .favourite || .deleteToBin || .keep || .skip:
        return const TriageUndoResult.failure();
    }
  }

  Future<TriageUndoResult> _move({
    required BuildContext context,
    required EntryActionDelegate delegate,
    required AvesEntry entry,
    required String destination,
    required MoveType moveType,
  }) async {
    MoveOpEvent? moved;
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
    return TriageUndoResult(success: completed && moved != null);
  }

  Future<AvesEntry?> _resolveEntry(TriageStep step, CollectionLens? collection) async {
    final uris = <String>{if (step.resultUri != null) step.resultUri!, step.entryUri};
    final rows = await localMediaDb.loadEntriesByUris(uris);
    final row = rows.firstOrNull;
    if (row != null) return row;
    final lens = collection;
    if (lens != null) {
      return lens.sortedEntries.firstWhereOrNull((entry) => uris.contains(entry.uri));
    }
    return null;
  }
}
