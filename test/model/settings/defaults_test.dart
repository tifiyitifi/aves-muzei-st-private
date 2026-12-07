import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_page.dart';
import 'package:aves/features/visible_range/view/visible_range_page.dart';
import 'package:aves/model/filters/favourite.dart';
import 'package:aves/model/settings/defaults.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/filter_grids/albums_page.dart';
import 'package:aves_model/aves_model.dart';
import 'package:aves_video/src/settings/defaults.dart' as video;
import 'package:flutter_test/flutter_test.dart';

/// The bar a fresh install starts with.
///
/// The four destinations are stored, so the user can move or remove them in the
/// navigation editor; the wallpaper groups' entry is derived next to the range
/// entry instead, which is what keeps it closable.
void main() {
  test('a fresh install starts with four bottom-bar destinations', () {
    final items = SettingsDefaults.bottomNavigationActions;

    expect([for (final item in items) item.route], [
      CollectionPage.routeName,
      CollectionPage.routeName,
      AlbumListPage.routeName,
      VisibleRangePage.routeName,
    ]);
    expect(items[1].filters, {FavouriteFilter.instance});
    expect(
      items.any((item) => item.route == GroupedWallpaperPage.routeName),
      isFalse,
      reason: 'the wallpaper entry is derived, never written into the settings',
    );
  });

  test('the slideshow starts on a random transition', () {
    expect(SettingsDefaults.slideshowTransition, ViewerTransition.random);
  });

  test('a fresh viewer shows share copy between share and delete', () {
    expect(SettingsDefaults.viewerQuickActions, [
      EntryAction.rotateScreen,
      EntryAction.toggleFavourite,
      EntryAction.share,
      EntryAction.batchShare,
      EntryAction.delete,
    ]);
  });

  test('a fresh install shows the full playback button set and uses the full gesture set', () {
    expect(video.SettingsDefaults.videoControlActions, [
      EntryAction.videoReplay10,
      EntryAction.videoShowPreviousFrame,
      EntryAction.videoTogglePlay,
      EntryAction.videoShowNextFrame,
      EntryAction.videoSkip10,
    ]);
    expect(video.SettingsDefaults.videoGestureDoubleTapTogglePlay, isTrue);
    expect(video.SettingsDefaults.videoGestureSideDoubleTapSeek, isTrue);
    expect(video.SettingsDefaults.videoGestureVerticalDragBrightnessVolume, isTrue);
  });
}
