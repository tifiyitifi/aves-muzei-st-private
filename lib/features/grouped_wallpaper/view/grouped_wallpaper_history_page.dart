import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/batch_ops/view/batch_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_share_runner.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/grouped_wallpaper_history_store.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_entry.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_filter.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_limit.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_selection.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_set_wallpaper.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_labels.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/grouped_wallpaper_history_content_sheet.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/grouped_wallpaper_history_limit_dialog.dart';
import 'package:aves/features/selection_xor/selection_xor.dart';
import 'package:aves/features/visible_range/view/visible_range_temporary_sheet.dart';
import 'package:aves/features/wallpaper_lock/services/wallpaper_lock_service.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/selection.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/format.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/behaviour/pop/scope.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/common/thumbnail/image.dart';
import 'package:aves/widgets/dialogs/pick_dialogs/album_pick_page.dart';
import 'package:aves/widgets/filter_grids/common/enums.dart';
import 'package:aves/widgets/viewer/entry_viewer_page.dart';
import 'package:aves_model/aves_model.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// The photos the grouped wallpaper has shown, newest first.
///
/// It reads the history table directly instead of going through the engine: the
/// rows outlive a stopped wallpaper, and the page must work while the service is
/// not running. Rows whose photo left the library are skipped, so a deleted photo
/// does not leave an empty tile behind.
class GroupedWallpaperHistoryPage extends StatefulWidget {
  static const routeName = '/grouped_wallpaper/history';

  /// The group whose records are shown, or null to resolve it at load time.
  ///
  /// A group page passes its selected group and the viewer passes the playing
  /// one. The notification's button and a cold start have no group at all, so a
  /// null value falls back to the group playing in `state.json`.
  final String? groupId;

  const new({super.key, this.groupId});

  @override
  State<GroupedWallpaperHistoryPage> createState() => _GroupedWallpaperHistoryPageState();
}

enum _HistoryAction {
  showContent,
  limit,
  clear,
  toggleClearConfirm,
}

enum _HistoryItemAction {
  setWallpaper,
  openViewer,
  share,
  shareCopy,
}

/// What the multi-select bar offers on a set of records.
enum _HistorySelectionAction {
  selectAll,
  invertSelection,
  selectNone,
  batchProcess,
  share,
  shareCopy,
  move,
  copy,
  showInCollection,
  copyInfo,
  openViewer,
  setWallpaper,
  deleteRecords,
}

typedef _HistoryItem = ({GroupedWallpaperHistoryEntry row, AvesEntry entry});

class _GroupedWallpaperHistoryPageState extends State<GroupedWallpaperHistoryPage> {
  /// Record-level selection following the app-wide XOR-range rule.
  ///
  /// The key is the record's stable key, not the row instance: a reload hands
  /// back new entries for the same rows.
  final Selection<_HistoryItem> _selection = Selection(toSelectableItems: null, keyOf: (item) => item.row.key);

  AppDatabase? _db;
  List<_HistoryItem> _items = const [];
  List<WallpaperGroup> _groups = const [];
  GroupedWallpaperHistoryFilter _filter = GroupedWallpaperHistoryFilter(
    groupIds: null,
    surfaces: const {WallpaperSurface.home, WallpaperSurface.lock},
  );
  String? _preferredGroupId;
  int _rowCount = 0;
  int _filteredRowCount = 0;
  int _limit = GroupedWallpaperHistoryLimit.defaultLimit;
  bool _loaded = false;
  bool _scopeResolved = false;
  bool _skipClearConfirm = false;

  @override
  void initState() {
    super.initState();
    _selection.addListener(_onSelectionChanged);
    unawaited(_load());
  }

  @override
  void dispose() {
    _selection
      ..removeListener(_onSelectionChanged)
      ..dispose();
    super.dispose();
  }

  void _onSelectionChanged() {
    if (mounted) setState(() {});
  }

  Future<AppDatabase> _openDb() async => _db ??= await getIt<AppDatabaseProvider>().open();

