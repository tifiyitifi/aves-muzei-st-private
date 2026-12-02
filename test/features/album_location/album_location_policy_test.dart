import 'package:aves/features/album_location/services/album_location_policy.dart';
import 'package:aves/services/storage_permission_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../common.dart';

/// Which insertion APIs make a folder usable as the parent of a new album.
void main() {
  setUpAll(() async {
    await setUpAllServices();
  });

  tearDownAll(tearDownAllServices);

  test('file access alone can host a new album', () {
    expect(canCreateAlbumIn([StorageApi.file]), isTrue);
  });

  test('a SAF grant alone can host a new album', () {
    expect(canCreateAlbumIn([StorageApi.saf]), isTrue);
  });

  test('MediaStore insertion alone cannot host a new album', () {
    // e.g. `Download` on Android 11+: insertion works, moves do not, SAF is unavailable.
    expect(canCreateAlbumIn([StorageApi.mediaStore]), isFalse);
  });

  test('a folder with no insertion API cannot host a new album', () {
    expect(canCreateAlbumIn([]), isFalse);
  });
}
