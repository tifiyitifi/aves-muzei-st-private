import 'package:aves/services/common/services.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves_model/aves_model.dart';
import 'package:collection/collection.dart';

/// Parent folder of a new stored album, relative to the storage volume it is
/// on.
///
/// A stored album is a directory, so choosing where it lives is choosing its
/// parent folder. The volume is kept alongside the relative path so the
/// creation dialog's volume picker and folder picker cannot disagree.
VolumeRelativeDirectory defaultAlbumParent(StorageVolume volume) => VolumeRelativeDirectory(
  volumePath: volume.path,
  relativeDir: '${AndroidFileUtils.standardDirPictures}${pContext.separator}',
);

/// Absolute directory of the album named [name] under [parent].
String albumDirectory(VolumeRelativeDirectory parent, String name) => pContext.join(parent.dirPath, name);

/// Parent folder matching a directory picked through the system file picker,
/// or null when the picker returned something outside the known volumes.
///
/// The picker speaks tree URIs, which the platform maps to a directory path
/// only for local storage. A provider without a path answers null, so a folder
/// this app cannot address is never turned into an album location.
VolumeRelativeDirectory? albumParentFromPickedDirectory(String pickedDirPath, Iterable<StorageVolume> volumes) {
  if (pickedDirPath.isEmpty) return null;

  final normalized = pickedDirPath.endsWith(pContext.separator) ? pickedDirPath : '$pickedDirPath${pContext.separator}';
  // a volume path includes its trailing separator, so the longest match wins
  // when one volume is mounted inside another
  final volume = volumes.where((volume) => normalized.startsWith(volume.path)).sortedBy((volume) => volume.path.length).lastOrNull;
  if (volume == null) return null;

  return VolumeRelativeDirectory(
    volumePath: volume.path,
    relativeDir: normalized.substring(volume.path.length),
  );
}