  Future<void> _load() async {
    try {
      final db = await _openDb();
      final groupStore = WallpaperGroupStore(db);
      final groups = await groupStore.loadGroups();
      await _resolveScope(groups);
      final store = GroupedWallpaperHistoryStore(db);
      final rows = await store.load(groupIds: _filter.groupIds, surfaces: _filter.surfaces);
      // The browsing source never materializes entries in this fork (the paged
      // engine loads rows on demand), so the photos are read straight from the
      // database by id; looking them up in `CollectionSource` returned nothing
      // and left the page permanently empty.
      final entries = await localMediaDb.loadEntriesById({for (final row in rows) row.entryId});
      final byId = {for (final entry in entries) entry.id: entry};
      final limit = await groupStore.readHistoryLimit();
      final skipClearConfirm = await groupStore.readHistoryClearSkipConfirm();
      final totalRowCount = await store.count();
      if (!mounted) return;
      setState(() {
        _groups = groups;
        _items = [
          for (final row in rows)
            if (byId[row.entryId] case final entry?) (row: row, entry: entry),
        ];
        _filteredRowCount = rows.length;
        _rowCount = totalRowCount;
        _limit = limit;
        _skipClearConfirm = skipClearConfirm;
        _loaded = true;
      });
      _pruneSelection();
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to load the wallpaper history', error, stack);
      if (!mounted) return;
      setState(() => _loaded = true);
    }
  }

  /// The selected rows, re-resolved against the list on screen.
  ///
  /// The selection remembers the instances from the moment they were picked,
  /// and a reload replaces them; resolving by key is what keeps an action from
  /// running on a row that no longer exists.
  List<_HistoryItem> get _selectedItems {
    final keys = {for (final item in _selection.selectedItems) item.row.key};
    if (keys.isEmpty) return const [];
    return [
      for (final item in _items)
        if (keys.contains(item.row.key)) item,
    ];
  }

  List<GroupedWallpaperHistoryEntry> get _selectedRecords => [for (final item in _selectedItems) item.row];

  /// The unique photos behind the selected records, for media actions.
  Set<AvesEntry> get _selectedEntries {
    final byId = <int, AvesEntry>{};
    for (final item in _selectedItems) {
      byId[item.entry.id] = item.entry;
    }
    return byId.values.toSet();
  }

  /// Drops selected rows the reloaded list no longer shows.
  ///
  /// An emptied selection leaves selection mode: every action reads a non-empty
  /// set, and an empty set must never fall back to the whole list.
  void _pruneSelection() {
    if (!_selection.isSelecting) return;
    final visible = {for (final item in _items) item.row.key};
    final stale = staleHistorySelection([for (final item in _selection.selectedItems) item.row.key], visible);
    if (stale.isNotEmpty) {
      _selection.removeFromSelection(_selection.selectedItems.where((item) => stale.contains(item.row.key)).toList(growable: false));
    }
    if (_selection.selectedItemCount == 0) _selection.browse();
  }

  /// Toggles one row, leaving selection mode when it was the last one.
  void _toggleRow(_HistoryItem item) {
    _selection.toggleSelection(item);
    if (_selection.selectedItemCount == 0) _selection.browse();
  }

  /// Flips the range from the anchor to [item], leaving selection when empty.
  void _rangeTo(_HistoryItem item) {
    _selection.rangeXorTo(_items, item);
    if (_selection.selectedItemCount == 0) _selection.browse();
  }

  void _invertSelection() {
    final selected = {for (final item in _selection.selectedItems) item.row.key};
    final toUnselect = [for (final item in _selection.selectedItems) item];
    final toSelect = [
      for (final item in _items)
        if (!selected.contains(item.row.key)) item,
    ];
    _selection.removeFromSelection(toUnselect);
    _selection.addToSelection(toSelect);
    if (_selection.selectedItemCount == 0) _selection.browse();
  }

