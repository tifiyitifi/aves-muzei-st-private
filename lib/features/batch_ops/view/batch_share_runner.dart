import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/db/batch_run_history_store.dart';
import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_entry_actions.dart';
import 'package:aves/features/batch_ops/services/batch_placement_permissions.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_run_controller.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_share_service.dart';
import 'package:aves/features/batch_ops/view/batch_preset_editor_page.dart';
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
/// The target decides the output folder, the name pattern and whether the share
/// retention runs first. Both targets record their finished items; the caller
/// only chooses which action chain to pass.
Future<void> runBatchSelection(
  BuildContext context,
  Set<AvesEntry> entries, {
  required BatchRunTarget target,
  required List<BatchAction> actions,
  bool recordHistory = false,
}) async {
  final l10n = context.l10n;
  final share = target.isShareCopy;
  final images = entries.where((entry) => entry.isImage && !entry.isRaw).toSet();
  if (images.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(share ? l10n.batchShareNoImageFeedback : l10n.batchNoImageFeedback)));
    return;
  }
  if (actions.isEmpty) return;

  await batchSettings.ensureLoaded();

  // A trash action cannot run while the recycle bin is disabled. The editor
  // greys the row; this is the last gate for a preset saved before the setting
  // changed.
  final effectiveActions = actions.where((action) => action.kind != BatchToolKind.fileTrash || settings.enableBin).toList(growable: false);
  if (effectiveActions.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l10n.batchEditorTrashBinDisabled)));
    return;
  }

  // Only a writing tool puts a file in the run's output folder. A clipboard-,
  // metadata- or move-only chain reports its own outcome and leaves the target
  // folder (and the share retention) alone.
  final writesResults = effectiveActions.any((action) => action.enabled && action.producesRunOutput);

  // A file action needs write access to its destination and, for a move or a
  // trash, to its origin. A metadata action needs the origin too. Ask once for
  // the whole selection before the job opens its progress dialog, where a
  // permission prompt has no place.
  const entryActions = BatchEntryActionsService();
  final fileActions = effectiveActions
      .where((action) => action.enabled && (action.stage == BatchActionStage.placement || action.kind == BatchToolKind.fileTrash))
      .toList(growable: false);
  final metadataActions = effectiveActions.where((action) => action.enabled && action.stage == BatchActionStage.metadata).toList(growable: false);
  if (fileActions.isNotEmpty || metadataActions.isNotEmpty) {
    final destinations = fileActions
        .where((action) => action.kind == BatchToolKind.fileMove || action.kind == BatchToolKind.fileCopy)
        .map(entryActions.destinationDirectory)
        .nonNulls
        .toSet();
    final changesOrigins = fileActions.any((action) => action.kind != BatchToolKind.fileCopy) || metadataActions.isNotEmpty;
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

  if (share && writesResults) {
    if (!await ensureBatchShareIntro(context)) return;
    if (!context.mounted) return;
    // Share output expires; the cleanup is bounded to the share folder and must
    // never delay or fail the run it precedes. Dropping the rows of the files it
    // just removed keeps the results page from offering an action on a gone copy.
    await batchShareService.pruneExpired();
    await batchResultsService.pruneMissingResults();
  }

  final output = BatchOutput(
    relativePath: share ? batchShareRelativeRoot : batchResultsRelativeRoot,
    // A share run has no supersede pass, so it always dates the copy. Replace-
    // previous in a normal run keeps the plain source name; keep-versions needs
    // a distinct name per run so the older result is not overwritten in place.
    namePattern: share || batchSettings.resultMode == BatchResultMode.keepVersions ? '{name}_{date}' : '{name}',
  );

  // An ad-hoc normal batch is recorded when it starts, not when it finishes: a
  // cancelled run still used the configuration and may need to be retried.
  if (recordHistory && !share) {
    try {
      final db = await getIt<AppDatabaseProvider>().open();
      await BatchRunHistoryStore(db).record(
        actions: effectiveActions,
        target: target,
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
  if (!share && writesResults) unawaited(batchResultsService.pruneSupersededFiles());
  if (!context.mounted || done == 0) return;

  // A run that wrote no result has nothing to offer in the results page or the
  // share album: report what it actually did, so the bar never opens an empty
  // page.
  if (!writesResults) {
    final content = copiedNames > 0 ? l10n.batchNamesCopied(copiedNames) : l10n.batchDoneSummary(done, total);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(content), persist: false));
    return;
  }

  if (share) {
    final navigator = Navigator.maybeOf(context);
    final source = context.read<CollectionSource>();
    ScaffoldMessenger.of(context).showSnackBar(
      batchShareDoneSnackBar(
        context,
        done,
        onView: () => navigator?.push(
          MaterialPageRoute(
            settings: const RouteSettings(name: CollectionPage.routeName),
            builder: (_) => CollectionPage(
              source: source,
              filters: {StoredAlbumFilter(batchShareService.directory, null)},
            ),
          ),
        ),
      ),
    );
    return;
  }

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(l10n.batchResultsReady(done)),
      action: SnackBarAction(
        label: l10n.batchViewResults,
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const BatchResultsPage()),
        ),
      ),
      // See `batchShareDoneSnackBar`: an action alone must not make the bar
      // permanent in the app's Material fork.
      persist: false,
    ),
  );
}

/// Runs the grouped wallpaper pad's share copy for the photo on screen.
///
/// It reads the preset bound to the `groupedWallpaper` entry point, never the
/// normal share binding. The default is silent; turning the grouped setting off
/// shows the same confirmation panel with this preset instead.
Future<void> runGroupedWallpaperShare(BuildContext context, AvesEntry entry) async {
  await batchSettings.ensureLoaded();
  if (!await ensureBatchShareIntro(context) || !context.mounted) return;

  var actions = await batchPresetService.boundActions(BatchProfileKind.groupedWallpaper);
  var profile = await batchPresetService.boundProfile(BatchProfileKind.groupedWallpaper);
  if (!context.mounted) return;

  if (batchSettings.groupedShareCopySilent) {
    await runBatchSelection(context, {entry}, target: BatchRunTarget.shareCopy, actions: actions);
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
    );
    if (result == null || !context.mounted) return;
    switch (result.action) {
      case BatchShareConfirmAction.run:
        if (result.remember) await batchSettings.setGroupedShareCopySilent(true);
        if (!context.mounted) return;
        await runBatchSelection(context, {entry}, target: BatchRunTarget.shareCopy, actions: actions);
        return;
      case BatchShareConfirmAction.editPreset:
      case BatchShareConfirmAction.editActions:
        await Navigator.of(context).push(
          MaterialPageRoute(
            settings: const RouteSettings(name: BatchPresetEditorPage.routeName),
            builder: (_) => BatchPresetEditorPage(kind: profile?.kind ?? BatchProfileKind.groupedWallpaper, profile: profile),
          ),
        );
      case BatchShareConfirmAction.openTarget:
      case BatchShareConfirmAction.openCleanup:
        await Navigator.of(context).push(
          MaterialPageRoute(
            settings: const RouteSettings(name: BatchShareSettingsPage.routeName),
            builder: (_) => const BatchShareSettingsPage(),
          ),
        );
    }
    if (!context.mounted) return;
    actions = await batchPresetService.boundActions(BatchProfileKind.groupedWallpaper);
    profile = await batchPresetService.boundProfile(BatchProfileKind.groupedWallpaper);
  }
}
