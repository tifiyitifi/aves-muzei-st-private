import 'package:aves/features/batch_ops/model/batch_presets.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

/// UI metadata for a built-in preset.
///
/// The labels live here, not in the preset model, so `batch_presets.dart` stays
/// free of icons and localized strings and the chains stay testable on their own.
class BatchPresetInfo {
  final BatchPreset preset;
  final String Function(BuildContext context) title;
  final String Function(BuildContext context) description;

  const new({
    required this.preset,
    required this.title,
    required this.description,
  });
}

final List<BatchPresetInfo> batchPresetCatalog = [
  BatchPresetInfo(
    preset: BatchPreset.footerBottom,
    title: (context) => context.l10n.batchPresetFooterBottom,
    description: (context) => context.l10n.batchPresetFooterBottomDescription,
  ),
  BatchPresetInfo(
    preset: BatchPreset.copyWithFreshDates,
    title: (context) => context.l10n.batchPresetCopyWithFreshDates,
    description: (context) => context.l10n.batchPresetCopyWithFreshDatesDescription,
  ),
  BatchPresetInfo(
    preset: BatchPreset.removeFooterBottom,
    title: (context) => context.l10n.batchPresetRemoveFooter,
    description: (context) => context.l10n.batchPresetRemoveFooterDescription,
  ),
  BatchPresetInfo(
    preset: BatchPreset.shrinkForSharing,
    title: (context) => context.l10n.batchPresetShrinkForSharing,
    description: (context) => context.l10n.batchPresetShrinkForSharingDescription,
  ),
  BatchPresetInfo(
    preset: BatchPreset.convertToJpeg,
    title: (context) => context.l10n.batchPresetConvertToJpeg,
    description: (context) => context.l10n.batchPresetConvertToJpegDescription,
  ),
  BatchPresetInfo(
    preset: BatchPreset.copyNameWithFreshDates,
    title: (context) => context.l10n.batchPresetCopyNameWithFreshDates,
    description: (context) => context.l10n.batchPresetCopyNameWithFreshDatesDescription,
  ),
  BatchPresetInfo(
    preset: BatchPreset.footerAndCopyName,
    title: (context) => context.l10n.batchPresetFooterAndCopyName,
    description: (context) => context.l10n.batchPresetFooterAndCopyNameDescription,
  ),
];

BatchPresetInfo batchPresetInfo(BatchPreset preset) => batchPresetCatalog.firstWhere((info) => info.preset == preset);