  Future<void> _onSelectionAction(_HistorySelectionAction action) async {
    final items = _selectedItems;
    switch (action) {
      case _HistorySelectionAction.selectAll:
        _selection.addToSelection(_items);
      case _HistorySelectionAction.invertSelection:
        _invertSelection();
      case _HistorySelectionAction.selectNone:
        _selection.browse();
      case _HistorySelectionAction.batchProcess:
        await _batchProcessSelection();
      case _HistorySelectionAction.share:
        if (items.isNotEmpty) await appService.shareEntries(_selectedEntries);
      case _HistorySelectionAction.shareCopy:
        await _shareCopySelection();
      case _HistorySelectionAction.move:
        await _placeSelection(copy: false);
      case _HistorySelectionAction.copy:
        await _placeSelection(copy: true);
      case _HistorySelectionAction.showInCollection:
        await _showSelectionInCollection();
      case _HistorySelectionAction.copyInfo:
        await _copySelectionInfo();
      case _HistorySelectionAction.openViewer:
        if (items.length == 1) await _openEntry(items.single.entry);
      case _HistorySelectionAction.setWallpaper:
        await _setSelectionAsWallpaper();
      case _HistorySelectionAction.deleteRecords:
        await _deleteSelectionRecords();
    }
  }

  Future<void> _batchProcessSelection() async {
    final entries = _selectedEntries;
    if (entries.isEmpty) return;
    await startBatch(context, entries);
    if (!mounted) return;
    _selection.browse();
    await _load();
  }

  Future<void> _shareCopySelection() async {
    final entries = _selectedEntries;
    if (entries.isEmpty) return;
    await runGroupedWallpaperShare(context, entries);
    if (!mounted) return;
    _selection.browse();
    await _load();
  }

  /// Moves or copies the selected photos through the batch pipeline.
  ///
  /// The destination is picked first, then the same runner the batch editor
  /// uses applies the album output, so permissions, progress and result
  /// reporting are not re-implemented here.
  Future<void> _placeSelection({required bool copy}) async {
    final entries = _selectedEntries;
    if (entries.isEmpty) return;
    final album = await pickAlbum(
      context: context,
      moveType: copy ? MoveType.copy : MoveType.move,
      chipTypes: {AlbumChipType.stored},
      initialGroup: null,
    );
    if (album is! StoredAlbumFilter || !mounted) return;
    final sink = await batchSinkService.resolve(BatchSink.resultsId);
    if (!mounted) return;
    await runBatchSelection(
      context,
      entries,
      sink: sink,
      actions: [copy ? BatchActions.outputAlbumCopy(album.album) : BatchActions.outputAlbumMove(album.album)],
    );
    if (!mounted) return;
    _selection.browse();
    await _load();
  }

  Future<void> _showSelectionInCollection() async {
    final entryIds = historyPhotoIds(_selectedRecords);
    if (entryIds.isEmpty) return;
    await showTemporaryVisibleSheet(context, entryIds: entryIds);
  }

