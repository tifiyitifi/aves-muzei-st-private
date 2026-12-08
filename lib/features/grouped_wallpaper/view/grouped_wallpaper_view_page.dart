import 'dart:async';
import 'dart:io';

import 'package:aves/app_mode.dart';
import 'package:aves/features/batch_ops/view/batch_share_runner.dart';
import 'package:aves/features/collection_paging/lens/scope_registry.dart';
import 'package:aves/features/collection_paging/view/viewer_delete_policy.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_state.dart';
import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_artwork_open_target.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_control_pad_layout.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_nav_mode.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_pad_config.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_view_group_target.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_empty_notice.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_nav_controller.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_auto_advance_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_effects_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_gestures_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_history_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_pad_editor_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_settings_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_view_actions.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_pad_action_view.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/grouped_wallpaper_control_pad.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/wallpaper_menu_row.dart';
import 'package:aves/features/visible_range/view/visible_range_about_page.dart';
import 'package:aves/features/visible_range/view/visible_range_destination.dart';
import 'package:aves/features/visible_range/view/visible_range_page.dart';
import 'package:aves/features/wallpaper_lock/services/wallpaper_lock_service.dart';
import 'package:aves/features/wallpaper_lock/view/wallpaper_lock_prompt.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_cover.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_share_uri.dart';
import 'package:aves/features/muzei_wallpaper/view/wallpaper_artwork_panel.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/multipage.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/aves_app.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/common/behaviour/pop/double_back.dart';
import 'package:aves/widgets/common/behaviour/pop/scope.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/viewer/action/entry_action_delegate.dart';
import 'package:aves/widgets/viewer/entry_viewer_page.dart';
import 'package:aves_model/aves_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Immersive view of the photo the grouped wallpaper is showing.
///
/// The photo fills the screen and the chrome uses the same bottom panel as
/// Muzei's artwork screen: a title, the line that says what touching does, and
/// the overflow menu. The line names the group and its count here, because a
/// group *is* the source. Tapping the title or line opens the photo according to
/// the view's saved destination setting; a long press hands it to another app.
///
/// The page is also the app's own control of the live wallpaper: a floating pad
/// steps the photos and the groups and deletes what is on screen, and the menu
/// can manage everything the group page's menu can do without a draft (effects,
/// gestures, the lock, turning the wallpaper off).
///
/// A wallpaper gesture or a notification makes this page the app's root, so
/// backing out leaves to the desktop (through the app's double-back setting).
/// The group page is a child pushed by "open wallpaper group", so a return from
/// it lands here again.
class GroupedWallpaperViewPage extends StatefulWidget {
  static const routeName = '/grouped_wallpaper/view';

  /// Whether the playing group's page is already below this view.
  ///
  /// The two entry points differ in which page is the source of what is on
  /// screen. A gesture or a notification opens the view as the root route: back
  /// leaves to the desktop, and "open wallpaper group" pushes the group page
  /// over the view. The group page's own menu opens the view from itself, so
  /// there back is what returns to the group page.
  final bool groupPageBelow;

  const new({super.key, this.groupPageBelow = false});

  @override
  State<GroupedWallpaperViewPage> createState() => _GroupedWallpaperViewPageState();
}

enum _ViewAction {
  openGroups,
  openInViewer,
  openInAlbum,
  viewWholeGroup,
  share,
  history,
  autoAdvance,
  effects,
  gestures,
  settings,
  configurePad,
  switchSurface,
  toggleNotification,
  disableWallpaper,
  lockGroup,
  unlockGroup,
  about,
}

/// A manual step that is waiting for its frame.
///
/// A step the renderer can promote never waits, so a pending step is always one
/// that had to bake: the title then says what is happening and every step control
/// is inert, exactly like the notification bar.
enum _PendingStep {
  previousPhoto,
  nextPhoto,

  /// The group picker's target is being baked after confirm.
  groupPick,
}

class _GroupedWallpaperViewPageState extends State<GroupedWallpaperViewPage> with WidgetsBindingObserver {
  final TransformationController _viewport = TransformationController();

  /// Where the floating control pad rests, as a fraction of the free space.
  ///
  /// A notifier rather than state: a drag rewrites it every frame, and only the
  /// pad listens, so dragging never rebuilds the photo or reads the wallpaper
  /// state again. The place is loaded once and saved once per drag.
  final ValueNotifier<GroupedWallpaperControlPadPosition> _padPosition = ValueNotifier(const GroupedWallpaperControlPadPosition(0, 0));

  /// Whether a drag already settled a place, so a slow initial read cannot
  /// overwrite where the user just put the pad.
  bool _padPlaceSettled = false;

  /// Whether a stored place came back, as opposed to the centered default.
  bool _padPositionStored = false;

  /// Whether the centered default was already resolved for the current viewport.
  bool _padDefaultApplied = false;

  /// The pad's 9 fixed slots and its two presentation switches.
  GroupedWallpaperPadConfig _padConfig = GroupedWallpaperPadConfig.defaultConfig;

  /// The cached read for the title destination. A tap waits for it instead of
  /// opening the historical viewer default while the saved value is loading.
  Future<GroupedWallpaperArtworkOpenTarget>? _artworkOpenTargetLoad;

  /// Invalidates a title tap that is still reading when settings changes it.
  int _artworkOpenEpoch = 0;
  int _artworkOpenTapToken = 0;
  bool _openingArtwork = false;

  GroupedWallpaperState? _state;
  AvesEntry? _entry;
  String? _photo;
  bool _loading = true;

  /// The surface this page is describing.
  ///
  /// The split group draws a different photo on the lock screen; the menu
  /// switches which one the page manages. The lock surface has no gesture, so
  /// this in-app page is the only way to step it by hand.
  WallpaperSurface _surface = WallpaperSurface.home;

  /// The step in flight, or null when the page is idle.
  _PendingStep? _pending;

  /// The group a pending switch is heading to, for the title's second line.
  GroupedWallpaperGroup? _pendingGroup;

  /// The group the pad's picker points at, or null when not picking.
  ///
  /// Stepping groups no longer switches the wallpaper directly: the +1/-1
  /// buttons walk this target, and only the confirm button applies it. The
  /// pad's other buttons are hidden meanwhile, so the pad cannot do two things
  /// at once.
  GroupedWallpaperGroup? _pickingGroup;

  /// Ends a pick the user left alone, like the notification's deadline.
  Timer? _groupPickTimer;

  /// The pad place before picking grew the pad, restored when picking ends.
  GroupedWallpaperControlPadPosition? _padPositionBeforePick;

  /// Whether the pad was dragged while picking, so the saved place is stale.
  bool _padMovedWhilePicking = false;

  /// How long a pick stays open without a tap.
  static const _groupPickTimeout = Duration(seconds: 30);

  /// Aspect ratio of the photo on screen, for the cover layout.
  double? _aspect;

  /// The chrome is on when the page opens, so the back button and the photo's
  /// context are visible without a first tap; a tap toggles it, like Muzei.
  bool _chromeVisible = true;

  /// Geometry the viewport was last centered for.
  (Size, Size)? _geometry;

