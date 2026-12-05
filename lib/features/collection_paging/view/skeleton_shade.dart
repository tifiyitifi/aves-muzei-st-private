import 'package:aves/features/collection_paging/model/collection_placeholder_mode.dart';

/// Stable seed for a skeleton placeholder shade.
///
/// The seed must never come from a freshly built widget's identity: a window
/// fill rebuilds every live row, so an identity seed repaints the whole
/// placeholder sheet with new shades on every fill.
///
/// [slotSeed] is the tile element's own stable identity. It is only consulted in
/// [CollectionPlaceholderMode.slot], where it keeps each position's shade fixed
/// while the position stays on screen.
int skeletonShadeSeed({
  required CollectionPlaceholderMode mode,
  required int sectionSeed,
  required int slotSeed,
}) {
  return switch (mode) {
    .neutral => 0,
    .section => sectionSeed,
    .slot => Object.hash(sectionSeed, slotSeed),
  };
}
