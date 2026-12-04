import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_preset_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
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
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_auto_switch_service.dart';
import 'package:aves/features/wallpaper_auto_switch/view/wallpaper_auto_switch_page.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Low-frequency settings for the grouped wallpaper's immersive view.
///
/// The page composes the existing editors instead of duplicating them: group
/// settings are bound to the group on screen, while the title destination,
/// notification, gestures and control pad belong to the view as a whole.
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
      _shareSilent = shareSilent;
      _controllerReady = controllerReady;
    });
  }

  Future<void> _setShareSilent(bool enabled) async {
    setState(() => _shareSilent = enabled);
    await batchSettings.setGroupedShareCopySilent(enabled);
  }

  Future<void> _openSharePresetEditor([BatchProfile? profile]) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: BatchPresetEditorPage.routeName),
        builder: (_) => BatchPresetEditorPage(kind: BatchProfileKind.groupedWallpaper, profile: profile),
      ),
    );
    if (!mounted) return;
    try {
      final presets = await batchPresetService.profiles();
      if (mounted) setState(() => _sharePresets = presets);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to reload the grouped wallpaper share preset', error, stack);
    }
  }

  Future<void> _activateSharePreset(BatchProfile profile) async {
    await batchPresetService.bind(BatchProfileKind.groupedWallpaper, profile.id);
    if (!mounted) return;
    final presets = await batchPresetService.profiles();
    if (mounted) setState(() => _sharePresets = presets);
  }

  Future<void> _openSharePresetPicker() async {
    final presets = _sharePresets ?? await batchPresetService.profiles();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => _GroupedSharePresetDialog(
        presets: presets,
        activeId: batchSettings.boundPresetId(BatchProfileKind.groupedWallpaper),
        onActivate: (profile) => unawaited(_activateSharePreset(profile)),
        onEdit: (profile) => unawaited(_openSharePresetEditor(profile)),
        onAdd: () => unawaited(_openSharePresetEditor()),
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final artworkOpenTarget = _artworkOpenTarget;
    final notificationSurfaces = _notificationSurfaces;
    final sharePresets = _sharePresets;
    // The picker dialog is a separate widget below.
    final activeSharePreset = sharePresets?.firstWhereOrNull((profile) => profile.id == batchSettings.boundPresetId(BatchProfileKind.groupedWallpaper));
    final shareSilent = _shareSilent;
    return AvesScaffold(
      appBar: AppBar(title: Text(l10n.groupedWallpaperSettingsTitle)),
      body: ListenableBuilder(
        listenable: _listenable,
        builder: (context, _) {
          final group = _group;
          return ListView(
            children: [
              ListTile(
                leading: const Icon(AIcons.image),
                title: Text(l10n.groupedWallpaperSettingsArtworkTap),
                subtitle: artworkOpenTarget == null ? null : Text(_artworkTargetName(context, artworkOpenTarget)),
                enabled: artworkOpenTarget != null,
                onTap: artworkOpenTarget == null ? null : () => unawaited(_pickArtworkOpenTarget(artworkOpenTarget)),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(AIcons.autoAdvance),
                title: Text(l10n.muzeiWallpaperAutoAdvance),
                subtitle: group == null ? null : Text(groupedWallpaperAutoAdvanceSummary(context, group)),
                trailing: const Icon(AIcons.next),
                enabled: group != null,
                onTap: group == null ? null : () => unawaited(_openAutoAdvance()),
              ),
              ListTile(
                leading: const Icon(Icons.swap_horiz),
                title: Text(l10n.settingsWallpaperAutoSwitch),
                subtitle: Text(l10n.wallpaperAutoSwitchRuleCount(wallpaperAutoSwitchService.rules.length)),
                trailing: const Icon(AIcons.next),
                onTap: () => unawaited(_openAutoSwitch()),
              ),
              ListTile(
                leading: const Icon(AIcons.palette),
                title: Text(l10n.muzeiWallpaperEffects),
                trailing: const Icon(AIcons.next),
                enabled: group != null,
                onTap: group == null ? null : () => unawaited(_openEffects()),
              ),
              const Divider(height: 1),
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
                onTap: sharePresets == null ? null : () => unawaited(_openSharePresetPicker()),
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

/// Picks the grouped wallpaper's active share preset and offers add/edit.
class _GroupedSharePresetDialog extends StatelessWidget {
  final List<BatchProfile> presets;
  final String? activeId;
  final ValueChanged<BatchProfile> onActivate;
  final ValueChanged<BatchProfile> onEdit;
  final VoidCallback onAdd;

  const new({
    required this.presets,
    required this.activeId,
    required this.onActivate,
    required this.onEdit,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.groupedWallpaperSharePresetTile),
      content: SizedBox(
        width: double.maxFinite,
        child: presets.isEmpty
            ? Text(l10n.groupedWallpaperSharePresetNone)
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final profile in presets)
                    ListTile(
                      leading: Icon(profile.id == activeId ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                      title: Text(batchPresetDisplayName(context, profile)),
                      onTap: () {
                        onActivate(profile);
                        Navigator.of(context).pop();
                      },
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: l10n.batchPresetEdit,
                        onPressed: () {
                          Navigator.of(context).pop();
                          onEdit(profile);
                        },
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
            onAdd();
          },
          child: Text(l10n.batchPresetAdd),
        ),
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
      ],
    );
  }
}
