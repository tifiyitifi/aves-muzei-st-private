import 'dart:async';

import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/grouped_wallpaper_history_store.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_labels.dart';
import 'package:aves/features/search_filters/model/search_assist.dart';
import 'package:aves/features/search_filters/model/wallpaper_usage_filter.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the "shown as wallpaper" condition of the search assist.
///
/// The sheet resolves the condition against the grouped wallpaper's usage
/// history before returning, because the assist itself is a synchronous value:
/// the returned [WallpaperUsageAssist] carries the matching entry ids.
Future<SearchAssist?> showWallpaperUsageAssistSheet(BuildContext context, {required SearchAssist initial}) {
  return showModalBottomSheet<SearchAssist>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => _WallpaperUsageAssistSheet(initial: initial),
  );
}

class _WallpaperUsageAssistSheet extends StatefulWidget {
  final SearchAssist initial;

  const new({required this.initial});

  @override
  State<_WallpaperUsageAssistSheet> createState() => _WallpaperUsageAssistSheetState();
}

class _WallpaperUsageAssistSheetState extends State<_WallpaperUsageAssistSheet> {
  late Set<String> _groupIds;
  late Set<WallpaperUsageSurface> _surfaces;
  List<WallpaperGroup> _groups = const [];
  Set<int> _entryIds = const {};
  bool _loading = true;
  int _loadToken = 0;

  @override
  void initState() {
    super.initState();
    final usage = widget.initial.wallpaperUsage;
    _groupIds = {...?usage?.groupIds};
    _surfaces = {...?usage?.surfaces};
    if (_surfaces.isEmpty) _surfaces = {...WallpaperUsageSurface.values};
    unawaited(_load());
  }

  Future<void> _load() async {
    final token = ++_loadToken;
    try {
      await wallpaperGroupController.init();
      final db = await getIt<AppDatabaseProvider>().open();
      final ids = await GroupedWallpaperHistoryStore(db).entryIdsFor(
        groupIds: _groupIds,
        surfaces: _toEngineSurfaces(_surfaces),
      );
      if (!mounted || token != _loadToken) return;
      setState(() {
        _groups = [
          for (final group in wallpaperGroupController.groups)
            if (!group.isNone) group,
        ];
        _entryIds = ids;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || token != _loadToken) return;
      setState(() {
        _groups = [
          for (final group in wallpaperGroupController.groups)
            if (!group.isNone) group,
        ];
        _entryIds = const {};
        _loading = false;
      });
    }
  }

  static Set<WallpaperSurface> _toEngineSurfaces(Set<WallpaperUsageSurface> surfaces) => {
    for (final surface in surfaces)
      if (surface.isLock) WallpaperSurface.lock else WallpaperSurface.home,
  };

  void _toggleAllGroups(bool? selected) {
    setState(() {
      if (selected ?? false) {
        _groupIds = {};
      } else {
        _groupIds = {for (final group in _groups) group.id};
      }
    });
    unawaited(_load());
  }

  void _toggleGroup(WallpaperGroup group, bool? selected) {
    setState(() {
      if (selected ?? false) {
        _groupIds.add(group.id);
      } else {
        _groupIds.remove(group.id);
      }
    });
    unawaited(_load());
  }

  void _toggleSurface(WallpaperUsageSurface surface, bool? selected) {
    setState(() {
      if (selected ?? false) {
        _surfaces.add(surface);
      } else if (_surfaces.length > 1) {
        _surfaces.remove(surface);
      }
    });
    unawaited(_load());
  }

  void _confirm() {
    final usage = WallpaperUsageAssist(
      entryIds: (_entryIds.toList()..sort()),
      groupIds: _groupIds,
      surfaces: _surfaces,
    );
    Navigator.maybeOf(context)?.pop(widget.initial.withWallpaperUsage(usage));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final height = MediaQuery.sizeOf(context).height * .8;
    final allGroups = _groupIds.isEmpty;
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: Text(l10n.searchAssistWallpaperUsageTitle, style: Theme.of(context).textTheme.titleMedium),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 4),
                  child: Text(l10n.searchAssistWallpaperUsageGroupsTitle, style: Theme.of(context).textTheme.titleSmall),
                ),
                CheckboxListTile(
                  value: allGroups,
                  onChanged: _toggleAllGroups,
                  title: Text(l10n.searchAssistWallpaperUsageAllGroups),
                ),
                for (final group in _groups)
                  CheckboxListTile(
                    value: !allGroups && _groupIds.contains(group.id),
                    onChanged: (selected) => _toggleGroup(group, selected),
                    title: Text(wallpaperGroupName(context, group)),
                  ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 16, 8, 4),
                  child: Text(l10n.searchAssistWallpaperUsageSurfacesTitle, style: Theme.of(context).textTheme.titleSmall),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: Text(l10n.searchAssistWallpaperUsageHome),
                        selected: _surfaces.contains(WallpaperUsageSurface.home),
                        onSelected: (selected) => _toggleSurface(WallpaperUsageSurface.home, selected),
                      ),
                      FilterChip(
                        label: Text(l10n.searchAssistWallpaperUsageLock),
                        selected: _surfaces.contains(WallpaperUsageSurface.lock),
                        onSelected: (selected) => _toggleSurface(WallpaperUsageSurface.lock, selected),
                      ),
                    ],
                  ),
                ),
                if (!_loading && _entryIds.isEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
                    child: Text(l10n.searchAssistWallpaperUsageEmpty, style: Theme.of(context).textTheme.bodyMedium),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _loading || _entryIds.isEmpty ? null : _confirm,
                child: Text(l10n.searchAssistConfirm),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
