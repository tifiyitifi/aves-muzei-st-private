/// How an unloaded window position is tinted while its window is in flight.
///
/// The mode only picks the seed of the placeholder shade. Every mode derives
/// that seed from a value that is stable across rebuilds, so a window fill or a
/// scroll can never reshuffle the shades of the skeletons already on screen.
enum CollectionPlaceholderMode {
  /// One calm shade for every placeholder.
  neutral,

  /// One shade per section, so a long list reads as blocks.
  section,

  /// One shade per tile, so the placeholder sheet reads like a mosaic.
  slot;

  /// The calm default: a fast scrollbar jump paints one quiet sheet, not a
  /// confetti of shades that changes on every rebuild.
  static const CollectionPlaceholderMode defaultMode = CollectionPlaceholderMode.neutral;

  static CollectionPlaceholderMode? tryParse(String? name) {
    for (final value in CollectionPlaceholderMode.values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
