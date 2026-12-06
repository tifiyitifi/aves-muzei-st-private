import 'dart:async';
import 'dart:convert';

import 'package:aves/app_mode.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_share_flow.dart';
import 'package:aves/features/collection_paging/lens/paged_collection_lens.dart';
import 'package:aves/features/collection_paging/selection/entry_feed.dart';
import 'package:aves/features/collection_paging/view/browse_only_notice_bar.dart';
import 'package:aves/features/collection_paging/selection/entry_feed_run.dart';
import 'package:aves/features/collection_paging/selection/selection_mark.dart';
import 'package:aves/features/collection_paging/stats/paged_stats_source.dart';
import 'package:aves/features/collection_paging/view/selection_traits_sheet.dart';
import 'package:aves/features/visible_range/services/visible_range_locks.dart';
import 'package:aves/locale/intl.dart';
import 'package:aves/model/device.dart';
import 'package:aves/model/dynamic_albums.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/favourites.dart';
import 'package:aves/model/entry/extensions/location.dart';
import 'package:aves/model/entry/extensions/metadata_edition.dart';
import 'package:aves/model/entry/extensions/multipage.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/model/entry/sort.dart';
import 'package:aves/model/favourites.dart';
import 'package:aves/model/filters/container/dynamic_album.dart';
import 'package:aves/model/filters/container/set_and.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/trash.dart';
import 'package:aves/model/grouping/common.dart';
import 'package:aves/model/highlight.dart';
import 'package:aves/model/metadata/date_modifier.dart';
import 'package:aves/model/naming_pattern.dart';
import 'package:aves/model/query.dart';
import 'package:aves/model/selection.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/analysis_controller.dart';
import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/model/vaults/vaults.dart';
import 'package:aves/ref/mime_types.dart';
import 'package:aves/services/app_service.dart';
import 'package:aves/services/common/image_op_events.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/services/intent_service.dart';
import 'package:aves/services/media/media_edit_service.dart';
import 'package:aves/theme/durations.dart';
import 'package:aves/utils/mime_utils.dart';
import 'package:aves/widgets/about/app_ref.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/common/action_mixins/entry_editor.dart';
import 'package:aves/widgets/common/action_mixins/entry_storage.dart';
import 'package:aves/widgets/common/action_mixins/feedback.dart';
import 'package:aves/widgets/common/action_mixins/permission_aware.dart';
import 'package:aves/widgets/common/action_mixins/size_aware.dart';
import 'package:aves/widgets/common/action_mixins/vault_aware.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/dialogs/add_shortcut_dialog.dart';
import 'package:aves/widgets/dialogs/aves_confirmation_dialog.dart';
import 'package:aves/widgets/dialogs/aves_dialog.dart';
import 'package:aves/widgets/dialogs/convert_entry_dialog.dart';
import 'package:aves/widgets/dialogs/entry_editors/rename_entry_set_page.dart';
import 'package:aves/widgets/dialogs/filter_editors/create_dynamic_album_dialog.dart';
import 'package:aves/widgets/dialogs/pick_dialogs/location_pick_page.dart';
import 'package:aves/widgets/filter_grids/albums_page.dart';
import 'package:aves/widgets/map/map_page.dart';
import 'package:aves/widgets/search/collection_search_page_route.dart';
import 'package:aves/widgets/stats/stats_page.dart';
import 'package:aves/widgets/viewer/slideshow_page.dart';
import 'package:aves_map/aves_map.dart';
import 'package:aves_model/aves_model.dart';
import 'package:aves_utils/aves_utils.dart';
import 'package:collection/collection.dart';
import 'package:flutter/scheduler.dart';
import 'package:gpx/gpx.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class EntrySetActionDelegate with FeedbackMixin, PermissionAwareMixin, SizeAwareMixin, EntryEditorMixin, EntryStorageMixin, VaultAwareMixin {
  bool isVisible(
    EntrySetAction action, {
    required AppMode appMode,
    required bool isSelecting,
    required int itemCount,
    required int selectedItemCount,
    required bool isTrash,
  }) {
    final canWrite = !settings.isReadOnly;
    final isMain = appMode == .main;
    final useTvLayout = settings.useTvLayout;
    switch (action) {
      // general
      case .changeLayout:
        return true;
      case .select:
        return appMode.canSelectMedia && !isSelecting;
      case .selectAll:
        return (isSelecting && selectedItemCount < itemCount) || (!isSelecting && settings.collectionBrowsingQuickActions.contains(action));
      case .selectNone:
        return isSelecting && selectedItemCount == itemCount;
      case .selectByTrait:
        // Only meaningful while selecting: the app bar additionally hides it
        // when the selection is enumerated rather than marked.
        return isMain && isSelecting && !isTrash;
      // browsing
      case .searchCollection:
        return appMode.canNavigate && !isSelecting && !useTvLayout;
      case .toggleLayoutBar:
        return !useTvLayout;
      case .toggleTitleSearch:
        return !isSelecting && !useTvLayout;
      case .addShortcut:
        return isMain && !isSelecting && !isTrash && device.canPinShortcut;
      case .addDynamicAlbum:
      case .setHome:
        return isMain && !isSelecting && !isTrash && !useTvLayout;
      case .emptyBin:
        return isMain && isTrash && canWrite;
      // browsing or selecting
      case .map:
      case .slideshow:
      case .stats:
        return isMain && !isTrash;
      case .rescan:
        return isMain && isSelecting && !isTrash && !useTvLayout;
      // browsing or selecting: no selection still opens the preset editor
      case .batchProcess:
        return isMain && !isTrash;
      // selecting
      case .share:
      case .toggleFavourite:
        return isMain && isSelecting && !isTrash;
      case .batchShare:
        return isMain && isSelecting && !isTrash && batchSettings.shareCopyButtonVisible;
      case .copyToClipboard:
        return isMain && isSelecting && !isTrash && !useTvLayout;
      case .delete:
        return isMain && isSelecting && canWrite;
      case .copy:
      case .move:
      case .rename:
      case .convert:
      case .exportGpx:
      case .rotateCCW:
      case .rotateCW:
      case .flip:
      case .editDate:
      case .editLocation:
      case .editTitleDescription:
      case .editRating:
      case .editTags:
      case .removeMetadata:
        return isMain && isSelecting && !isTrash && canWrite;
      case .restore:
        return isMain && isSelecting && isTrash && canWrite;
      // fab
      case .pickCollectionFilters:
        return appMode == .pickCollectionFiltersExternal;
      case .pickMultipleMedia:
        return appMode == .pickMultipleMediaExternal;
    }
  }

  bool canApply(
    EntrySetAction action, {
    required bool isSelecting,
    required CollectionLens collection,
    required int selectedItemCount,
  }) {
    // The collection bar already greys these; the delegate enforces it too, so
    // the TV layout and any future caller cannot slip past the reduced mode.
    if (BrowseOnlyMode.locks(action)) return false;
    // A locked visible range freezes library edits until the user unlocks it.
    // The recycle bin is a management surface the range does not narrow (see
    // `VisibleRangeGate.apply`), so its lock cannot withhold its actions.
    if (!collection.filters.any((filter) => filter is TrashFilter) && visibleRangeLocksEntrySetAction(action)) return false;

    final itemCount = collection.entryCount;
    final hasItems = itemCount > 0;
    final hasSelection = selectedItemCount > 0;

    switch (action) {
      case .changeLayout:
        return true;
      case .select:
        return hasItems;
      case .selectAll:
        return selectedItemCount < itemCount || (!isSelecting && settings.collectionBrowsingQuickActions.contains(action));
      case .selectNone:
        return hasSelection;
      case .selectByTrait:
        return hasSelection;
      case .searchCollection:
      case .toggleLayoutBar:
      case .toggleTitleSearch:
      case .addShortcut:
      case .setHome:
        return true;
      case .addDynamicAlbum:
        return collection.filters.isNotEmpty;
      case .emptyBin:
        return !isSelecting && hasItems;
      case .map:
      case .slideshow:
      case .stats:
      case .rescan:
        return (!isSelecting && hasItems) || (isSelecting && hasSelection);
      // selecting
      case .share:
      case .delete:
      case .restore:
      case .copy:
      case .move:
      case .rename:
      case .convert:
      case .copyToClipboard:
      case .exportGpx:
      case .toggleFavourite:
      case .rotateCCW:
      case .rotateCW:
      case .flip:
      case .editDate:
      case .editLocation:
      case .editTitleDescription:
      case .editRating:
      case .editTags:
      case .removeMetadata:
        return hasSelection;
      // Browsing has nothing to run, but the editor still manages presets.
      case .batchProcess:
        return !isSelecting || hasSelection;
      case .batchShare:
        return batchSettings.shareCopyButtonVisible && hasSelection;
      // fab
      case .pickCollectionFilters:
        return true;
      case .pickMultipleMedia:
        return hasSelection;
    }
  }

  void onActionSelected(BuildContext context, EntrySetAction action) {
    reportService.log('$runtimeType handles $action');
    switch (action) {
      // general
      case .changeLayout:
      case .select:
      case .selectAll:
      case .selectNone:
        break;
      case .selectByTrait:
        unawaited(_selectByTrait(context));
      // browsing
      case .searchCollection:
        _goToSearch(context);
      case .toggleLayoutBar:
        settings.showCollectionLayoutBar = !settings.showCollectionLayoutBar;
      case .toggleTitleSearch:
        final routeName = context.currentRouteName!;
        settings.setShowTitleQuery(routeName, !settings.getShowTitleQuery(routeName));
        context.read<Query>().toggle();
      case .addDynamicAlbum:
        _addDynamicAlbum(context);
      case .addShortcut:
        _addShortcut(context);
      case .setHome:
        _setHome(context);
      // browsing or selecting
      case .map:
        _goToMap(context);
      case .slideshow:
        unawaited(_goToSlideshow(context));
      case .stats:
        _goToStats(context);
      case .rescan:
        unawaited(_rescan(context));
      // selecting
      case .share:
        _share(context);
      case .batchProcess:
        _batchProcess(context);
      case .batchShare:
        _batchShare(context);
      case .delete:
        _runOverFeed(context, () => _delete(context));
      case .emptyBin:
        // Emptying the bin covers the view itself, not a selection.
        _runOverFeed(context, () => _delete(context), wholeView: true);
      case .restore:
        _runOverFeed(context, () => _move(context, moveType: MoveType.fromBin));
      case .copy:
        _runOverFeed(context, () => _move(context, moveType: MoveType.copy));
      case .move:
        _runOverFeed(context, () => _move(context, moveType: MoveType.move));
      case .rename:
        _rename(context);
      case .convert:
        _convert(context);
      case .copyToClipboard:
        _copyToClipboard(context);
      case .exportGpx:
        _exportGpx(context);
      case .toggleFavourite:
        _runOverFeed(context, () => _toggleFavourite(context));
      case .rotateCCW:
        _runOverFeed(context, () => _rotate(context, clockwise: false));
      case .rotateCW:
        _runOverFeed(context, () => _rotate(context, clockwise: true));
      case .flip:
        _runOverFeed(context, () => _flip(context));
      case .editDate:
        _runOverFeed(context, () => editDate(context));
      case .editLocation:
        _editLocation(context);
      case .editTitleDescription:
        _runOverFeed(context, () => _editTitleDescription(context));
      case .editRating:
        _runOverFeed(context, () => _editRating(context));
      case .editTags:
        _editTags(context);
      case .removeMetadata:
        _runOverFeed(context, () => _removeMetadata(context));
      // fab
      case .pickCollectionFilters:
        _pickCollectionFilters(context);
      case .pickMultipleMedia:
        _pickMultipleMedia(context);
    }
  }

  /// Runs a batchable entry-set action over the feed the selection resolves to.
  ///
  /// A materialized feed (the legacy selection, a small view) runs once, exactly
  /// as before. A declared one runs the *same* action code per batch, and the
  /// run's single summary is shown here, because this delegate owns the feedback
  /// surface the action would otherwise use.
  Future<void> _runOverFeed(BuildContext context, Future<void> Function() body, {bool wholeView = false}) async {
    final summary = await runOverFeed(context, body, wholeView: wholeView);
    if (summary != null && context.mounted) {
      showFeedback(context, summary.type, summary.message, summary.action);
    }
  }

  /// The entries an entry-set action applies to.
  ///
  /// A whole-view selection is a marker, not a list: the feed resolves it in
  /// bounded batches, and an action that needs one set at once must take the
  /// whole feed. A *declared* feed refuses past [EntryFeed.materializeLimit] and
  /// tells the user, instead of walking a whole scope into memory.
  ///
  /// Sharing, picking and the clipboard are the only actions left that need one
  /// set: each hands every item to a single OS payload (an Intent's URI list, a
  /// ClipData) that cannot be streamed. The windowed path therefore offers
  /// bounded versions of those three, and says so. A materialized feed (the
  /// legacy selection, a loaded neighbourhood) is handed over whole, since its
  /// set is already in memory.
  Future<Set<AvesEntry>?> _getTargetEntries(BuildContext context) async {
    final run = EntryFeedRun.current;
    if (run != null) {
      // A run drives the legacy code once per batch, so the batch is the target.
      return run.batch.toSet();
    }
    final feed = entryFeedFor(context.read<CollectionLens>(), context.read<Selection<AvesEntry>>());
    try {
      return await feed.materialize();
    } on EntryFeedTooLargeException catch (e) {
      if (context.mounted) {
        await showWarningDialog(
          context: context,
          message: context.l10n.entryFeedTooLargeMessage(e.limit, e.count),
        );
      }
      return null;
    }
  }

  Future<void> _share(BuildContext context) async {
    // One Intent carries every URI, so this is bounded on the windowed path (see
    // `_getTargetEntries`): a payload of a million URIs cannot be streamed, and
    // the platform refuses it anyway.
    final entries = (await _getTargetEntries(context)) ?? {};
    if (entries.isEmpty) return;
    try {
      if (!await appService.shareEntries(entries)) {
        await showNoMatchingAppDialog(context);
      }
    } on TooManyItemsException catch (_) {
      await showWarningDialog(
        context: context,
        message: context.l10n.tooManyItemsErrorDialogMessage,
      );
    }
  }

  Future<void> _batchProcess(BuildContext context) async {
    if (!context.read<Selection<AvesEntry>>().isSelecting) {
      // Nothing is selected: the editor is a preset manager, not a run. This is
      // the preparation path the browsing menu offers.
      await startBatch(context, const {});
      return;
    }
    final entries = (await _getTargetEntries(context)) ?? {};
    if (entries.isEmpty || !context.mounted) return;
    await startBatch(context, entries);
  }

  Future<void> _batchShare(BuildContext context) async {
    final entries = (await _getTargetEntries(context)) ?? {};
    if (entries.isEmpty || !context.mounted) return;
    await startBatchShare(context, entries);
  }

  Future<void> _rescan(BuildContext context) async {
    final entries = (await _getTargetEntries(context)) ?? {};
    if (entries.isEmpty) return;

    final controller = AnalysisController(canStartService: true, force: true);
    final collection = context.read<CollectionLens>();
    await collection.source.analyze(controller, entries: entries);
    controller.dispose();
  }

  Future<void> _delete(BuildContext context) async {
    final entries = (await _getTargetEntries(context)) ?? {};
    final byBinUsage = groupBy<AvesEntry, bool>(entries, (entry) {
      final details = vaults.getVault(entry.directory);
      return details?.useBin ?? settings.enableBin;
    });
    await Future.forEach(byBinUsage.entries, (kv) async {
      await doDelete(
        context: context,
        entries: kv.value.toSet(),
        enableBin: kv.key,
      );
    });
  }

  // returns whether it completed the action (with or without failures)
  Future<bool> doDelete({
    required BuildContext context,
    required Set<AvesEntry> entries,
    required bool enableBin,
    // A caller that already asked its own question (the album grid asks once
    // for a whole batched run) opts out of the generic delete-forever dialog.
    bool confirm = true,
  }) async {
    final pureTrash = entries.every((entry) => entry.trashed);
    if (enableBin && !pureTrash) {
      return await doMove(context, moveType: MoveType.toBin, entries: entries);
    }

    final l10n = context.l10n;
    final source = context.read<CollectionSource>();
    final storageDirs = entries.map((entry) => entry.storageDirectory).nonNulls.toSet();
    final todoCount = EntryFeedRun.displayCount(entries.length);

    if (confirm &&
        !await EntryFeedRun.confirm(
          'delete.forever',
          () => showSkippableConfirmationDialog(
            context: context,
            type: ConfirmationDialog.deleteForever,
            message: l10n.deleteEntriesConfirmationDialogMessage(todoCount),
            confirmationButtonLabel: l10n.deleteButtonLabel,
          ),
        )) {
      return false;
    }

    if (!await checkStoragePermissionForAlbums(context, storageDirs, entries: entries)) return false;

    source.pauseMonitoring();
    final opId = mediaEditService.newOpId;
    await showOpReport<ImageOpEvent>(
      context: context,
      opStream: mediaEditService.delete(opId: opId, entries: entries),
      itemCount: todoCount,
      onCancel: () => mediaEditService.cancelFileOp(opId),
      onDone: (processed) async {
        final successOps = processed.where((op) => op.success).toSet();
        final deletedOps = successOps.where((op) => !op.skipped).toSet();
        final deletedUris = deletedOps.map((op) => op.uri).toSet();
        await source.removeEntries(deletedUris, includeTrash: true);
        source.resumeMonitoring();

        final successCount = EntryFeedRun.displaySuccessCount(successOps.length);
        if (successCount < todoCount) {
          final count = todoCount - successCount;
          showFeedback(context, FeedbackType.warn, context.l10n.collectionDeleteFailureFeedback(count));
        }

        // cleanup
        await storageService.deleteEmptyRegularDirectories(storageDirs);
      },
    );
    return true;
  }

  Future<void> quickMove(BuildContext context, String destinationAlbum, {required bool copy}) async {
    if (!await unlockAlbum(context, destinationAlbum)) return;

    final entries = (await _getTargetEntries(context)) ?? {};
    await doQuickMove(
      context,
      moveType: copy ? MoveType.copy : MoveType.move,
      entriesByDestination: {
        destinationAlbum: entries,
      },
    );
  }

  Future<void> _move(BuildContext context, {required MoveType moveType}) async {
    final entries = (await _getTargetEntries(context)) ?? {};
    await doMove(context, moveType: moveType, entries: entries);
  }

  Future<void> _rename(BuildContext context) async {
    final entries = ((await _getTargetEntries(context)) ?? const <AvesEntry>{}).toList();
    if (entries.isEmpty) return;

    final pattern = await Navigator.maybeOf(context)?.push<NamingPattern>(
      MaterialPageRoute(
        settings: const RouteSettings(name: RenameEntrySetPage.routeName),
        builder: (context) => RenameEntrySetPage(
          entries: entries,
        ),
      ),
    );
    if (pattern == null) return;

    final namingFutures = entries.mapIndexed((index, entry) async {
      final newName = await pattern.apply(entry, index);
      return MapEntry(entry, '$newName${entry.extension}');
    });
    final entriesToNewName = Map.fromEntries(await Future.wait(namingFutures)).whereNotNullValue();
    await rename(context, entriesToNewName: entriesToNewName, persist: true);
  }

  Future<void> _convert(BuildContext context) async {
    final entries = (await _getTargetEntries(context)) ?? {};
    if (entries.isEmpty) return;

    final options = await showAvesDialog<EntryConvertOptions>(
      context: context,
      builder: (context) => ConvertEntryDialog(entries: entries),
      routeSettings: const RouteSettings(name: ConvertEntryDialog.routeName),
    );
    if (options == null) return;

    switch (options.action) {
      case .convert:
        await doExport(context, entries, options);
      case .convertMotionPhotoToStillImage:
        final todoEntries = entries.where((entry) => entry.isMotionPhoto).toSet();
        await _edit(context, todoEntries, (entry) => entry.removeTrailerVideo());
    }
  }

  Future<void> _copyToClipboard(BuildContext context) async {
    // One ClipData carries every URI: bounded on the windowed path, like sharing.
    final entries = (await _getTargetEntries(context)) ?? {};
    if (entries.isEmpty) return;
    final success = await appService.copyToClipboard(label: entries.first.bestTitle, uris: entries.map((entry) => entry.uri).toList());
    if (success) {
      showFeedback(context, FeedbackType.info, context.l10n.genericSuccessFeedback);
    } else {
      showFeedback(context, FeedbackType.warn, context.l10n.genericFailureFeedback);
    }
  }

  Future<void> _exportGpx(BuildContext context) async {
    final entries = ((await _getTargetEntries(context)) ?? const <AvesEntry>{}).where((entry) => entry.hasGps).sorted(AvesEntrySort.compareByDate).toList();
    if (entries.isEmpty) return;

    final waypoints = entries
        .map((entry) {
          final latLng = entry.latLng;
          return latLng != null
              ? Wpt(
                  lat: latLng.latitude,
                  lon: latLng.longitude,
                  time: entry.bestDate,
                  desc: entry.bestTitle,
                )
              : null;
        })
        .nonNulls
        .toList();
    final bounds = ZoomedBounds.fromPoints(points: waypoints.map((v) => LatLng(v.lat!, v.lon!)).toSet());

    final gpxDate = DateTime.now();
    final gpx = Gpx()
      ..creator = device.userAgent
      ..metadata = Metadata(
        author: Person(
          name: device.userAgent,
          link: Link(href: AppReference.avesGithub),
        ),
        time: gpxDate,
        bounds: Bounds(
          minlat: bounds.sw.latitude,
          minlon: bounds.sw.longitude,
          maxlat: bounds.ne.latitude,
          maxlon: bounds.ne.longitude,
        ),
      )
      ..wpts = waypoints
      ..rtes = [
        Rte(rtepts: waypoints),
      ]
      ..trks = [
        Trk(
          trksegs: [
            Trkseg(trkpts: waypoints),
          ],
        ),
      ];

    final gpxContent = GpxWriter().asString(gpx);
    const mimeType = MimeTypes.gpx;
    final date = DateFormat('yyyyMMdd_HHmmss', IntlUtils.rootLocaleName).format(gpxDate);
    final success = await storageService.createFile(
      basename: 'aves-gpx-$date',
      mimeType: mimeType,
      bytes: utf8.encode(gpxContent),
    );
    if (success != null) {
      if (success) {
        showFeedback(context, FeedbackType.info, context.l10n.genericSuccessFeedback);
      } else {
        showFeedback(context, FeedbackType.warn, context.l10n.genericFailureFeedback);
      }
    }
  }

  Future<void> _toggleFavourite(BuildContext context) async {
    final entries = (await _getTargetEntries(context)) ?? {};
    // The direction is decided once per run: a selection that mixes favourites
    // must not flip between batches.
    final remove = await EntryFeedRun.decide('toggleFavourite.remove', () async => entries.every((entry) => entry.isFavourite));
    if (remove ?? false) {
      await favourites.removeEntries(entries);
    } else {
      await favourites.add(entries);
    }
  }

  Future<void> _edit(
    BuildContext context,
    Set<AvesEntry> todoEntries,
    Future<Set<EntryDataType>> Function(AvesEntry entry) applyOp, {
    bool shouldCheckUndatedItems = true,
    bool showResult = true,
  }) async {
    final selectionDirs = todoEntries.map((entry) => entry.directory).nonNulls.toSet();
    final todoCount = EntryFeedRun.displayCount(todoEntries.length);

    if (!await checkStoragePermissionForAlbums(context, selectionDirs, entries: todoEntries)) return;

    if (shouldCheckUndatedItems && !await checkUndatedItems(context, todoEntries)) return;

    Set<String> obsoleteCountryCodes = todoEntries.where((entry) => entry.hasAddress).map((entry) => entry.addressDetails?.countryCode).nonNulls.toSet();
    Set<String> obsoleteStateCodes = todoEntries.where((entry) => entry.hasAddress).map((entry) => entry.addressDetails?.stateCode).nonNulls.toSet();
    Set<String> obsoleteTags = todoEntries.expand((entry) => entry.tags).toSet();

    final dataTypes = <EntryDataType>{};
    final source = context.read<CollectionSource>();
    source.pauseMonitoring();
    var cancelled = false;
    await showOpReport<ImageOpEvent>(
      context: context,
      opStream: Stream.fromIterable(todoEntries).asyncMap((entry) async {
        if (cancelled) {
          return ImageOpEvent(success: true, skipped: true, uri: entry.uri);
        } else {
          final opDataTypes = await applyOp(entry);
          dataTypes.addAll(opDataTypes);
          return ImageOpEvent(success: opDataTypes.isNotEmpty, skipped: false, uri: entry.uri);
        }
      }).asBroadcastStream(),
      itemCount: todoCount,
      onCancel: () => cancelled = true,
      onDone: (processed) async {
        final successOps = processed.where((op) => op.success).toSet();
        final editedOps = successOps.where((op) => !op.skipped).toSet();
        source.resumeMonitoring();

        final editedUris = editedOps.map((op) => op.uri).toSet();
        final editedEntries = todoEntries.where((entry) => editedUris.contains(entry.uri)).toSet();

        // we need to wait entry refreshing, as some fields like file size
        // may be modified, and are essential for further chained edits
        await source.refreshEntries(editedEntries, dataTypes);

        // invalidate filters derived from values before edition
        // this invalidation must happen after the source is refreshed,
        // otherwise filter chips may eagerly rebuild in between with the old state
        if (obsoleteCountryCodes.isNotEmpty) {
          source.invalidateCountryFilterSummary(countryCodes: obsoleteCountryCodes);
        }
        if (obsoleteStateCodes.isNotEmpty) {
          source.invalidateStateFilterSummary(stateCodes: obsoleteStateCodes);
        }
        if (obsoleteTags.isNotEmpty) {
          source.invalidateTagFilterSummary(tags: obsoleteTags);
        }

        if (showResult) {
          final l10n = context.l10n;
          final successCount = EntryFeedRun.displaySuccessCount(successOps.length);
          if (successCount < todoCount) {
            final count = todoCount - successCount;
            showFeedback(context, FeedbackType.warn, l10n.collectionEditFailureFeedback(count));
          } else {
            final count = EntryFeedRun.displayAppliedCount(editedOps.length);
            showFeedback(context, FeedbackType.info, l10n.collectionEditSuccessFeedback(count));
          }
        }
      },
    );
  }

  Future<Set<AvesEntry>?> _getEditableTargetItems(
    BuildContext context, {
    required bool Function(AvesEntry entry) canEdit,
  }) async => _getEditableItems(context, (await _getTargetEntries(context)) ?? {}, canEdit: canEdit);

  Future<Set<AvesEntry>?> _getEditableItems(
    BuildContext context,
    Set<AvesEntry> entries, {
    required bool Function(AvesEntry entry) canEdit,
  }) async {
    final bySupported = groupBy<AvesEntry, bool>(entries, canEdit);
    final supported = (bySupported[true] ?? []).toSet();
    final unsupported = (bySupported[false] ?? []).toSet();

    if (unsupported.isEmpty) return supported;

    final unsupportedTypes = unsupported.map((entry) => entry.mimeType).toSet().map(MimeUtils.displayType).toList()..sort();
    final l10n = context.l10n;
    final message = l10n.unsupportedTypeDialogMessage(unsupportedTypes.length, unsupportedTypes.join(', '));
    if (supported.isEmpty) {
      await EntryFeedRun.once(
        'unsupported.notice',
        () => showWarningDialog(
          context: context,
          message: message,
        ),
      );
      return null;
    }

    if (!await EntryFeedRun.confirm(
      'unsupported.confirm',
      () => showConfirmationDialog(
        context: context,
        message: message,
        ok: l10n.continueButtonLabel,
      ),
    )) {
      return null;
    }

    // wait for the dialog to hide
    await Future.pause(ADurations.dialogTransitionLoose * timeDilation);
    return supported;
  }

  Future<void> _rotate(BuildContext context, {required bool clockwise}) async {
    final entries = await _getEditableTargetItems(context, canEdit: (entry) => entry.canRotate);
    if (entries == null || entries.isEmpty) return;

    await _edit(context, entries, (entry) => entry.rotate(clockwise: clockwise));
  }

  Future<void> _flip(BuildContext context) async {
    final entries = await _getEditableTargetItems(context, canEdit: (entry) => entry.canFlip);
    if (entries == null || entries.isEmpty) return;

    await _edit(context, entries, (entry) => entry.flip());
  }

  Future<void> editDate(
    BuildContext context, {
    Set<AvesEntry>? entries,
    DateModifier? modifier,
    bool showResult = true,
  }) async {
    entries ??= await _getEditableTargetItems(context, canEdit: (entry) => entry.canEditDate);
    if (entries == null || entries.isEmpty) return;

    if (modifier == null) {
      final collection = context.read<CollectionLens>();
      modifier = await EntryFeedRun.decide('editDate.modifier', () => selectDateModifier(context, entries!, collection));
    }
    if (modifier == null) return;

    await _edit(context, entries, (entry) => entry.editDate(modifier!), shouldCheckUndatedItems: false, showResult: showResult);
  }

  Future<void> _editLocation(BuildContext context) async {
    final entries = await _getEditableTargetItems(context, canEdit: (entry) => entry.canEditLocation);
    if (entries == null || entries.isEmpty) return;

    final collection = context.read<CollectionLens>();
    final locationByEntry = await selectLocation(context, entries, collection);
    if (locationByEntry == null || locationByEntry.isEmpty) return;

    final todoEntries = locationByEntry.keys.toSet();
    await _edit(context, todoEntries, (entry) => entry.editLocation(locationByEntry[entry]));
  }

  Future<LatLng?> editLocationByMap(BuildContext context, Set<AvesEntry> entries, LatLng clusterLocation, CollectionLens mapCollection) async {
    final todoEntries = await _getEditableItems(context, entries, canEdit: (entry) => entry.canEditLocation);
    if (todoEntries == null || todoEntries.isEmpty) return null;

    final location = await Navigator.maybeOf(context)?.push<LatLng>(
      MaterialPageRoute(
        settings: const RouteSettings(name: LocationPickPage.routeName),
        builder: (context) => LocationPickPage(
          collection: mapCollection,
          initialLocation: clusterLocation,
        ),
        fullscreenDialog: true,
      ),
    );
    if (location == null) return null;

    await _edit(context, todoEntries, (entry) => entry.editLocation(location));
    return location;
  }

  Future<void> removeLocation(BuildContext context, Set<AvesEntry> entries) async {
    final l10n = context.l10n;
    if (!await showConfirmationDialog(
      context: context,
      message: l10n.genericDangerWarningDialogMessage,
      ok: l10n.applyButtonLabel,
    )) {
      return;
    }

    final todoEntries = await _getEditableItems(context, entries, canEdit: (entry) => entry.canEditLocation);
    if (todoEntries == null || todoEntries.isEmpty) return;

    await _edit(context, todoEntries, (entry) => entry.editLocation(ExtraAvesEntryMetadataEdition.removalLocation));
  }

  Future<void> _editTitleDescription(BuildContext context) async {
    final entries = await _getEditableTargetItems(context, canEdit: (entry) => entry.canEditTitleDescription);
    if (entries == null || entries.isEmpty) return;

    final modifier = await EntryFeedRun.decide('editTitleDescription.modifier', () => selectTitleDescriptionModifier(context, entries));
    if (modifier == null) return;

    await _edit(context, entries, (entry) => entry.editTitleDescription(modifier));
  }

  Future<void> quickRate(BuildContext context, int rating) => _runOverFeed(context, () => _editRating(context, rating: rating));

  Future<void> _editRating(BuildContext context, {int? rating}) async {
    final entries = await _getEditableTargetItems(context, canEdit: (entry) => entry.canEditRating);
    if (entries == null || entries.isEmpty) return;

    rating ??= await EntryFeedRun.decide('editRating.rating', () => selectRating(context, entries));
    if (rating == null) return;

    await _edit(context, entries, (entry) => entry.editRating(rating));
  }

  Future<void> quickTag(BuildContext context, Set<CollectionFilter> filters) => _runOverFeed(context, () => _applyTag(context, filters));

  /// Adds the given tags to every target; the run drives it batch by batch.
  Future<void> _applyTag(BuildContext context, Set<CollectionFilter> filters) async {
    final entries = await _getEditableTargetItems(context, canEdit: (entry) => entry.canEditTags);
    if (entries == null || entries.isEmpty) return;

    final newTagsByEntry = <AvesEntry, Set<String>>{};
    await Future.forEach(entries, (entry) async {
      newTagsByEntry[entry] = {
        ...entry.tags,
        ...await getTagsFromFilters(filters, entry),
      };
    });

    await doEditTags(context, newTagsByEntry);
  }

  Future<void> _editTags(BuildContext context) async {
    final entries = await _getEditableTargetItems(context, canEdit: (entry) => entry.canEditTags);
    if (entries == null || entries.isEmpty) return;

    final newTagsByEntry = await selectTags(context, entries);
    if (newTagsByEntry == null) return;

    await doEditTags(context, newTagsByEntry);
  }

  Future<void> doEditTags(BuildContext context, Map<AvesEntry, Set<String>> newTagsByEntry) async {
    final entries = newTagsByEntry.keys.toSet();

    // only process modified items
    entries.removeWhere((entry) {
      final newTags = newTagsByEntry[entry] ?? entry.tags;
      final currentTags = entry.tags;
      return newTags.length == currentTags.length && newTags.every(currentTags.contains);
    });
    if (entries.isEmpty) return;

    await _edit(context, entries, (entry) => entry.editTags(newTagsByEntry[entry]!));
  }

  Future<void> removeTags(BuildContext context, {required Set<AvesEntry> entries, required Set<String> tags}) async {
    final newTagsByEntry = Map.fromEntries(
      entries.map((v) {
        return MapEntry(v, v.tags.whereNot(tags.contains).toSet());
      }),
    );

    await _edit(context, entries, (entry) => entry.editTags(newTagsByEntry[entry]!));
  }

  Future<void> _removeMetadata(BuildContext context) async {
    final entries = await _getEditableTargetItems(context, canEdit: (entry) => entry.isMetadataRemovalSupported);
    if (entries == null || entries.isEmpty) return;

    final types = await EntryFeedRun.decide('removeMetadata.types', () => selectMetadataToRemove(context, entries));
    if (types == null || types.isEmpty) return;

    await _edit(context, entries, (entry) => entry.removeMetadata(types));
  }

  Future<void> _goToMap(BuildContext context) async {
    final collection = context.read<CollectionLens>();
    final entries = await _getTargetEntries(context);
    if (entries == null) return;

    // need collection with fresh ID to prevent hero from scroller on Map page to Collection page
    final mapCollection = CollectionLens(
      source: collection.source,
      filters: collection.filters,
      fixedSelection: entries.where((entry) => entry.hasGps).toList(),
    );
    await Navigator.maybeOf(context)?.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: MapPage.routeName),
        builder: (context) => MapPage(collection: mapCollection),
      ),
    );
  }

  Future<void> _goToSlideshow(BuildContext context) async {
    final collection = context.read<CollectionLens>();
    final selection = context.read<Selection<AvesEntry>>();
    // A windowed collection must not be materialized into a fixed selection (the
    // walk would read one skeleton per position): the slideshow gets the
    // collection itself and shuffles the whole thing through its paged copy.
    final CollectionLens slideshowCollection;
    if (!selection.isSelecting && collection is PagedCollectionLens && collection.pagedActive) {
      slideshowCollection = collection.copyWith(listenToSource: false);
    } else {
      final entries = await _getTargetEntries(context);
      if (entries == null) return;
      slideshowCollection = CollectionLens(
        source: collection.source,
        filters: collection.filters,
        fixedSelection: entries.toList(),
      );
    }

    Navigator.maybeOf(context)?.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: SlideshowPage.routeName),
        builder: (context) {
          return SlideshowPage(
            source: slideshowCollection.source,
            sortedEntries: const <AvesEntry>[],
            collection: slideshowCollection,
          );
        },
      ),
    );
  }

  Future<void> _goToStats(BuildContext context) async {
    final selection = context.read<Selection<AvesEntry>>();
    final collection = context.read<CollectionLens>();
    // Browsing a windowed collection: its loaded rows are a neighbourhood, not
    // the scope, so the numbers are folded from the database instead. A
    // selection is bounded by what the user picked, so it stays in memory.
    final pagedStats = !selection.isSelecting && collection is PagedCollectionLens && collection.pagedActive ? await pagedStatsSourceFor(collection.filters) : null;
    if (!context.mounted) return;
    final entries = pagedStats != null ? const <AvesEntry>{} : await _getTargetEntries(context);
    if (entries == null) return;

    Navigator.maybeOf(context)?.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: StatsPage.routeName),
        builder: (context) => StatsPage(
          entries: entries,
          source: collection.source,
          parentCollection: collection,
          pagedStats: pagedStats,
        ),
      ),
    );
  }

  void _goToSearch(BuildContext context) {
    Navigator.maybeOf(context)?.push(
      CollectionSearchPageRoute(
        context: context,
        parentCollection: context.read<CollectionLens>(),
      ),
    );
  }

  static String? _getDefaultNameForFilters(BuildContext context, Set<CollectionFilter> filters) {
    String? defaultName;
    if (filters.isNotEmpty) {
      // we compute the default name beforehand
      // because some filter labels need localization
      final sortedFilters = List<CollectionFilter>.of(filters)..sort();
      defaultName = sortedFilters.first.getLabel(context).replaceAll('\n', ' ');
    }
    return defaultName;
  }

  Future<void> _addDynamicAlbum(BuildContext context) async {
    final l10n = context.l10n;
    final collection = context.read<CollectionLens>();
    final filters = collection.filters;
    if (filters.isEmpty) return;

    // get navigator beforehand because
    // local context may be deactivated when action is triggered after navigation
    final navigator = Navigator.maybeOf(context);

    final name = await showAvesDialog<String>(
      context: context,
      builder: (context) => const CreateDynamicAlbumDialog(),
      routeSettings: const RouteSettings(name: CreateDynamicAlbumDialog.routeName),
    );
    if (name == null) return;

    final existingAlbum = dynamicAlbums.get(name);
    if (existingAlbum != null) {
      // album already exists, so we just need to highlight it
      await _showDynamicAlbum(navigator, existingAlbum);
    } else {
      final album = DynamicAlbumFilter(name, filters.length == 1 ? filters.first : SetAndFilter(filters));
      await dynamicAlbums.add(album);

      final showAction = SnackBarAction(
        label: l10n.showButtonLabel,
        onPressed: () => _showDynamicAlbum(navigator, album),
      );
      showFeedback(context, FeedbackType.info, l10n.genericSuccessFeedback, showAction);
    }
  }

  Future<void> _showDynamicAlbum(NavigatorState? navigator, DynamicAlbumFilter albumFilter) async {
    // local context may be deactivated when action is triggered after navigation
    if (navigator != null) {
      final context = navigator.context;
      final highlightInfo = context.read<HighlightInfo>();
      if (context.currentRouteName == AlbumListPage.routeName) {
        highlightInfo.trackItem(FilterGridItem(albumFilter, null), highlightItem: albumFilter);
      } else {
        highlightInfo.set(albumFilter);
        final initialGroup = albumGrouping.getFilterParent(albumFilter);
        await navigator.pushAndRemoveUntil(
          MaterialPageRoute(
            settings: const RouteSettings(name: AlbumListPage.routeName),
            builder: (_) => AlbumListPage(initialGroup: initialGroup),
          ),
          (route) => false,
        );
      }
    }
  }

  Future<void> _addShortcut(BuildContext context) async {
    final collection = context.read<CollectionLens>();
    final filters = collection.filters;

    String? defaultName = _getDefaultNameForFilters(context, filters);
    final result = await showAvesDialog<(AvesEntry?, String)>(
      context: context,
      builder: (context) => AddShortcutDialog(
        defaultName: defaultName ?? '',
        collection: collection,
      ),
      routeSettings: const RouteSettings(name: AddShortcutDialog.routeName),
    );
    if (result == null) return;

    final (coverEntry, name) = result;
    if (name.isEmpty) return;

    await appService.pinToHomeScreen(name, coverEntry, route: CollectionPage.routeName, filters: filters);
    if (!device.showPinShortcutFeedback) {
      showFeedback(context, FeedbackType.info, context.l10n.genericSuccessFeedback);
    }
  }

  void _setHome(BuildContext context) async {
    settings.setHome(HomePageSetting.collection, customCollection: context.read<CollectionLens>().filters);
    showFeedback(context, FeedbackType.info, context.l10n.genericSuccessFeedback);
  }

  Future<void> _pickCollectionFilters(BuildContext context) async {
    final filters = context.read<CollectionLens>().filters;
    await IntentService.submitPickedCollectionFilters(filters);
  }

  /// Opens the trait sheet over the selection's mark.
  ///
  /// A declared (whole-view) selection is the only one that can hold traits: an
  /// enumerated one has no place to remember a rule, so the app bar hides this
  /// action there.
  Future<void> _selectByTrait(BuildContext context) async {
    final mark = context.read<Selection<AvesEntry>>().mark;
    if (mark is! CollectionSelectionMark) return;
    await showSelectionTraitsSheet(context, mark);
  }

  Future<void> _pickMultipleMedia(BuildContext context) async {
    // One Intent carries every URI: bounded on the windowed path, like sharing.
    final entries = await _getTargetEntries(context);
    if (entries == null) return;
    final uris = entries.map((entry) => entry.uri).toList();
    try {
      await IntentService.submitPickedItems(uris);
    } on TooManyItemsException catch (_) {
      await showWarningDialog(
        context: context,
        message: context.l10n.tooManyItemsErrorDialogMessage,
      );
    }
  }
}
