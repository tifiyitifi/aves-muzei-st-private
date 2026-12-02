import 'package:aves/theme/icons.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves/widgets/common/basic/text/fading_line.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves_model/aves_model.dart';
import 'package:material_ui/material_ui.dart';

/// Row of the album creation dialog showing, and changing, the parent folder
/// the new album will be created in.
class AlbumLocationTile extends StatelessWidget {
  final VolumeRelativeDirectory parent;
  final VoidCallback onTap;

  const new({
    super.key,
    required this.parent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(AIcons.folder),
      title: Text(context.l10n.newAlbumDialogParentFolderLabel),
      subtitle: FadingLine(androidFileUtils.removeTrailingSeparator(parent.dirPath)),
      onTap: onTap,
    );
  }
}
