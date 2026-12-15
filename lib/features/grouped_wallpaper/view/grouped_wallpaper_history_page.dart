import 'dart:async';

import 'package:aves/features/batch_ops/view/batch_share_runner.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/grouped_wallpaper_history_store.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_entry.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_filter.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_limit.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_set_wallpaper.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_labels.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/grouped_wallpaper_history_content_sheet.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/grouped_wallpaper_history_limit_dialog.dart';
import 'package:aves/features/wallpaper_lock/services/wallpaper_lock_service.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/format.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/common/thumbnail/image.dart';
import 'package:aves/widgets/viewer/entry_viewer_page.dart';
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

typedef _HistoryItem = ({GroupedWallpaperHistoryEntry row, AvesEntry entry});

class _GroupedWallpaperHistoryPageState extends State<GroupedWallpaperHistoryPage> {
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
    unawaited(_load());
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
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to load the wallpaper history', error, stack);
      if (!mounted) return;
      setState(() => _loaded = true);
    }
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
    return AvesScaffold(
      appBar: AppBar(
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
      ),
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
    );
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
    return ListTile(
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
      onTap: () => unawaited(_openEntry(entry)),
      trailing: PopupMenuButton<_HistoryItemAction>(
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
        await runGroupedWallpaperShare(context, item.entry);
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
