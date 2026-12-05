import 'package:aves/features/batch_ops/model/batch_action.dart';

/// A ready-made action chain for a common task.
///
/// Presets are code, not seeded database rows: their labels stay localizable,
/// they add no schema, and a new install never starts with an active preset that
/// silently changes photos. Applying one fills the run sheet; saving it as a
/// profile is the explicit step that makes it persistent.
enum BatchPreset {
  footerBottom,
  copyWithFreshDates,
  removeFooterBottom,
  shrinkForSharing,
  convertToJpeg,
  copyNameWithFreshDates,
  footerAndCopyName,
}

/// The chain [preset] fills into the run sheet.
///
/// The order follows the runnable tool catalog, because the sheet applies a
/// preset to its fixed rows by kind. The filename-band preset deliberately leaves
/// the timestamp alone: a band is a visual change, not a "make this the newest
/// photo" run.
///
/// A copy is no longer an action: an empty chain with a non-`none` sink copies
/// the source bytes, and the sink stamps the copy's modification time. The
/// "fresh dates" presets therefore only carry the name action.
List<BatchAction> batchPresetActions(BatchPreset preset) => switch (preset) {
  BatchPreset.footerBottom => [BatchActions.footer()],
  BatchPreset.copyWithFreshDates => const [],
  BatchPreset.removeFooterBottom => [BatchActions.footerTrim()],
  BatchPreset.shrinkForSharing => [BatchActions.resize(maxLongEdge: 2048), BatchActions.convert(format: 'jpeg', quality: 85)],
  BatchPreset.convertToJpeg => [BatchActions.convert(format: 'jpeg', quality: 90)],
  BatchPreset.copyNameWithFreshDates => [BatchActions.copyName()],
  BatchPreset.footerAndCopyName => [BatchActions.footer(), BatchActions.copyName()],
};
