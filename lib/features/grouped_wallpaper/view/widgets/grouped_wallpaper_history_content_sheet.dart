import 'dart:async';

import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_filter.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_labels.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// The counts shown by the content sheet for one surface selection.
typedef GroupedWallpaperHistoryCounts = ({int all, Map<String, int> byGroup});

typedef GroupedWallpaperHistoryCountLoader = Future<GroupedWallpaperHistoryCounts> Function(Set<WallpaperSurface> surfaces);

/// One place to pick which groups and screens the history page shows.
///
/// The first group row is the aggregate "All groups" scope, never a real group.
/// Locking the group switch freezes the group part to the locked group while the
/// screen chips stay usable.
Future<GroupedWallpaperHistoryFilter?> showGroupedWallpaperHistoryContentSheet(
  BuildContext context, {
  required GroupedWallpaperHistoryFilter initial,
  required List<WallpaperGroup> groups,
  required GroupedWallpaperHistoryCountLoader loadCounts,
  String? lockedGroupId,
  String? preferredGroupId,
}) {
  return showModalBottomSheet<GroupedWallpaperHistoryFilter>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _HistoryContentSheet(
      initial: initial,
      groups: groups,
      loadCounts: loadCounts,
      lockedGroupId: lockedGroupId,
      preferredGroupId: preferredGroupId,
    ),
  );
}

class _HistoryContentSheet extends StatefulWidget {
  final GroupedWallpaperHistoryFilter initial;
  final List<WallpaperGroup> groups;
  final GroupedWallpaperHistoryCountLoader loadCounts;
  final String? lockedGroupId;
  final String? preferredGroupId;

  const new({
    required this.initial,
    required this.groups,
    required this.loadCounts,
    this.lockedGroupId,
    this.preferredGroupId,
  });

  @override
  State<_HistoryContentSheet> createState() => _HistoryContentSheetState();
}

class _HistoryContentSheetState extends State<_HistoryContentSheet> {
  late GroupedWallpaperHistoryFilter _filter;
  int _allCount = 0;
  Map<String, int> _groupCounts = const {};
  bool _loadingCounts = true;
  int _countToken = 0;

  @override
  void initState() {
    super.initState();
    final lockedGroupId = widget.lockedGroupId;
    _filter = lockedGroupId == null
        ? widget.initial
        : widget.initial.copyWith(
            mode: GroupedWallpaperHistoryGroupMode.single,
            groupIds: () => {lockedGroupId},
          );
    unawaited(_loadCounts());
  }

  List<String> get _orderedGroupIds => [for (final group in widget.groups) group.id];

  Future<void> _loadCounts() async {
    final token = ++_countToken;
    try {
      final counts = await widget.loadCounts({..._filter.surfaces});
      if (!mounted || token != _countToken) return;
      setState(() {
        _allCount = counts.all;
        _groupCounts = counts.byGroup;
        _loadingCounts = false;
      });
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to count the wallpaper history', error, stack);
      if (!mounted || token != _countToken) return;
      setState(() {
        _allCount = 0;
        _groupCounts = const {};
        _loadingCounts = false;
      });
    }
  }

  void _reloadCounts() {
    setState(() => _loadingCounts = true);
    unawaited(_loadCounts());
  }

  void _onModeChanged(GroupedWallpaperHistoryGroupMode? mode) {
    if (mode == null || widget.lockedGroupId != null) return;
    setState(() {
      _filter = _filter.withMode(
        mode,
        orderedGroupIds: _orderedGroupIds,
        preferredGroupId: widget.preferredGroupId,
      );
    });
  }

  void _onGroupChanged(String? groupId) {
    if (widget.lockedGroupId != null) return;
    setState(() {
      _filter = groupId == null
          ? _filter.toggleAllGroups()
          : _filter.toggleGroup(groupId, availableGroupIds: _orderedGroupIds);
    });
  }

  void _onToggleAllGroups() {
    if (widget.lockedGroupId != null) return;
    setState(() => _filter = _filter.toggleAllGroups());
  }

  void _onSurfaceSelected(WallpaperSurface surface, bool selected) {
    final next = _filter.toggleSurface(surface);
    if (next == _filter) return;
    setState(() => _filter = next);
    _reloadCounts();
  }

