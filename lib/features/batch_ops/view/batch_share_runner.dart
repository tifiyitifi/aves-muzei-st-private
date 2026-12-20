import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/db/batch_run_history_store.dart';
import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_cleanup_service.dart';
import 'package:aves/features/batch_ops/services/batch_entry_actions.dart';
import 'package:aves/features/batch_ops/services/batch_placement_permissions.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_run_controller.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/batch_ops/view/batch_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/batch_ops/view/batch_progress_dialog.dart';
import 'package:aves/features/batch_ops/view/batch_share_confirm_sheet.dart';
import 'package:aves/features/batch_ops/view/batch_share_done_snack_bar.dart';
import 'package:aves/features/batch_ops/view/batch_share_intro_dialog.dart';
import 'package:aves/features/batch_ops/view/batch_share_settings_page.dart';
import 'package:aves/features/batch_ops/view/batch_results_page.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Shows the one-time copy & share explanation.
///
/// The marker is written after the dialog, so a dismissed dialog does not start
/// a run. The sheet and the quick shortcuts share this point on purpose.
Future<bool> ensureBatchShareIntro(BuildContext context) async {
  await batchSettings.ensureLoaded();
  if (await batchSettings.hasSeenShareIntro()) return true;
  if (!context.mounted) return false;
  final proceed = await showBatchShareIntroDialog(context);
  await batchSettings.markShareIntroSeen();
  return proceed;
}

