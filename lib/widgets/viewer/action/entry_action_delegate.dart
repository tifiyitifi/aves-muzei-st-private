import 'dart:async';
import 'dart:convert';

import 'package:aves/app_mode.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_share_flow.dart';
import 'package:aves/model/device.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/favourites.dart';
import 'package:aves/model/entry/extensions/location.dart';
import 'package:aves/model/entry/extensions/metadata_edition.dart';
import 'package:aves/model/entry/extensions/multipage.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/model/vaults/vaults.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/services/media/media_edit_service.dart';
import 'package:aves/theme/durations.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves/widgets/common/action_mixins/entry_editor.dart';
import 'package:aves/widgets/common/action_mixins/entry_storage.dart';
import 'package:aves/features/collection_paging/view/browse_only_notice_bar.dart';
import 'package:aves/features/collection_paging/view/viewer_delete_policy.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_set_wallpaper.dart';
import 'package:aves/features/refra_edit/model/refra_edit_paths.dart';
import 'package:aves/features/refra_edit/view/refra_edit_flow.dart';
import 'package:aves/features/triage/services/triage_history_service.dart';
import 'package:aves/features/triage/services/triage_pad_service.dart';
import 'package:aves/features/triage/view/triage_notifications.dart';
import 'package:aves/features/visible_range/services/visible_range_gate.dart';
import 'package:aves/features/visible_range/services/visible_range_locks.dart';
import 'package:aves/widgets/common/action_mixins/feedback.dart';
import 'package:aves/widgets/common/action_mixins/permission_aware.dart';
import 'package:aves/widgets/common/action_mixins/size_aware.dart';
import 'package:aves/widgets/common/action_mixins/vault_aware.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/dialogs/add_shortcut_dialog.dart';
import 'package:aves/widgets/dialogs/aves_confirmation_dialog.dart';
import 'package:aves/widgets/dialogs/aves_dialog.dart';
import 'package:aves/widgets/dialogs/convert_entry_dialog.dart';
import 'package:aves/widgets/dialogs/entry_editors/rename_entry_dialog.dart';
import 'package:aves/widgets/settings/settings_page.dart';
import 'package:aves/widgets/viewer/action/entry_info_action_delegate.dart';
import 'package:aves/widgets/viewer/action/printer.dart';
import 'package:aves/widgets/viewer/action/single_entry_editor.dart';
import 'package:aves/widgets/viewer/controls/notifications.dart';
import 'package:aves/widgets/viewer/debug/debug_page.dart';
import 'package:aves/widgets/viewer/entry_viewer_page.dart';
import 'package:aves/widgets/viewer/multipage/conductor.dart';
import 'package:aves/widgets/viewer/source_viewer_page.dart';
import 'package:aves/widgets/viewer/video/conductor.dart';
import 'package:aves_model/aves_model.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class EntryActionDelegate with FeedbackMixin, PermissionAwareMixin, SizeAwareMixin, EntryEditorMixin, EntryStorageMixin, SingleEntryEditorMixin, VaultAwareMixin {
  final AvesEntry mainEntry, pageEntry;
  final CollectionLens? collection;
  final ViewerDeletePolicy? viewerDeletePolicy;
  final EntryInfoActionDelegate _metadataActionDelegate = EntryInfoActionDelegate();

  new(this.mainEntry, this.pageEntry, this.collection, {this.viewerDeletePolicy});

  bool isVisible({
    required AppMode appMode,
    required EntryAction action,
  }) {
    if (mainEntry.trashed) {
      switch (action) {
        case .delete:
        case .restore:
          return true;
        case .debug:
          return !kReleaseMode;
        default:
          return false;
      }
    } else {
      final targetEntry = EntryActions.pageActions.contains(action) ? pageEntry : mainEntry;
      final canWrite = appMode.canEditEntry && !settings.isReadOnly && !BrowseOnlyMode.isActive && !visibleRangeLocksEntryAction(action);
      switch (action) {
        case .toggleFavourite:
          // Favourites are a write too: pause them with the rest while the
          // import runs, and never store the synthetic identity a browse row
          // carries (negative ids are not database entries).
          return canWrite && collection != null && targetEntry.id > 0;
        case .delete:
        case .rename:
        case .move:
          // A private copy is not editable, but the policy that owns it can
          // still delete it explicitly.
          if (action == .delete && (viewerDeletePolicy?.isPrivateCopy(targetEntry) ?? false)) return true;
          return canWrite && targetEntry.canEdit;
        case .copy:
          return canWrite;
        case .rotateCCW:
        case .rotateCW:
          return canWrite && targetEntry.canRotate;
        case .flip:
          return canWrite && targetEntry.canFlip;
        case .convert:
          return canWrite && !targetEntry.isPureVideo;
        case .print:
          return !targetEntry.isPureVideo;
        case .openMap:
          return !settings.useTvLayout && targetEntry.hasGps;
        case .viewSource:
          return targetEntry.isSvg;
        case .videoCaptureFrame:
          return canWrite && targetEntry.isPureVideo;
        case .lockViewer:
        case .videoToggleMute:
          return !settings.useTvLayout && targetEntry.isPureVideo;
        case .videoSelectTracks:
        case .videoSetSpeed:
        case .videoABRepeat:
        case .videoSettings:
        case .videoTogglePlay:
        case .videoReplay10:
        case .videoSkip10:
        case .videoShowPreviousFrame:
        case .videoShowNextFrame:
        case .openVideoPlayer:
          return targetEntry.isPureVideo;
        case .rotateScreen:
          return !settings.useTvLayout && settings.isRotationLocked;
        case .addShortcut:
          return device.canPinShortcut;
        case .edit:
          return canWrite && targetEntry.isImage && !isRefraEditStagingPath(targetEntry.directory ?? '');
        case .copyToClipboard:
          // Leaving the device like a share, so a locked range can withhold it.
          return !settings.useTvLayout && !visibleRangeLocksEntryAction(action);
        case .open:
        case .setAs:
        case .cast:
          return !settings.useTvLayout;
        case .setGroupedWallpaper:
          return !settings.useTvLayout && canSetGroupedWallpaper(targetEntry);
        case .info:
          return true;
        case .openAlbum:
          // Only a real stored folder can be opened: synthetic browse rows,
          // stacks of pages and trashed entries have nowhere to land.
          return targetEntry.directory != null;
        case .share:
          return VisibleRangeGate.allows(VisibleRangeMutation.share);
        case .batchProcess:
          return targetEntry.isImage && VisibleRangeGate.allows(VisibleRangeMutation.share);
        case .batchShare:
          return targetEntry.isImage && batchSettings.shareCopyButtonVisible && VisibleRangeGate.allows(VisibleRangeMutation.share);
        case .sortMode:
          // A stack is several files shown as one card; sorting the card would
          // move only its representative, so v1 leaves stacks out until the pad
          // can apply a decision to the whole stack.
          return canWrite && collection != null && targetEntry.canEdit && !targetEntry.isStack;
        case .restore:
          return false;
        case .editDate:
        case .editLocation:
        case .editTitleDescription:
        case .editRating:
        case .editTags:
        case .removeMetadata:
        case .exportMetadata:
        case .showGeoTiffOnMap:
        case .convertMotionPhotoToStillImage:
        case .viewMotionPhotoVideo:
          return !visibleRangeLocksEntryAction(action) &&
              _metadataActionDelegate.isVisible(
                appMode: appMode,
                targetEntry: targetEntry,
                action: action,
              );
        case .settings:
          return true;
        case .debug:
          return !kReleaseMode;
      }
    }
  }

  bool canApply(EntryAction action) {
    final targetEntry = EntryActions.pageActions.contains(action) ? pageEntry : mainEntry;
    switch (action) {
      case .rotateCCW:
      case .rotateCW:
      case .flip:
      case .editDate:
      case .editLocation:
      case .editTitleDescription:
      case .editRating:
      case .editTags:
      case .removeMetadata:
      case .exportMetadata:
      case .showGeoTiffOnMap:
      case .convertMotionPhotoToStillImage:
      case .viewMotionPhotoVideo:
        return _metadataActionDelegate.canApply(targetEntry, action);
      case .convert:
      case .rename:
      case .copy:
      case .move:
        return !availability.isLocked;
      case .openAlbum:
        return targetEntry.directory != null;
      default:
        return true;
    }
  }

  AvesEntry _getTargetEntry(BuildContext context, EntryAction action) {
    if (mainEntry.isMultiPage && (mainEntry.isStack || EntryActions.pageActions.contains(action))) {
      final multiPageController = context.read<MultiPageConductor>().getController(mainEntry);
      if (multiPageController != null) {
        final multiPageInfo = multiPageController.info;
        final pageEntry = multiPageInfo?.getPageEntryByIndex(multiPageController.page);
        if (pageEntry != null) {
          return pageEntry;
        }
      }
    }
    return mainEntry;
  }

  void onActionSelected(BuildContext context, EntryAction action) {
    reportService.log('$runtimeType handles $action');
    final targetEntry = _getTargetEntry(context, action);

    switch (action) {
      case .info:
        ShowInfoPageNotification().dispatch(context);
      case .openAlbum:
        final directory = targetEntry.directory;
        if (directory != null) {
          SelectFilterNotification(StoredAlbumFilter(directory, null)).dispatch(context);
        }
      case .addShortcut:
        _addShortcut(context, targetEntry);
      case .copyToClipboard:
        _copyToClipboard(context, targetEntry);
      case .delete:
        _delete(context, targetEntry);
      case .restore:
        _move(context, targetEntry, moveType: MoveType.fromBin);
      case .convert:
        _convert(context, targetEntry);
      case .print:
        EntryPrinter(targetEntry).print(context);
      case .rename:
        _rename(context, targetEntry);
      case .copy:
        _move(context, targetEntry, moveType: MoveType.copy);
      case .move:
        _move(context, targetEntry, moveType: MoveType.move);
      case .share:
        appService.shareEntries({targetEntry}).then((success) {
          if (!success) showNoMatchingAppDialog(context);
        });
      case .batchProcess:
        unawaited(startBatch(context, {targetEntry}));
      case .batchShare:
        unawaited(startBatchShare(context, {targetEntry}));
      case .sortMode:
        unawaited(_startTriage(context));
      case .toggleFavourite:
        // `isVisible` already gates this, but a stale menu or a shortcut can
        // still reach the action: never write a browse row's synthetic id.
        if (!BrowseOnlyMode.isActive && !settings.isReadOnly && targetEntry.id > 0) {
          targetEntry.toggleFavourite();
        }
      // raster
      case .rotateCCW:
        _rotate(context, targetEntry, clockwise: false);
      case .rotateCW:
        _rotate(context, targetEntry, clockwise: true);
      case .flip:
        _flip(context, targetEntry);
      // vector
      case .viewSource:
        _goToSourceViewer(context, targetEntry);
      case .lockViewer:
        const LockViewNotification(locked: true).dispatch(context);
      // video
      case .videoCaptureFrame:
      case .videoToggleMute:
      case .videoSelectTracks:
      case .videoSetSpeed:
      case .videoABRepeat:
      case .videoSettings:
      case .videoTogglePlay:
      case .videoReplay10:
      case .videoSkip10:
      case .videoShowPreviousFrame:
      case .videoShowNextFrame:
      case .openVideoPlayer:
        final controller = context.read<VideoConductor>().getController(targetEntry);
        if (controller != null) {
          VideoActionNotification(
            controller: controller,
            entry: targetEntry,
            action: action,
          ).dispatch(context);
        }
      case .edit:
        unawaited(startRefraEdit(context, targetEntry));
      case .open:
        appService.open(targetEntry.uri, targetEntry.mimeTypeAnySubtype, forceChooser: true).then((success) {
          if (!success) showNoMatchingAppDialog(context);
        });
      case .openMap:
        appService.openMap(targetEntry.latLng!).then((success) {
          if (!success) showNoMatchingAppDialog(context);
        });
      case .setAs:
        appService.setAs(targetEntry.uri, targetEntry.mimeType).then((success) {
          if (!success) showNoMatchingAppDialog(context);
        });
      case .setGroupedWallpaper:
        unawaited(setGroupedWallpaperFromEntry(context, targetEntry));
      case .cast:
        const CastNotification(true).dispatch(context);
      // platform
      case .rotateScreen:
        _rotateScreen(context);
      // metadata
      case .editDate:
      case .editLocation:
      case .editTitleDescription:
      case .editRating:
      case .editTags:
      case .removeMetadata:
      case .exportMetadata:
      case .showGeoTiffOnMap:
      case .convertMotionPhotoToStillImage:
      case .viewMotionPhotoVideo:
        _metadataActionDelegate.onActionSelected(context, targetEntry, collection, action);
      // generic
      case .settings:
        _goToSettings(context);
      case .debug:
        _goToDebug(context, targetEntry);
    }
  }


  Future<void> _startTriage(BuildContext context) async {
    final lens = collection;
    if (lens == null) {
      showFeedback(context, FeedbackType.warn, context.l10n.triageStartNeedsCollection);
      return;
    }
    try {
      const service = TriagePadService();
      final history = TriageHistoryService();
      final pad = await service.defaultPad();
      final undoLimit = await service.undoLimit();
      final steps = await history.load();
      if (!context.mounted) return;
      TriageStartNotification(pad: pad, undoLimit: undoLimit, steps: steps).dispatch(context);
    } catch (error, stack) {
      await reportService.recordError(error, stack);
      if (!context.mounted) return;
      showFeedback(context, FeedbackType.warn, context.l10n.triageStartFailed);
    }
  }

  Future<void> quickMove(BuildContext context, String destinationAlbum, {required bool copy}) async {    if (!await unlockAlbum(context, destinationAlbum)) return;

    final targetEntry = _getTargetEntry(context, copy ? EntryAction.copy : EntryAction.move);
    if (!copy && targetEntry.directory == destinationAlbum) return;

    await doQuickMove(
      context,
      moveType: copy ? MoveType.copy : MoveType.move,
      entriesByDestination: {
        destinationAlbum: {targetEntry},
      },
    );
  }

  Future<void> quickShare(BuildContext context, ShareAction action) async {
    switch (action) {
      case .imageOnly:
        if (mainEntry.isMotionPhoto) {
          final fields = await embeddedDataService.extractMotionPhotoImage(mainEntry);
          await _shareMotionPhotoPart(context, fields);
        }
      case .videoOnly:
        if (mainEntry.isMotionPhoto) {
          final fields = await embeddedDataService.extractMotionPhotoVideo(mainEntry);
          await _shareMotionPhotoPart(context, fields);
        }
    }
  }

  Future<void> _shareMotionPhotoPart(BuildContext context, Map fields) async {
    final uri = fields['uri'] as String?;
    final mimeType = fields['mimeType'] as String?;
    if (uri != null && mimeType != null) {
      await appService.shareSingle(uri, mimeType).then((success) {
        if (!success) showNoMatchingAppDialog(context);
      });
    }
  }

  void quickRate(BuildContext context, int rating) {
    final targetEntry = _getTargetEntry(context, EntryAction.editRating);
    _metadataActionDelegate.quickRate(context, targetEntry, rating);
  }

  void quickTag(BuildContext context, Set<CollectionFilter> filters) {
    final targetEntry = _getTargetEntry(context, EntryAction.editTags);
    _metadataActionDelegate.quickTag(context, targetEntry, filters);
  }

  Future<void> _addShortcut(BuildContext context, AvesEntry targetEntry) async {
    final result = await showAvesDialog<(AvesEntry?, String)>(
      context: context,
      builder: (context) => AddShortcutDialog(
        defaultName: targetEntry.bestTitle ?? '',
      ),
      routeSettings: const RouteSettings(name: AddShortcutDialog.routeName),
    );
    if (result == null) return;

    final name = result.$2;
    if (name.isEmpty) return;

    await appService.pinToHomeScreen(name, targetEntry, route: EntryViewerPage.routeName, viewUri: targetEntry.uri);
    if (!device.showPinShortcutFeedback) {
      showFeedback(context, FeedbackType.info, context.l10n.genericSuccessFeedback);
    }
  }

  Future<void> _flip(BuildContext context, AvesEntry targetEntry) async {
    await edit(context, targetEntry, targetEntry.flip);
  }

  Future<void> _rotate(BuildContext context, AvesEntry targetEntry, {required bool clockwise}) async {
    await edit(context, targetEntry, () => targetEntry.rotate(clockwise: clockwise));
  }

  Future<void> _rotateScreen(BuildContext context) async {
    await windowService.requestOrientation(context.isPortrait ? .landscape : .portrait);
  }

  Future<void> _delete(BuildContext context, AvesEntry targetEntry) async {
    final policy = viewerDeletePolicy;
    final skipStandardConfirmation = policy?.replacesStandardConfirmation ?? false;
    if (policy != null) {
      if (!await policy.confirmDelete(context, targetEntry)) return;
      if (await policy.deletePrivateCopy(context, targetEntry)) return;
    }

    final vault = vaults.getVault(targetEntry.directory);
    final enableBin = vault?.useBin ?? settings.enableBin;

    if (enableBin && !targetEntry.trashed) {
      // The policy already asked, so move straight to the bin instead of
      // showing a second, generic question the user cannot opt out of.
      final moved = skipStandardConfirmation
          ? await doQuickMove(
              context,
              moveType: MoveType.toBin,
              entriesByDestination: {
                AndroidFileUtils.trashDirPath: {targetEntry},
              },
            )
          : await _move(context, targetEntry, moveType: MoveType.toBin);
      if (moved) policy?.onDeleted(targetEntry);
      return;
    }

    final l10n = context.l10n;
    if (!skipStandardConfirmation &&
        !await showSkippableConfirmationDialog(
          context: context,
          type: ConfirmationDialog.deleteForever,
          message: l10n.deleteEntriesConfirmationDialogMessage(1),
          confirmationButtonLabel: l10n.deleteButtonLabel,
        )) {
      return;
    }

    if (!await checkStoragePermission(context, {targetEntry})) return;

    if (!await targetEntry.delete()) {
      showFeedback(context, FeedbackType.warn, l10n.genericFailureFeedback);
    } else {
      final source = context.read<CollectionSource>();
      await source.removeEntries({targetEntry.uri}, includeTrash: true);
      EntryDeletedNotification({targetEntry}).dispatch(context);
      policy?.onDeleted(targetEntry);
    }
  }

  Future<bool> _move(BuildContext context, AvesEntry targetEntry, {required MoveType moveType}) => doMove(
    context,
    moveType: moveType,
    entries: {targetEntry},
  );

  Future<void> _convert(BuildContext context, AvesEntry targetEntry) async {
    final options = await showAvesDialog<EntryConvertOptions>(
      context: context,
      builder: (context) => ConvertEntryDialog(entries: {targetEntry}),
      routeSettings: const RouteSettings(name: ConvertEntryDialog.routeName),
    );
    if (options == null) return;

    switch (options.action) {
      case .convert:
        await doExport(context, {targetEntry}, options);
      case .convertMotionPhotoToStillImage:
        await _metadataActionDelegate.onActionSelected(context, targetEntry, collection, EntryAction.convertMotionPhotoToStillImage);
    }
  }

  Future<void> _copyToClipboard(BuildContext context, AvesEntry targetEntry) async {
    final success = await appService.copyToClipboard(label: targetEntry.bestTitle, uris: [targetEntry.uri]);
    if (success) {
      showFeedback(context, FeedbackType.info, context.l10n.genericSuccessFeedback);
    } else {
      showFeedback(context, FeedbackType.warn, context.l10n.genericFailureFeedback);
    }
  }

  Future<void> _rename(BuildContext context, AvesEntry targetEntry) async {
    final newName = await showAvesDialog<String>(
      context: context,
      builder: (context) => RenameEntryDialog(entry: targetEntry),
      routeSettings: const RouteSettings(name: RenameEntryDialog.routeName),
    );
    if (newName == null || newName.isEmpty || newName == targetEntry.fileNameWithoutExtension) return;

    // wait for the dialog to hide
    await Future.pause(ADurations.dialogTransitionLoose * timeDilation);
    await rename(
      context,
      entriesToNewName: {targetEntry: '$newName${targetEntry.extension}'},
      persist: _isMainMode(context),
      onSuccess: targetEntry.metadataChangeNotifier.notify,
    );
  }

  bool _isMainMode(BuildContext context) => context.read<ValueNotifier<AppMode>>().value == .main;

  void _goToSourceViewer(BuildContext context, AvesEntry targetEntry) {
    Navigator.maybeOf(context)?.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: SourceViewerPage.routeName),
        builder: (context) => SourceViewerPage(
          loader: () async {
            final data = await mediaFetchService.getOriginalBytes(targetEntry);
            return utf8.decode(data);
          },
        ),
      ),
    );
  }

  void _goToDebug(BuildContext context, AvesEntry targetEntry) {
    Navigator.maybeOf(context)?.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: ViewerDebugPage.routeName),
        builder: (context) => ViewerDebugPage(entry: targetEntry),
      ),
    );
  }

  void _goToSettings(BuildContext context) {
    Navigator.maybeOf(context)?.push(
      MaterialPageRoute(
        settings: const RouteSettings(name: SettingsPage.routeName),
        builder: (context) => const SettingsPage(),
      ),
    );
  }
}
