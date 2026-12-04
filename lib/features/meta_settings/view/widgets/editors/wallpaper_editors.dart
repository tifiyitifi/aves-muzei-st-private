import 'dart:async';

import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_frame_retention.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_nav_mode.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_actions.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_transition.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_nav_controller.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/grouped_wallpaper_history_limit_dialog.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/notification_surfaces_dialog.dart';
import 'package:aves/features/meta_settings/model/setting_def.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/common/identity/aves_list_subtitle.dart';
import 'package:aves/widgets/dialogs/selection_dialogs/common.dart';
import 'package:aves/widgets/dialogs/selection_dialogs/single_selection.dart';
import 'package:material_ui/material_ui.dart';

/// Editors of the "Visible & wallpaper" category.
///
/// The grouped wallpaper keeps its switches in AppMeta, not in the v1 settings
/// store, so none of them can be a generic `toggle` def: each one reads the
/// store asynchronously and writes it back, and the engine link is told so the
/// frame on screen and the notification follow at once.

Future<WallpaperGroupStore> _store() async => WallpaperGroupStore(await getIt<AppDatabaseProvider>().open());

String _navModeName(BuildContext context, GroupedWallpaperNavMode mode) => switch (mode) {
      GroupedWallpaperNavMode.shared => context.l10n.settingsWallpaperNavModeShared,
      GroupedWallpaperNavMode.separateLeft => context.l10n.settingsWallpaperNavModeLeft,
      GroupedWallpaperNavMode.separateRight => context.l10n.settingsWallpaperNavModeRight,
    };

/// Picks where the wallpaper's bottom-bar entry sits relative to the visible
/// range's.
class WallpaperNavModeEditor extends StatelessWidget {
  final SettingDef def;

  const new({super.key, required this.def});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: groupedWallpaperNavController,
        builder: (context, _) {
          final mode = groupedWallpaperNavController.mode;
          return ListTile(
            title: Text(def.title(context)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AvesListSubtitle(_navModeName(context, mode)),
                if (def.subtitle?.call(context) case final hint?) AvesListSubtitle(hint),
              ],
            ),
            onTap: () => showSelectionDialog<GroupedWallpaperNavMode>(
              context: context,
              builder: (context) => AvesSingleSelectionDialog<GroupedWallpaperNavMode>(
                initialValue: mode,
                options: {for (final value in GroupedWallpaperNavMode.values) value: _navModeName(context, value)},
                title: context.l10n.settingsWallpaperNavMode,
              ),
              onSelection: (value) => unawaited(groupedWallpaperNavController.setMode(value)),
            ),
          );
        },
      );
}

/// Picks where the notification bar is shown.
///
/// The bar is one notification, so the choice is a set: none disables it
/// entirely, one keeps the foreground service only while that surface is
/// visible, and both is the previous always-on behaviour. The value lives in
/// AppMeta like the other wallpaper switches, so it is read once when the tile
/// is built.
class WallpaperNotificationSurfacesEditor extends StatefulWidget {
  final SettingDef def;

  const new({super.key, required this.def});

  @override
  State<WallpaperNotificationSurfacesEditor> createState() => _WallpaperNotificationSurfacesEditorState();
}

class _WallpaperNotificationSurfacesEditorState extends State<WallpaperNotificationSurfacesEditor> {
  Set<GroupedWallpaperNotificationSurface>? _value;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final value = await (await _store()).readNotificationSurfaces();
      if (!mounted) return;
      setState(() => _value = value);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to read the notification surfaces', error, stack);
    }
  }

  Future<void> _pick(Set<GroupedWallpaperNotificationSurface> initial) async {
    final selected = await showNotificationSurfacesDialog(context, initial: initial, title: widget.def.title(context));
    if (selected == null || !mounted) return;
    setState(() => _value = selected);
    try {
      final store = await _store();
      await store.writeNotificationSurfaces(selected);
      await wallpaperEngineLink.setNotificationSurfaces(selected);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to write the notification surfaces', error, stack);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    final hint = widget.def.subtitle?.call(context);
    return ListTile(
      title: Text(widget.def.title(context)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null) AvesListSubtitle(notificationSurfacesSummary(context, value)),
          if (hint != null) AvesListSubtitle(hint),
        ],
      ),
      enabled: value != null,
      onTap: value == null ? null : () => unawaited(_pick(value)),
    );
  }
}

