import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/widgets/common/action_mixins/permission_aware.dart';
import 'package:flutter/widgets.dart';

/// Asks for the access a file placement will need, once for a whole batch.
///
/// The native move operation writes through MediaStore or SAF, but it cannot
/// show the app's permission dialogues. The batch sheet and the sorting pad both
/// have a context before they start, so this gate keeps the prompt policy in one
/// place instead of letting a background runner pop a dialog.
class BatchPlacementPermissions with PermissionAwareMixin {
  const new();

  Future<bool> ensure(
    BuildContext context, {
    required Set<String> destinationDirectories,
    required Set<AvesEntry> entries,
    bool includeOrigins = true,
  }) async {
    if (destinationDirectories.isNotEmpty) {
      if (!await checkStoragePermissionForAlbums(context, {...destinationDirectories})) return false;
    }
    if (includeOrigins) {
      final origins = entries.map((entry) => entry.storageDirectory).nonNulls.toSet();
      if (origins.isNotEmpty && !await checkStoragePermissionForAlbums(context, origins, entries: entries)) return false;
    }
    return true;
  }
}

const batchPlacementPermissions = BatchPlacementPermissions();