/// Runs one batch job and owns the progress dialog and the result feedback.
///
/// The sink decides the output folder, the name pattern, the retention and the
/// output time; the caller only chooses which action chain to pass. Both a
/// record sink and a temporary one record their finished items, so the search
/// assist can find them by cleanup tag.
Future<void> runBatchSelection(
  BuildContext context,
  Set<AvesEntry> entries, {
  required BatchSink sink,
  required List<BatchAction> actions,
  bool recordHistory = false,
}) async {
  final l10n = context.l10n;
  var share = sink.id == BatchSink.shareId || sink.id == BatchSink.wallpaperId;
  final images = entries.where((entry) => entry.isImage && !entry.isRaw).toSet();
  if (images.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(share ? l10n.batchShareNoImageFeedback : l10n.batchNoImageFeedback)));
    return;
  }

  await batchSettings.ensureLoaded();

  // A trash action cannot run while the recycle bin is disabled. The editor
  // greys the row; this is the last gate for a preset saved before the setting
  // changed.
  final effectiveActions = actions.where((action) => action.kind != BatchToolKind.fileTrash || settings.enableBin).toList(growable: false);

  // The output action owns the destination. A legacy chain without one keeps
  // the caller's sink, which is what every pre-Output preset means.
  final outputAction = effectiveActions.where((action) => action.enabled && action.isOutput).firstOrNull;
  var effectiveSink = sink;
  if (outputAction != null && outputAction.outputMode == BatchOutputMode.sink && outputAction.outputSinkId.isNotEmpty && outputAction.outputSinkId != sink.id) {
    effectiveSink = await batchSinkService.resolve(outputAction.outputSinkId);
  }
  var output = outputAction == null ? BatchOutput.fromSink(effectiveSink) : BatchOutput.fromOutputAction(outputAction, sink: effectiveSink);
  share = effectiveSink.id == BatchSink.shareId || effectiveSink.id == BatchSink.wallpaperId;

  // An empty chain is a copy when the sink writes. Only a request that does
  // nothing at all is ignored.
  if (effectiveActions.isEmpty && output.mode == BatchOutputMode.none) return;

  // The native writer is asked for a file when a process tool needs somewhere to
  // write, when the output action asks for a copy, or when a legacy sink request
  // has no per-item work. A metadata- or move-only chain acts on the source and
  // leaves the sink folder alone.
  final perEntryActions = effectiveActions.where((action) => action.enabled && action.runsInDart && action.stage != BatchActionStage.clipboard && action.stage != BatchActionStage.output);
  final hasProcess = effectiveActions.any((action) => action.enabled && action.producesRunOutput);
  final writesResults = output.mode != BatchOutputMode.none && (hasProcess || outputAction != null || perEntryActions.isEmpty);
  if (!writesResults && effectiveActions.isEmpty) return;

  // A file action needs write access to its destination and, for a move or a
  // trash, to its origin. A metadata action needs the origin too. Ask once for
  // the whole selection before the job opens its progress dialog, where a
  // permission prompt has no place.
  const entryActions = BatchEntryActionsService();
  final fileActions = effectiveActions.where((action) => action.enabled && (action.stage == BatchActionStage.placement || action.kind == BatchToolKind.fileTrash)).toList(growable: false);
  final metadataActions = effectiveActions.where((action) => action.enabled && action.stage == BatchActionStage.metadata).toList(growable: false);
  final outputActionForPermission = outputAction != null && outputAction.outputMode.isAlbum ? outputAction : null;
  if (fileActions.isNotEmpty || metadataActions.isNotEmpty || outputActionForPermission != null) {
    final destinations = {
      ...fileActions.where((action) => action.kind == BatchToolKind.fileMove || action.kind == BatchToolKind.fileCopy).map(entryActions.destinationDirectory).nonNulls,
      if (outputActionForPermission != null) ?entryActions.outputDirectory(outputActionForPermission),
    };
    final changesOrigins = fileActions.any((action) => action.kind != BatchToolKind.fileCopy) || metadataActions.isNotEmpty || (outputActionForPermission?.outputMode.isMove ?? false);
    if (!await batchPlacementPermissions.ensure(
      context,
      destinationDirectories: destinations,
      entries: images,
      includeOrigins: changesOrigins,
    )) {
      return;
    }
    if (!context.mounted) return;
  }

  if (writesResults) {
    // Cleanup is bounded to this sink and must never delay or fail the run it
    // precedes. Dropping the rows of the files it just removed keeps the results
    // page and the assist from offering an action on a gone copy.
    await batchCleanupService.pruneSink(effectiveSink);
    await batchResultsService.markInvalidResults();
    if (share && !await ensureBatchShareIntro(context)) return;
    if (!context.mounted) return;
  }

  // A share run has no supersede pass, so the sink's own name pattern dates the
  // copy. A normal run keeps the plain source name in replace-previous mode;
  // keep-versions needs a distinct name per run.
  final keepVersions = effectiveSink.id == BatchSink.resultsId && batchSettings.resultMode == BatchResultMode.keepVersions;
  if (keepVersions && !effectiveSink.datesNames && output.mode == BatchOutputMode.sink) {
    output = BatchOutput(
      relativePath: output.relativePath,
      namePattern: '{name}_{date}',
      sinkId: output.sinkId,
      outputTime: output.outputTime,
      mode: output.mode,
    );
  }

  // An ad-hoc normal batch is recorded when it starts, not when it finishes: a
  // cancelled run still used the configuration and may need to be retried.
  if (recordHistory && !share && effectiveSink.isActionable) {
    try {
      final db = await getIt<AppDatabaseProvider>().open();
      await BatchRunHistoryStore(db).record(
        actions: effectiveActions,
        sinkId: effectiveSink.id,
        fileCount: images.length,
        limit: batchSettings.runHistoryLimit,
      );
    } catch (error, stack) {
      batchLog.w('failed to record the batch run history', error, stack);
    }
  }

  final controller = BatchRunController();
  unawaited(controller.run(entries: images, actions: effectiveActions, output: output));
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) => BatchProgressDialog(
      controller: controller,
      autoCloseOnDone: batchSettings.doneAutoClose,
      onAutoCloseChanged: (value) => unawaited(batchSettings.setDoneAutoClose(value)),
    ),
  );
  // The dialog can go away while the native job is still writing. Wait for a
  // terminal state and the pending records before disposing: the controller is
  // the only listener that turns `itemDone` into a result row.
  await controller.settled;
  await controller.recordsSettled;
  final done = controller.done;
  final total = controller.total;
  final copiedNames = controller.copiedNames;
  controller.dispose();
  if (writesResults) {
    // Enforces the capacity rule on the rows this run just added.
    unawaited(batchCleanupService.pruneSink(effectiveSink));
  }
  if (effectiveSink.isActionable) unawaited(batchResultsService.pruneSupersededFiles());
  if (!context.mounted || done == 0) return;

  // A run that wrote no result has nothing to offer in the results page or the
  // sink album: report what it actually did, so the bar never opens an empty
  // page.
  if (!writesResults) {
    final content = copiedNames > 0 ? l10n.batchNamesCopied(copiedNames) : l10n.batchDoneSummary(done, total);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(content), persist: false));
    return;
  }

  if (share) {
    final navigator = Navigator.maybeOf(context);
    final source = context.read<CollectionSource>();
    final directory = batchSinkService.directoryOf(effectiveSink);
    final wallpaper = effectiveSink.id == BatchSink.wallpaperId;
    ScaffoldMessenger.of(context).showSnackBar(
      batchShareDoneSnackBar(
        context,
        done,
        actionLabel: wallpaper ? l10n.batchViewRecords : null,
        onView: wallpaper
            ? () => navigator?.push(MaterialPageRoute(builder: (_) => const BatchResultsPage(initialSinkId: BatchSink.wallpaperId)))
            : () => navigator?.push(
                MaterialPageRoute(
                  settings: const RouteSettings(name: CollectionPage.routeName),
                  builder: (_) => CollectionPage(
                    source: source,
                    filters: {StoredAlbumFilter(directory, null)},
                  ),
                ),
              ),
      ),
    );
    return;
  }

  ScaffoldMessenger.of(context).showSnackBar(
    batchRunDoneSnackBar(
      context,
      done,
      onView: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const BatchResultsPage()),
      ),
    ),
  );
}

