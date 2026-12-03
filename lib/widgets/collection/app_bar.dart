import 'dart:async';
import 'dart:math';

import 'package:aves/app_mode.dart';
import 'package:aves/features/collection_paging/engine/collection_paging_prefs.dart';
import 'package:aves/features/collection_paging/engine/library_phase.dart';
import 'package:aves/features/collection_paging/lens/paged_import_status.dart';
import 'package:aves/features/collection_paging/view/browse_only_notice_bar.dart';
import 'package:aves/features/collection_paging/view/clear_filter_button.dart';
import 'package:aves/features/collection_paging/view/collection_select_all.dart';
import 'package:aves/features/collection_paging/view/filter_policy_scope.dart';
import 'package:aves/features/visible_range/model/visible_range_pin.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/features/visible_range/view/visible_range_membership_sheet.dart';
import 'package:aves/features/visible_range/view/visible_range_pin_sheet.dart';
import 'package:aves/features/visible_range/view/visible_range_temporary_sheet.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/container/dynamic_album.dart';
import 'package:aves/model/filters/container/set_and.dart';
import 'package:aves/model/filters/trash.dart';
import 'package:aves/model/query.dart';
import 'package:aves/model/selection.dart';
import 'package:aves/model/settings/enums/accessibility_animations.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/theme/durations.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/view/view.dart';
import 'package:aves/widgets/aves_app.dart';
import 'package:aves/widgets/collection/entry_set_action_delegate.dart';
import 'package:aves/widgets/collection/filter_bar.dart';
import 'package:aves/widgets/collection/layout_bar.dart';
import 'package:aves/widgets/collection/query_bar.dart';
import 'package:aves/widgets/common/action_controls/quick_choosers/move_button.dart';
import 'package:aves/widgets/common/action_controls/quick_choosers/rate_button.dart';
import 'package:aves/widgets/common/action_controls/quick_choosers/tag_button.dart';
import 'package:aves/widgets/common/action_controls/togglers/favourite.dart';
import 'package:aves/widgets/common/action_controls/togglers/layout_bar.dart';
import 'package:aves/widgets/common/action_controls/togglers/title_search.dart';
import 'package:aves/widgets/common/bars/app_bar.dart';
import 'package:aves/widgets/common/bars/app_bar_subtitle.dart';
import 'package:aves/widgets/common/bars/app_bar_title.dart';
import 'package:aves/widgets/common/basic/popup/container.dart';
import 'package:aves/widgets/common/basic/popup/expansion_panel.dart';
import 'package:aves/widgets/common/basic/popup/menu_row.dart';
import 'package:aves/widgets/common/basic/text/fading_line.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/common/identity/buttons/captioned_button.dart';
import 'package:aves/widgets/common/tile_extent_controller.dart';
import 'package:aves/widgets/dialogs/aves_dialog.dart';
import 'package:aves/widgets/dialogs/change_layout_dialog.dart';
import 'package:aves/widgets/search/collection_search_page_route.dart';
import 'package:aves/widgets/viewer/controls/notifications.dart';
import 'package:aves_model/aves_model.dart';
import 'package:collection/collection.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// The collection app bar's own overflow values; chip-set actions are
/// [EntrySetAction], so the popup is typed `Object`.
enum _CollectionAppBarAction { pinToVisibleRange, temporaryVisible, addToCollection, removeFromCollection }

class const CollectionAppBar({
  super.key,
  required final ValueNotifier<double> appBarHeightNotifier,
  required final ScrollController scrollController,
  required final CollectionLens collection,
}) extends StatefulWidget {
  static const layoutOptions = <TileLayout>[
    .mosaic,
    .grid,
    .list,
    .calendar,
  ];

  static const sortOptions = <SortFactor>[
    .date,
    .albumItemName,
    .path,
    .size,
    .rating,
    .duration,
    .random,
  ];

  /// Sort choices for [filters]: the bin adds deletion time, which only makes
  /// sense for trashed rows.
  static List<SortFactor> sortOptionsFor(Set<CollectionFilter> filters) {
    if (!filters.any((filter) => filter is TrashFilter)) return sortOptions;
    return const [.trashDate, ...sortOptions];
  }

  static const sectionOptions = <EntrySectionFactor>[
    .album,
    .month,
    .day,
    .none,
  ];

  @override
  State<CollectionAppBar> createState() => _CollectionAppBarState();
}

