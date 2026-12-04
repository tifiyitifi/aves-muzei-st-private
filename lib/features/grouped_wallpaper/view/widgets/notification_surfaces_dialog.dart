import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

String notificationSurfaceName(BuildContext context, GroupedWallpaperNotificationSurface surface) => switch (surface) {
      GroupedWallpaperNotificationSurface.lockScreen => context.l10n.wallpaperNotificationSurfaceLockScreen,
      GroupedWallpaperNotificationSurface.shade => context.l10n.wallpaperNotificationSurfaceShade,
    };

/// The selected surfaces as one line, in catalogue order.
String notificationSurfacesSummary(BuildContext context, Set<GroupedWallpaperNotificationSurface> surfaces) {
  if (surfaces.isEmpty) return context.l10n.wallpaperNotificationSurfacesNone;
  final ordered = surfaces.toList()..sort((a, b) => a.index.compareTo(b.index));
  return ordered.map((surface) => notificationSurfaceName(context, surface)).join(' · ');
}

/// Lets the user pick none, one or both surfaces the bar may be posted on.
///
/// The result is null when the dialog was cancelled and an empty set when the
/// user cleared every box: those are different answers, so the caller must not
/// spell "none" as null.
Future<Set<GroupedWallpaperNotificationSurface>?> showNotificationSurfacesDialog(
  BuildContext context, {
  required Set<GroupedWallpaperNotificationSurface> initial,
  required String title,
}) =>
    showDialog<Set<GroupedWallpaperNotificationSurface>>(
      context: context,
      builder: (context) => _NotificationSurfacesDialog(initial: initial, title: title),
    );

class _NotificationSurfacesDialog extends StatefulWidget {
  final Set<GroupedWallpaperNotificationSurface> initial;
  final String title;

  const new({required this.initial, required this.title});

  @override
  State<_NotificationSurfacesDialog> createState() => _NotificationSurfacesDialogState();
}

class _NotificationSurfacesDialogState extends State<_NotificationSurfacesDialog> {
  late final Set<GroupedWallpaperNotificationSurface> _selected = {...widget.initial};

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final surface in GroupedWallpaperNotificationSurface.values)
            CheckboxListTile(
              value: _selected.contains(surface),
              onChanged: (value) => setState(() {
                if (value ?? false) {
                  _selected.add(surface);
                } else {
                  _selected.remove(surface);
                }
              }),
              title: Text(notificationSurfaceName(context, surface)),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
              dense: true,
            ),
          const SizedBox(height: 8),
          Text(
            l10n.wallpaperNotificationSurfacesHint,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        TextButton(onPressed: () => Navigator.pop(context, _selected), child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    );
  }
}
