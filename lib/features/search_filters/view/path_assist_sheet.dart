import 'dart:io';

import 'package:aves/features/search_filters/model/search_assist.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves/view/view.dart';
import 'package:aves/widgets/common/bars/crumb_line.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/explorer/crumb_line.dart';
import 'package:aves_model/aves_model.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the directory picker of the search assist.
///
/// Returns the updated assist (the path condition replaced), or null when the
/// sheet was dismissed without confirming.
Future<SearchAssist?> showPathAssistSheet(BuildContext context, {required SearchAssist initial}) {
  return showModalBottomSheet<SearchAssist>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => _PathAssistSheet(initial: initial),
  );
}

class _PathAssistSheet extends StatefulWidget {
  final SearchAssist initial;

  const new({required this.initial});

  @override
  State<_PathAssistSheet> createState() => _PathAssistSheetState();
}

class _PathAssistSheetState extends State<_PathAssistSheet> {
  /// The last folder browsed in this search session. A sheet without an existing
  /// path condition reopens there instead of jumping back to the volume root.
  static String? _lastDirectoryPath;

  late VolumeRelativeDirectory? _directory;
  late PathAssistMode _mode;
  late Future<List<Directory>> _listing;
  bool _showHidden = false;
  bool _listingFailed = false;
  bool _pathOutsideVolume = false;

  Set<StorageVolume> get _volumes => androidFileUtils.storageVolumes;

  @override
  void initState() {
    super.initState();
    final path = widget.initial.path;
    _mode = path?.mode ?? PathAssistMode.include;
    _directory = path != null ? androidFileUtils.relativeDirectoryFromPath(path.path) : null;
    _pathOutsideVolume = path != null && _directory == null;
    _directory ??= _lastDirectoryPath != null ? androidFileUtils.relativeDirectoryFromPath(_lastDirectoryPath!) : null;
    final startVolume = _volumes.firstWhereOrNull((volume) => volume.isPrimary) ?? _volumes.firstOrNull;
    _directory ??= startVolume != null ? VolumeRelativeDirectory.volume(startVolume) : null;
    _listing = _listDirectories();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final height = MediaQuery.sizeOf(context).height * .8;
    final directory = _directory;
    final hasVolumes = _volumes.isNotEmpty;
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 8, 8),
            child: Row(
              children: [
                Expanded(child: Text(l10n.searchAssistPathTitle, style: Theme.of(context).textTheme.titleMedium)),
                IconButton(
                  icon: Icon(_showHidden ? AIcons.hide : AIcons.show),
                  tooltip: _showHidden ? l10n.searchAssistPathHideHidden : l10n.searchAssistPathShowHidden,
                  onPressed: _toggleHidden,
                ),
                if (_volumes.length > 1) _buildVolumeButton(context),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            // Two chips instead of a segmented button: the labels are long
            // enough that a narrow screen would overflow the segments.
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  avatar: const Icon(AIcons.show, size: 18),
                  label: Text(l10n.searchAssistPathInclude),
                  selected: _mode == PathAssistMode.include,
                  onSelected: (_) => setState(() => _mode = PathAssistMode.include),
                ),
                ChoiceChip(
                  avatar: const Icon(AIcons.filterOff, size: 18),
                  label: Text(l10n.searchAssistPathExclude),
                  selected: _mode == PathAssistMode.exclude,
                  onSelected: (_) => setState(() => _mode = PathAssistMode.exclude),
                ),
              ],
            ),
          ),
          if (!hasVolumes)
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l10n.searchAssistPathStorageUnavailable, textAlign: TextAlign.center),
                ),
              ),
            )
          else ...[
            if (_pathOutsideVolume)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Text(l10n.searchAssistPathOutsideVolume, style: Theme.of(context).textTheme.bodySmall),
              ),
            // The crumb line is a horizontal ListView: without a bounded height
            // it collapses the directory list below it to zero.
            Container(
              height: CrumbLine.getPreferredHeight(MediaQuery.textScalerOf(context)),
              padding: CrumbLine.padding,
              child: ExplorerCrumbLine(
                directory: directory,
                onTap: _goToDirectory,
                lastCrumbBuilder: null,
              ),
            ),
            const Divider(height: 0),
            Expanded(
              child: FutureBuilder<List<Directory>>(
                future: _listing,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (_listingFailed) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(l10n.searchAssistPathUnreadable, textAlign: TextAlign.center),
                      ),
                    );
                  }
                  final directories = snapshot.data ?? const <Directory>[];
                  if (directories.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(l10n.searchAssistPathNoSubdirectories, textAlign: TextAlign.center),
                      ),
                    );
                  }
                  return ListView.builder(
                    itemCount: directories.length,
                    itemBuilder: (context, index) {
                      final dir = directories[index];
                      return ListTile(
                        leading: const Icon(AIcons.folder),
                        title: Text(pContext.basename(dir.path)),
                        onTap: () => _goToPath(dir.path),
                      );
                    },
                  );
                },
              ),
            ),
          ],
          _buildActions(context),
        ],
      ),
    );
  }

  Widget _buildVolumeButton(BuildContext context) {
    return PopupMenuButton<StorageVolume>(
      icon: const Icon(AIcons.storageCard),
      tooltip: context.l10n.explorerActionSelectStorageVolume,
      onSelected: (volume) => _goToDirectory(VolumeRelativeDirectory.volume(volume)),
      itemBuilder: (context) => [
        for (final volume in _volumes)
          PopupMenuItem(
            value: volume,
            enabled: volume.path != _directory?.volumePath,
            child: Text(volume.getDescription(context)),
          ),
      ],
    );
  }

  Widget _buildActions(BuildContext context) {
    final l10n = context.l10n;
    final directory = _directory;
    final path = directory?.dirPath;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
        child: Row(
          children: [
            if (widget.initial.path != null)
              TextButton(
                onPressed: () => Navigator.pop(context, widget.initial.withPath(null)),
                child: Text(l10n.searchAssistClear),
              ),
            const Spacer(),
            FilledButton(
              onPressed: path == null ? null : () => Navigator.pop(context, widget.initial.withPath(PathAssist(path: path, mode: _mode))),
              child: Text(l10n.searchAssistPathUse),
            ),
          ],
        ),
      ),
    );
  }

  void _toggleHidden() {
    setState(() {
      _showHidden = !_showHidden;
      _listing = _listDirectories();
    });
  }

  void _goToDirectory(VolumeRelativeDirectory? directory) {
    if (directory == null) return;
    setState(() {
      _directory = directory;
      _pathOutsideVolume = false;
      _lastDirectoryPath = directory.dirPath;
      _listing = _listDirectories();
    });
  }

  void _goToPath(String path) => _goToDirectory(androidFileUtils.relativeDirectoryFromPath(path));

  Future<List<Directory>> _listDirectories() async {
    final dirPath = _directory?.dirPath;
    if (dirPath == null) return const [];
    final result = <Directory>[];
    _listingFailed = false;
    try {
      await for (final entity in Directory(dirPath).list(followLinks: false)) {
        if (entity is! Directory) continue;
        if (!_showHidden && pContext.basename(entity.path).startsWith('.')) continue;
        result.add(entity);
      }
    } catch (_) {
      // An unreadable directory (a removed volume, a denied path) is reported as
      // such instead of masquerading as an empty folder.
      _listingFailed = true;
      return const [];
    }
    result.sort((a, b) => pContext.basename(a.path).toLowerCase().compareTo(pContext.basename(b.path).toLowerCase()));
    return result;
  }
}