  void _apply() {
    if (!_filter.canApply) return;
    Navigator.maybeOf(context)?.pop(_filter);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final locked = widget.lockedGroupId != null;
    final height = MediaQuery.sizeOf(context).height * .8;
    return SizedBox(
      height: height,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 8),
            child: Text(l10n.wallpaperGroupHistoryShowContent, style: theme.textTheme.titleMedium),
          ),
          if (_loadingCounts) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                if (!locked) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 4),
                    child: Text(l10n.searchAssistWallpaperUsageGroupsTitle, style: theme.textTheme.titleSmall),
                  ),
                  RadioGroup<GroupedWallpaperHistoryGroupMode>(
                    groupValue: _filter.mode,
                    onChanged: _onModeChanged,
                    child: Row(
                      children: [
                        Expanded(
                          child: RadioListTile<GroupedWallpaperHistoryGroupMode>(
                            key: const Key('history-content-mode-single'),
                            value: GroupedWallpaperHistoryGroupMode.single,
                            title: Text(l10n.wallpaperGroupHistorySelectSingle),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        Expanded(
                          child: RadioListTile<GroupedWallpaperHistoryGroupMode>(
                            key: const Key('history-content-mode-multiple'),
                            value: GroupedWallpaperHistoryGroupMode.multiple,
                            title: Text(l10n.wallpaperGroupHistorySelectMultiple),
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(8, 12, 8, 4),
                    child: Text(l10n.searchAssistWallpaperUsageGroupsTitle, style: theme.textTheme.titleSmall),
                  ),
                if (_filter.mode == GroupedWallpaperHistoryGroupMode.single)
                  RadioGroup<String?>(
                    groupValue: _filter.isAllGroups ? null : (_filter.groupIds!.isNotEmpty ? _filter.groupIds!.first : null),
                    onChanged: _onGroupChanged,
                    child: Column(children: _buildGroupTiles(context)),
                  )
                else
                  ..._buildGroupTiles(context),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(8, 16, 8, 4),
                  child: Text(l10n.searchAssistWallpaperUsageSurfacesTitle, style: theme.textTheme.titleSmall),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        key: const Key('history-content-surface-home'),
                        label: Text(l10n.wallpaperUsageFilterHome),
                        selected: _filter.surfaces.contains(WallpaperSurface.home),
                        onSelected: (selected) => _onSurfaceSelected(WallpaperSurface.home, selected),
                      ),
                      FilterChip(
                        key: const Key('history-content-surface-lock'),
                        label: Text(l10n.wallpaperUsageFilterLock),
                        selected: _filter.surfaces.contains(WallpaperSurface.lock),
                        onSelected: (selected) => _onSurfaceSelected(WallpaperSurface.lock, selected),
                      ),
                    ],
                  ),
                ),
                if (!_filter.hasGroupSelection)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
                    child: Text(
                      l10n.wallpaperGroupHistorySelectGroupHint,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                key: const Key('history-content-apply'),
                onPressed: _filter.canApply ? _apply : null,
                child: Text(l10n.applyButtonLabel),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildGroupTiles(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final lockedGroupId = widget.lockedGroupId;
    final locked = lockedGroupId != null;
    final countStyle = theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    final groups = widget.groups;
    final hasLockedRow = groups.any((group) => group.id == lockedGroupId);
    Widget countText(int count) => Text(l10n.wallpaperGroupHistoryCount(count), style: countStyle);
    Widget titleText(String title) => Text(title, maxLines: 1, overflow: TextOverflow.ellipsis);

    final multi = _filter.mode == GroupedWallpaperHistoryGroupMode.multiple;
    final tiles = <Widget>[];
    if (multi) {
      tiles.add(
        CheckboxListTile(
          key: const Key('history-content-all-groups'),
          value: _filter.isAllGroups,
          onChanged: locked ? null : (_) => _onToggleAllGroups(),
          title: titleText(l10n.wallpaperUsageFilterAllGroups),
          secondary: countText(_allCount),
          controlAffinity: ListTileControlAffinity.leading,
        ),
      );
    } else {
      tiles.add(
        RadioListTile<String?>(
          key: const Key('history-content-all-groups'),
          value: null,
          enabled: !locked,
          title: titleText(l10n.wallpaperUsageFilterAllGroups),
          secondary: countText(_allCount),
          controlAffinity: ListTileControlAffinity.leading,
        ),
      );
    }
    for (final group in groups) {
      final enabled = !locked || group.id == lockedGroupId;
      final count = countText(_groupCounts[group.id] ?? 0);
      if (multi) {
        tiles.add(
          CheckboxListTile(
            key: ValueKey('history-content-group-${group.id}'),
            value: _filter.groupIds?.contains(group.id) ?? false,
            onChanged: enabled ? (_) => _onGroupChanged(group.id) : null,
            title: titleText(wallpaperGroupName(context, group)),
            secondary: count,
            controlAffinity: ListTileControlAffinity.leading,
          ),
        );
      } else {
        tiles.add(
          RadioListTile<String?>(
            key: ValueKey('history-content-group-${group.id}'),
            value: group.id,
            enabled: enabled,
            title: titleText(wallpaperGroupName(context, group)),
            secondary: count,
            controlAffinity: ListTileControlAffinity.leading,
          ),
        );
      }
    }
    if (locked && !hasLockedRow) {
      tiles.add(
        RadioListTile<String?>(
          key: const Key('history-content-locked-group'),
          value: lockedGroupId,
          enabled: false,
          title: titleText(l10n.wallpaperGroupHistoryLockedGroup),
          secondary: countText(_groupCounts[lockedGroupId] ?? 0),
          controlAffinity: ListTileControlAffinity.leading,
        ),
      );
    }
    return tiles;
  }
}
