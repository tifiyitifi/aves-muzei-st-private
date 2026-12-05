import 'package:aves/features/collection_paging/model/collection_placeholder_mode.dart';
import 'package:aves/features/collection_paging/view/skeleton_shade.dart';
import 'package:aves/widgets/common/thumbnail/decorated.dart';
import 'package:aves/widgets/common/thumbnail/image.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholder grid tile for an unloaded window position.
///
/// Fixed extent (from the layout), so the sliver geometry never shifts while
/// rows fetch in the background. Inert: no tap, no hero, no selection.
///
/// The shade is derived from [mode], [sectionSeed] and this tile element's own
/// identity, never from the freshly built widget: a window fill rebuilds every
/// live row, so an instance seed would make the whole placeholder sheet flash.
class SkeletonTile extends StatelessWidget {
  final Size tileSize;

  final CollectionPlaceholderMode mode;

  /// Stable seed of the section this placeholder stands in.
  final int sectionSeed;

  const new({
    super.key,
    required this.tileSize,
    required this.mode,
    required this.sectionSeed,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final seed = skeletonShadeSeed(mode: mode, sectionSeed: sectionSeed, slotSeed: context.hashCode);
    return Container(
      width: tileSize.width,
      height: tileSize.height,
      color: ThumbnailImage.computeLoadingBackgroundColor(seed, brightness).withValues(alpha: .9),
      // `decoration` with a sub-pixel border scintillates while scrolling;
      // match `DecoratedThumbnail` and paint the border in the foreground.
      foregroundDecoration: BoxDecoration(
        border: Border.all(
          color: DecoratedThumbnail.borderColor(context),
          width: DecoratedThumbnail.borderWidth(context),
        ),
      ),
    );
  }
}
