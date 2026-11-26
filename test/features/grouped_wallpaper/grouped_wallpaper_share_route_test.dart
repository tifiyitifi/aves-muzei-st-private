import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_share_page.dart';
import 'package:aves/widgets/home/home_page.dart';
import 'package:flutter_test/flutter_test.dart';

/// The notification's copy button is a cold-start page intent, so the route has
/// to be both allowed and pushed over the normal home page.
void main() {
  test('the notification copy route is an allowed overlay route', () {
    expect(HomePage.allowedShortcutRoutes, contains(GroupedWallpaperSharePage.routeName));
    expect(HomePage.wallpaperOverlayRoutes, contains(GroupedWallpaperSharePage.routeName));
  });
}
