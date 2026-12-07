import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/batch_ops/view/batch_records_tile.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_artwork_open_target.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/notification_surfaces_dialog.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_auto_advance_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_effects_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_gestures_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_pad_editor_page.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_transfer_actions.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_labels.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_auto_switch_service.dart';
import 'package:aves/features/wallpaper_auto_switch/view/wallpaper_auto_switch_page.dart';
import 'package:aves/features/wallpaper_auto_switch/view/wallpaper_switch_rule_editor_page.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/theme/styles.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Low-frequency settings for the grouped wallpaper's immersive view.
///
/// The page composes the existing editors instead of duplicating them: group
/// settings are bound to the group on screen, while the title destination,
/// notification, gestures and control pad belong to the view as a whole. The
/// two scopes are kept apart in the list, so a row that writes one group never
/// reads as a row that writes every group.
class GroupedWallpaperSettingsPage extends StatefulWidget {
  static const routeName = '/wallpaper_groups/settings';

  /// The group whose auto-advance and effects are edited. Group 0 has none.
  final String? groupId;

  /// Optional injected aggregate for tests; production uses the shared controller.
  final WallpaperGroupController? controller;

  const new({super.key, this.groupId, this.controller});

  @override
  State<GroupedWallpaperSettingsPage> createState() => _GroupedWallpaperSettingsPageState();
}

class _GroupedWallpaperSettingsPageState extends State<GroupedWallpaperSettingsPage> {
  WallpaperGroupController get _controller => widget.controller ?? wallpaperGroupController;

  /// One merged listenable for the page's own controller and the switch service.
  ///
  /// Created once: rebuilding a merged listenable would resubscribe every page
  /// build.
  late final Listenable _listenable = Listenable.merge([_controller, wallpaperAutoSwitchService]);

  WallpaperGroupStore? _store;
  GroupedWallpaperArtworkOpenTarget? _artworkOpenTarget;
  Set<GroupedWallpaperNotificationSurface>? _notificationSurfaces;
  List<BatchProfile>? _sharePresets;
  BatchProfile? _boundSharePreset;
  bool? _shareSilent;
  bool _controllerReady = false;

  WallpaperGroup? get _group {
    final groupId = widget.groupId;
    if (!_controllerReady || groupId == null || groupId.isEmpty || groupId == wallpaperGroupNoneId) return null;
    return _controller.groups.firstWhereOrNull((candidate) => candidate.id == groupId);
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    WallpaperGroupStore? store;
    GroupedWallpaperArtworkOpenTarget? artworkOpenTarget;
    Set<GroupedWallpaperNotificationSurface>? notificationSurfaces;
    List<BatchProfile>? sharePresets;
    BatchProfile? boundSharePreset;
    bool? shareSilent;
    try {
      store = WallpaperGroupStore(await getIt<AppDatabaseProvider>().open());
      artworkOpenTarget = await store.readViewArtworkOpenTarget();
      notificationSurfaces = await store.readNotificationSurfaces();
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to read the grouped wallpaper view settings', error, stack);
    }
    try {
      await batchSettings.ensureLoaded();
      sharePresets = await batchPresetService.profiles();
      boundSharePreset = await batchPresetService.boundProfile(BatchProfileKind.groupedWallpaper);
      shareSilent = batchSettings.groupedShareCopySilent;
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to read the grouped wallpaper share preset', error, stack);
    }

    var controllerReady = false;
    try {
      // A gesture can cold-start the app, so the group list may not be loaded.
      final groupId = widget.groupId;
      if (groupId != null && groupId.isNotEmpty && groupId != wallpaperGroupNoneId) {
        await _controller.init();
        controllerReady = true;
      }
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to load the viewed wallpaper group', error, stack);
    }
    try {
      await wallpaperAutoSwitchService.init();
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to load the automatic switch rules', error, stack);
    }

    if (!mounted) return;
    setState(() {
      _store = store;
      _artworkOpenTarget = artworkOpenTarget;
      _notificationSurfaces = notificationSurfaces;
      _sharePresets = sharePresets;
      _boundSharePreset = boundSharePreset;
      _shareSilent = shareSilent;
      _controllerReady = controllerReady;
    });
  }

  Future<void> _setShareSilent(bool enabled) async {
    setState(() => _shareSilent = enabled);
    await batchSettings.setGroupedShareCopySilent(enabled);
  }

  Future<void> _openSharePresetEditor() async {
    final profile = _boundSharePreset ?? await batchPresetService.boundProfile(BatchProfileKind.groupedWallpaper);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: BatchEditorPage.routeName),
        builder: (_) => BatchEditorPage(kind: BatchProfileKind.groupedWallpaper, profile: profile),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _setArtworkOpenTarget(GroupedWallpaperArtworkOpenTarget target) async {
    setState(() => _artworkOpenTarget = target);
    final store = _store;
    if (store == null) return;
    try {
      await store.writeViewArtworkOpenTarget(target);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to write the artwork title destination', error, stack);
    }
  }