/// Runs the grouped wallpaper pad's share copy for [entries].
///
/// It reads the preset bound to the `groupedWallpaper` entry point, never the
/// normal share binding. The default is silent; turning the grouped setting off
/// shows the same confirmation panel with this preset instead. The entries are
/// de-duplicated by id, because the history can hold the same photo in several
/// records.
Future<void> runGroupedWallpaperShare(BuildContext context, Iterable<AvesEntry> entries) async {
  final targets = <int, AvesEntry>{for (final entry in entries) entry.id: entry}.values.toSet();
  if (targets.isEmpty) return;
  await batchSettings.ensureLoaded();
  if (!await ensureBatchShareIntro(context) || !context.mounted) return;

  var actions = await batchPresetService.boundActions(BatchProfileKind.groupedWallpaper);
  var profile = await batchPresetService.boundProfile(BatchProfileKind.groupedWallpaper);
  var sink = await batchPresetService.boundSink(BatchProfileKind.groupedWallpaper);
  if (!context.mounted) return;

  if (batchSettings.groupedShareCopySilent) {
    await runBatchSelection(context, targets, sink: sink, actions: actions);
    return;
  }

  while (context.mounted) {
    final result = await showBatchShareConfirmSheet(
      context,
      title: context.l10n.groupedWallpaperShareTitle,
      presetName: batchPresetDisplayName(context, profile),
      presetDescription: batchPresetDisplayDescription(context, profile),
      actions: actions,
      groupedWallpaper: true,
      sink: sink,
    );
    if (result == null || !context.mounted) return;
    switch (result.action) {
      case BatchShareConfirmAction.run:
        if (result.remember) await batchSettings.setGroupedShareCopySilent(true);
        if (!context.mounted) return;
        await runBatchSelection(context, targets, sink: sink, actions: actions);
        return;
      case BatchShareConfirmAction.editPreset:
        await Navigator.of(context).push(
          MaterialPageRoute(
            settings: const RouteSettings(name: BatchEditorPage.routeName),
            builder: (_) => BatchEditorPage(kind: BatchProfileKind.groupedWallpaper, profile: profile),
          ),
        );
      case BatchShareConfirmAction.openTarget:
      case BatchShareConfirmAction.openCleanup:
        await Navigator.of(context).push(
          MaterialPageRoute(
            settings: const RouteSettings(name: BatchShareSettingsPage.routeName),
            builder: (_) => const BatchShareSettingsPage(sinkId: BatchSink.wallpaperId, kind: BatchProfileKind.groupedWallpaper),
          ),
        );
    }
    if (!context.mounted) return;
    actions = await batchPresetService.boundActions(BatchProfileKind.groupedWallpaper);
    profile = await batchPresetService.boundProfile(BatchProfileKind.groupedWallpaper);
    sink = await batchPresetService.boundSink(BatchProfileKind.groupedWallpaper);
  }
}