/// Picks which button set the unlocked notification bar shows.
///
/// The lock screen is deliberately not affected: it always offers the group
/// actions, so a screen lock can never leave the group the lock protects. The
/// explanation lives in the About page, so the tile only names the current
/// choice.
class WallpaperNotificationActionsEditor extends StatefulWidget {
  final SettingDef def;

  const new({super.key, required this.def});

  @override
  State<WallpaperNotificationActionsEditor> createState() => _WallpaperNotificationActionsEditorState();
}

class _WallpaperNotificationActionsEditorState extends State<WallpaperNotificationActionsEditor> {
  GroupedWallpaperNotificationActions? _value;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final value = await (await _store()).readNotificationActions();
      if (!mounted) return;
      setState(() => _value = value);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to read the wallpaper notification actions', error, stack);
    }
  }

  Future<void> _set(GroupedWallpaperNotificationActions value) async {
    setState(() => _value = value);
    try {
      // The store is the source of truth; the engine call carries the value into
      // `state.json` so the native bar re-posts with the new set at once.
      await (await _store()).writeNotificationActions(value);
      await wallpaperEngineLink.setNotificationActions(value);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to write the wallpaper notification actions', error, stack);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return ListTile(
      title: Text(widget.def.title(context)),
      subtitle: value == null ? null : AvesListSubtitle(_notificationActionsName(context, value)),
      enabled: value != null,
      onTap: value == null
          ? null
          : () => showSelectionDialog<GroupedWallpaperNotificationActions>(
                context: context,
                builder: (context) => AvesSingleSelectionDialog<GroupedWallpaperNotificationActions>(
                  initialValue: value,
                  options: {for (final option in GroupedWallpaperNotificationActions.values) option: _notificationActionsName(context, option)},
                  title: context.l10n.settingsWallpaperNotificationActions,
                ),
                onSelection: (selected) => unawaited(_set(selected)),
              ),
    );
  }
}

String _notificationActionsName(BuildContext context, GroupedWallpaperNotificationActions actions) => switch (actions) {
      GroupedWallpaperNotificationActions.wallpaper => context.l10n.settingsWallpaperNotificationActionsWallpaper,
      GroupedWallpaperNotificationActions.group => context.l10n.settingsWallpaperNotificationActionsGroup,
    };

/// Picks how a photo change animates.
///
/// The value is global, not per group: a fade runs between frames that may come
/// from different groups, and the effects blob it would otherwise live in is the
/// frame cache key, so a duration there would re-bake every frame.
class WallpaperTransitionEditor extends StatefulWidget {
  final SettingDef def;

  const new({super.key, required this.def});

  @override
  State<WallpaperTransitionEditor> createState() => _WallpaperTransitionEditorState();
}

class _WallpaperTransitionEditorState extends State<WallpaperTransitionEditor> {
  GroupedWallpaperTransition? _value;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final value = await (await _store()).readTransition();
      if (!mounted) return;
      setState(() => _value = value);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to read the wallpaper transition', error, stack);
    }
  }

  Future<void> _set(GroupedWallpaperTransition value) async {
    setState(() => _value = value);
    try {
      // The store is the source of truth; the engine call carries the value into
      // `state.json` so the renderer fades with it before the next bake.
      await (await _store()).writeTransition(value);
      await wallpaperEngineLink.setTransition(value);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to write the wallpaper transition', error, stack);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return ListTile(
      title: Text(widget.def.title(context)),
      subtitle: value == null ? null : Text(_transitionName(context, value)),
      enabled: value != null,
      onTap: value == null
          ? null
          : () => showSelectionDialog<GroupedWallpaperTransition>(
                context: context,
                builder: (context) => AvesSingleSelectionDialog<GroupedWallpaperTransition>(
                  initialValue: value,
                  options: {for (final option in GroupedWallpaperTransition.values) option: _transitionName(context, option)},
                  title: context.l10n.settingsWallpaperTransition,
                ),
                onSelection: (selected) => unawaited(_set(selected)),
              ),
    );
  }
}

String _transitionName(BuildContext context, GroupedWallpaperTransition transition) => switch (transition) {
      GroupedWallpaperTransition.off => context.l10n.settingsWallpaperTransitionOff,
      GroupedWallpaperTransition.short => context.l10n.settingsWallpaperTransitionShort,
      GroupedWallpaperTransition.standard => context.l10n.settingsWallpaperTransitionStandard,
      GroupedWallpaperTransition.long => context.l10n.settingsWallpaperTransitionLong,
    };

