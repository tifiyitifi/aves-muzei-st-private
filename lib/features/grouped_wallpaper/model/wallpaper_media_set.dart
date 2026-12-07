import 'package:aves/features/grouped_wallpaper/data/default_groups.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/filters/container/set_and.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/mime.dart';

/// What a wallpaper group's own conditions resolve to, or null for group 0.
///
/// A group with no active source has no material. Sources are the only role
/// that opens the set; restrictions and supplements only narrow or widen what a
/// base already allows, so they can never stand in for a missing one. Such a
/// group therefore resolves to the internal deny-all filter, which makes the
/// engine count, the media set, the browsing overlay and the group card all read
/// zero instead of showing what the extra conditions would have kept.
///
/// Null keeps its 「no group」 meaning: group 0 narrows nothing, so callers must
/// read it as unrestricted rather than as an empty set.
CollectionFilter? wallpaperGroupResultFilter(VisibleRange? range) {
  if (range == null) return null;
  // A parked source is switched off, which is the same as having none.
  if (range.sourceFilter == null) return wallpaperDenyAllFilter();
  return range.resolve();
}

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
  return SetAndFilter({MimeFilter.image, wallpaperGroupResultFilter(range) ?? wallpaperDenyAllFilter()});
}

/// Whether [filter] is the internal filter that matches nothing.
///
/// An empty group resolves to it, so a surface explaining an empty result has to
/// tell this cause apart from a gallery range that hides a group with photos:
/// offering 「ignore the range」 here would reveal nothing.
bool isWallpaperDenyAllFilter(CollectionFilter filter) => filter == wallpaperDenyAllFilter();

/// Whether a base filter set only allows videos.
///
/// Wallpaper never uses videos, so a video-only base is not a choice the
/// wallpaper page offers. The gallery keeps it: its browsing does show videos.
bool isVideoOnlyFilterSet(Set<CollectionFilter> filters) => filters.isNotEmpty && filters.every((filter) => filter is MimeFilter && filter.mime.startsWith('video/'));
