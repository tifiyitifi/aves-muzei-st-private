import 'dart:async';

import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_lock_surface_status.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group_switcher.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_range_controller.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart' show VisibleRangeActiveStyle;
import 'package:aves/features/wallpaper_lock/services/wallpaper_lock_service.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Settings that only shape the wallpaper group page.
///
/// The shared grouped wallpaper settings own what the wallpaper does; this page
/// owns how the group page presents and edits it: the switcher form, the active
/// range form, and whether the group has a separate lock range to edit. Keeping
/// them apart is what keeps the page's More menu to two settings entries.
class WallpaperGroupPageSettingsPage extends StatelessWidget {
  static const routeName = '/wallpaper_groups/page_settings';

  /// The page's live controller.
  ///
  /// The group page creates it and keeps it alive below this route, so the
  /// settings write the same draft the page is editing instead of opening a
  /// second one.
  final WallpaperGroupRangeController controller;

  const new({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AvesScaffold(
      appBar: AppBar(title: Text(l10n.wallpaperGroupPageSettingsTitle)),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final group = controller.selectedGroup;
          final locked = wallpaperLockService.groupSwitchLocked;
          final canEditGroup = group != null && !locked;
          return ListView(
            children: [
              _styleTile(
                context,
                icon: AIcons.wallpaper,
                title: l10n.wallpaperGroupSwitcherStyle,
                child: SegmentedButton<WallpaperGroupSwitcherStyle>(
                  segments: [
                    ButtonSegment(value: WallpaperGroupSwitcherStyle.chips, label: Text(l10n.wallpaperGroupSwitcherChips)),
                    ButtonSegment(value: WallpaperGroupSwitcherStyle.sections, label: Text(l10n.wallpaperGroupSwitcherSections)),
                    ButtonSegment(value: WallpaperGroupSwitcherStyle.grid5, label: Text(l10n.wallpaperGroupSwitcherGrid5)),
                  ],
                  selected: {controller.switcherStyle},
                  onSelectionChanged: (selection) => unawaited(controller.setSwitcherStyle(selection.first)),
                ),
              ),
              _styleTile(
                context,
                icon: AIcons.visibleRangeActive,
                title: l10n.visibleRangeActiveStyle,
                child: SegmentedButton<VisibleRangeActiveStyle>(
                  segments: [
                    ButtonSegment(value: VisibleRangeActiveStyle.section, label: Text(l10n.visibleRangeActiveStyleSection)),
                    ButtonSegment(value: VisibleRangeActiveStyle.compactChips, label: Text(l10n.visibleRangeActiveStyleChips)),
                    ButtonSegment(value: VisibleRangeActiveStyle.tiles, label: Text(l10n.visibleRangeActiveStyleTiles)),
                  ],
                  selected: {controller.activeStyle},
                  onSelectionChanged: (selection) => unawaited(controller.setActiveStyle(selection.first)),
                ),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(AIcons.locked),
                title: Text(l10n.wallpaperGroupSeparateLockRange),
                subtitle: Text(
                  locked
                      ? l10n.wallpaperGroupLockedSubtitle
                      : group == null
                      ? l10n.wallpaperGroupNoneBody
                      : l10n.wallpaperGroupSeparateLockHint,
                ),
                value: controller.separateLockRange,
                onChanged: canEditGroup ? (enabled) => unawaited(_setSeparateLockRange(context, enabled)) : null,
              ),
              _styleTile(
                context,
                icon: AIcons.visibleRangeActive,
                title: l10n.wallpaperGroupEditingSurface,
                enabled: controller.separateLockRange,
                child: SegmentedButton<WallpaperSurface>(
                  segments: [
                    ButtonSegment(value: WallpaperSurface.home, label: Text(l10n.wallpaperGroupSurfaceHome)),
                    ButtonSegment(value: WallpaperSurface.lock, label: Text(l10n.wallpaperGroupSurfaceLock)),
                  ],
                  selected: {controller.surface},
                  onSelectionChanged: controller.separateLockRange ? (selection) => unawaited(controller.switchSurface(selection.first)) : null,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _styleTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Widget child,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon),
              const SizedBox(width: 16),
              Expanded(child: Text(title)),
            ],
          ),
          const SizedBox(height: 8),
          Opacity(
            opacity: enabled ? 1 : .5,
            child: IgnorePointer(ignoring: !enabled, child: child),
          ),
        ],
      ),
    );
  }

  /// Toggles the split and, when it is turned on while the wallpaper runs,
  /// explains a device that cannot draw the decoy.
  ///
  /// The check only makes sense while this wallpaper is the system wallpaper:
  /// an inactive engine would report whatever the current wallpaper is, so it is
  /// skipped instead of pushing the user into the chooser just to assign a range.
  Future<void> _setSeparateLockRange(BuildContext context, bool enabled) async {
    await controller.setSeparateLockRange(enabled);
    if (!enabled || !wallpaperEngineLink.isActive || !context.mounted) return;
    final status = await wallpaperEngineLink.lockSurfaceStatus();
    if (!context.mounted) return;
    if (status == GroupedWallpaperLockSurfaceStatus.none || status == GroupedWallpaperLockSurfaceStatus.other) {
      await _showLockSurfaceUnsupported(context, status);
    }
  }

  /// Explains that this device will not draw the decoy, with a way to fix it.
  ///
  /// A device older than Android 14 cannot report the lock wallpaper at all and
  /// answers `unknown`: there is nothing useful to warn about, so the About page
  /// carries the explanation instead of a dialog.
  Future<void> _showLockSurfaceUnsupported(BuildContext context, GroupedWallpaperLockSurfaceStatus status) async {
    final l10n = context.l10n;
    final open = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(status == GroupedWallpaperLockSurfaceStatus.other ? l10n.wallpaperGroupLockSurfaceOther : l10n.wallpaperGroupLockSurfaceUnsupported),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(MaterialLocalizations.of(context).okButtonLabel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.wallpaperGroupLockSurfaceOpenChooser)),
        ],
      ),
    );
    if (open == true) await wallpaperEngineLink.openChooser();
  }
}
