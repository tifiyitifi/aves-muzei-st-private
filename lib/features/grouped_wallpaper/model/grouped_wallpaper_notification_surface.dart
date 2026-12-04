/// A place the grouped wallpaper's bar may be shown.
///
/// The bar is one notification, so the selection is a set: none means no bar at
/// all, one means the bar exists only while that surface is showing, and both
/// means the previous always-on behaviour. The wire names travel in `state.json`
/// and in the AppMeta setting, so they must stay stable.
enum GroupedWallpaperNotificationSurface {
  lockScreen('lock'),
  shade('shade');

  new(this.wireName);

  /// The value stored in AppMeta and `state.json`.
  final String wireName;

  /// Every surface, the default for an install that predates the choice.
  static const Set<GroupedWallpaperNotificationSurface> all = {lockScreen, shade};

  static GroupedWallpaperNotificationSurface? tryParse(Object? value) {
    if (value is! String) return null;
    for (final surface in values) {
      if (surface.wireName == value) return surface;
    }
    return null;
  }

  /// Reads a stored list, ignoring unknown names.
  ///
  /// Null means the caller should fall back to the old boolean (absent key);
  /// an empty list is a real "none" choice.
  static Set<GroupedWallpaperNotificationSurface>? tryParseList(Object? value) {
    if (value is! List) return null;
    return {
      for (final raw in value) ?tryParse(raw),
    };
  }
}
