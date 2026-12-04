import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_applied_change.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_entry_actions.dart';
import 'package:aves/features/batch_ops/services/batch_placement_permissions.dart';
import 'package:aves/features/batch_ops/services/batch_result_recorder.dart';
import 'package:aves/features/batch_ops/services/batch_run_controller.dart';
import 'package:aves/features/batch_ops/services/batch_transfer_sync.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/triage/log.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:flutter/widgets.dart';

/// The outcome of one wheel press.
///
/// [entryMayBeRemoved] tells the wheel to wait for the viewer's own move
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

/// Runs one batch preset against one file for the sorting wheel.
///
/// The preset is the batch chain the user already knows: pixel tools run in the
/// native engine (one decode, one encode), then the file and metadata stages run
/// on the produced file. A chain with no pixel tool skips the native job, so a
/// move bucket is a real move rather than a copy into the results folder first.
class TriagePresetRunner {
  static const _noopRecorder = _NoopRecorder();

  const new();

  Future<TriageApplyResult> apply({
    required BuildContext context,
    required AvesEntry entry,
    required BatchProfile preset,
  }) async {
    final actions = preset.actions.where((action) => action.enabled).toList(growable: false);
    if (actions.isEmpty) return const TriageApplyResult.noopAction();
    // Read the localized name before the long pixel stage: the viewer context
    // can be deactivated while the native job runs.
    final presetName = batchPresetDisplayName(context, preset);

    final pixelActions = actions.where((action) => action.producesRunOutput).toList(growable: false);
    if (pixelActions.isNotEmpty && (!entry.isImage || entry.isRaw)) {
      return const TriageApplyResult.failure(message: 'unsupported');
    }

    final dartActions = <BatchAction>[];
    for (final action in actions.where((action) => action.runsInDart && action.stage != BatchActionStage.clipboard)) {
      // Moving a file to the folder it is already in is a no-op; dropping the
      // action keeps a chain of "move then tag" working on the tag.
      if (action.kind == BatchToolKind.fileMove) {
        final destination = const BatchEntryActionsService().destinationDirectory(action);
        if (destination != null && destination == entry.directory) continue;
      }
      dartActions.add(action);
    }

    if (pixelActions.isEmpty && dartActions.isEmpty) return const TriageApplyResult.noopAction();

    if (dartActions.isNotEmpty) {
      final destinations = dartActions
          .where((action) => action.kind == BatchToolKind.fileMove || action.kind == BatchToolKind.fileCopy)
          .map((action) => const BatchEntryActionsService().destinationDirectory(action))
          .nonNulls
          .toSet();
      // Metadata writes through the same source permission as an edit, so a
      // metadata-only preset still needs the origin check.
      final changesOrigins = dartActions.any(
        (action) => action.kind == BatchToolKind.fileMove || action.kind == BatchToolKind.fileTrash || action.stage == BatchActionStage.metadata,
      );
      if (!await batchPlacementPermissions.ensure(
        context,
        destinationDirectories: destinations,
        entries: {entry},
        includeOrigins: changesOrigins,
      )) {
        return const TriageApplyResult.failure(message: 'permission');
      }
      if (!context.mounted) return const TriageApplyResult.failure();
    }

    AvesEntry? processed;
    try {
      if (pixelActions.isNotEmpty) {
        processed = await _runPixels(entry, pixelActions);
        if (processed == null) return const TriageApplyResult.failure(message: 'process');
      }
      final target = processed ?? entry;
      final outcome = await const BatchEntryActionsService().apply(
        entry: target,
        actions: dartActions,
        source: entry,
        resultIsProduct: processed != null,
      );
      if (!outcome.success) return TriageApplyResult.failure(message: outcome.message);

      final changes = List<BatchAppliedChange>.from(outcome.changes);
      if (pixelActions.isNotEmpty && processed != null) {
        // A move already replaced the result with the final file, so its
        // placement change removes it. A copy leaves the result behind, and a
        // chain with no placement still has the produced file to remove.
        final finalUri = outcome.entry?.uri ?? processed.uri;
        final hasMove = dartActions.any((action) => action.kind == BatchToolKind.fileMove);
        if (finalUri == processed.uri || dartActions.any((action) => action.kind == BatchToolKind.fileCopy) || !hasMove) {
          // Undo walks backwards, so the product's deletion goes first: any
          // metadata inverse then runs on the still-existing file, and the
          // delete is the last thing undo does.
          changes.insert(0, BatchAppliedChange.deleteFile(processed.uri));
        }
      }

      if (!outcome.changed && pixelActions.isEmpty) return const TriageApplyResult.noopAction();

      final result = outcome.entry ?? processed ?? entry;
      return TriageApplyResult(
        success: true,
        entryMayBeRemoved: outcome.entryMayBeRemoved || (processed != null && dartActions.any((action) => action.kind == BatchToolKind.fileMove)),
        step: TriageStep(
          id: TriageStep.newId(),
          presetId: preset.id,
          presetName: presetName,
          entryUri: entry.uri,
          entryPath: entry.path,
          entryName: entry.bestTitle ?? entry.uri,
          actions: actions,
          changes: List.unmodifiable(changes),
          resultUri: result.uri,
          resultPath: result.path,
          createdAt: DateTime.now(),
        ),
      );
    } catch (error, stack) {
      triageLog.w('failed to run preset ${preset.id}', error, stack);
      return const TriageApplyResult.failure();
    }
  }

  /// Runs the native half of a preset and returns the produced file.
  Future<AvesEntry?> _runPixels(AvesEntry entry, List<BatchAction> actions) async {
    final controller = BatchRunController(recorder: _noopRecorder);
    unawaited(controller.run(entries: [entry], actions: actions));
    await controller.settled;
    await controller.recordsSettled;
    final uri = controller.lastOutputUri;
    final failed = controller.failed;
    controller.dispose();
    if (failed > 0 || uri == null) return null;
    // The platform row can land a moment after the write; give the read-back a
    // few tries instead of failing a successful encode.
    for (var attempt = 0; attempt < 3; attempt++) {
      final entry = await resolveTransferredEntry(uri);
      if (entry != null) return entry;
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    return null;
  }
}

class _NoopRecorder implements BatchResultRecorder {
  const new();

  @override
  Future<void> record(BatchRecordedItem recorded) async {}
}
