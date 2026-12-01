import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/source/section_keys.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/common/grid/header.dart';
import 'package:aves/widgets/common/identity/icons/album.dart';
import 'package:material_ui/material_ui.dart';

class const AlbumSectionHeader({
  super.key,
  required final String? directory,
  required final String? albumName,
  required final bool selectable,
  final Widget? trailing,
}) extends StatelessWidget {
  static const _storageIconWidth = 16.0;
  static const _trailingGap = 4.0;
  static const _storageIcon = Icon(
    AIcons.storageCard,
    size: _storageIconWidth,
    color: Color(0xFF757575),
  );

  @override
  Widget build(BuildContext context) {
    Widget? albumIcon;
    final _directory = directory;
    if (_directory != null) {
      albumIcon = IconUtils.getAlbumIcon(context: context, albumPath: _directory);
      if (albumIcon != null) {
        albumIcon = RepaintBoundary(
          child: albumIcon,
        );
      }
    }
    return SectionHeader<AvesEntry>(
      sectionKey: EntryAlbumSectionKey(_directory),
      leading: albumIcon,
      title: albumName ?? context.l10n.sectionUnknown,
      trailing: _buildTrailing(),
      selectable: selectable,
    );
  }
  /// The catalog badge plus the removable-storage marker, side by side. Both
  /// are optional and independent: an album on a card can still be uncatalogued.
  Widget? _buildTrailing() {
    final badge = trailing;
    final dir = directory;
    final removable = dir != null && androidFileUtils.isOnRemovableStorage(dir);
    if (badge == null && !removable) return null;
    if (badge == null) return _storageIcon;
    if (!removable) return badge;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        const SizedBox(width: _trailingGap),
        _storageIcon,
      ],
    );
  }
}