/// Picks how many baked frames the renderer keeps on the GPU.
///
/// The frame on screen is always kept, so this never changes the first frame a
/// surface shows; it only trades memory for an instant tap.
class WallpaperFrameRetentionEditor extends StatefulWidget {
  final SettingDef def;

  const new({super.key, required this.def});

  @override
  State<WallpaperFrameRetentionEditor> createState() => _WallpaperFrameRetentionEditorState();
}

class _WallpaperFrameRetentionEditorState extends State<WallpaperFrameRetentionEditor> {
  GroupedWallpaperFrameRetention? _value;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final value = await (await _store()).readFrameRetention();
      if (!mounted) return;
      setState(() => _value = value);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to read the wallpaper frame retention', error, stack);
    }
  }

  Future<void> _set(GroupedWallpaperFrameRetention value) async {
    setState(() => _value = value);
    try {
      // The store is the source of truth; the engine call carries the value into
      // `state.json` so the renderer applies it before the next bake.
      await (await _store()).writeFrameRetention(value);
      await wallpaperEngineLink.setFrameRetention(value);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to write the wallpaper frame retention', error, stack);
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = _value;
    return ListTile(
      title: Text(widget.def.title(context)),
      subtitle: value == null ? null : AvesListSubtitle(_retentionName(context, value)),
      enabled: value != null,
      onTap: value == null
          ? null
          : () => showSelectionDialog<GroupedWallpaperFrameRetention>(
                context: context,
                builder: (context) => AvesSingleSelectionDialog<GroupedWallpaperFrameRetention>(
                  initialValue: value,
                  options: {for (final option in GroupedWallpaperFrameRetention.values) option: _retentionName(context, option)},
                  optionSubtitleBuilder: (option) => _retentionSubtitle(context, option),
                  title: context.l10n.settingsWallpaperFrameRetention,
                  message: context.l10n.settingsWallpaperFrameRetentionMessage,
                ),
                onSelection: (selected) => unawaited(_set(selected)),
              ),
    );
  }
}

String _retentionName(BuildContext context, GroupedWallpaperFrameRetention retention) => switch (retention) {
      GroupedWallpaperFrameRetention.auto => context.l10n.settingsWallpaperFrameRetentionAuto,
      GroupedWallpaperFrameRetention.all => context.l10n.settingsWallpaperFrameRetentionAll,
      GroupedWallpaperFrameRetention.displayed => context.l10n.settingsWallpaperFrameRetentionDisplayed,
    };

String _retentionSubtitle(BuildContext context, GroupedWallpaperFrameRetention retention) => switch (retention) {
      GroupedWallpaperFrameRetention.auto => context.l10n.settingsWallpaperFrameRetentionAutoSubtitle,
      GroupedWallpaperFrameRetention.all => context.l10n.settingsWallpaperFrameRetentionAllSubtitle,
      GroupedWallpaperFrameRetention.displayed => context.l10n.settingsWallpaperFrameRetentionDisplayedSubtitle,
    };

/// Opens the history limit dialog, the same one the group page and the history
/// page use, so the number is entered one way everywhere.
class WallpaperHistoryLimitEditor extends StatefulWidget {
  final SettingDef def;

  const new({super.key, required this.def});

  @override
  State<WallpaperHistoryLimitEditor> createState() => _WallpaperHistoryLimitEditorState();
}

class _WallpaperHistoryLimitEditorState extends State<WallpaperHistoryLimitEditor> {
  int? _limit;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final limit = await (await _store()).readHistoryLimit();
      if (!mounted) return;
      setState(() => _limit = limit);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to read the wallpaper history limit', error, stack);
    }
  }

  Future<void> _edit() async {
    final limit = _limit;
    if (limit == null) return;
    final value = await showGroupedWallpaperHistoryLimitDialog(context, limit: limit);
    if (value == null || !mounted) return;
    try {
      // The store is the source of truth; the engine call only carries the value
      // into `state.json` so the notification greys "previous" at once.
      await (await _store()).writeHistoryLimit(value);
      await wallpaperEngineLink.setHistoryLimit(value);
    } catch (error, stack) {
      groupedWallpaperLog.e('failed to write the wallpaper history limit', error, stack);
    }
    if (!mounted) return;
    setState(() => _limit = value);
  }

  @override
  Widget build(BuildContext context) {
    final limit = _limit;
    return ListTile(
      title: Text(widget.def.title(context)),
      subtitle: limit == null ? null : Text('$limit'),
      enabled: limit != null,
      onTap: () => unawaited(_edit()),
    );
  }
}
