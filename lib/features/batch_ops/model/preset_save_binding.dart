import 'package:aves/features/batch_ops/model/batch_result.dart';

/// Whether saving a preset also makes it the one an entry point uses.
///
/// The pool is global, so a row can serve several entry points. Saving is not a
/// selection by default for the two shortcuts that have their own picker; the
/// grouped wallpaper page has no other picker, so its default is [always].
enum PresetSaveBinding {
  /// Saving never changes the binding.
  never,

  /// Only a newly created row is bound; editing an existing one is not.
  newOnly,

  /// Every save binds the row.
  always;

  /// Reads a stored value, or null when this build does not know it.
  static PresetSaveBinding? tryParse(String? value) {
    for (final mode in values) {
      if (mode.name == value) return mode;
    }
    return null;
  }

  /// The fallback for an entry point, used when nothing valid is stored.
  static PresetSaveBinding defaultFor(BatchProfileKind kind) => switch (kind) {
    // The grouped pad's settings row opens this editor directly, so saving is
    // the only way to pick a different preset unless the user says otherwise.
    BatchProfileKind.groupedWallpaper => always,
    // The batch and share settings pages keep their own radio list.
    BatchProfileKind.batch || BatchProfileKind.share || BatchProfileKind.triage => newOnly,
  };
}