class _CollectionAppBarState extends State<CollectionAppBar> with RouteAware, SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final Set<StreamSubscription> _subscriptions = {};
  final EntrySetActionDelegate _actionDelegate = EntrySetActionDelegate();
  late AnimationController _browseToSelectAnimation;
  final ValueNotifier<bool> _isSelectingNotifier = ValueNotifier(false);
  final ValueNotifier<String?> _actionPopupExpandedNotifier = ValueNotifier(null);
  final FocusNode _queryBarFocusNode = FocusNode();
  late final Listenable _queryFocusRequestNotifier;
  double _statusBarHeight = 0;

  CollectionLens get collection => widget.collection;

  bool get isTrash => collection.filters.contains(TrashFilter.instance);

  CollectionSource get source => collection.source;

  bool get showFilterBar => _visibleFilters(context).isNotEmpty;

  /// The filters the bar draws: everything the view carries except the ones its
  /// [FilterPolicyScope] keeps out of the user's sight.
  ///
  /// Read without registering a dependency: the policy is fixed for the life of
  /// a view, and this is also called from height updates outside `build`.
  Set<CollectionFilter> _visibleFilters(BuildContext context) {
    final policy = context.getInheritedWidgetOfExactType<FilterPolicyScope>();
    final filters = collection.visibleFilters;
    if (policy == null) return filters;
    return filters.where((filter) => !policy.isHidden(filter)).toSet();
  }

  /// Whether the browse-only strip is part of the app bar right now.
  /// The strip is shown while the first import runs (when the notice setting is
  /// on), and always when it failed: the retry lives in the strip, and a pick
  /// keeps the collection surface (no browse page to carry it), so hiding it
  /// would leave the failure with no way back. The setting only hides the notice
  /// line, not the status and the retry.
  bool get _showBrowseOnlyBar => libraryPhase.hasFailed || (pagedImportStatus.active && collectionPagingPrefs.browseOnlyBar);

  static const _trashSelectionQuickActions = <EntrySetAction>[
    .delete,
    .restore,
  ];

  @override
  void initState() {
    super.initState();
    final query = context.read<Query>();
    _subscriptions.add(query.enabledStream.listen((e) => _updateAppBarHeight()));
    _queryFocusRequestNotifier = query.focusRequestNotifier;
    _queryFocusRequestNotifier.addListener(_onQueryFocusRequest);
    _queryBarFocusNode.addListener(_onQueryBarFocusChanged);
    _browseToSelectAnimation = AnimationController(
      duration: context.read<DurationsData>().iconAnimation,
      vsync: this,
    );
    _isSelectingNotifier.addListener(_onActivityChanged);
    _registerWidget(widget);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _updateStatusBarHeight();
      _onFilterChanged();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) {
      AvesApp.pageRouteObserver.subscribe(this, route);
    }
  }

  @override
  void didUpdateWidget(covariant CollectionAppBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    _unregisterWidget(oldWidget);
    _registerWidget(widget);
  }

  @override
  void dispose() {
    _unregisterWidget(widget);
    _queryBarFocusNode.dispose();
    _queryFocusRequestNotifier.removeListener(_onQueryFocusRequest);
    _queryBarFocusNode.removeListener(_onQueryBarFocusChanged);
    _isSelectingNotifier.dispose();
    _actionPopupExpandedNotifier.dispose();
    _browseToSelectAnimation.dispose();
    _subscriptions
      ..forEach((sub) => sub.cancel())
      ..clear();
    WidgetsBinding.instance.removeObserver(this);
    AvesApp.pageRouteObserver.unsubscribe(this);
    super.dispose();
  }

  void _registerWidget(CollectionAppBar widget) {
    widget.collection.filterChangeNotifier.addListener(_onFilterChanged);
  }

  void _unregisterWidget(CollectionAppBar widget) {
    widget.collection.filterChangeNotifier.removeListener(_onFilterChanged);
  }

  @override
  void didPushNext() {
    // unfocus when navigating away, so that when navigating back,
    // the query bar does not get back focus and bring the keyboard
    _queryBarFocusNode.unfocus();
  }

  @override
  void didChangeMetrics() {
    // when top padding or text scale factor change
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateStatusBarHeight());
  }

  @override
  Widget build(BuildContext context) {
    final appMode = context.watch<ValueNotifier<AppMode>>().value;
    final selection = context.watch<Selection<AvesEntry>>();
    final isSelecting = selection.isSelecting;
    _isSelectingNotifier.value = isSelecting;
    return NotificationListener<ScrollNotification>(
      // cancel notification bubbling so that the draggable scroll bar
      // does not misinterpret filter bar scrolling for collection scrolling
      onNotification: (notification) => true,
      child: ListenableBuilder(
        listenable: collection.filterChangeNotifier,
        builder: (context, child) {
          // A borrowed view can own a constraint it keeps out of sight (the
          // wallpaper picker's photo restriction). Hidden filters are not drawn,
          // and a locked one is never dropped, while every chip the user can see
          // stays removable.
          final policy = context.getInheritedWidgetOfExactType<FilterPolicyScope>();
          final visibleFilters = _visibleFilters(context);
          final canRemoveFilters = appMode != .pickFilteredMediaInternal && appMode != .pickFilterInternal;
          final void Function(CollectionFilter)? onFilterTap = canRemoveFilters
              ? (filter) {
                  if (policy?.isLocked(filter) ?? false) return;
                  collection.removeFilter(filter);
                }
              : null;
          return Selector<Query, bool>(
            selector: (context, query) => query.enabled,
            builder: (context, queryEnabled, child) {
              return Selector<Settings, bool>(
                selector: (context, s) => s.showCollectionLayoutBar,
                builder: (context, layoutBarEnabled, child) {
                  return Selector<Settings, List<EntrySetAction>>(
                    selector: (context, s) => s.collectionBrowsingQuickActions,
                    builder: (context, _, child) {
                      final useTvLayout = settings.useTvLayout;
                      // The mode can start or end while this bar is on screen
                      // (the first import runs behind it), so the bar rebuilds on
                      // both the import status and the setting that shows it.
                      return ListenableBuilder(
                        listenable: Listenable.merge([pagedImportStatus, collectionPagingPrefs, libraryPhase]),
                        builder: (context, child) => AvesAppBar(
                          contentHeight: _getAppBarContentHeight(context),
                          pinned: context.select<Selection<AvesEntry>, bool>((selection) => selection.isSelecting),
                          leading: _buildAppBarLeading(
                            hasDrawer: appMode.canNavigate,
                            isSelecting: isSelecting,
                          ),
                          title: _buildAppBarTitle(isSelecting),
                          actions: (context, maxWidth) => useTvLayout ? [] : _buildActions(context, selection, maxWidth),
                          bottom: Column(
                            children: [
                              if (_showBrowseOnlyBar) BrowseOnlyNoticeBar(showNotice: collectionPagingPrefs.browseOnlyBar),
                              if (useTvLayout)
                                SizedBox(
                                  height: CaptionedButton.getTelevisionButtonHeight(context),
                                  child: ListView(
                                    padding: const EdgeInsets.symmetric(horizontal: 8),
                                    scrollDirection: Axis.horizontal,
                                    children: _buildActions(context, selection, double.infinity),
                                  ),
                                ),
                              if (visibleFilters.isNotEmpty)
                                NotificationListener(
                                  onNotification: (notification) {
                                    if (notification is SelectFilterNotification) {
                                      collection.addFilters({notification.filter});
                                      return true;
                                    } else if (notification is DecomposeFilterNotification) {
                                      final filter = notification.filter;
                                      if (filter is DynamicAlbumFilter) {
                                        final innerFilter = filter.filter;
                                        final newFilters = innerFilter is SetAndFilter ? innerFilter.innerFilters : {innerFilter};
                                        collection.addFilters(newFilters);
                                        collection.removeFilter(filter);
                                        return true;
                                      }
                                    }
                                    return false;
                                  },
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: FilterBar(
                                          filters: visibleFilters,
                                          interactive: true,
                                          onTap: onFilterTap,
                                          onRemove: onFilterTap,
                                        ),
                                      ),
                                      if (canRemoveFilters) ClearFilterButton(collection: collection),
                                    ],
                                  ),
                                ),
                              if (layoutBarEnabled) const LayoutBar(),
                              if (queryEnabled)
                                EntryQueryBar(
                                  queryNotifier: context.select<Query, ValueNotifier<String>>((query) => query.queryNotifier),
                                  focusNode: _queryBarFocusNode,
                                ),
                            ],
                          ),
                          transitionKey: isSelecting,
                        ),
                      );
                    },
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  // `read` context because it can be called outside of Widget `build`
  static bool _showLayoutBar(BuildContext context) => context.read<Settings>().showCollectionLayoutBar;

  // `read` context because it can be called outside of Widget `build`
  static bool _showQueryLine(BuildContext context) => context.read<Query?>()?.enabled ?? false;

  double _getAppBarContentHeight(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    double height = textScaler.scale(kToolbarHeight);
    if (_showBrowseOnlyBar) {
      height += BrowseOnlyNoticeBar.preferredHeight;
    }
    if (settings.useTvLayout) {
      height += CaptionedButton.getTelevisionButtonHeight(context);
    }
    if (showFilterBar) {
      height += FilterBar.preferredHeight;
    }
    if (_showLayoutBar(context)) {
      height += LayoutBar.preferredHeight;
    }
    if (_showQueryLine(context)) {
      height += EntryQueryBar.getPreferredHeight(textScaler);
    }
    return height;
  }

  Widget? _buildAppBarLeading({required bool hasDrawer, required bool isSelecting}) {
    if (settings.useTvLayout) return null;

    if (!hasDrawer) {
      return const CloseButton();
    }

    VoidCallback? onPressed;
    String? tooltip;
    if (isSelecting) {
      onPressed = () => context.read<Selection<AvesEntry>>().browse();
      tooltip = MaterialLocalizations.of(context).backButtonTooltip;
    } else {
      onPressed = Scaffold.of(context).openDrawer;
      tooltip = MaterialLocalizations.of(context).openAppDrawerTooltip;
    }
    return IconButton(
      // key is expected by test driver
      key: const Key('appbar-leading-button'),
      icon: AnimatedIcon(
        icon: AnimatedIcons.menu_arrow,
        progress: _browseToSelectAnimation,
      ),
      onPressed: onPressed,
      tooltip: tooltip,
    );
  }

  Widget _buildAppBarTitle(bool isSelecting) {
    final l10n = context.l10n;
    final appMode = context.watch<ValueNotifier<AppMode>>().value;

    if (isSelecting) {
      // `Selection` may not be available during hero
      return Selector<Selection<AvesEntry>?, int>(
        selector: (context, selection) => selection?.selectedItemCount ?? 0,
        builder: (context, count, child) {
          Widget title = FadingLine(count == 0 ? l10n.collectionSelectPageTitle : l10n.itemCount(count));
          if (appMode == .main) {
            title = SourceStateAwareAppBarTitle(
              title: title,
              source: source,
              collection: collection,
            );
          }
          return title;
        },
      );
    } else {
      String titleText;
      if (appMode.isPickingMedia) {
        titleText = l10n.collectionPickPageTitle;
      } else if (isTrash) {
        titleText = l10n.binPageTitle;
      } else {
        titleText = l10n.collectionPageTitle;
      }
      Widget title = FadingLine(titleText);
      if (appMode == .main) {
        title = SourceStateAwareAppBarTitle(
          title: title,
          source: source,
          collection: collection,
        );
      }
      return InteractiveAppBarTitle(
        onTap: appMode.canNavigate ? _goToSearch : null,
        child: title,
      );
    }
  }

  List<Widget> _buildActions(BuildContext context, Selection<AvesEntry> selection, double maxWidth) {
    final appMode = context.watch<ValueNotifier<AppMode>>().value;
    final isSelecting = selection.isSelecting;
    final selectedItemCount = selection.selectedItemCount;

    bool isVisible(EntrySetAction action) {
      // The trait sheet drives a declared (whole-view) selection: an enumerated
      // one has no place to remember a trait rule.
      if (action == .selectByTrait && !selection.allMarked) return false;
      return _actionDelegate.isVisible(
        action,
        appMode: appMode,
        isSelecting: isSelecting,
        itemCount: collection.entryCount,
        selectedItemCount: selectedItemCount,
        isTrash: isTrash,
      );
    }

    bool canApply(EntrySetAction action) {
      // Browse-only: the action stays where the user expects it, greyed, and
      // the notice strip says why.
      if (BrowseOnlyMode.locks(action)) return false;
      return _actionDelegate.canApply(
        action,
        isSelecting: isSelecting,
        collection: collection,
        selectedItemCount: selectedItemCount,
      );
    }

    return settings.useTvLayout
        ? _buildTelevisionActions(
            context: context,
            appMode: appMode,
            selection: selection,
            isVisible: isVisible,
            canApply: canApply,
          )
        : _buildMobileActions(
            context: context,
            appMode: appMode,
            selection: selection,
            maxWidth: maxWidth,
            isVisible: isVisible,
            canApply: canApply,
          );
  }

  List<Widget> _buildTelevisionActions({
    required BuildContext context,
    required AppMode appMode,
    required Selection<AvesEntry> selection,
    required bool Function(EntrySetAction action) isVisible,
    required bool Function(EntrySetAction action) canApply,
  }) {
    Widget toCaptionedButton(action) {
      final enabled = canApply(action);
      return CaptionedButton(
        iconButtonBuilder: (context, focusNode) => _buildButtonIcon(
          context,
          action,
          enabled: enabled,
          selection: selection,
          focusNode: focusNode,
        ),
        captionText: _buildButtonCaption(context, action, enabled: enabled),
        onPressed: enabled ? () => _onActionSelected(action) : null,
      );
    }

    final fabAction = EntrySetActions.fab.firstWhereOrNull(isVisible);

    final isSelecting = selection.isSelecting;
    final regularActions = [
      ...EntrySetActions.general,
      ...isSelecting ? EntrySetActions.pageSelection : EntrySetActions.pageBrowsing,
    ].nonNulls.where(isVisible).map(toCaptionedButton).toList();

    // The TV rail has no overflow menu, so pinning needs its own captioned
    // button there (same visibility rules as the phone menu entry).
    //
    // The label says "Pin to visible range" and drops "/ wallpaper" on purpose:
    // the destination list already covers the wallpaper groups, and a browsing
    // action should read short. This is a product decision, not a bug; the sheet
    // itself keeps the full title.
    final visibleFilters = _visibleFilters(context);
    final canPin = !isSelecting && appMode == .main && !isTrash && visibleFilters.isNotEmpty;
    final canTemporary = isSelecting && appMode == .main && !isTrash && !selection.allMarked && selection.selectedItems.isNotEmpty;
    final canAddToCollection = canTemporary;
    final currentCollection = visibleRangeController.gallery;
    final canRemoveFromCollection = canTemporary && currentCollection.entrySetFilter != null && !currentCollection.isTemporary;

    return [
      if (fabAction != null) ...[
        toCaptionedButton(fabAction),
        const Align(
          alignment: .topCenter,
          child: SizedBox(
            width: 16,
            height: kMinInteractiveDimension,
            child: Divider(
              thickness: 4,
              radius: BorderRadius.all(Radius.circular(123)),
            ),
          ),
        ),
      ],
      ...regularActions,
      if (canTemporary)
        CaptionedButton(
          iconButtonBuilder: (context, focusNode) => IconButton(
            icon: const Icon(AIcons.visibleRange),
            tooltip: context.l10n.visibleRangeTemporaryAction,
            focusNode: focusNode,
            onPressed: () => unawaited(_onTemporaryVisible(context, selection)),
          ),
          captionText: CaptionedButtonText(text: context.l10n.visibleRangeTemporaryAction, enabled: true),
          onPressed: () => unawaited(_onTemporaryVisible(context, selection)),
        ),
      if (canAddToCollection)
        CaptionedButton(
          iconButtonBuilder: (context, focusNode) => IconButton(
            icon: const Icon(AIcons.add),
            tooltip: context.l10n.visibleRangeCollectionAddAction,
            focusNode: focusNode,
            onPressed: () => unawaited(_onAddToCollection(context, selection)),
          ),
          captionText: CaptionedButtonText(text: context.l10n.visibleRangeCollectionAddAction, enabled: true),
          onPressed: () => unawaited(_onAddToCollection(context, selection)),
        ),
      if (canRemoveFromCollection)
        CaptionedButton(
          iconButtonBuilder: (context, focusNode) => IconButton(
            icon: const Icon(AIcons.remove),
            tooltip: context.l10n.visibleRangeCollectionRemoveAction,
            focusNode: focusNode,
            onPressed: () => unawaited(_onRemoveFromCollection(context, selection)),
          ),
          captionText: CaptionedButtonText(text: context.l10n.visibleRangeCollectionRemoveAction, enabled: true),
          onPressed: () => unawaited(_onRemoveFromCollection(context, selection)),
        ),
      if (canPin)
        CaptionedButton(
          iconButtonBuilder: (context, focusNode) => IconButton(
            icon: const Icon(AIcons.visibleRangePin),
            tooltip: context.l10n.visibleRangePinAction,
            focusNode: focusNode,
            onPressed: () => unawaited(_onPinToVisibleRange(context, visibleFilters)),
          ),
          captionText: CaptionedButtonText(text: context.l10n.visibleRangePinAction, enabled: true),
          onPressed: () => unawaited(_onPinToVisibleRange(context, visibleFilters)),
        ),
    ];
  }

  static double _iconButtonWidth(BuildContext context) {
    const defaultPadding = EdgeInsets.all(8);
    const defaultIconSize = 24.0;
    return defaultPadding.horizontal + MediaQuery.textScalerOf(context).scale(defaultIconSize);
  }

  List<Widget> _buildMobileActions({
    required BuildContext context,
    required AppMode appMode,
    required Selection<AvesEntry> selection,
    required double maxWidth,
    required bool Function(EntrySetAction action) isVisible,
    required bool Function(EntrySetAction action) canApply,
  }) {
    final availableCount = (maxWidth / _iconButtonWidth(context)).floor();

    final isSelecting = selection.isSelecting;
    final selectedItemCount = selection.selectedItemCount;
    final hasSelection = selectedItemCount > 0;

    final browsingQuickActions = settings.collectionBrowsingQuickActions;
    final selectionQuickActions = isTrash ? _trashSelectionQuickActions : settings.collectionSelectionQuickActions;
    final quickActions = (isSelecting ? selectionQuickActions : browsingQuickActions).take(max(0, availableCount - 1)).toList();
    final quickActionButtons = quickActions
        .where(isVisible)
        .map(
          (action) => _buildButtonIcon(context, action, enabled: canApply(action), selection: selection),
        );

    bool showInMenu(EntrySetAction? v) => v == null || (isVisible(v) && !quickActions.contains(v));
    PopupMenuItem<EntrySetAction> toMenuItem(EntrySetAction action) => _toMenuItem(action, enabled: canApply(action), selection: selection);

    final l10n = context.l10n;
    final animations = context.select<Settings, AccessibilityAnimations>((v) => v.accessibilityAnimations);
    // Pinning is a medium-frequency setup action: a user arranges a few ranges
    // and then rarely returns, so it reuses the existing Aves overflow instead
    // of taking a permanent slot next to the filters.
    final visibleFilters = _visibleFilters(context);
    final canPin = !isSelecting && appMode == .main && !isTrash && visibleFilters.isNotEmpty;
    final canTemporary = isSelecting && appMode == .main && !isTrash && !selection.allMarked && selection.selectedItems.isNotEmpty;
    bool canRemoveFromCollection() {
      if (!canTemporary) return false;
      final current = visibleRangeController.gallery;
      return current.entrySetFilter != null && !current.isTemporary;
    }

    return [
      ...quickActionButtons,
      PopupMenuButton<Object>(
        // key is expected by test driver
        key: const Key('appbar-menu-button'),
        itemBuilder: (context) {
          final generalMenuItems = EntrySetActions.general.where(showInMenu).map(toMenuItem);

          final allContextualActions = isSelecting ? EntrySetActions.pageSelection : EntrySetActions.pageBrowsing;
          final contextualMenuActions = allContextualActions.where(showInMenu).fold(<EntrySetAction?>[], (prev, v) {
            if (v == null && (prev.isEmpty || prev.last == null)) return prev;
            return [...prev, v];
          });
          if (contextualMenuActions.isNotEmpty && contextualMenuActions.last == null) {
            contextualMenuActions.removeLast();
          }

          final exportMenuActions = EntrySetActions.export.where(showInMenu).map(toMenuItem).toList();
          final editMenuActions = [
            _buildRotateAndFlipMenuItems(context, canApply: canApply),
            ...EntrySetActions.edit.where(showInMenu).map(toMenuItem),
          ];
          final contextualMenuItems = <PopupMenuEntry<EntrySetAction>>[
            ...contextualMenuActions.map(
              (action) {
                if (action == null) return const PopupMenuDivider();
                return _toMenuItem(action, enabled: canApply(action), selection: selection);
              },
            ),
            if (isSelecting && !settings.isReadOnly && appMode == .main && !isTrash) ...[
              if (exportMenuActions.isNotEmpty)
                PopupMenuExpansionPanel<EntrySetAction>(
                  enabled: hasSelection,
                  value: 'export',
                  expandedNotifier: _actionPopupExpandedNotifier,
                  icon: AIcons.export,
                  title: l10n.entryActionExport,
                  items: exportMenuActions,
                ),
              if (editMenuActions.isNotEmpty)
                PopupMenuExpansionPanel<EntrySetAction>(
                  enabled: hasSelection,
                  value: 'edit',
                  expandedNotifier: _actionPopupExpandedNotifier,
                  icon: AIcons.edit,
                  title: l10n.collectionActionEdit,
                  items: editMenuActions,
                ),
            ],
          ];

          return <PopupMenuEntry<Object>>[
            ...generalMenuItems,
            if (canTemporary) ...[
              const PopupMenuDivider(),
              PopupMenuItem<Object>(
                value: _CollectionAppBarAction.temporaryVisible,
                child: MenuRow(icon: const Icon(AIcons.visibleRange), text: l10n.visibleRangeTemporaryAction),
              ),
              PopupMenuItem<Object>(
                value: _CollectionAppBarAction.addToCollection,
                child: MenuRow(icon: const Icon(AIcons.add), text: l10n.visibleRangeCollectionAddAction),
              ),
              if (canRemoveFromCollection())
                PopupMenuItem<Object>(
                  value: _CollectionAppBarAction.removeFromCollection,
                  child: MenuRow(icon: const Icon(AIcons.remove), text: l10n.visibleRangeCollectionRemoveAction),
                ),
            ],
            if (canPin) ...[
              const PopupMenuDivider(),
              PopupMenuItem<Object>(
                value: _CollectionAppBarAction.pinToVisibleRange,
                child: MenuRow(icon: const Icon(AIcons.visibleRangePin), text: l10n.visibleRangePinAction),
              ),
            ],
            if (contextualMenuItems.isNotEmpty) ...[
              const PopupMenuDivider(),
              ...contextualMenuItems,
            ],
          ];
        },
        onSelected: (value) async {
          _actionPopupExpandedNotifier.value = null;
          // wait for the popup menu to hide before proceeding with the action
          await Future.pause(animations.popUpAnimationDelay * timeDilation);
          if (value is EntrySetAction) {
            await _onActionSelected(value);
          } else if (value == _CollectionAppBarAction.pinToVisibleRange) {
            await _onPinToVisibleRange(context, _visibleFilters(context));
          } else if (value == _CollectionAppBarAction.temporaryVisible) {
            await _onTemporaryVisible(context, selection);
          } else if (value == _CollectionAppBarAction.addToCollection) {
            await _onAddToCollection(context, selection);
          } else if (value == _CollectionAppBarAction.removeFromCollection) {
            await _onRemoveFromCollection(context, selection);
          }
        },
        onCanceled: () {
          _actionPopupExpandedNotifier.value = null;
        },
        popUpAnimationStyle: animations.popUpAnimationStyle,
      ),
    ];
  }

  /// Opens the temporary-visible sheet for the selected entries.
  ///
  /// A select-all mark is declared rather than enumerated, so it has no ids to
  /// turn into an explicit collection; the action is hidden in that case.
  Future<void> _onTemporaryVisible(BuildContext context, Selection<AvesEntry> selection) async {
    if (selection.allMarked) return;
    final entries = _getExpandedSelectedItems(selection);
    if (entries.isEmpty) return;
    final created = await showTemporaryVisibleSheet(context, entryIds: {for (final entry in entries) entry.id});
    if (!context.mounted || !created) return;
    selection.browse();
  }

  /// Adds the selected entries to one or more permanent collections.
  Future<void> _onAddToCollection(BuildContext context, Selection<AvesEntry> selection) async {
    if (selection.allMarked) return;
    final entries = _getExpandedSelectedItems(selection);
    if (entries.isEmpty) return;
    final changed = await showVisibleRangeAddMembersSheet(context, entryIds: {for (final entry in entries) entry.id});
    if (!context.mounted || changed == 0) return;
    selection.browse();
  }

  /// Removes the selected entries from the collection being browsed.
  Future<void> _onRemoveFromCollection(BuildContext context, Selection<AvesEntry> selection) async {
    if (selection.allMarked) return;
    final entries = _getExpandedSelectedItems(selection);
    if (entries.isEmpty) return;
    final changed = await removeSelectionFromCurrentCollection(context, entryIds: {for (final entry in entries) entry.id});
    if (!context.mounted || changed == 0) return;
    selection.browse();
  }

  /// Opens the unified pin sheet for the filters currently on screen.
  ///
  /// A locked gallery range no longer blocks the sheet: it is listed but greyed
  /// out, so the wallpaper groups stay pinnable. The sheet explains a locked
  /// range itself instead of refusing to open.
  Future<void> _onPinToVisibleRange(BuildContext context, Set<CollectionFilter> filters) async {
    final result = await showVisibleRangePinSheet(context, filters: filters);
    if (!context.mounted || result == null) return;
    final text = _pinResultText(context, result);
    if (text == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// One confirmation can pin and write back; the message reports whichever
  /// happened, and says so when every selected target was skipped.
  String? _pinResultText(BuildContext context, VisibleRangePinResult result) {
    final l10n = context.l10n;
    final pinned = result.pinned;
    final written = result.written;
    if (pinned == 0 && written == 0) {
      final skipped = result.skipped + result.writeSkipped;
      return skipped > 0 ? l10n.visibleRangePinSkipped(skipped) : null;
    }
    // A created group is also a pinned target, so these two branches only add
    // the fact that the target did not exist before the confirmation.
    if (result.created > 0 && written > 0) return l10n.visibleRangePinCreatedAndWriteBack(result.created, pinned, written);
    if (result.created > 0) {
      return result.skipped > 0 ? l10n.visibleRangePinCreatedPartial(result.created, pinned, result.skipped) : l10n.visibleRangePinCreatedDone(result.created, pinned);
    }
    if (pinned > 0 && written > 0) return l10n.visibleRangePinAndWriteBack(pinned, written);
    if (written > 0) {
      return result.writeSkipped > 0 ? l10n.visibleRangeWriteBackPartial(written, result.writeSkipped) : l10n.visibleRangeWriteBackDone(written);
    }
    return result.skipped > 0 ? l10n.visibleRangePinPartial(pinned, result.skipped) : l10n.visibleRangePinDone(pinned);
  }

  Set<AvesEntry> _getExpandedSelectedItems(Selection<AvesEntry> selection) {
    return selection.selectedItems.expand((entry) => entry.stackedEntries ?? {entry}).toSet();
  }

  // key is expected by test driver
  Key _getActionKey(EntrySetAction action) => Key('menu-${action.name}');

  Widget _buildButtonIcon(
    BuildContext context,
    EntrySetAction action, {
    required bool enabled,
    FocusNode? focusNode,
    required Selection<AvesEntry> selection,
  }) {
    final blurred = settings.enableBlurEffect;
    final onPressed = enabled ? () => _onActionSelected(action) : null;
    switch (action) {
      case .toggleLayoutBar:
        return LayoutBarToggler(
          focusNode: focusNode,
          onPressed: onPressed,
        );
      case .toggleTitleSearch:
        // `Query` may not be available during hero
        return Selector<Query?, bool>(
          selector: (context, query) => query?.enabled ?? false,
          builder: (context, queryEnabled, child) {
            return TitleSearchToggler(
              queryEnabled: queryEnabled,
              focusNode: focusNode,
              onPressed: onPressed,
            );
          },
        );
      case .copy:
        return MoveButton(
          copy: true,
          blurred: blurred,
          onChooserValues: (v) => _actionDelegate.quickMove(context, v.first, copy: true),
          onPressed: onPressed,
        );
      case .move:
        return MoveButton(
          copy: false,
          blurred: blurred,
          onChooserValues: (v) => _actionDelegate.quickMove(context, v.first, copy: false),
          onPressed: onPressed,
        );
      case .editRating:
        return RateButton(
          blurred: blurred,
          onChooserValues: (v) => _actionDelegate.quickRate(context, v.first),
          focusNode: focusNode,
          onPressed: onPressed,
        );
      case .editTags:
        return TagButton(
          blurred: blurred,
          onChooserValues: (v) => _actionDelegate.quickTag(context, v),
          focusNode: focusNode,
          onPressed: onPressed,
        );
      case .toggleFavourite:
        return FavouriteToggler(
          entries: _getExpandedSelectedItems(selection),
          focusNode: focusNode,
          onPressed: onPressed,
        );
      default:
        return IconButton(
          key: _getActionKey(action),
          icon: action.getIcon(),
          onPressed: onPressed,
          focusNode: focusNode,
          tooltip: action.getText(context),
        );
    }
  }

  Widget _buildButtonCaption(
    BuildContext context,
    EntrySetAction action, {
    required bool enabled,
  }) {
    switch (action) {
      case .toggleLayoutBar:
        return LayoutBarTogglerCaption(
          enabled: enabled,
        );
      case .toggleTitleSearch:
        return TitleSearchTogglerCaption(
          enabled: enabled,
        );
      default:
        return CaptionedButtonText(
          text: action.getText(context),
          enabled: enabled,
        );
    }
  }

  PopupMenuItem<EntrySetAction> _toMenuItem(EntrySetAction action, {required bool enabled, required Selection<AvesEntry> selection}) {
    final Widget child;
    switch (action) {
      case .toggleLayoutBar:
        child = const LayoutBarToggler(
          isMenuItem: true,
        );
      case .toggleTitleSearch:
        child = TitleSearchToggler(
          queryEnabled: context.read<Query>().enabled,
          isMenuItem: true,
        );
      case .toggleFavourite:
        child = FavouriteToggler(
          entries: _getExpandedSelectedItems(selection),
          isMenuItem: true,
        );
      default:
        child = MenuRow(text: action.getText(context), icon: action.getIcon());
    }
    return PopupMenuItem(
      key: _getActionKey(action),
      value: action,
      enabled: enabled,
      child: child,
    );
  }

  PopupMenuEntry<EntrySetAction> _buildRotateAndFlipMenuItems(
    BuildContext context, {
    required bool Function(EntrySetAction action) canApply,
  }) {
    Widget buildDivider() => const SizedBox(
      height: 16,
      child: VerticalDivider(
        width: 1,
        thickness: 1,
      ),
    );

    Widget buildItem(EntrySetAction action) => Expanded(
      child: Material(
        color: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
        ),
        clipBehavior: Clip.antiAlias,
        child: PopupMenuItem(
          value: action,
          enabled: canApply(action),
          child: Tooltip(
            message: action.getText(context),
            child: Center(child: action.getIcon()),
          ),
        ),
      ),
    );

    return PopupMenuItemContainer(
      child: Row(
        children: [
          buildDivider(),
          buildItem(.rotateCCW),
          buildDivider(),
          buildItem(.rotateCW),
          buildDivider(),
          buildItem(.flip),
          buildDivider(),
        ],
      ),
    );
  }

  void _onActivityChanged() {
    if (context.read<Selection<AvesEntry>>().isSelecting) {
      _browseToSelectAnimation.forward();
    } else {
      _browseToSelectAnimation.reverse();
    }
  }

  void _onFilterChanged() {
    _updateAppBarHeight();

    final filters = collection.filters;
    if (filters.isNotEmpty) {
      final selection = context.read<Selection<AvesEntry>>();
      if (selection.isSelecting) {
        selection.removeFromSelection(selection.selectedItems.whereNot((entry) => filters.every((f) => f.test(entry))));
      }
    }
  }

  void _onQueryFocusRequest() => _queryBarFocusNode.requestFocus();

  void _onQueryBarFocusChanged() {
    if (_queryBarFocusNode.hasFocus) {
      // the query bar is in the top sliver of the page scrollable,
      // so when the bar text field gets focus and requests to be on screen,
      // it will scroll to show it by default, but it may not end at the very top,
      // so we do it manually for a more predicable end position
      _scrollToTop();
    }
  }

  void _scrollToTop() => widget.scrollController.jumpTo(0);

  void _updateStatusBarHeight() {
    if (!mounted) return;
    _statusBarHeight = MediaQuery.paddingOf(context).top;
    _updateAppBarHeight();
  }

  void _updateAppBarHeight() {
    if (!mounted) return;
    final appBarHeight = AvesAppBar.appBarHeightForContentHeight(_getAppBarContentHeight(context));
    widget.appBarHeightNotifier.value = _statusBarHeight + appBarHeight;
  }

  Future<void> _onActionSelected(EntrySetAction action) async {
    switch (action) {
      // general
      case .changeLayout:
        await _changeLayout();
      case .select:
        context.read<Selection<AvesEntry>>().select();
      case .selectAll:
        // A windowed view marks its whole scope instead of enumerating it.
        selectAllInCollection(context, collection);
      case .selectNone:
        context.read<Selection<AvesEntry>>().clearSelection();
      // browsing
      case .searchCollection:
      case .toggleLayoutBar:
      case .toggleTitleSearch:
      case .addDynamicAlbum:
      case .addShortcut:
      case .setHome:
      // browsing or selecting
      case .map:
      case .slideshow:
      case .stats:
      case .rescan:
      case .emptyBin:
      // selecting
      case .selectByTrait:
      case .share:
      case .batchProcess:
      case .batchShare:
      case .delete:
      case .restore:
      case .copy:
      case .move:
      case .rename:
      case .convert:
      case .copyToClipboard:
      case .exportGpx:
      case .toggleFavourite:
      case .rotateCCW:
      case .rotateCW:
      case .flip:
      case .editDate:
      case .editLocation:
      case .editTitleDescription:
      case .editRating:
      case .editTags:
      case .removeMetadata:
      // fab
      case .pickCollectionFilters:
      case .pickMultipleMedia:
        _actionDelegate.onActionSelected(context, action);
    }
  }

  Future<void> _changeLayout() async {
    // The bin carries its own sort and reverse, so the stored values must be
    // read with the Trash filter included.
    final filters = collection.filters;
    final initialValue = (
      settings.getStoredCollectionTileLayout(filters),
      settings.getStoredCollectionSortFactor(filters),
      settings.getStoredCollectionSectionFactor(filters),
      settings.getStoredCollectionSortReverse(filters),
    );
    final extentController = context.read<TileExtentController>();
    final value = await showAvesDialog<(TileLayout, SortFactor, EntrySectionFactor, bool)>(
      context: context,
      builder: (context) {
        return ChangeLayoutDialog<EntrySectionFactor>(
          initialValue: initialValue,
          layoutOptions: CollectionAppBar.layoutOptions.map((v) => ChangeLayoutDialogOption(value: v, title: v.getName(context), icon: v.icon)).toList(),
          sortOptions: CollectionAppBar.sortOptionsFor(filters).map((v) => ChangeLayoutDialogOption(value: v, title: v.getName(context), icon: v.icon)).toList(),
          sectionOptions: CollectionAppBar.sectionOptions.map((v) => ChangeLayoutDialogOption(value: v, title: v.getName(context), icon: v.icon)).toList(),
          sortOrder: (factor, reverse) => factor.getOrderName(context, reverse),
          canSection: (l, s, g) => l != .calendar && s == .date,
          tileExtentController: extentController,
        );
      },
      routeSettings: const RouteSettings(name: ChangeLayoutDialog.routeName),
    );
    // wait for the dialog to hide
    await Future.pause(ADurations.dialogTransitionLoose * timeDilation);
    if (value != null && initialValue != value) {
      settings.setStoredCollectionTileLayout(filters, value.$1);
      settings.setStoredCollectionSortFactor(filters, value.$2);
      settings.setStoredCollectionSectionFactor(filters, value.$3);
      settings.setStoredCollectionSortReverse(filters, value.$4);
    }
  }

  void _goToSearch() {
    Navigator.maybeOf(context)?.push(
      CollectionSearchPageRoute(
        context: context,
        parentCollection: collection,
      ),
    );
  }
}
