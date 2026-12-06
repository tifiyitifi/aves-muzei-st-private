import 'package:aves/theme/icons.dart';
import 'package:material_ui/material_ui.dart';

/// What a row of a grouped wallpaper More menu does.
enum WallpaperMenuRowKind {
  /// Runs an action now. The row carries no trailing affordance, because there
  /// is no further surface behind it.
  action,

  /// Opens a settings surface. The row ends with a chevron, the one mark that
  /// tells a setting apart from an action in every menu.
  setting,
}

/// One row of the grouped wallpaper More menus.
///
/// The view's pad menu and the group page's overflow menu share this row, so
/// the two surfaces never drift: a setting reads the same everywhere and an
/// action never grows a chevron by accident.
class WallpaperMenuRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? subtitle;
  final WallpaperMenuRowKind kind;

  const new({
    super.key,
    required this.icon,
    required this.text,
    this.subtitle,
    this.kind = WallpaperMenuRowKind.action,
  });

  const new action(this.icon, this.text, {super.key, this.subtitle}) : kind = WallpaperMenuRowKind.action;

  const new setting(this.icon, this.text, {super.key, this.subtitle}) : kind = WallpaperMenuRowKind.setting;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    return Row(
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(text),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                ),
            ],
          ),
        ),
        if (kind == WallpaperMenuRowKind.setting) ...[
          const SizedBox(width: 12),
          const Icon(AIcons.next, size: 18),
        ],
      ],
    );
  }
}