  Future<void> _pickArtworkOpenTarget(GroupedWallpaperArtworkOpenTarget current) async {
    final selected = await showDialog<GroupedWallpaperArtworkOpenTarget>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.groupedWallpaperSettingsArtworkTap),
        content: SingleChildScrollView(
          child: RadioGroup<GroupedWallpaperArtworkOpenTarget>(
            groupValue: current,
            onChanged: (target) => Navigator.of(context).pop(target),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final target in GroupedWallpaperArtworkOpenTarget.values)
                  RadioListTile<GroupedWallpaperArtworkOpenTarget>(
                    value: target,
                    title: Text(_artworkTargetName(context, target)),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        ],
      ),
    );
    if (selected != null) await _setArtworkOpenTarget(selected);
  }

  Future<void> _setNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> surfaces) async {
    setState(() => _notificationSurfaces = surfaces);
    final store = _store;
    if (store == null) return;
    try {
      await store.writeNotificationSurfaces(surfaces);
      await wallpaperEngineLink.setNotificationSurfaces(surfaces);
      if (!mounted || surfaces.isNotEmpty) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.wallpaperNotificationOffHint)));
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to write the wallpaper notification surfaces', error, stack);
    }
  }

  Future<void> _pickNotificationSurfaces(Set<GroupedWallpaperNotificationSurface> initial) async {
    final selected = await showNotificationSurfacesDialog(context, initial: initial, title: context.l10n.wallpaperNotificationSurfaces);
    if (selected == null || !mounted) return;
    await _setNotificationSurfaces(selected);
  }

  Future<void> _openAutoAdvance() async {
    final group = _group;
    if (group == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: GroupedWallpaperAutoAdvancePage.routeName),
        builder: (_) => GroupedWallpaperAutoAdvancePage(groupId: group.id, controller: _controller),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openAutoSwitch() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: WallpaperAutoSwitchPage.routeName),
        builder: (_) => const WallpaperAutoSwitchPage(),
      ),
    );
    if (mounted) setState(() {});
  }

  /// Opens the rule editor already targeting [group].
  ///
  /// A user who opened this page from a group means 「this group in the
  /// morning」, so the rule starts pointing there instead of sending them back
  /// to pick it again.
  Future<void> _openAutoSwitchForGroup(WallpaperGroup group) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: WallpaperSwitchRuleEditorPage.routeName),
        builder: (_) => WallpaperSwitchRuleEditorPage(presetTargetGroupId: group.id),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openEffects() async {
    final group = _group;
    if (group == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: GroupedWallpaperEffectsPage.routeName),
        builder: (_) => GroupedWallpaperEffectsPage(groupId: group.id, controller: _controller),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _openGestures() => Navigator.of(context).push(
    MaterialPageRoute(
      settings: const RouteSettings(name: GroupedWallpaperGesturesPage.routeName),
      builder: (_) => const GroupedWallpaperGesturesPage(),
    ),
  );

  Future<void> _openPadEditor() => Navigator.of(context).push(
    MaterialPageRoute(
      settings: const RouteSettings(name: GroupedWallpaperPadEditorPage.routeName),
      builder: (_) => const GroupedWallpaperPadEditorPage(),
    ),
  );

  String _artworkTargetName(BuildContext context, GroupedWallpaperArtworkOpenTarget target) {
    final l10n = context.l10n;
    return switch (target) {
      GroupedWallpaperArtworkOpenTarget.viewer => l10n.groupedWallpaperViewOpenInViewer,
      GroupedWallpaperArtworkOpenTarget.album => l10n.groupedWallpaperViewOpenInAlbum,
      GroupedWallpaperArtworkOpenTarget.group => l10n.groupedWallpaperViewWholeGroup,
    };
  }

  /// A section header, matching the pad editor's title treatment.
  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Text(text, style: AStyles.sectionTitleStyle(context.knownLocale)),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final artworkOpenTarget = _artworkOpenTarget;
    final notificationSurfaces = _notificationSurfaces;
    final sharePresets = _sharePresets;
    final activeSharePreset = _boundSharePreset ?? sharePresets?.firstWhereOrNull((profile) => profile.id == batchSettings.boundPresetId(BatchProfileKind.groupedWallpaper));
    final shareSilent = _shareSilent;
    return AvesScaffold(
      appBar: AppBar(title: Text(l10n.groupedWallpaperSettingsTitle)),
      body: ListenableBuilder(
        listenable: _listenable,
        builder: (context, _) {
          final group = _group;
          return ListView(
            children: [
              _sectionTitle(group == null ? l10n.groupedWallpaperSettingsCurrentGroup : l10n.groupedWallpaperSettingsCurrentGroupNamed(wallpaperGroupName(context, group))),
              ListTile(
                leading: const Icon(AIcons.autoAdvance),
                title: Text(l10n.muzeiWallpaperAutoAdvance),
                subtitle: group == null ? null : Text(groupedWallpaperAutoAdvanceSummary(context, group)),
                trailing: const Icon(AIcons.next),
                enabled: group != null,
                onTap: group == null ? null : () => unawaited(_openAutoAdvance()),
              ),
              ListTile(
                leading: const Icon(AIcons.palette),
                title: Text(l10n.muzeiWallpaperEffects),
                trailing: const Icon(AIcons.next),
                enabled: group != null,
                onTap: group == null ? null : () => unawaited(_openEffects()),
              ),
              const Divider(height: 1),
              _sectionTitle(l10n.groupedWallpaperSettingsGeneral),
              ListTile(
                leading: const Icon(AIcons.image),
                title: Text(l10n.groupedWallpaperSettingsArtworkTap),
                subtitle: artworkOpenTarget == null ? null : Text(_artworkTargetName(context, artworkOpenTarget)),
                enabled: artworkOpenTarget != null,
                onTap: artworkOpenTarget == null ? null : () => unawaited(_pickArtworkOpenTarget(artworkOpenTarget)),
              ),
              ListTile(
                leading: const Icon(Icons.swap_horiz),
                title: Text(l10n.settingsWallpaperAutoSwitch),
                subtitle: Text(l10n.wallpaperAutoSwitchRuleCount(wallpaperAutoSwitchService.rules.length)),
                trailing: const Icon(AIcons.next),
                onTap: () => unawaited(_openAutoSwitch()),
              ),
              // A shortcut into the general rule list, not a group setting: the
              // editor only starts with this group as its target.
              ListTile(
                leading: const Icon(Icons.playlist_add),
                title: Text(l10n.wallpaperAutoSwitchFromGroup),
                subtitle: group == null ? null : Text(wallpaperGroupName(context, group)),
                trailing: const Icon(AIcons.next),
                enabled: group != null,
                onTap: group == null ? null : () => unawaited(_openAutoSwitchForGroup(group)),
              ),
              ListTile(
                leading: const Icon(AIcons.checked),
                title: Text(l10n.wallpaperNotificationSurfaces),
                subtitle: notificationSurfaces == null ? null : Text(notificationSurfacesSummary(context, notificationSurfaces)),
                // Greyed until the stored value is known, so a tap cannot write a
                // value the user did not see.
                enabled: notificationSurfaces != null,
                onTap: notificationSurfaces == null ? null : () => unawaited(_pickNotificationSurfaces(notificationSurfaces)),
              ),
              ListTile(
                leading: const Icon(AIcons.gestures),
                title: Text(l10n.wallpaperGroupGestures),
                trailing: const Icon(AIcons.next),
                onTap: () => unawaited(_openGestures()),
              ),
              ListTile(
                leading: const Icon(AIcons.dragHandle),
                title: Text(l10n.settingsWallpaperViewPad),
                subtitle: Text(l10n.settingsWallpaperViewPadSubtitle),
                trailing: const Icon(AIcons.next),
                onTap: () => unawaited(_openPadEditor()),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(AIcons.copy),
                title: Text(l10n.groupedWallpaperSharePresetTile),
                subtitle: Text(activeSharePreset == null ? l10n.groupedWallpaperSharePresetNone : batchPresetDisplayName(context, activeSharePreset)),
                trailing: const Icon(AIcons.next),
                onTap: sharePresets == null ? null : () => unawaited(_openSharePresetEditor()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(l10n.groupedWallpaperSharePresetDescription, style: Theme.of(context).textTheme.bodySmall),
              ),
              SwitchListTile(
                secondary: const Icon(AIcons.checked),
                title: Text(l10n.groupedWallpaperShareSilent),
                subtitle: Text(l10n.groupedWallpaperShareSilentDescription),
                value: shareSilent ?? true,
                onChanged: shareSilent == null ? null : (value) => unawaited(_setShareSilent(value)),
              ),
              const BatchRecordsTile(sinkId: BatchSink.wallpaperId),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(AIcons.fileExport),
                title: Text(l10n.groupedWallpaperTransferExport),
                onTap: () => unawaited(exportGroupedWallpaper(context)),
              ),
              ListTile(
                leading: const Icon(AIcons.fileImport),
                title: Text(l10n.groupedWallpaperTransferImport),
                onTap: () => unawaited(importGroupedWallpaper(context)),
              ),
            ],
          );
        },
      ),
    );
  }
}
