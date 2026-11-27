import 'package:aves/features/triage/model/triage_action.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/favourites.dart';
import 'package:aves/model/entry/extensions/metadata_edition.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/services/common/image_op_events.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves/widgets/viewer/action/entry_action_delegate.dart';
import 'package:aves_model/aves_model.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The outcome of one pad press.
///
/// [entryMayBeRemoved] tells the pad to wait for the viewer's own move
/// notification before deciding whether to advance: a move out of a stored
/// album already shifts the page, and advancing again would skip the next file.
class TriageApplyResult {
  final bool success;
  final bool noop;
  final TriageStep? step;
  final bool entryMayBeRemoved;
  final String? message;

  const new({
    required this.success,
    this.noop = false,
    this.step,
    this.entryMayBeRemoved = false,
    this.message,
  });

  const new failure({this.message}) : success = false, noop = false, step = null, entryMayBeRemoved = false;

  const new noopAction() : success = true, noop = true, step = null, entryMayBeRemoved = false, message = null;
}

/// Applies one sorting action to one entry.
///
/// The executor is a thin adapter over the same operations the viewer already
/// uses (`EntryStorageMixin.doQuickMove`, `SingleEntryEditorMixin.edit`). It must
/// stay on that path: a second move implementation would have to redo the
/// MediaStore write, the collection update and the tag summary invalidation.
/// Only the feedback layer is skipped, so a session can advance at sorting speed.
class TriageActionRunner {
  const new();

  Future<TriageApplyResult> apply({
    required BuildContext context,
    required AvesEntry entry,
    required TriageAction action,
    required CollectionLens? collection,
  }) async {
    if (!action.isEntryAction) {
      // keep/skip are session decisions; the pad counts them itself.
      return const TriageApplyResult.noopAction();
    }

    final delegate = EntryActionDelegate(entry, entry, collection);

    switch (action.kind) {
      case .moveTo:
        final destination = action.target?.trim() ?? '';
        if (destination.isEmpty) return const TriageApplyResult.failure();
        if (entry.directory == destination) return const TriageApplyResult.noopAction();
        return _move(
          context: context,
          delegate: delegate,
          entry: entry,
          destination: destination,
          moveType: MoveType.move,
          inverseOf: entry.directory == null ? null : TriageAction.moveTo(entry.directory!),
        );
      case .deleteToBin:
        if (!settings.enableBin) return const TriageApplyResult.failure();
        return _move(
          context: context,
          delegate: delegate,
          entry: entry,
          destination: AndroidFileUtils.trashDirPath,
          moveType: MoveType.toBin,
          inverseOf: entry.directory == null ? null : TriageAction.restoreFromBin(entry.directory!),
        );
      case .addTag || .removeTag:
        return _editTags(context: context, delegate: delegate, entry: entry, action: action);
      case .setRating:
        return _setRating(context: context, delegate: delegate, entry: entry, rating: action.rating);
      case .favourite:
        return _setFavourite(entry: entry, desired: action.favourite ?? true, action: action);
      case .keep || .skip || .restoreTags || .restoreRating || .restoreFavourite || .restoreFromBin:
        return const TriageApplyResult.noopAction();
    }
  }

  Future<TriageApplyResult> _move({
    required BuildContext context,
    required EntryActionDelegate delegate,
    required AvesEntry entry,
    required String destination,
    required MoveType moveType,
    required TriageAction? inverseOf,
  }) async {
    MoveOpEvent? movedOp;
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
        movedOp = processed.firstWhereOrNull((op) => op.success && !op.deleted && !op.skipped);
      },
    );
    final moved = movedOp;
    if (!completed || moved == null) return const TriageApplyResult.failure();

    final resultUri = moved.newFields['uri'] as String? ?? entry.uri;
    final resultPath = moved.newFields['path'] as String? ?? entry.path;
    return TriageApplyResult(
      success: true,
      entryMayBeRemoved: true,
      step: _step(
        entry: entry,
        action: moveType == MoveType.toBin ? TriageAction.deleteToBin() : TriageAction.moveTo(destination),
        inverse: inverseOf,
        resultUri: resultUri,
        resultPath: resultPath,
      ),
    );
  }

  Future<TriageApplyResult> _editTags({
    required BuildContext context,
    required EntryActionDelegate delegate,
    required AvesEntry entry,
    required TriageAction action,
  }) async {
    final tag = action.target?.trim() ?? '';
    if (tag.isEmpty) return const TriageApplyResult.failure();

    final previous = Set<String>.from(entry.tags);
    final next = Set<String>.from(previous);
    if (action.kind == TriageActionKind.addTag) {
      next.add(tag);
    } else {
      next.remove(tag);
    }
    if (setEquals(previous, next)) return const TriageApplyResult.noopAction();

    final ok = await delegate.edit(context, entry, () => entry.editTags(next), quiet: true, shouldCheckUndatedItems: false);
    if (!ok) return const TriageApplyResult.failure();

    return TriageApplyResult(
      success: true,
      step: _step(
        entry: entry,
        action: action,
        inverse: TriageAction.restoreTags(previous),
        resultUri: entry.uri,
      ),
    );
  }

  Future<TriageApplyResult> _setRating({
    required BuildContext context,
    required EntryActionDelegate delegate,
    required AvesEntry entry,
    required int? rating,
  }) async {
    final previous = entry.rating;
    if (previous == rating) return const TriageApplyResult.noopAction();

    final ok = await delegate.edit(context, entry, () => entry.editRating(rating), quiet: true, shouldCheckUndatedItems: false);
    if (!ok) return const TriageApplyResult.failure();

    return TriageApplyResult(
      success: true,
      step: _step(
        entry: entry,
        action: TriageAction.setRating(rating),
        inverse: TriageAction.restoreRating(previous),
        resultUri: entry.uri,
      ),
    );
  }

  Future<TriageApplyResult> _setFavourite({
    required AvesEntry entry,
    required bool desired,
    required TriageAction action,
  }) async {
    final previous = entry.isFavourite;
    if (previous == desired) return const TriageApplyResult.noopAction();

    if (desired) {
      await entry.addToFavourites();
    } else {
      await entry.removeFromFavourites();
    }
    return TriageApplyResult(
      success: true,
      step: _step(
        entry: entry,
        action: action,
        inverse: TriageAction.restoreFavourite(previous),
        resultUri: entry.uri,
      ),
    );
  }

  TriageStep _step({
    required AvesEntry entry,
    required TriageAction action,
    required TriageAction? inverse,
    required String resultUri,
    String? resultPath,
  }) {
    return TriageStep(
      id: TriageStep.newId(),
      entryUri: entry.uri,
      entryPath: entry.path,
      entryName: entry.bestTitle ?? entry.uri,
      action: action,
      inverse: inverse,
      resultUri: resultUri,
      resultPath: resultPath,
      createdAt: DateTime.now(),
    );
  }
}
