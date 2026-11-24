import 'package:aves/features/grouped_wallpaper/data/default_groups.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/filters/container/set_and.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/mime.dart';

/// The entries a wallpaper group is allowed to use: every image its visible
/// range keeps.
///
/// This is the single entry point for the media set. The wallpaper engine must
/// not compose filters itself, so "images only" (videos never participate, like
/// Muzei) and the fail-closed behaviour stay in one place and cannot differ
/// between the engine, the page and the tests.
///
/// A range without an explicit base source matches nothing. The wallpaper never
/// defaults to "all images": a user who wants that pins the image filter into a
/// group's base. A bundled folder that could not be resolved is closed the same
/// way — see `wallpaperDenyAllFilter`.
CollectionFilter wallpaperMediaSetFilter(VisibleRange? range) {
  return SetAndFilter({MimeFilter.image, range?.resolve() ?? wallpaperDenyAllFilter()});
}

/// Whether a base filter set only allows videos.
///
/// Wallpaper never uses videos, so a video-only base is not a choice the
/// wallpaper page offers. The gallery keeps it: its browsing does show videos.
bool isVideoOnlyFilterSet(Set<CollectionFilter> filters) => filters.isNotEmpty && filters.every((filter) => filter is MimeFilter && filter.mime.startsWith('video/'));
