import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/filters/filters.dart';

/// The batch output folder that is exactly the current view, or null.
///
/// The results banner offers to replace originals, so it must not appear in a
/// multi-filter view or in a broader album that merely contains an output tree.
/// Both the results folder and the share folder qualify: every recorded item is
/// actionable, and the banner itself scopes its rows to the folder on screen.
String? batchOutputViewDirectory(Set<CollectionFilter> visibleFilters) {
  if (visibleFilters.length != 1) return null;
  final filter = visibleFilters.first;
  if (filter is! StoredAlbumFilter) return null;
  final album = filter.album;
  return isBatchResultsPath(album) || isBatchSharePath(album) ? album : null;
}
