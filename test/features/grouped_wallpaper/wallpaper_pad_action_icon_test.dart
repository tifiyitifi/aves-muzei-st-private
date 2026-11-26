import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_pad_config.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_pad_action_view.dart';
import 'package:flutter_test/flutter_test.dart';

/// The pad draws every icon at one size except `shareCopy`, whose glyph
/// (`Symbols.file_copy`) fills its box more and therefore reads heavier on the
/// 3x3 grid. Pin the optical trim here so swapping an icon cannot quietly
/// reintroduce the size mismatch.
void main() {
  testWidgets('only the shareCopy icon is optically trimmed', (tester) async {
    expect(groupedWallpaperPadActionIconSize(GroupedWallpaperPadAction.shareCopy), 22);

    for (final action in GroupedWallpaperPadAction.values) {
      if (action == GroupedWallpaperPadAction.shareCopy) continue;
      expect(groupedWallpaperPadActionIconSize(action), 24, reason: '${action.name} keeps the pad size');
    }
  });
}
