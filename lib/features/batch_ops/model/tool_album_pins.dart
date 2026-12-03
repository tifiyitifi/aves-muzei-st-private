import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/refra_edit/model/refra_edit_paths.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:path/path.dart' as p;

/// The tool-owned albums a fresh install pins at the top of the album page.
///
/// Every folder here is produced by a fork slice rather than by the camera or a
/// user: batch results, copy & share output and the copy-first editor's staging
/// tree. Pinning them makes the tools' own albums reachable at a glance instead
/// of buried under the app-directory section.
///
/// Android storage paths are POSIX, so the join is explicit and does not depend
/// on the host context: the tests run on other platforms.
Set<StoredAlbumFilter> defaultToolAlbumPins(String primaryStorage) {
  const roots = [
    batchResultsRelativeRoot,
    batchShareRelativeRoot,
    refraEditStagingRelativeRoot,
  ];
  return {
    for (final root in roots) StoredAlbumFilter(p.posix.join(primaryStorage, root), null),
  };
}

/// Whether the results folder still needs its one-time auto-pin.
///
/// The default pins already cover the folder on an install that never stored a
/// pin list. A stored list that *started* from those defaults also already had
/// the folder pinned, so the auto-pin must not re-add it: the user may have
/// removed it on purpose. Only a pre-defaults, user-configured list keeps the
/// historical one-time pin.
bool shouldAutoPinResults({required bool hasStoredPins, required bool fromDefaults}) => hasStoredPins && !fromDefaults;