  bool get _stepping => _pending != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    wallpaperLockService.addListener(_onLockChanged);
    // The page can be the app's first screen (the notification body opens it),
    // and the menu decides from the lock, so make sure it is loaded.
    unawaited(wallpaperLockService.init());
    _setSystemUiVisible(false);
    unawaited(_load());
    unawaited(_loadPadConfig());
    unawaited(_loadPadPosition());
    unawaited(_loadArtworkOpenTarget());
  }

  /// Resolves the pad's centered default as soon as the viewport is known.
  ///
  /// The stored place, when there is one, still wins: this only fills the gap
  /// before a fresh install's first drag.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _applyCenteredPadDefaultIfNeeded();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    wallpaperLockService.removeListener(_onLockChanged);
    _groupPickTimer?.cancel();
    _setSystemUiVisible(true);
    _viewport.dispose();
    _padPosition.dispose();
    super.dispose();
  }

  /// Rebuilds the controls when the group lock changes elsewhere (the group
  /// page, the bar, or the settings page).
  void _onLockChanged() {
    if (!mounted) return;
    setState(() {});
    _reconcileGroupPick();
  }

  /// Re-reads the frame when the page comes back into the foreground.
  ///
  /// The wallpaper can change while this page is away (a pushed group or viewer
  /// page, or an auto-advance run), so returning must describe what is drawn now
  /// rather than the frame the page opened on.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_load());
  }

  /// Hides the system bars while looking at the photo, and restores them on any
  /// exit path (route pop, back gesture, or the whole page being disposed).
  static void _setSystemUiVisible(bool visible) {
    unawaited(AvesApp.showSystemUI(visible));
  }

  Future<void> _load({bool baked = false}) async {
    // One snapshot, because `current` may name another slot than the frame the
    // renderer painted (it promotes on its own, and a reload keeps the slot it
    // had): the entry, the title, the aspect ratio and the pixels below must all
    // describe the photo on screen. The snapshot also carries whether that
    // surface draws the lock effect image.
    //
    // After a bake the renderer has not adopted the new state yet, so its drawn
    // slot is the frame the step just replaced; read the baked current instead.
    final frame = baked ? await wallpaperEngineLink.readBakedFrame(surface: _surface) : await wallpaperEngineLink.readDisplayedFrame(surface: _surface);
    final state = frame?.state;
    // The decoy is not a queue slot: its single frame carries the metadata.
    final lock = _surface.isLock ? state?.lock : null;
    final slot = _surface.isLock ? null : state?.currentSlot;
    final uri = _surface.isLock ? lock?.uri : slot?.uri;
    AvesEntry? entry;
    if (uri != null && uri.isNotEmpty) {
      final entries = await localMediaDb.loadEntriesByUris({uri});
      entry = entries.firstOrNull;
    }
    final aspect = _surface.isLock ? (lock != null && lock.width > 0 && lock.height > 0 ? lock.width / lock.height : null) : slot?.aspectRatio;
    if (!mounted) return;
    setState(() {
      _state = state;
      _entry = entry;
      _photo = frame?.photoPath;
      _aspect = aspect;
      _loading = false;
    });
    // The rotation can change under an open picker (a group deleted or
    // disabled elsewhere, a lock turning on): the target must still exist.
    _reconcileGroupPick();
  }

  Future<WallpaperGroupStore> _wallpaperStore() async => WallpaperGroupStore(await getIt<AppDatabaseProvider>().open());

  /// Restores the pad's place, once when the page opens.
  ///
  /// A null value is not "the default": it means the user never dragged the pad,
  /// so the centered anchor is resolved against this device's viewport instead.
  Future<void> _loadPadPosition() async {
    try {
      final position = await (await _wallpaperStore()).readViewPadPosition();
      if (!mounted || _padPlaceSettled) return;
      if (position != null) {
        _padPositionStored = true;
        _padPosition.value = position;
      }
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to read the view pad position', error, stack);
    }
  }

  /// Reads the pad's slots and switches.
  Future<void> _loadPadConfig() async {
    try {
      final config = await (await _wallpaperStore()).readViewPadConfig();
      if (!mounted) return;
      setState(() => _padConfig = config);
      // The loaded shape may differ from the default one used for the first
      // frame; a fresh install's centered anchor follows it.
      if (!_padPositionStored && !_padPlaceSettled) {
        _padDefaultApplied = false;
        _applyCenteredPadDefaultIfNeeded();
      }
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to read the view pad config', error, stack);
    }
  }

  Future<GroupedWallpaperArtworkOpenTarget> _loadArtworkOpenTarget() => _artworkOpenTargetLoad ??= _readArtworkOpenTarget();

  Future<GroupedWallpaperArtworkOpenTarget> _readArtworkOpenTarget() async {
    try {
      return await (await _wallpaperStore()).readViewArtworkOpenTarget();
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to read the artwork title destination', error, stack);
      return GroupedWallpaperArtworkOpenTarget.viewer;
    }
  }

  /// Puts the pad's top-left at the screen center until the user drags it.
  void _applyCenteredPadDefaultIfNeeded() {
    if (_padDefaultApplied || _padPositionStored || _padPlaceSettled || !mounted) return;
    final viewport = MediaQuery.sizeOf(context);
    final safeInsets = MediaQuery.viewPaddingOf(context);
    final shape = _padConfig.shapeFor(portrait: viewport.height >= viewport.width);
    _padPosition.value = groupedWallpaperControlPadCenteredDefault(
      viewportSize: viewport,
      safeInsets: safeInsets,
      extent: groupedWallpaperControlPadExtentFor(columns: shape.columns, rows: shape.rows),
    );
    _padDefaultApplied = true;
  }

  /// Remembers where a drag left the pad.
  ///
  /// Only the settled place is written: the frame-by-frame moves stay in the
  /// notifier, so a drag costs one database write instead of one per frame.
  void _onPadMoved(GroupedWallpaperControlPadPosition position) {
    _padPlaceSettled = true;
    // A place chosen while picking belongs to the grown pad; it is kept as is
    // instead of restoring the pre-pick one.
    if (_pickingGroup != null) _padMovedWhilePicking = true;
    unawaited(_savePadPosition(position));
  }

  Future<void> _savePadPosition(GroupedWallpaperControlPadPosition position) async {
    try {
      await (await _wallpaperStore()).writeViewPadPosition(position);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to write the view pad position', error, stack);
    }
  }

  /// Steps the wallpaper to the previous or next photo and re-reads what it now
  /// shows.
  ///
  /// The home queue already holds both neighbours, so the step first asks the
  /// renderer to promote the one it has: that is a texture swap, the same move a
  /// next-photo gesture makes, and the page can describe the new photo at once.
  /// Only a step it cannot promote (no live engine, the neighbour still baking,
  /// or the lock decoy, which has no queue by design) waits for a bake, and only
  /// then does the page show what it is doing.
  Future<void> _step({required bool previous}) async {
    if (_stepping) return;
    if (!_surface.isLock && await wallpaperEngineLink.promotePhoto(previous: previous)) {
      await _load();
      return;
    }
    if (!mounted) return;
    setState(() {
      _pending = previous ? _PendingStep.previousPhoto : _PendingStep.nextPhoto;
      _pendingGroup = null;
    });
    try {
      if (_surface.isLock) {
        if (previous) {
          await wallpaperEngineLink.previousLockArtwork();
        } else {
          await wallpaperEngineLink.nextLockArtwork();
        }
      } else if (previous) {
        await wallpaperEngineLink.previousArtwork();
      } else {
        await wallpaperEngineLink.nextArtwork();
      }
      await _load(baked: true);
    } finally {
      if (mounted) setState(() => _pending = null);
    }
  }

  /// The pad's shape, grown while picking so cancel and confirm have room.
  GroupedWallpaperPadShape _padShape({required Size viewport, bool picking = false}) =>
      _padConfig.shapeFor(portrait: viewport.height >= viewport.width, extraCells: picking ? 2 : 0);

  /// Grows or shrinks the pad for the picker without moving its top-left corner.
  ///
  /// The place is a fraction of the free space, so a larger pad would otherwise
  /// slide up-left under the same fraction. The place is put back when picking
  /// ends, unless the user dragged it meanwhile.
  void _resizePadForPick(bool picking) {
    if (!mounted) return;
    final viewport = MediaQuery.sizeOf(context);
    final insets = MediaQuery.viewPaddingOf(context);
    // The call happens before the state flips, so the current shape is the
    // opposite of the shape asked for.
    final from = _padShape(viewport: viewport, picking: !picking);
    final to = _padShape(viewport: viewport, picking: picking);
    final fromExtent = groupedWallpaperControlPadExtentFor(columns: from.columns, rows: from.rows);
    final toExtent = groupedWallpaperControlPadExtentFor(columns: to.columns, rows: to.rows);
    if (fromExtent == toExtent) return;
    if (picking) {
      _padMovedWhilePicking = false;
      _padPositionBeforePick = _padPosition.value;
      _padPosition.value = groupedWallpaperControlPadPositionFrom(
        topLeft: groupedWallpaperControlPadTopLeft(position: _padPosition.value, viewportSize: viewport, safeInsets: insets, extent: fromExtent),
        viewportSize: viewport,
        safeInsets: insets,
        extent: toExtent,
      );
      return;
    }
    final saved = _padPositionBeforePick;
    _padPositionBeforePick = null;
    final base = _padMovedWhilePicking || saved == null ? _padPosition.value : saved;
    _padPosition.value = clampGroupedWallpaperControlPadPosition(
      position: base,
      viewportSize: viewport,
      safeInsets: insets,
      extent: toExtent,
    );
  }

  /// Opens the picker, or moves it, and restarts its deadline.
  void _setPickingGroup(GroupedWallpaperGroup? target) {
    final wasPicking = _pickingGroup != null;
    final willPick = target != null;
    if (wasPicking != willPick) _resizePadForPick(willPick);
    setState(() => _pickingGroup = target);
    _groupPickTimer?.cancel();
    if (target == null) {
      _groupPickTimer = null;
      return;
    }
    _groupPickTimer = Timer(_groupPickTimeout, () {
      if (mounted && _pickingGroup != null) _setPickingGroup(null);
    });
  }

  /// Walks the picker's target one group without touching the wallpaper.
  ///
  /// Repeated taps compose, and the walk wraps like the notification's own
  /// picker: it starts from the target already shown, not from the playing
  /// group, so stepping back undoes exactly what stepping forward selected.
  void _walkGroupPick({required bool next}) {
    if (_stepping) return;
    final state = _state;
    if (state == null) return;
    final baseId = _pickingGroup?.id ?? state.groupId;
    final target = groupedWallpaperViewGroupTarget(groups: state.groups, currentId: baseId, delta: next ? 1 : -1);
    if (target == null) return;
    _setPickingGroup(target);
  }

  /// Drops the picker; the playing group is untouched.
  void _cancelGroupPick() {
    if (_pickingGroup == null) return;
    _setPickingGroup(null);
  }

  /// Applies the picked group once and re-reads the frame.
  ///
  /// The target id travels to the engine, so walking from group 1 to 5 bakes
  /// only group 5. Confirming the group already playing is a cancel, like the
  /// notification's picker.
  Future<void> _confirmGroupPick() async {
    final target = _pickingGroup;
    if (target == null || _stepping) return;
    final currentId = _state?.groupId;
    _setPickingGroup(null);
    if (target.id == currentId) return;
    setState(() {
      _pending = _PendingStep.groupPick;
      _pendingGroup = target;
    });
    try {
      await wallpaperEngineLink.switchGroupTo(target.id);
      await _load(baked: true);
    } finally {
      if (mounted) {
        setState(() {
          _pending = null;
          _pendingGroup = null;
        });
      }
    }
  }

  /// Ends a pick whose target disappeared or whose groups are now locked.
  void _reconcileGroupPick() {
    final picking = _pickingGroup;
    if (picking == null) return;
    final state = _state;
    GroupedWallpaperGroup? fresh;
    if (state != null) {
      for (final group in state.groups) {
        if (group.id == picking.id) {
          fresh = group;
          break;
        }
      }
    }
    if (fresh == null || wallpaperLockService.groupSwitchLocked) {
      _setPickingGroup(null);
    } else if (fresh != picking) {
      setState(() => _pickingGroup = fresh);
    }
  }

  void _syncViewport(Size childSize, Size viewportSize) {
    final geometry = (childSize, viewportSize);
    if (_geometry == geometry) return;
    _geometry = geometry;
    final matrix = centeredCoverMatrix(childSize, viewportSize);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewport.value = matrix;
    });
  }

  /// Opens the entry in the real viewer, where the user can share, inspect and
  /// zoom it with the gallery's own chrome.
  Future<void> _openInViewer() async {
    final entry = _entry;
    if (entry == null) {
      _showMissing();
      return;
    }
    await _pushImmersive(
      MaterialPageRoute(
        settings: const RouteSettings(name: EntryViewerPage.routeName),
        builder: (_) => EntryViewerPage(initialEntry: entry),
      ),
    );
  }

  bool get _isCurrentRoute {
    final route = ModalRoute.of(context);
    return route != null && route.isCurrent;
  }

  /// Opens the photo using the destination saved in the view settings.
  Future<void> _openArtworkByTarget() async {
    if (_openingArtwork) return;
    final tapToken = ++_artworkOpenTapToken;
    final epoch = _artworkOpenEpoch;
    _openingArtwork = true;
    bool isCurrent() => mounted && epoch == _artworkOpenEpoch && tapToken == _artworkOpenTapToken && _isCurrentRoute;
    try {
      final target = await _loadArtworkOpenTarget();
      if (!isCurrent()) return;
      switch (target) {
        case GroupedWallpaperArtworkOpenTarget.viewer:
          await _openInViewer();
        case GroupedWallpaperArtworkOpenTarget.album:
          await _openInAlbum();
        case GroupedWallpaperArtworkOpenTarget.group:
          await _openWholeGroup(isCurrent: isCurrent);
      }
    } finally {
      if (tapToken == _artworkOpenTapToken) _openingArtwork = false;
    }
  }

  /// Opens the album the photo belongs to, with the photo located in the list.
  ///
  /// The destination is the stored album, not the group's path condition: the
  /// album is the one shelf the photo is filed under, while a condition covers a
  /// whole folder tree.
  Future<void> _openInAlbum() async {
    final entry = _entry;
    final album = entry?.directory;
    if (entry == null || album == null) {
      _showMissing();
      return;
    }
    final source = context.read<CollectionSource>();
    final target = groupedWallpaperAlbumTarget(entry, albumDisplayName: source.getStoredAlbumDisplayName(context, album));
    if (target == null) {
      _showMissing();
      return;
    }
    await _openGallery(target);
  }

  /// Opens the whole group's media set, not just this photo.
  ///
  /// The range is the group's own, so this is what the wallpaper may draw from;
  /// the gallery's visible range still joins it, because browsing says so
  /// everywhere else too (the media set explains an empty result).
  Future<void> _openWholeGroup({bool Function()? isCurrent}) async {
    final groupId = _state?.groupId;
    final surface = _surface;
    if (groupId == null || groupId.isEmpty || groupId == wallpaperGroupNoneId) {
      _showMissing();
      return;
    }
    final range = await wallpaperGroupController.groupRange(groupId, surface: surface);
    if (!mounted) return;
    // A step or lifecycle reload can finish while the range is being read. Never
    // pair the old group's filters with the new photo or the other surface.
    if (_state?.groupId != groupId || _surface != surface || (isCurrent != null && !isCurrent())) return;
    await _openGallery(groupedWallpaperWholeGroupTarget(range, entry: _entry));
  }

  /// Pushes a gallery collection, revealing [GroupedWallpaperGalleryTarget.locateUri].
  ///
  /// The reveal is the gallery's own `highlightTest`, so the list scrolls to the
  /// photo and marks it wherever the user came from.
  Future<void> _openGallery(GroupedWallpaperGalleryTarget target) async {
    final source = context.read<CollectionSource>();
    scopeRegistry.prewarm(source: source, filters: target.filters);
    final locateUri = target.locateUri;
    await _pushImmersive(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: CollectionPage.routeName),
        builder: (_) => CollectionPage(
          source: source,
          filters: target.filters,
          highlightTest: locateUri == null ? null : (entry) => entry.uri == locateUri,
        ),
      ),
    );
  }

  /// Hands the photo to another app through the system chooser.
  ///
  /// A long press is the direct gesture for "I want to do something else with
  /// this photo", like the viewer's own long press, so it bypasses a menu of
  /// our own. The URI and the wildcard type follow the Muzei page: a file URI is
  /// wrapped in the app's FileProvider natively, and a receiver that only claims
  /// a narrower type still appears. A failure must be visible — a silent chooser
  /// reads as a gesture that does nothing.
  Future<void> _openWith() async {
    final entry = _entry;
    if (entry == null) {
      _showMissing();
      return;
    }
    // The chooser is a system surface: it must not appear under hidden bars.
    _setSystemUiVisible(true);
    final opened = await appService.open(wallpaperShareUri(entry), entry.mimeTypeAnySubtype, forceChooser: true);
    if (!mounted) return;
    _setSystemUiVisible(false);
    if (opened) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.noMatchingAppDialogMessage)));
  }

  void _showMissing() {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.groupedWallpaperViewMissing)));
  }

  /// Pushes a normal page over this immersive one, then takes the bars away
  /// again.
  ///
  /// This page hides the system bars on entry, so a pushed page would draw its
  /// app bar under the status bar. The bars come back for the pushed page and
  /// are hidden again only when the user returns here.
  Future<void> _pushImmersive(Route<void> route) async {
    // The picker is transient: leaving the page ends it instead of returning
    // to a target the user stopped looking at.
    _cancelGroupPick();
    _setSystemUiVisible(true);
    await Navigator.of(context).push(route);
    if (!mounted) return;
    _setSystemUiVisible(false);
  }

  /// Shares the photo through the app's existing share channel.
  Future<void> _share() async {
    final entry = _entry;
    if (entry == null) return;
    final shared = await appService.shareSingle(entry.uri, entry.mimeType);
    if (!mounted || shared) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.genericFailureFeedback)));
  }

  /// Opens the pad editor and takes its changes on return.
  Future<void> _openPadEditor() async {
    await _pushImmersive(
      MaterialPageRoute(
        settings: const RouteSettings(name: GroupedWallpaperPadEditorPage.routeName),
        builder: (_) => const GroupedWallpaperPadEditorPage(),
      ),
    );
    if (mounted) unawaited(_loadPadConfig());
  }

  Future<void> _loadAfterSettings() async {
    try {
      await _load();
    } catch (error, stack) {
      // Global settings remain usable even when the frame cannot be re-read.
      groupedWallpaperLog.e('failed to reload the view after settings', error, stack);
    }
  }

  /// Opens the consolidated low-frequency settings for this view.
  Future<void> _openSettings() async {
    // The More button is visible while the first frame is loading. Resolve the
    // group first so group-specific rows do not open disabled by accident. A
    // broken frame read must not block the global settings.
    if (_state == null) {
      try {
        await _load();
      } catch (error, stack) {
        groupedWallpaperLog.e('failed to resolve the viewed wallpaper group', error, stack);
      }
    }
    if (!mounted) return;
    // Cancel a title tap still reading and force a fresh destination read after
    // the page returns.
    _artworkOpenEpoch++;
    _artworkOpenTapToken++;
    _openingArtwork = false;
    _artworkOpenTargetLoad = null;
    await _pushImmersive(
      MaterialPageRoute(
        settings: const RouteSettings(name: GroupedWallpaperSettingsPage.routeName),
        builder: (_) => GroupedWallpaperSettingsPage(groupId: _state?.groupId),
      ),
    );
    if (!mounted) return;
    await Future.wait([
      _loadAfterSettings(),
      _loadPadConfig(),
      _loadArtworkOpenTarget(),
    ]);
  }

  /// Opens the playing group's page over this view.
  ///
  /// The view is the root of its gesture/notification flow, so the group page is
  /// a child: backing out of it returns here instead of leaving the app. The
  /// page reloads on return because the group page can switch the playing group
  /// or step its photo.
  Future<void> _pushGroupPage() async {
    final sharedEntry = groupedWallpaperNavController.mode == GroupedWallpaperNavMode.shared;
    if (sharedEntry) visibleRangeDestination.value = VisibleRangeDestination.wallpaper;
    await _pushImmersive(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: sharedEntry ? VisibleRangePage.routeName : GroupedWallpaperPage.routeName),
        builder: (_) => sharedEntry
            ? const VisibleRangeShellPage(selectCurrentWallpaperGroup: true)
            : const GroupedWallpaperPage(selectCurrent: true),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _onAction(_ViewAction action) async {
    switch (action) {
      case _ViewAction.openGroups:
        switch (groupedWallpaperViewGroupNavigation(groupPageBelow: widget.groupPageBelow)) {
          case GroupedWallpaperViewGroupNavigation.back:
            // The group page is the "source" of what is on screen and is already
            // below this view, so going back is what the user means.
            Navigator.of(context).pop();
          case GroupedWallpaperViewGroupNavigation.pushGroupPage:
            await _pushGroupPage();
        }
      case _ViewAction.openInViewer:
        await _openInViewer();
      case _ViewAction.openInAlbum:
        await _openInAlbum();
      case _ViewAction.viewWholeGroup:
        await _openWholeGroup();
      case _ViewAction.share:
        await _share();
      case _ViewAction.history:
        await _pushImmersive(
          MaterialPageRoute(
            settings: const RouteSettings(name: GroupedWallpaperHistoryPage.routeName),
            builder: (_) => GroupedWallpaperHistoryPage(groupId: _state?.groupId),
          ),
        );
      case _ViewAction.autoAdvance:
        await _openAutoAdvance();
      case _ViewAction.effects:
        await _openEffects();
      case _ViewAction.gestures:
        await _openGestures();
      case _ViewAction.settings:
        await _openSettings();
      case _ViewAction.configurePad:
        await _openPadEditor();
      case _ViewAction.toggleNotification:
        await _toggleNotification();
      case _ViewAction.switchSurface:
        await _switchSurface();
      case _ViewAction.disableWallpaper:
        await _disableWallpaper();
      case _ViewAction.lockGroup:
        await _lockGroup();
      case _ViewAction.unlockGroup:
        await _unlockGroup();
      case _ViewAction.about:
        await _openAbout();
    }
  }

  /// Switches the page between the home photo and the lock decoy.
  ///
  /// The menu entry only acts for a split group; the lock surface has no gesture,
  /// so this page is where the user manages its previous/next by hand. It also
  /// offers the switch before the decoy has been baked: the first "next" then
  /// bakes one instead of the control being unreachable.
  Future<void> _switchSurface() async {
    if (!_hasLockSurface) return;
    setState(() {
      _surface = _surface.isLock ? WallpaperSurface.home : WallpaperSurface.lock;
      _loading = true;
    });
    await _load();
  }

  /// Whether the viewed group keeps a separate lock range.
  ///
  /// `lockRangeId` is written with the split, so this is true before the decoy
  /// has a photo: the menu can then offer the switch and the first step bakes it.
  bool get _hasLockSurface {
    final state = _state;
    return state != null && (state.lock != null || state.lockRangeId.isNotEmpty);
  }

  /// Opens the playing group's auto-advance editor.
  ///
  /// The interval belongs to the group, not to the surface, so this is the same
  /// page the effects editor and the wallpaper page open.
  Future<void> _openAutoAdvance() async {
    final groupId = _state?.groupId ?? '';
    if (groupId.isEmpty || groupId == wallpaperGroupNoneId) return;
    // A gesture can cold-start the app, so the group list may not be loaded yet.
    await wallpaperGroupController.init();
    if (!mounted) return;
    await _pushImmersive(
      MaterialPageRoute(
        settings: const RouteSettings(name: GroupedWallpaperAutoAdvancePage.routeName),
        builder: (_) => GroupedWallpaperAutoAdvancePage(groupId: groupId, controller: wallpaperGroupController),
      ),
    );
  }

  /// Opens the effects editor for the playing group.
  ///
  /// The editor only needs the group aggregate, not the wallpaper page's range
  /// draft: effects are written straight through, so the view can manage them
  /// without saving the page.
  Future<void> _openEffects() async {
    final groupId = _state?.groupId ?? '';
    if (groupId.isEmpty || groupId == wallpaperGroupNoneId) return;
    await wallpaperGroupController.init();
    if (!mounted) return;
    await _pushImmersive(
      MaterialPageRoute(
        settings: const RouteSettings(name: GroupedWallpaperEffectsPage.routeName),
        builder: (_) => GroupedWallpaperEffectsPage(groupId: groupId, controller: wallpaperGroupController),
      ),
    );
    await _load();
  }

  /// Opens the global gesture bindings.
  Future<void> _openGestures() async {
    await _pushImmersive(
      MaterialPageRoute(
        settings: const RouteSettings(name: GroupedWallpaperGesturesPage.routeName),
        builder: (_) => const GroupedWallpaperGesturesPage(),
      ),
    );
    await _load();
  }

  /// Opens the wallpaper's explanation, which also documents the lock and the
  /// notification's button sets.
  Future<void> _openAbout() async {
    await _pushImmersive(
      MaterialPageRoute(
        settings: const RouteSettings(name: VisibleRangeAboutPage.routeName),
        builder: (_) => const VisibleRangeAboutPage(wallpaperFirst: true),
      ),
    );
  }

  Future<void> _toggleNotification() async {
    final enabled = _state?.notification ?? true;
    await wallpaperEngineLink.setNotification(!enabled);
    await _load();
    if (!mounted || enabled) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.wallpaperNotificationOffHint)));
  }

  /// Turns the grouped wallpaper off without touching what is on screen.
  ///
  /// The same action as the group page's: the last frame stays, and the wallpaper
  /// simply stops following its group. The page keeps describing that frame.
  Future<void> _disableWallpaper() async {
    if (_stepping) return;
    await wallpaperEngineLink.setDisabled(true);
    await wallpaperEngineLink.prepare();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.wallpaperGroupWallpaperDisabled)));
  }

  /// Whether the photo on screen can be deleted from here.
  ///
  /// The viewer's own visibility rule is the source of truth: read-only and
  /// browse-only modes and a photo that cannot be edited are refused, and a stack
  /// (RAW + JPEG) is left to the gallery viewer, which hosts the multi-page
  /// conductor its delete needs.
  bool get _canDeletePhoto {
    final entry = _entry;
    if (entry == null || _stepping || entry.isStack) return false;
    final appMode = context.read<ValueNotifier<AppMode>>().value;
    return EntryActionDelegate(entry, entry, null).isVisible(appMode: appMode, action: EntryAction.delete);
  }

  /// Deletes the photo on screen, then shows the next one.
  ///
  /// The deletion itself is the viewer's action, so the recycling bin, the
  /// confirmations, the progress report and the source refresh behave exactly as
  /// in the gallery; the policy below only reports success, which is when the
  /// wallpaper steps. Deleting is the one action that must not keep showing the
  /// photo, which is why the step is unconditional on success.
  void _deletePhoto() {
    final entry = _entry;
    if (entry == null || !_canDeletePhoto) return;
    final deletedEntryId = entry.id;
    EntryActionDelegate(
      entry,
      entry,
      null,
      viewerDeletePolicy: _DeleteThenAdvancePolicy(onDeleted: () => unawaited(_advanceAfterDelete(deletedEntryId: deletedEntryId))),
    ).onActionSelected(context, EntryAction.delete);
  }

  /// Shows the next photo after a delete, on the surface being viewed.
  Future<void> _advanceAfterDelete({required int deletedEntryId}) async {
    await _step(previous: false);
    if (!mounted) return;
    // With nothing left to show, the engine keeps the frame already on screen
    // (the empty-group rule), which is the photo the user just deleted. The page
    // explains why nothing moved instead of looking like it ignored the action.
    final state = _state;
    final stillShowing = _surface.isLock ? state?.lock?.entryId == deletedEntryId : state?.currentSlot?.entryId == deletedEntryId;
    if (stillShowing) _explainEmptyGroup();
  }

  /// Explains that the deleted photo was the group's last one.
  ///
  /// The notice is consumed here so the group page below does not ask again; it
  /// dedupes per episode, and a successful bake starts a new one.
  void _explainEmptyGroup() {
    final l10n = context.l10n;
    final name = groupedWallpaperEmptyNotice.groupName ?? _state?.groupName ?? '';
    groupedWallpaperEmptyNotice.dismiss();
    unawaited(
      showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.wallpaperGroupEmptyTitle),
          content: Text(l10n.wallpaperGroupEmptyMessage(name)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(MaterialLocalizations.of(context).okButtonLabel)),
          ],
        ),
      ),
    );
  }

  /// Locks the group on screen, exactly like the bar's lock button.
  ///
  /// Locking adds protection, so it asks for nothing; unlocking is the action
  /// that needs the PIN.
  Future<void> _lockGroup() async {
    final groupId = _state?.groupId ?? '';
    if (groupId.isEmpty || groupId == wallpaperGroupNoneId) return;
    await wallpaperLockService.init();
    await wallpaperLockService.lockGroup(groupId);
    await wallpaperEngineLink.refreshLock();
    await _load();
  }

  Future<void> _unlockGroup() async {
    if (await promptGroupSwitchUnlock(context)) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = _state;
    final entry = _entry;
    final locked = wallpaperLockService.groupSwitchLocked;
    final lock = _surface.isLock ? state?.lock : null;
    final photoTitle = _surface.isLock ? (lock?.title ?? '') : (state?.entryTitle ?? '');
    final picking = _pickingGroup;
    final title = switch (_pending) {
      _PendingStep.previousPhoto => l10n.wallpaperGroupSwitchingPrevious,
      _PendingStep.nextPhoto => l10n.wallpaperGroupSwitchingNext,
      _PendingStep.groupPick => l10n.wallpaperGroupSwitching,
      null => picking != null ? l10n.wallpaperGroupSelectGroup : photoTitle,
    };
    final pendingGroup = _pendingGroup;
    final status = state != null && pendingGroup != null
        ? l10n.wallpaperGroupSwitchingInfo(state.groupNumber, state.groupName, pendingGroup.number, pendingGroup.name)
        : picking != null
        ? l10n.wallpaperGroupSelectGroupInfo(picking.number, picking.name)
        : null;
    final canOpenGroup = state != null && state.groupId.isNotEmpty && state.groupId != wallpaperGroupNoneId;
    final hasLockSurface = _hasLockSurface;
    final disabled = state?.status == GroupedWallpaperStatus.disabled;
    final canPrevious = _surface.isLock ? (lock?.recent.any((record) => record.entryId != lock.entryId) ?? false) : state != null && groupedWallpaperCanGoPrevious(state);
    // The lock surface can be stepped before it has a frame: the first step is
    // what bakes the decoy, so gating on `lock != null` would make it unreachable.
    final canNext = _surface.isLock ? hasLockSurface : state != null && groupedWallpaperCanGoNext(state);
    final canStepGroup = state != null && groupedWallpaperCanStepGroup(state, locked: locked);
    // Locking is the bar's rule: an unlocked lock needs a real group on screen,
    // and the button only offers a lock the guard would actually enforce.
    final canLock = !locked && canOpenGroup && state.status == GroupedWallpaperStatus.ready;
    final canDelete = _canDeletePhoto;
    final info = state == null
        ? null
        : _surface.isLock
        ? l10n.groupedWallpaperViewInfoLock(state.groupNumber, state.groupName)
        : l10n.groupedWallpaperViewInfo(state.groupNumber, state.groupName, state.count);
    // The frame is surface-sized, so the resolved quarter turns are the only way
    // to tell a turned photo from an upright one.
    final rotated = _surface.isLock ? (lock?.isRotated ?? false) : (state?.currentSlot?.isRotated ?? false);
    final subtitle = info == null
        ? null
        : rotated
        ? l10n.groupedWallpaperViewInfoRotated(info)
        : info;
    final viewport = MediaQuery.sizeOf(context);
    final padShape = _padShape(viewport: viewport, picking: picking != null);
    final padCells = _padConfig.cellsFor(padShape);
    // Only meaningful while picking: which drawn cells carry cancel/confirm,
    // and how many cells the bottom bar must append after its actions. The
    // bottom bar draws its actions in a row rather than the pad's grid, so it
    // resolves against that shorter list.
    final pickerDrawn = _padConfig.usesBottomBar ? _padConfig.actions.take(3).toList() : padCells;
    final pickerCells = picking == null ? null : _padConfig.groupSwitchCells(pickerDrawn);

    Widget moreCell() => SizedBox(
      width: groupedWallpaperControlPadCell,
      height: groupedWallpaperControlPadCell,
      child: PopupMenuButton<_ViewAction>(
        icon: const Icon(AIcons.more, color: Colors.white),
        // Matches `_padButton`: the menu button's default padding made this
        // cell's glyph sit slightly off the grid the other eight share.
        padding: EdgeInsets.zero,
        iconSize: 24,
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
        onSelected: (action) => unawaited(_onAction(action)),
        // The order follows the thumb's reach, not importance: the menu opens
        // beside the pad, which rests in the middle-to-lower part of a
        // one-handed screen, so the entries nearest the centre are the easiest
        // to hit and the ends are the hardest. Frequency therefore descends
        // outwards from the centre: set-up-once actions sit at the far top, the
        // actions the page exists for straddle the centre, and the rare,
        // deliberate ones sink to the bottom. Do not sort this alphabetically
        // or by section name, or the most used entries drift out of reach.
        itemBuilder: (context) => [
          // Settings are configured once and then rarely touched, so they sit
          // at the far end of the thumb's reach behind one labelled entry.
          PopupMenuItem(
            value: _ViewAction.settings,
            child: WallpaperMenuRow.setting(AIcons.settings, l10n.groupedWallpaperSettingsTitle, subtitle: l10n.groupedWallpaperSettingsSubtitle),
          ),
          const PopupMenuDivider(),
          // The decoy is managed here, not on the lock screen:
          // its gestures are deliberately inert. The entry stays
          // visible for a group without a split so the menu says
          // why there is nothing to switch to, instead of hiding
          // the control the user is looking for.
          PopupMenuItem(
            value: _ViewAction.switchSurface,
            enabled: hasLockSurface,
            child: WallpaperMenuRow.action(
              AIcons.visibleRangeActive,
              !hasLockSurface
                  ? l10n.wallpaperGroupNoLockSurface
                  : _surface.isLock
                  ? l10n.wallpaperGroupViewHomeWallpaper
                  : l10n.wallpaperGroupViewLockWallpaper,
            ),
          ),
          // What the user opened this page to do: see the photo, see what else
          // the group may draw, go back a few photos, hand the photo on. These
          // straddle the menu's centre, which is the reachable band.
          PopupMenuItem(
            value: _ViewAction.history,
            child: WallpaperMenuRow.action(AIcons.history, l10n.wallpaperGroupHistoryTitle),
          ),
          PopupMenuItem(
            value: _ViewAction.openInViewer,
            enabled: entry != null,
            child: WallpaperMenuRow.action(AIcons.image, l10n.groupedWallpaperViewOpenInViewer),
          ),
          PopupMenuItem(
            value: _ViewAction.openInAlbum,
            enabled: entry?.directory != null,
            child: WallpaperMenuRow.action(AIcons.album, l10n.groupedWallpaperViewOpenInAlbum),
          ),
          if (canOpenGroup)
            PopupMenuItem(
              value: _ViewAction.viewWholeGroup,
              child: WallpaperMenuRow.action(AIcons.allCollection, l10n.groupedWallpaperViewWholeGroup),
            ),
          PopupMenuItem(
            value: _ViewAction.share,
            enabled: entry != null,
            child: WallpaperMenuRow.action(AIcons.share, l10n.groupedWallpaperViewShare),
          ),
          const PopupMenuDivider(),
          // Rare, but always deliberate. Opening the group page duplicates the
          // back button and the page below this one, so it no longer earns a
          // place in the reachable band.
          PopupMenuItem(
            value: _ViewAction.openGroups,
            child: WallpaperMenuRow.action(AIcons.wallpaper, l10n.groupedWallpaperViewOpenGroups),
          ),
          // The group lock is the same state as the group
          // page's and the bar's: locking never asks, and
          // unlocking asks for the group password.
          if (locked)
            PopupMenuItem(
              value: _ViewAction.unlockGroup,
              child: WallpaperMenuRow.action(AIcons.unlocked, l10n.wallpaperGroupUnlockCurrent),
            )
          else
            PopupMenuItem(
              value: _ViewAction.lockGroup,
              enabled: canLock && !_stepping,
              child: WallpaperMenuRow.action(AIcons.locked, l10n.wallpaperGroupLockCurrent),
            ),
          // The most disruptive entry sits as far from the thumb as the menu
          // allows: nothing else here switches the wallpaper away.
          PopupMenuItem(
            value: _ViewAction.disableWallpaper,
            enabled: !disabled && wallpaperEngineLink.isAttached,
            child: WallpaperMenuRow.action(AIcons.wallpaperStopped, l10n.wallpaperGroupDisableWallpaper),
          ),
          const PopupMenuDivider(),
          PopupMenuItem(
            value: _ViewAction.about,
            child: WallpaperMenuRow.action(AIcons.info, l10n.aboutWallpaperTitle),
          ),
        ],
      ),
    );

    /// One configured action, with the same enabled rules the old fixed pad had.
    Widget cellFor(GroupedWallpaperPadAction action) {
      final label = groupedWallpaperPadActionLabel(context, action);
      switch (action) {
        case GroupedWallpaperPadAction.previousPhoto:
          return _padButton(
            tooltip: _surface.isLock ? l10n.wallpaperGroupLockPrevious : l10n.wallpaperGroupPreviousPhoto,
            icon: AIcons.previousArtwork,
            onPressed: canPrevious && !_stepping ? () => unawaited(_step(previous: true)) : null,
            pending: _pending == _PendingStep.previousPhoto,
          );
        case GroupedWallpaperPadAction.nextPhoto:
          return _padButton(
            tooltip: _surface.isLock ? l10n.wallpaperGroupLockNext : l10n.wallpaperGroupNextPhoto,
            icon: AIcons.nextArtwork,
            onPressed: canNext && !_stepping ? () => unawaited(_step(previous: false)) : null,
            pending: _pending == _PendingStep.nextPhoto,
          );
        case GroupedWallpaperPadAction.more:
          return moreCell();
        case GroupedWallpaperPadAction.nextGroup:
          return _padButton(
            tooltip: label,
            icon: AIcons.groupNext,
            onPressed: canStepGroup && !_stepping ? () => _walkGroupPick(next: true) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.previousGroup:
          return _padButton(
            tooltip: label,
            icon: AIcons.groupPrevious,
            onPressed: canStepGroup && !_stepping ? () => _walkGroupPick(next: false) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.delete:
          return _padButton(tooltip: label, icon: AIcons.delete, onPressed: canDelete ? _deletePhoto : null, pending: false);
        case GroupedWallpaperPadAction.openGroups:
          return _padButton(tooltip: label, icon: groupedWallpaperPadActionIcon(action), onPressed: () => unawaited(_onAction(_ViewAction.openGroups)), pending: false);
        case GroupedWallpaperPadAction.openInGallery:
          return _padButton(
            tooltip: label,
            icon: groupedWallpaperPadActionIcon(action),
            onPressed: entry != null ? () => unawaited(_onAction(_ViewAction.openInViewer)) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.openInAlbum:
          return _padButton(
            tooltip: label,
            icon: groupedWallpaperPadActionIcon(action),
            onPressed: entry?.directory != null ? () => unawaited(_onAction(_ViewAction.openInAlbum)) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.viewWholeGroup:
          return _padButton(
            tooltip: label,
            icon: groupedWallpaperPadActionIcon(action),
            onPressed: canOpenGroup ? () => unawaited(_onAction(_ViewAction.viewWholeGroup)) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.share:
          return _padButton(
            tooltip: label,
            icon: groupedWallpaperPadActionIcon(action),
            onPressed: entry != null ? () => unawaited(_onAction(_ViewAction.share)) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.shareCopy:
          return _padButton(
            tooltip: label,
            icon: groupedWallpaperPadActionIcon(action),
            iconSize: groupedWallpaperPadActionIconSize(action),
            onPressed: entry != null ? () => unawaited(runGroupedWallpaperShare(context, entry)) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.history:
          return _padButton(tooltip: label, icon: groupedWallpaperPadActionIcon(action), onPressed: () => unawaited(_onAction(_ViewAction.history)), pending: false);
        case GroupedWallpaperPadAction.autoAdvance:
          return _padButton(
            tooltip: label,
            icon: groupedWallpaperPadActionIcon(action),
            onPressed: canOpenGroup ? () => unawaited(_onAction(_ViewAction.autoAdvance)) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.effects:
          return _padButton(
            tooltip: label,
            icon: groupedWallpaperPadActionIcon(action),
            onPressed: canOpenGroup ? () => unawaited(_onAction(_ViewAction.effects)) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.gestures:
          return _padButton(tooltip: label, icon: groupedWallpaperPadActionIcon(action), onPressed: () => unawaited(_onAction(_ViewAction.gestures)), pending: false);
        case GroupedWallpaperPadAction.switchSurface:
          return _padButton(
            tooltip: label,
            icon: groupedWallpaperPadActionIcon(action),
            onPressed: hasLockSurface ? () => unawaited(_onAction(_ViewAction.switchSurface)) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.toggleNotification:
          return _padButton(tooltip: label, icon: groupedWallpaperPadActionIcon(action), onPressed: () => unawaited(_onAction(_ViewAction.toggleNotification)), pending: false);
        case GroupedWallpaperPadAction.disableWallpaper:
          return _padButton(
            tooltip: label,
            icon: groupedWallpaperPadActionIcon(action),
            onPressed: !disabled && wallpaperEngineLink.isAttached ? () => unawaited(_onAction(_ViewAction.disableWallpaper)) : null,
            pending: false,
          );
        case GroupedWallpaperPadAction.toggleLock:
          return _padButton(
            tooltip: locked ? l10n.wallpaperGroupUnlockCurrent : l10n.wallpaperGroupLockCurrent,
            icon: locked ? AIcons.unlocked : AIcons.locked,
            onPressed: locked ? () => unawaited(_onAction(_ViewAction.unlockGroup)) : (canLock && !_stepping ? () => unawaited(_onAction(_ViewAction.lockGroup)) : null),
            pending: false,
          );
        case GroupedWallpaperPadAction.about:
          return _padButton(tooltip: label, icon: groupedWallpaperPadActionIcon(action), onPressed: () => unawaited(_onAction(_ViewAction.about)), pending: false);
      }
    }

    /// One of the two buttons that replace configured cells while picking.
    Widget pickerButton({required bool confirm}) => _padButton(
      tooltip: confirm ? l10n.wallpaperGroupConfirmSwitch : l10n.wallpaperGroupCancelSwitch,
      icon: confirm ? AIcons.checked : AIcons.clear,
      onPressed: _stepping ? null : (confirm ? () => unawaited(_confirmGroupPick()) : _cancelGroupPick),
      pending: false,
    );

    /// A hidden cell that still keeps its place, so the pad never reflows.
    Widget padPlaceholder() => const SizedBox(width: groupedWallpaperControlPadCell, height: groupedWallpaperControlPadCell);

    /// One grid cell: the picker's pair while picking, else the configured
    /// action. Everything the picker does not need is hidden.
    Widget? padCellAt(int index) {
      final cells = pickerCells;
      if (cells == null) {
        final action = padCells[index];
        return action == null ? null : cellFor(action);
      }
      if (index == cells.cancel) return pickerButton(confirm: false);
      if (index == cells.confirm) return pickerButton(confirm: true);
      final action = padCells[index];
      return action != null && GroupedWallpaperPadConfig.isGroupStep(action) ? cellFor(action) : null;
    }

    /// The bottom bar's buttons: its first three actions, or the picker's set.
    ///
    /// While picking, every button but the group steps and the picker is
    /// hidden; the picker appends cells after the row when the three drawn
    /// actions leave no room for it.
    Widget bottomBarActions() {
      final actions = _padConfig.actions.take(3).toList();
      final cells = pickerCells;
      if (cells == null) {
        return Row(mainAxisSize: MainAxisSize.min, children: [for (final action in actions) cellFor(action)]);
      }
      final total = actions.length + cells.extra;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++)
            if (i == cells.cancel)
              pickerButton(confirm: false)
            else if (i == cells.confirm)
              pickerButton(confirm: true)
            else if (i < actions.length && GroupedWallpaperPadConfig.isGroupStep(actions[i]))
              cellFor(actions[i])
            else
              padPlaceholder(),
        ],
      );
    }

    final page = Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_photo == null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _surface.isLock && hasLockSurface ? l10n.wallpaperGroupLockNotBaked : l10n.groupedWallpaperViewEmpty,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final viewportSize = constraints.biggest;
                final childSize = coverSizeFor(viewportSize, _aspect);
                _syncViewport(childSize, viewportSize);
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _chromeVisible = !_chromeVisible),
                  // The direct gesture for "do something else with this photo",
                  // like the viewer's own long press: the chooser, no menu.
                  onLongPress: () => unawaited(_openWith()),
                  child: InteractiveViewer(
                    transformationController: _viewport,
                    minScale: 1,
                    maxScale: 4,
                    constrained: false,
                    child: SizedBox(
                      width: childSize.width,
                      height: childSize.height,
                      child: Image.file(
                        File(_photo!),
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.high,
                        gaplessPlayback: true,
                      ),
                    ),
                  ),
                );
              },
            ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: !_chromeVisible,
              child: AnimatedOpacity(
                opacity: _chromeVisible ? 1 : 0,
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.black.withValues(alpha: .6), Colors.transparent],
                    ),
                  ),
                  child: Padding(
                    // The system bars are hidden here, so `SafeArea` would be
                    // zero; `viewPadding` keeps the chrome clear of a cutout.
                    padding: EdgeInsets.only(top: MediaQuery.viewPaddingOf(context).top),
                    child: const Row(children: [BackButton(color: Colors.white)]),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              ignoring: !_chromeVisible,
              child: AnimatedOpacity(
                opacity: _chromeVisible ? 1 : 0,
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                // The same panel Muzei's artwork screen uses: the two pages are
                // the same "look at the photo" surface, so they must not drift.
                child: WallpaperArtworkPanel(
                  title: title.isEmpty ? null : title,
                  status: status,
                  subtitle: subtitle,
                  onViewArtwork: () => unawaited(_openArtworkByTarget()),
                  onOpenWith: () => unawaited(_openWith()),
                  actions: _padConfig.usesBottomBar ? <Widget>[bottomBarActions()] : const <Widget>[],
                ),
              ),
            ),
          ),
          // The controls float instead of sitting in the info bar: a phone is
          // held in one hand, so their place is draggable and remembered. The
          // bottom-bar mode hides the pad and puts the same buttons in the panel.
          if (!_padConfig.usesBottomBar)
            GroupedWallpaperControlPad(
              position: _padPosition,
              viewportSize: viewport,
              safeInsets: MediaQuery.viewPaddingOf(context),
              onMoved: _onPadMoved,
              visible: _chromeVisible,
              shape: padShape,
              cells: [for (var i = 0; i < padCells.length; i++) padCellAt(i)],
            ),
        ],
      ),
    );
    // A gesture/notification view is the app's root: back leaves to the desktop,
    // and the app's double-back setting decides whether the first press warns or
    // exits. A view opened from the group page keeps its default pop back to it.
    return widget.groupPageBelow ? page : AvesPopScope(handlers: [doubleBackPopHandler], child: page);
  }

  static const _spinner = SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2));

  /// One pad cell: a fixed square, so the 3/2/1 bands line up without measuring.
  Widget _padButton({required String tooltip, required IconData icon, double iconSize = 24, required VoidCallback? onPressed, required bool pending}) => SizedBox(
    width: groupedWallpaperControlPadCell,
    height: groupedWallpaperControlPadCell,
    child: IconButton(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      iconSize: iconSize,
      color: Colors.white,
      disabledColor: Colors.white38,
      onPressed: onPressed,
      icon: pending ? _spinner : Icon(icon),
    ),
  );
}

/// Tells the page when the viewer's delete actually completed.
///
/// Everything else stays the viewer's own behaviour: the recycling bin, the
/// confirmations, the progress report and the source refresh. Only a successful
/// delete reports back, so a cancelled confirmation or a failed move leaves the
/// wallpaper on the photo it was showing.
class _DeleteThenAdvancePolicy implements ViewerDeletePolicy {
  final VoidCallback _advance;

  new({required VoidCallback onDeleted}) : _advance = onDeleted;

  @override
  bool get replacesStandardConfirmation => false;

  @override
  bool isPrivateCopy(AvesEntry entry) => false;

  @override
  Future<bool> confirmDelete(BuildContext context, AvesEntry entry) async => true;

  @override
  Future<bool> deletePrivateCopy(BuildContext context, AvesEntry entry) async => false;

  @override
  void onDeleted(AvesEntry entry) => _advance();
}
