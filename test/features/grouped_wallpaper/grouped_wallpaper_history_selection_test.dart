import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_entry.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_selection.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:flutter_test/flutter_test.dart';

/// Resolving a record selection: keys outlive row instances, stale rows leave,
/// and media actions collapse the records of one photo.
void main() {
  GroupedWallpaperHistoryEntry record(
    int entryId, {
    String groupId = 'group.1',
    WallpaperSurface surface = WallpaperSurface.home,
    int usedAt = 1,
  }) => GroupedWallpaperHistoryEntry(entryId: entryId, groupId: groupId, surface: surface, usedAt: usedAt);

  test('a reload keeps the selection by record key, not by row instance', () {
    final before = record(7);
    final after = record(7, usedAt: 99);

    expect(before.key, after.key);
    final resolved = resolveHistorySelection({before.key}, [after]);
    expect(resolved.single.usedAt, 99);
  });

  test('only the records still visible survive the reload', () {
    final selected = {record(7).key, record(8).key};
    final visible = [record(8), record(9)];

    expect(staleHistorySelection(selected, visible.map((row) => row.key)), {record(7).key});
    expect(resolveHistorySelection(selected, visible).map((row) => row.entryId), [8]);
  });

  test('the same photo on two screens is one photo target', () {
    final records = [record(7), record(7, surface: WallpaperSurface.lock), record(8)];

    expect(historyPhotoIds(records), {7, 8});
  });

  test('an empty selection resolves to no records', () {
    expect(resolveHistorySelection(const {}, [record(7)]), isEmpty);
  });
}
