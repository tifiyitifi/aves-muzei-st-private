import 'package:aves/features/batch_ops/model/batch_view_scope.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:flutter_test/flutter_test.dart';

/// The results banner offers to replace originals, so it must be scoped to one
/// output folder's own view. A broader album, a second filter or an unrelated
/// folder would put actions on screen for rows the user cannot see.
void main() {
  const resultsDir = '/storage/emulated/0/Pictures/aves_batch_results';
  const shareDir = '/storage/emulated/0/Pictures/aves_copied_to_share';
  const cameraDir = '/storage/emulated/0/DCIM/Camera';

  test('names either output folder as the banner scope', () {
    expect(batchOutputViewDirectory({StoredAlbumFilter(resultsDir, null)}), resultsDir);
    expect(batchOutputViewDirectory({StoredAlbumFilter(shareDir, null)}), shareDir);
    expect(batchOutputViewDirectory({StoredAlbumFilter(cameraDir, null)}), isNull);
    expect(
      batchOutputViewDirectory({StoredAlbumFilter(resultsDir, null), StoredAlbumFilter(cameraDir, null)}),
      isNull,
      reason: 'a multi-filter view is not the folder itself',
    );
    expect(batchOutputViewDirectory({}), isNull);
  });
}