  Future<void> _copySelectionInfo() async {
    final items = _selectedItems;
    if (items.isEmpty) return;
    final l10n = context.l10n;
    final lines = [
      for (final item in items)
        [
          item.entry.bestTitle ?? item.entry.uri,
          wallpaperGroupNameOf(context, name: item.row.groupName, number: item.row.groupNumber),
          item.row.surface.isLock ? l10n.wallpaperUsageFilterLock : l10n.wallpaperUsageFilterHome,
          DateTime.fromMillisecondsSinceEpoch(item.row.usedAt).toIso8601String(),
          item.entry.uri,
        ].join('\t'),
    ];
    final success = await appService.copyToClipboard(label: l10n.wallpaperGroupHistoryCopyInfo, text: lines.join('\n'));
    if (!mounted || !success) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.wallpaperGroupHistoryCopiedInfo(items.length))));
  }

  Future<void> _setSelectionAsWallpaper() async {
    final items = _selectedItems;
    if (items.length != 1) return;
    final item = items.single;
    final surface = await _askWallpaperSurface();
    if (surface == null || !mounted) return;
    final done = await setGroupedWallpaperFromEntry(context, item.entry, surface: surface);
    if (!done || !mounted) return;
    await _refreshRecordTime(item);
    if (!mounted) return;
    _selection.browse();
    await _load();
  }

  Future<void> _deleteSelectionRecords() async {
    final records = _selectedRecords;
    if (records.isEmpty) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.wallpaperGroupHistoryDeleteRecordsConfirmTitle),
        content: Text(l10n.wallpaperGroupHistoryDeleteRecordsConfirmBody(records.length)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(MaterialLocalizations.of(context).okButtonLabel)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    var deleted = 0;
    try {
      deleted = await GroupedWallpaperHistoryStore(await _openDb()).deleteRecords(records);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to delete the wallpaper history records', error, stack);
    }
    if (!mounted) return;
    if (deleted > 0) {
      // The navigation walks are the same history: drop the deleted records
      // there too, or "previous" keeps walking a private copy.
      try {
        await wallpaperEngineLink.pruneHistory([for (final record in records) record.key]);
      } catch (error, stack) {
        groupedWallpaperLog.w('failed to prune the wallpaper history walk', error, stack);
      }
    }
    if (!mounted) return;
    _selection.browse();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.wallpaperGroupHistoryDeleteRecordsDone(deleted))));
  }

  /// Picks the group the page starts on, once: the current group on both
  /// screens, or every group when there is no valid current group.
  ///
  /// The group switch lock wins over the caller and keeps the locked group id
  /// even if that group was deleted, so the page cannot fall back to other
  /// groups' history while the switch is locked. Group 0 and unknown ids are not
  /// real groups, so they resolve to every group.
  Future<void> _resolveScope(List<WallpaperGroup> groups) async {
    if (_scopeResolved) return;
    _scopeResolved = true;
    final available = [for (final group in groups) group.id];
    if (wallpaperLockService.groupSwitchLocked) {
      final lockedId = wallpaperLockService.groupSwitchLockedGroupId;
      if (lockedId != null) {
        _preferredGroupId = lockedId;
        _filter = GroupedWallpaperHistoryFilter.initial(
          currentGroupId: lockedId,
          availableGroupIds: [...available, lockedId],
        );
        return;
      }
    }
    final candidate = widget.groupId ?? (await wallpaperEngineLink.readState())?.groupId;
    final currentGroupId = candidate != null && candidate != wallpaperGroupNoneId && available.contains(candidate) ? candidate : null;
    _preferredGroupId = currentGroupId;
    _filter = GroupedWallpaperHistoryFilter.initial(
      currentGroupId: currentGroupId,
      availableGroupIds: available,
    );
  }

  Future<void> _onAction(_HistoryAction action) async {
    switch (action) {
      case _HistoryAction.showContent:
        await _showContent();
      case _HistoryAction.limit:
        await _editLimit();
      case _HistoryAction.clear:
        await _clear();
      case _HistoryAction.toggleClearConfirm:
        await _toggleClearConfirm();
    }
  }

  Future<void> _clear() async {
    try {
      final db = await _openDb();
      if (!_skipClearConfirm) {
        final result = await showDialog<({bool confirmed, bool skipNext})>(
          context: context,
          builder: (_) => _ClearHistoryDialog(skipConfirm: _skipClearConfirm),
        );
        if (result == null || !result.confirmed || !mounted) return;
        await WallpaperGroupStore(db).writeHistoryClearSkipConfirm(result.skipNext);
      }
      // Clearing is all-or-nothing: the page is scoped to one group, but a
      // "clear" that left the other groups' records behind would surprise the
      // user, and the confirmation says so.
      await GroupedWallpaperHistoryStore(db).clear();
      // The rewind stack is the same history as far as "previous" is concerned:
      // with no records left, the button must not keep walking a private copy.
      await wallpaperEngineLink.clearRewind();
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to clear the wallpaper history', error, stack);
    }
    if (!mounted) return;
    await _load();
  }

  /// Turns the confirmation before clearing back on or off.
  ///
  /// Once the confirmation is skipped the dialog cannot offer the checkbox any
  /// more, so this menu entry is the only way to turn it back on.
  Future<void> _toggleClearConfirm() async {
    final value = !_skipClearConfirm;
    try {
      await WallpaperGroupStore(await _openDb()).writeHistoryClearSkipConfirm(value);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to write the wallpaper history confirmation', error, stack);
      return;
    }
    if (!mounted) return;
    setState(() => _skipClearConfirm = value);
  }

  Future<void> _showContent() async {
    // The scope decides which rows exist: a selection made in the old scope
    // would silently point at rows the new one no longer lists.
    if (_selection.isSelecting) _selection.browse();
    final lockedGroupId = wallpaperLockService.groupSwitchLocked ? wallpaperLockService.groupSwitchLockedGroupId : null;
    final filter = await showGroupedWallpaperHistoryContentSheet(
      context,
      initial: _filter,
      groups: _groups,
      lockedGroupId: lockedGroupId,
      preferredGroupId: _preferredGroupId,
      loadCounts: (surfaces) async {
        final store = GroupedWallpaperHistoryStore(await _openDb());
        return (
          all: await store.count(surfaces: surfaces),
          byGroup: await store.countsByGroup(surfaces: surfaces),
        );
      },
    );
    if (filter == null || !mounted) return;
    setState(() => _filter = filter);
    await _load();
  }

  Future<void> _editLimit() async {
    final value = await showGroupedWallpaperHistoryLimitDialog(context, limit: _limit);
    if (value == null || !mounted) return;
    try {
      // The store is the source of truth; the engine call only carries the new
      // value into `state.json` so the notification greys "previous" at once.
      await WallpaperGroupStore(await _openDb()).writeHistoryLimit(value);
      await wallpaperEngineLink.setHistoryLimit(value);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to write the wallpaper history limit', error, stack);
    }
    if (!mounted) return;
    setState(() => _limit = value);
  }

  Future<void> _openEntry(AvesEntry entry) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: EntryViewerPage.routeName),
        builder: (_) => EntryViewerPage(initialEntry: entry),
      ),
    );
  }

  String _filterLabel(BuildContext context) {
    final l10n = context.l10n;
    final ids = _filter.groupIds;
    final String groupsLabel;
    if (ids == null) {
      groupsLabel = l10n.wallpaperUsageFilterAllGroups;
    } else if (ids.length == 1) {
      final id = ids.first;
      final group = _groups.firstWhereOrNull((group) => group.id == id);
      if (group != null) {
        groupsLabel = wallpaperGroupName(context, group);
      } else if (wallpaperLockService.groupSwitchLocked && wallpaperLockService.groupSwitchLockedGroupId == id) {
        groupsLabel = l10n.wallpaperGroupHistoryLockedGroup;
      } else {
        groupsLabel = l10n.wallpaperUsageFilterGroupCount(1);
      }
    } else {
      groupsLabel = l10n.wallpaperUsageFilterGroupCount(ids.length);
    }
    final String surfacesLabel;
    if (_filter.showsSurfaceBadge) {
      surfacesLabel = l10n.wallpaperUsageFilterBothSurfaces;
    } else if (_filter.surfaces.contains(WallpaperSurface.lock)) {
      surfacesLabel = l10n.wallpaperUsageFilterLock;
    } else {
      surfacesLabel = l10n.wallpaperUsageFilterHome;
    }
    return l10n.wallpaperUsageFilterLabel(groupsLabel, surfacesLabel);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final filterLabel = _filterLabel(context);
    final filterNarrows = !_filter.isAllGroups || !_filter.showsSurfaceBadge;
    final emptyMessage = _limit <= 0
        ? l10n.wallpaperGroupHistoryEmptyDisabled
        : _filteredRowCount == 0 && _rowCount > 0 && filterNarrows
        ? l10n.wallpaperGroupHistoryEmptyFiltered
        : l10n.wallpaperGroupHistoryEmpty;
    return AvesPopScope(
      handlers: [
        APopHandler(
          canPop: (context) => !_selection.isSelecting,
          onPopBlocked: (context) => _selection.browse(),
        ),
      ],
      child: AvesScaffold(
        appBar: _selection.isSelecting ? _buildSelectionAppBar(context) : _buildBrowseAppBar(context, filterLabel),
        body: !_loaded
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    emptyMessage,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              )
            : ListView.builder(
                itemCount: _items.length,
                itemBuilder: (context, index) => _buildRow(context, _items[index]),
              ),
      ),
    );
  }

  AppBar _buildBrowseAppBar(BuildContext context, String filterLabel) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.wallpaperGroupHistoryTitle),
          Text(
            filterLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
      actions: [
        PopupMenuButton<_HistoryAction>(
          icon: const Icon(AIcons.more),
          tooltip: MaterialLocalizations.of(context).showMenuTooltip,
          onSelected: (action) => unawaited(_onAction(action)),
          itemBuilder: (context) => [
            PopupMenuItem(
              value: _HistoryAction.showContent,
              child: _menuRow(AIcons.visibleRangeActive, l10n.wallpaperGroupHistoryShowContent, subtitle: filterLabel),
            ),
            PopupMenuItem(
              value: _HistoryAction.limit,
              child: _menuRow(AIcons.edit, '${l10n.wallpaperGroupHistoryLimit} ($_limit)'),
            ),
            const PopupMenuDivider(),
            PopupMenuItem(
              value: _HistoryAction.clear,
              enabled: _rowCount > 0,
              child: _menuRow(AIcons.delete, l10n.wallpaperGroupHistoryClear),
            ),
            CheckedPopupMenuItem(
              value: _HistoryAction.toggleClearConfirm,
              checked: !_skipClearConfirm,
              child: _menuRow(null, l10n.wallpaperGroupHistoryClearConfirmToggle),
            ),
          ],
        ),
      ],
    );
  }

  AppBar _buildSelectionAppBar(BuildContext context) {
    final l10n = context.l10n;
    final records = _selectedRecords.length;
    final photos = historyPhotoIds(_selectedRecords).length;
    return AppBar(
      leading: IconButton(icon: const Icon(Icons.close), onPressed: _selection.browse),
      title: Text(l10n.wallpaperGroupHistorySelectionTitle(records, photos, records == photos ? 'same' : 'distinct')),
      actions: [
        PopupMenuButton<_HistorySelectionAction>(
          icon: const Icon(AIcons.more),
          tooltip: MaterialLocalizations.of(context).showMenuTooltip,
          onSelected: (action) => unawaited(_onSelectionAction(action)),
          itemBuilder: _selectionMenuItems,
        ),
      ],
    );
  }

  List<PopupMenuEntry<_HistorySelectionAction>> _selectionMenuItems(BuildContext context) {
    final l10n = context.l10n;
    final items = _selectedItems;
    final single = items.length == 1;
    final allSelected = _items.isNotEmpty && _selection.selectedItemCount >= _items.length;
    return [
      PopupMenuItem(
        value: _HistorySelectionAction.selectAll,
        enabled: _items.isNotEmpty && !allSelected,
        child: _menuRow(AIcons.select, l10n.menuActionSelectAll),
      ),
      PopupMenuItem(
        value: _HistorySelectionAction.invertSelection,
        enabled: _items.isNotEmpty,
        child: _menuRow(AIcons.reverse, l10n.wallpaperGroupHistoryInvertSelection),
      ),
      PopupMenuItem(
        value: _HistorySelectionAction.selectNone,
        child: _menuRow(AIcons.unselected, l10n.menuActionSelectNone),
      ),
      const PopupMenuDivider(),
      PopupMenuItem(
        value: _HistorySelectionAction.batchProcess,
        enabled: items.isNotEmpty,
        child: _menuRow(AIcons.convert, l10n.entryActionBatchProcess),
      ),
      PopupMenuItem(
        value: _HistorySelectionAction.share,
        enabled: items.isNotEmpty,
        child: _menuRow(AIcons.share, l10n.entryActionShare),
      ),
      PopupMenuItem(
        value: _HistorySelectionAction.shareCopy,
        enabled: items.isNotEmpty,
        child: _menuRow(AIcons.copy, l10n.groupedWallpaperViewShareCopy),
      ),
      PopupMenuItem(
        value: _HistorySelectionAction.move,
        enabled: items.isNotEmpty,
        child: _menuRow(AIcons.move, l10n.collectionActionMove),
      ),
      PopupMenuItem(
        value: _HistorySelectionAction.copy,
        enabled: items.isNotEmpty,
        child: _menuRow(AIcons.copy, l10n.collectionActionCopy),
      ),
      PopupMenuItem(
        value: _HistorySelectionAction.showInCollection,
        enabled: items.isNotEmpty,
        child: _menuRow(AIcons.visibleRangeActive, l10n.wallpaperGroupHistoryShowInCollection),
      ),
      PopupMenuItem(
        value: _HistorySelectionAction.copyInfo,
        enabled: items.isNotEmpty,
        child: _menuRow(AIcons.clipboard, l10n.wallpaperGroupHistoryCopyInfo),
      ),
      const PopupMenuDivider(),
      PopupMenuItem(
        value: _HistorySelectionAction.openViewer,
        enabled: single,
        child: _menuRow(AIcons.image, l10n.groupedWallpaperViewOpenInViewer),
      ),
      PopupMenuItem(
        value: _HistorySelectionAction.setWallpaper,
        enabled: single && canSetGroupedWallpaper(items.single.entry),
        child: _menuRow(AIcons.wallpaper, l10n.groupedWallpaperHistorySetCurrent),
      ),
      PopupMenuItem(
        value: _HistorySelectionAction.deleteRecords,
        enabled: items.isNotEmpty,
        child: _menuRow(AIcons.delete, l10n.wallpaperGroupHistoryDeleteRecords),
      ),
    ];
  }

  Widget _buildRow(BuildContext context, _HistoryItem item) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final row = item.row;
    final entry = item.entry;
    const extent = 56.0;
    final borderRadius = BorderRadius.circular(6);
    final groupName = wallpaperGroupNameOf(context, name: row.groupName, number: row.groupNumber);
    final usedAt = formatDateTime(DateTime.fromMillisecondsSinceEpoch(row.usedAt), settings.avesLocale, MediaQuery.alwaysUse24HourFormatOf(context));
    final surfaceLabel = row.surface.isLock ? l10n.wallpaperUsageFilterLock : l10n.wallpaperUsageFilterHome;
    final selected = _selection.isSelected([item]);
    return ListTile(
      selected: selected,
      leading: ClipRRect(
        borderRadius: borderRadius,
        child: SizedBox(
          width: extent,
          height: extent,
          child: ThumbnailImage(
            entry: entry,
            extent: extent,
            devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
          ),
        ),
      ),
      title: Text(entry.bestTitle ?? entry.uri, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Row(
        children: [
          if (_filter.showsSurfaceBadge) ...[
            DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                child: Text(
                  surfaceLabel,
                  style: theme.textTheme.labelSmall?.copyWith(color: colorScheme.onSecondaryContainer),
                ),
              ),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(l10n.wallpaperGroupHistoryEntrySubtitle(groupName, usedAt), maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
      onTap: () => _selection.isSelecting ? _toggleRow(item) : unawaited(_openEntry(entry)),
      onLongPress: () => _rangeTo(item),
      trailing: _selection.isSelecting
          ? Checkbox(value: selected, onChanged: (_) => _toggleRow(item))
          : PopupMenuButton<_HistoryItemAction>(
              key: const Key('history-item-menu'),
              icon: const Icon(AIcons.more),
              tooltip: MaterialLocalizations.of(context).showMenuTooltip,
              onSelected: (action) => unawaited(_onItemAction(item, action)),
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _HistoryItemAction.setWallpaper,
                  enabled: canSetGroupedWallpaper(entry),
                  child: _menuRow(AIcons.wallpaper, l10n.groupedWallpaperHistorySetCurrent),
                ),
                PopupMenuItem(
                  value: _HistoryItemAction.openViewer,
                  child: _menuRow(AIcons.image, l10n.groupedWallpaperViewOpenInViewer),
                ),
                PopupMenuItem(
                  value: _HistoryItemAction.share,
                  child: _menuRow(AIcons.share, l10n.groupedWallpaperViewShare),
                ),
                PopupMenuItem(
                  value: _HistoryItemAction.shareCopy,
                  child: _menuRow(AIcons.copy, l10n.groupedWallpaperViewShareCopy),
                ),
              ],
            ),
    );
  }

  Future<void> _onItemAction(_HistoryItem item, _HistoryItemAction action) async {
    switch (action) {
      case _HistoryItemAction.openViewer:
        await _openEntry(item.entry);
      case _HistoryItemAction.share:
        await appService.shareEntries({item.entry});
      case _HistoryItemAction.shareCopy:
        await runGroupedWallpaperShare(context, {item.entry});
      case _HistoryItemAction.setWallpaper:
        final surface = await _askWallpaperSurface();
        if (surface == null || !mounted) return;
        final done = await setGroupedWallpaperFromEntry(context, item.entry, surface: surface);
        if (!done || !mounted) return;
        await _refreshRecordTime(item);
        await _load();
    }
  }

  /// Asks which surface to set when the playing group has a separate lock range.
  ///
  /// A group whose lock screen draws the home range has no second wallpaper to
  /// choose, so the action goes straight to the home surface.
  Future<WallpaperSurface?> _askWallpaperSurface() async {
    final group = wallpaperGroupController.current;
    if (group.isNone) return null;
    if (!group.separateLockRange) return WallpaperSurface.home;
    final l10n = context.l10n;
    return showDialog<WallpaperSurface>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.groupedWallpaperSetTargetTitle),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, WallpaperSurface.home),
            child: _menuRow(AIcons.wallpaper, l10n.groupedWallpaperSetTargetHome),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, WallpaperSurface.lock),
            child: _menuRow(AIcons.locked, l10n.groupedWallpaperSetTargetLock),
          ),
        ],
      ),
    );
  }

  /// Moves the tapped row to the front of the usage history.
  Future<void> _refreshRecordTime(_HistoryItem item) async {
    final db = await _openDb();
    await GroupedWallpaperHistoryStore(db).record(
      entryId: item.entry.id,
      groupId: item.row.groupId,
      groupName: item.row.groupName,
      groupNumber: item.row.groupNumber,
      usedAt: DateTime.now().millisecondsSinceEpoch,
      limit: _limit,
      surface: item.row.surface,
    );
  }

  Widget _menuRow(IconData? icon, String text, {String? subtitle}) => Row(
    children: [
      if (icon != null) ...[
        Icon(icon, size: 20),
        const SizedBox(width: 12),
      ],
      Flexible(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text, overflow: TextOverflow.ellipsis),
            if (subtitle != null) Text(subtitle, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    ],
  );
}

/// Confirms clearing every group's history, with a "do not ask again" box.
///
/// The checkbox starts at the stored value, so a user who turned it off can turn
/// it back on here while the dialog still appears; the menu entry covers the
/// case where it no longer does.
class _ClearHistoryDialog extends StatefulWidget {
  final bool skipConfirm;

  const new({required this.skipConfirm});

  @override
  State<_ClearHistoryDialog> createState() => _ClearHistoryDialogState();
}

class _ClearHistoryDialogState extends State<_ClearHistoryDialog> {
  late bool _skip = widget.skipConfirm;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.wallpaperGroupHistoryClearConfirm),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _skip,
            onChanged: (value) => setState(() => _skip = value ?? false),
            title: Text(l10n.wallpaperGroupHistoryClearDontAsk),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        TextButton(
          onPressed: () => Navigator.pop(context, (confirmed: true, skipNext: _skip)),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    );
  }
}
