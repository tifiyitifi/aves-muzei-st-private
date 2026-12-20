import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_entry.dart';

/// Resolves selected record keys against the rows the page currently lists.
///
/// A selection holds keys, not row instances: a reload rebuilds every row and
/// its entry, so the record the user picked is only the same one by key. The
/// result keeps the visible order, which is what a range gesture and a batch
/// action both read.
List<GroupedWallpaperHistoryEntry> resolveHistorySelection(
  Iterable<GroupedWallpaperHistoryRecordKey> selectedKeys,
  Iterable<GroupedWallpaperHistoryEntry> visible,
) {
  final keys = selectedKeys.toSet();
  if (keys.isEmpty) return const [];
  return [
    for (final record in visible)
      if (keys.contains(record.key)) record,
  ];
}

/// The selected keys the visible rows no longer hold.
///
/// A record can disappear after a reload: its photo left the library, or the
/// content scope changed. Keeping it selected would let an action run on a row
/// the page no longer shows.
Set<GroupedWallpaperHistoryRecordKey> staleHistorySelection(
  Iterable<GroupedWallpaperHistoryRecordKey> selectedKeys,
  Iterable<GroupedWallpaperHistoryRecordKey> visibleKeys,
) {
  final visible = visibleKeys.toSet();
  return {
    for (final key in selectedKeys)
      if (!visible.contains(key)) key,
  };
}

/// The unique photos behind [records].
///
/// A media action runs once per photo even when the same photo is recorded in
/// several groups or on both screens, while a record action keeps every row.
Set<int> historyPhotoIds(Iterable<GroupedWallpaperHistoryEntry> records) => {
  for (final record in records) record.entryId,
};
