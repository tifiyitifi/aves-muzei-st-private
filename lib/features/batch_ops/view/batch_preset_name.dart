import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Label for a preset row.
///
/// A seeded row stores an empty name so the label stays localizable; its stable
/// id tells the three defaults apart. A user-named preset keeps its own text.
String batchPresetDisplayName(BuildContext context, BatchProfile? profile) {
  if (profile == null) return context.l10n.batchProfileDefaultName;
  if (profile.name.isNotEmpty) return profile.name;
  if (profile.id == BatchProfileStore.defaultIdFor(BatchProfileKind.share)) return context.l10n.batchProfileShareCopyName;
  if (profile.id == BatchProfileStore.defaultIdFor(BatchProfileKind.groupedWallpaper)) return context.l10n.batchProfileWallpaperCopyName;
  return context.l10n.batchProfileDefaultName;
}
