import 'package:aves/features/album_location/model/album_location.dart';
import 'package:aves/features/album_location/services/album_location_policy.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/services/storage_permission_service.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves/view/view.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/dialogs/aves_dialog.dart';
import 'package:aves_model/aves_model.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Asks the user to pick the parent folder of a new album through the system
/// file picker.
///
/// The picker result is the storage access grant itself: the platform persists
/// the tree permission, so creating an album in that folder needs no second
/// prompt, and moving entries into it later reuses the grant.
Future<VolumeRelativeDirectory?> pickAlbumParent(BuildContext context, {required Iterable<StorageVolume> volumes}) async {
  if (!await deviceService.isSystemFilePickerEnabled()) {
    if (context.mounted) {
      await showWarningDialog(
        context: context,
        message: context.l10n.missingSystemFilePickerDialogMessage,
      );
    }
    return null;
  }

  final pickedDirPath = await storagePermissionService.requestSafAnyDirectoryAccess();
  // A cancelled picker and a provider without a local path both answer null.
  if (pickedDirPath == null) return null;

  final parent = albumParentFromPickedDirectory(pickedDirPath, volumes);
  if (parent == null) return null;

  if (!canCreateAlbumIn(await _getInsertionApis(parent))) {
    if (context.mounted) await showRestrictedAlbumLocationDialog(context, parent);
    return null;
  }
  return parent;
}

Future<List<StorageApi>> _getInsertionApis(VolumeRelativeDirectory parent) async {
  final apisByDir = await storagePermissionService.getEditionApis({parent.dirPath}, insertion: true);
  return apisByDir.values.firstOrNull ?? const [];
}

/// Explains the system restriction that keeps an album from being created in
/// [parent].
Future<void> showRestrictedAlbumLocationDialog(BuildContext context, VolumeRelativeDirectory parent) {
  final l10n = context.l10n;
  final relativeDir = androidFileUtils.removeTrailingSeparator(parent.relativeDir);
  final directoryName = relativeDir.isEmpty ? l10n.rootDirectoryDescription : l10n.otherDirectoryDescription(relativeDir);
  final volume = androidFileUtils.getStorageVolume(parent.volumePath);
  return showWarningDialog(
    context: context,
    message: l10n.restrictedAccessDialogMessage(directoryName, volume?.getDescription(context) ?? parent.volumePath),
  );
}
