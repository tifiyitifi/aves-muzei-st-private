import 'dart:io';

import 'package:aves/features/album_location/model/album_location.dart';
import 'package:aves/features/album_location/services/album_location_policy.dart';
import 'package:aves/features/album_location/view/album_location_picker.dart';
import 'package:aves/features/album_location/view/album_location_tile.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/durations.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves/view/view.dart';
import 'package:aves/widgets/common/basic/text/fading_line.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/dialogs/aves_dialog.dart';
import 'package:aves_model/aves_model.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CreateStoredAlbumDialog extends StatefulWidget {
  static const routeName = '/dialog/create_stored_album';

  const new({super.key});

  @override
  State<CreateStoredAlbumDialog> createState() => _CreateStoredAlbumDialogState();
}

class _CreateStoredAlbumDialogState extends State<CreateStoredAlbumDialog> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _nameController = TextEditingController();
  final FocusNode _nameFieldFocusNode = FocusNode();
  final ValueNotifier<bool> _directoryExistsNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _albumExistsNotifier = ValueNotifier(false);
  final ValueNotifier<bool> _isValidNotifier = ValueNotifier(false);
  late Set<StorageVolume> _allVolumes;
  late StorageVolume? _primaryVolume, _selectedVolume;
  VolumeRelativeDirectory? _parent;
  bool _customParent = false;

  @override
  void initState() {
    super.initState();
    _allVolumes = androidFileUtils.storageVolumes;
    _primaryVolume = _allVolumes.firstWhereOrNull((volume) => volume.isPrimary) ?? _allVolumes.firstOrNull;
    _selectedVolume = _primaryVolume;
    final primaryVolume = _primaryVolume;
    if (primaryVolume != null) {
      _parent = defaultAlbumParent(primaryVolume);
    }
    _nameFieldFocusNode.addListener(_onFocus);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _nameFieldFocusNode.removeListener(_onFocus);
    _nameFieldFocusNode.dispose();
    _directoryExistsNotifier.dispose();
    _albumExistsNotifier.dispose();
    _isValidNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const contentHorizontalPadding = EdgeInsets.symmetric(horizontal: AvesDialog.defaultHorizontalContentPadding);

    final volumeTiles = <Widget>[];
    if (_allVolumes.length > 1) {
      final byPrimary = groupBy<StorageVolume, bool>(_allVolumes, (volume) => volume.isPrimary);
      int compare(StorageVolume a, StorageVolume b) => compareAsciiUpperCaseNatural(a.path, b.path);
      final primaryVolumes = (byPrimary[true] ?? [])..sort(compare);
      final otherVolumes = (byPrimary[false] ?? [])..sort(compare);
      volumeTiles.addAll([
        Padding(
          padding: contentHorizontalPadding + const EdgeInsets.only(top: 20),
          child: Text(l10n.newAlbumDialogStorageLabel),
        ),
        ...primaryVolumes.map((volume) => _buildVolumeTile(context, volume)),
        ...otherVolumes.map((volume) => _buildVolumeTile(context, volume)),
        const SizedBox(height: 8),
      ]);
    }

    return AvesDialog(
      title: l10n.newAlbumDialogTitle,
      scrollController: _scrollController,
      scrollableContent: [
        RadioGroup(
          groupValue: _selectedVolume,
          onChanged: (volume) {
            _selectedVolume = volume!;
            _parent = defaultAlbumParent(volume);
            _customParent = false;
            _validate();
            setState(() {});
          },
          child: Column(
            crossAxisAlignment: .start,
            children: volumeTiles,
          ),
        ),
        if (_parent != null)
          AlbumLocationTile(
            parent: _parent!,
            onTap: _pickParent,
          ),
        Padding(
          padding: contentHorizontalPadding + const EdgeInsets.only(bottom: 8),
          child: ListenableBuilder(
            listenable: Listenable.merge([_albumExistsNotifier, _directoryExistsNotifier]),
            builder: (context, child) {
              var helperText = '';
              if (_albumExistsNotifier.value) {
                helperText = l10n.newAlbumDialogAlbumAlreadyExistsHelper;
              } else if (_directoryExistsNotifier.value) {
                helperText = l10n.newAlbumDialogNameLabelAlreadyExistsHelper;
              }
              return TextField(
                controller: _nameController,
                focusNode: _nameFieldFocusNode,
                decoration: InputDecoration(
                  labelText: l10n.newAlbumDialogNameLabel,
                  helperText: helperText,
                ),
                autofocus: _allVolumes.length == 1,
                onChanged: (_) => _validate(),
                onSubmitted: (_) => _submit(context),
              );
            },
          ),
        ),
      ],
      actions: [
        const CancelButton(),
        ValueListenableBuilder<bool>(
          valueListenable: _albumExistsNotifier,
          builder: (context, albumExists, child) {
            return ValueListenableBuilder<bool>(
              valueListenable: _isValidNotifier,
              builder: (context, isValid, child) {
                return TextButton(
                  onPressed: isValid ? () => _submit(context) : null,
                  child: Text(albumExists ? l10n.showButtonLabel : l10n.createAlbumButtonLabel),
                );
              },
            );
          },
        ),
      ],
    );
  }

  Widget _buildVolumeTile(BuildContext context, StorageVolume volume) => RadioListTile<StorageVolume>(
    value: volume,
    title: FadingLine(volume.getDescription(context)),
    subtitle: FadingLine(volume.path),
  );

  Future<void> _pickParent() async {
    final parent = await pickAlbumParent(context, volumes: _allVolumes);
    if (!mounted || parent == null) return;

    setState(() {
      _parent = parent;
      _customParent = true;
      _selectedVolume = _allVolumes.firstWhereOrNull((volume) => volume.path == parent.volumePath) ?? _selectedVolume;
    });
    await _validate();
  }

  void _onFocus() async {
    // when the field gets focus, we wait for the soft keyboard to appear
    // then scroll to the bottom to make sure the field is in view
    if (_nameFieldFocusNode.hasFocus) {
      await Future.pause(ADurations.softKeyboardDisplayDelay + const Duration(milliseconds: 500));
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: ADurations.dialogFieldReachAnimation,
      curve: Curves.easeInOut,
    );
  }

  Future<String?> _buildAlbumPath() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return null;

    final parent = _parent;
    if (parent == null) return null;

    final candidatePath = albumDirectory(parent, name);

    // uses resolved directory name case if it exists
    var resolvedPath = parent.volumePath;
    final relativePathSegments = pContext.split(pContext.relative(candidatePath, from: parent.volumePath));
    for (final targetSegment in relativePathSegments) {
      String? resolvedSegment;
      final directory = Directory(resolvedPath);
      try {
        if (await directory.exists()) {
          final lowerTargetSegment = targetSegment.toLowerCase();
          resolvedSegment = directory.listSync().map((v) => pContext.basename(v.path)).firstWhereOrNull((v) => v.toLowerCase() == lowerTargetSegment);
        }
      } on FileSystemException catch (_) {
        // a folder only reachable through SAF cannot be listed with `dart:io`,
        // so the user's spelling is kept
      }
      resolvedPath = pContext.join(resolvedPath, resolvedSegment ?? targetSegment);
    }

    return resolvedPath;
  }

  Future<void> _validate() async {
    final path = await _buildAlbumPath();
    final isValid = path != null;
    _isValidNotifier.value = isValid;
    _directoryExistsNotifier.value = isValid && await Directory(path).exists();
    _albumExistsNotifier.value = isValid && context.read<CollectionSource>().rawAlbums.contains(path);
  }

  Future<void> _submit(BuildContext context) async {
    final path = await _buildAlbumPath();
    if (path == null) return;

    final parent = _parent;
    if (_customParent && parent != null) {
      // the picker already granted access; re-check so a revoked grant cannot
      // create an album that cannot receive entries
      final apisByDir = await storagePermissionService.getEditionApis({parent.dirPath}, insertion: true);
      if (!canCreateAlbumIn(apisByDir.values.firstOrNull ?? const [])) {
        if (!context.mounted) return;
        await showRestrictedAlbumLocationDialog(context, parent);
        return;
      }
    }

    Navigator.maybeOf(context)?.pop<String>(path);
  }
}
