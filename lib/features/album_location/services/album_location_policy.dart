import 'package:aves/services/storage_permission_service.dart';

/// Whether Aves can put entries into an album whose directory reports
/// [insertionApis] for insertion.
///
/// `mediaStore` alone is not enough. On Android 11+, `Download` accepts
/// MediaStore insertion, but the media operation plan refuses to move images or
/// videos there, and SAF cannot grant that folder either, so an album created
/// there would receive nothing. `file` and `saf` both cover writing the
/// directory, which is what a new album needs.
bool canCreateAlbumIn(List<StorageApi> insertionApis) {
  return insertionApis.contains(StorageApi.file) || insertionApis.contains(StorageApi.saf);
}
