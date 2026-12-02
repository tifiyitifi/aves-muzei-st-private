import 'package:aves/features/album_location/model/album_location.dart';
import 'package:aves_model/aves_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../common.dart';

const _primary = StorageVolume(
  mediaStoreVolumeName: 'primary',
  path: '/storage/emulated/0/',
  description: 'Internal Storage',
  isPrimary: true,
  isRemovable: false,
  state: 'mounted',
);

const _removable = StorageVolume(
  mediaStoreVolumeName: 'removable',
  path: '/storage/1234-5678/',
  description: 'SD Card',
  isPrimary: false,
  isRemovable: true,
  state: 'mounted',
);

const _volumes = [_primary, _removable];

/// Where a new stored album may live: the default stays `Pictures`, while a
/// folder picked through the system picker becomes its parent.
void main() {
  setUpAll(() async {
    await setUpAllServices();
  });

  tearDownAll(tearDownAllServices);

  test('the default parent is the Pictures folder of the selected volume', () {
    final parent = defaultAlbumParent(_primary);

    expect(parent.volumePath, _primary.path);
    expect(parent.relativeDir, 'Pictures/');
    expect(parent.dirPath, '/storage/emulated/0/Pictures/');
  });

  test('an album directory is the parent folder joined with the album name', () {
    expect(albumDirectory(defaultAlbumParent(_primary), 'Trip'), '/storage/emulated/0/Pictures/Trip');
    expect(albumDirectory(defaultAlbumParent(_removable), 'Trip'), '/storage/1234-5678/Pictures/Trip');
  });

  test('a picked directory is split into its volume and relative folder', () {
    final parent = albumParentFromPickedDirectory('/storage/emulated/0/DCIM/Camera/', _volumes);

    expect(parent, isNotNull);
    expect(parent!.volumePath, _primary.path);
    expect(parent.relativeDir, 'DCIM/Camera/');
    expect(parent.dirPath, '/storage/emulated/0/DCIM/Camera/');
  });

  test('a picked directory on the removable volume keeps that volume', () {
    final parent = albumParentFromPickedDirectory('/storage/1234-5678/Documents/Trips/', _volumes);

    expect(parent, isNotNull);
    expect(parent!.volumePath, _removable.path);
    expect(parent.relativeDir, 'Documents/Trips/');
  });

  test('a picked directory without a trailing separator is accepted', () {
    final parent = albumParentFromPickedDirectory('/storage/emulated/0/Pictures', _volumes);

    expect(parent, isNotNull);
    expect(parent!.relativeDir, 'Pictures/');
  });

  test('a picked volume root is the volume with no relative folder', () {
    final parent = albumParentFromPickedDirectory('/storage/emulated/0/', _volumes);

    expect(parent, isNotNull);
    expect(parent!.volumePath, _primary.path);
    expect(parent.relativeDir, isEmpty);
    expect(parent.dirPath, _primary.path);
  });

  test('a picked directory outside the known volumes has no album location', () {
    expect(albumParentFromPickedDirectory('/somewhere/else/', _volumes), isNull);
    expect(albumParentFromPickedDirectory('', _volumes), isNull);
  });
}
