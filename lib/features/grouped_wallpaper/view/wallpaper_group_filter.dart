import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_labels.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/theme/icons.dart';
import 'package:material_ui/material_ui.dart';

/// Grid adapter for one wallpaper group on the wallpaper page.
///
/// The page's grid is typed on `CollectionFilter`, and a group is not a media
/// filter: it selects which range the page edits. This adapter lets the group
/// cards take part in the real section layout (and therefore follow the grid,
/// list and mosaic modes) without teaching the upstream grid about groups. It is
/// view-only and never persisted.
class WallpaperGroupFilter extends CollectionFilter {
  static const type = 'wallpaper_group';

  /// Group id, or null for group 0 (「no wallpaper group effect」).
  final String? groupId;
  final int number;

  /// Stored name: an ARB key while bundled, user text once renamed.
  final String name;

  /// Stored description, shown as the card subtitle.
  final String description;
  final bool enabled;

  /// Whether the grouped wallpaper is on screen and follows this group.
  final bool playing;

  /// Whether the group is enabled but not the one showing.
  ///
  /// Covers both sides of a switch: while the wallpaper plays, every other
  /// enabled group is paused; while it is off, the group that was current is
  /// paused and the rest are stopped.
  final bool paused;

  /// Whether this is group 0 while the grouped wallpaper is not playing.
  ///
  /// The stopped indicator lives on group 0 so the page always says "nothing is
  /// playing" in one place, instead of leaving the last current group looking
  /// active after the feature was turned off.
  final bool stopped;

  /// The group whose range this page shows.
  final bool selected;
  /// Number of images the group's range resolves to, when known.
  final int? count;

  /// The group's saved range, shown as a one-line summary on the card.
  ///
  /// A wallpaper can look empty because of a restriction three screens deep, so
  /// the list states the range at a glance instead of leaving it to the page the
  /// user would have to open.
  final VisibleRange? range;

  const new({
    required this.groupId,
    required this.number,
    required this.name,
    this.description = '',
    this.enabled = true,
    this.playing = false,
    this.paused = false,
    this.stopped = false,
    this.selected = false,
    this.count,
    this.range,
    super.reversed = false,
  });

  bool get isNone => groupId == null;

  @override
  EntryPredicate get positiveTest => (_) => false;

  @override
  bool get exclusiveProp => false;

  @override
  String get universalLabel => name;

  @override
  String getLabel(BuildContext context) => wallpaperGroupNameOf(context, name: name, number: number, isNone: isNone);

  @override
  Widget? iconBuilder(BuildContext context, double size, {bool allowGenericIcon = true}) => Icon(AIcons.wallpaper, size: size);

  @override
  String get category => type;

  @override
  String get key => '$type-${groupId ?? 'none'}-$selected-$playing-$paused-$stopped-$enabled';

  @override
  Map<String, Object?> toJsonMap() => {
        'type': type,
        'groupId': groupId,
        'number': number,
        if (reversed) 'reversed': reversed,
      };

  @override
  List<Object?> get props => [groupId, number, name, description, enabled, playing, paused, stopped, selected, count, range, reversed];
}
