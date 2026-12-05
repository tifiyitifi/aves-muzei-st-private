import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

/// UI metadata for one native batch tool.
///
/// Kept in the view layer so the model stays free of icons and localized text.
/// [creatableFromRunSheet] is false for tools that only come from a saved recipe.
class BatchToolInfo {
  final BatchToolKind kind;
  final String Function(BuildContext context) title;
  final String Function(BuildContext context) description;
  final IconData icon;
  final BatchAction Function() createDefault;
  final bool creatableFromRunSheet;

  const new({
    required this.kind,
    required this.title,
    required this.description,
    required this.icon,
    required this.createDefault,
    this.creatableFromRunSheet = true,
  });
}

/// The default order puts the timestamp and the two filename-band tools first:
/// a fresh install most often wants "copy with a new date" or a filename band.
/// The user can long-press any row to reorder the chain, and that order is
/// remembered.
final List<BatchToolInfo> batchToolCatalog = [
  BatchToolInfo(
    kind: BatchToolKind.refreshSourceTime,
    title: (context) => context.l10n.batchToolRefreshSourceTime,
    description: (context) => context.l10n.batchToolRefreshSourceTimeDescription,
    icon: AIcons.date,
    createDefault: BatchActions.refreshSourceTime,
  ),
  // The output file's time is the sink's policy now, not an action. The row
  // stays in the catalog so a profile saved before the change still resolves,
  // but the run sheet no longer offers it.
  BatchToolInfo(
    kind: BatchToolKind.refreshTime,
    title: (context) => context.l10n.batchToolRefreshTime,
    description: (context) => context.l10n.batchToolRefreshTimeDescription,
    icon: AIcons.date,
    createDefault: BatchActions.refreshTime,
    creatableFromRunSheet: false,
  ),
  BatchToolInfo(
    kind: BatchToolKind.footer,
    title: (context) => context.l10n.batchToolFooter,
    description: (context) => context.l10n.batchToolFooterDescription,
    icon: AIcons.text,
    createDefault: BatchActions.footer,
  ),
  BatchToolInfo(
    kind: BatchToolKind.footerTrim,
    title: (context) => context.l10n.batchToolFooterTrim,
    description: (context) => context.l10n.batchToolFooterTrimDescription,
    icon: AIcons.aspectRatioFree,
    createDefault: BatchActions.footerTrim,
  ),
  BatchToolInfo(
    kind: BatchToolKind.copyName,
    title: (context) => context.l10n.batchToolCopyName,
    description: (context) => context.l10n.batchToolCopyNameDescription,
    icon: AIcons.clipboard,
    createDefault: BatchActions.copyName,
  ),
  BatchToolInfo(
    kind: BatchToolKind.fileMove,
    title: (context) => context.l10n.batchToolMove,
    description: (context) => context.l10n.batchToolMoveDescription,
    icon: AIcons.move,
    createDefault: () => BatchActions.moveTo('Pictures/aves_batch_results/1'),
  ),
  BatchToolInfo(
    kind: BatchToolKind.fileCopy,
    title: (context) => context.l10n.batchToolCopy,
    description: (context) => context.l10n.batchToolCopyDescription,
    icon: AIcons.copy,
    createDefault: () => BatchActions.copyTo('Pictures/aves_batch_results/1'),
  ),
  BatchToolInfo(
    kind: BatchToolKind.fileTrash,
    title: (context) => context.l10n.batchToolTrash,
    description: (context) => context.l10n.batchToolTrashDescription,
    icon: AIcons.delete,
    createDefault: BatchActions.trash,
  ),
  BatchToolInfo(
    kind: BatchToolKind.tagAdd,
    title: (context) => context.l10n.batchToolTagAdd,
    description: (context) => context.l10n.batchToolTagAddDescription,
    icon: AIcons.tag,
    createDefault: () => BatchActions.addTag(''),
  ),
  BatchToolInfo(
    kind: BatchToolKind.tagRemove,
    title: (context) => context.l10n.batchToolTagRemove,
    description: (context) => context.l10n.batchToolTagRemoveDescription,
    icon: AIcons.tag,
    createDefault: () => BatchActions.removeTag(''),
  ),
  BatchToolInfo(
    kind: BatchToolKind.rating,
    title: (context) => context.l10n.batchToolRating,
    description: (context) => context.l10n.batchToolRatingDescription,
    icon: AIcons.rating,
    createDefault: () => BatchActions.setRating(5),
  ),
  BatchToolInfo(
    kind: BatchToolKind.favourite,
    title: (context) => context.l10n.batchToolFavourite,
    description: (context) => context.l10n.batchToolFavouriteDescription,
    icon: AIcons.favourite,
    createDefault: () => BatchActions.setFavourite(true),
  ),
  BatchToolInfo(
    kind: BatchToolKind.filter,
    title: (context) => context.l10n.batchToolFilter,
    description: (context) => context.l10n.batchToolFilterDescription,
    icon: AIcons.palette,
    createDefault: () => BatchActions.filter('Vintage'),
  ),
  BatchToolInfo(
    kind: BatchToolKind.adjust,
    title: (context) => context.l10n.batchToolAdjust,
    description: (context) => context.l10n.batchToolAdjustDescription,
    icon: AIcons.settings,
    createDefault: () => BatchActions.adjust('Brightness', value: 0.1),
  ),
  BatchToolInfo(
    kind: BatchToolKind.rotate,
    title: (context) => context.l10n.batchToolRotate,
    description: (context) => context.l10n.batchToolRotateDescription,
    icon: AIcons.rotateLeft,
    createDefault: BatchActions.rotate,
  ),
  BatchToolInfo(
    kind: BatchToolKind.flip,
    title: (context) => context.l10n.batchToolFlip,
    description: (context) => context.l10n.batchToolFlipDescription,
    icon: AIcons.flip,
    createDefault: BatchActions.flip,
  ),
  BatchToolInfo(
    kind: BatchToolKind.crop,
    title: (context) => context.l10n.batchToolCrop,
    description: (context) => context.l10n.batchToolCropDescription,
    icon: AIcons.aspectRatioFree,
    createDefault: BatchActions.crop,
  ),
  BatchToolInfo(
    kind: BatchToolKind.resize,
    title: (context) => context.l10n.batchToolResize,
    description: (context) => context.l10n.batchToolResizeDescription,
    icon: AIcons.width,
    createDefault: () => BatchActions.resize(maxLongEdge: 2048),
  ),
  BatchToolInfo(
    kind: BatchToolKind.convert,
    title: (context) => context.l10n.batchToolConvert,
    description: (context) => context.l10n.batchToolConvertDescription,
    icon: AIcons.convert,
    createDefault: BatchActions.convert,
  ),
  BatchToolInfo(
    kind: BatchToolKind.recipe,
    title: (context) => context.l10n.batchToolRecipe,
    description: (context) => context.l10n.batchToolRecipeDescription,
    icon: AIcons.edit,
    createDefault: () => BatchActions.recipe(const []),
    creatableFromRunSheet: false,
  ),
];

BatchToolInfo batchToolInfo(BatchToolKind kind) => batchToolCatalog.firstWhere((info) => info.kind == kind);

/// The subset the run sheet can enable and configure.
final List<BatchToolInfo> batchRunnableCatalog = batchToolCatalog.where((info) => info.creatableFromRunSheet).toList(growable: false);
