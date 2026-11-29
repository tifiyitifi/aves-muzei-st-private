import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_filter.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/wallpaper_group_tile.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves_model/aves_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  WallpaperGroupFilter filter({
    bool enabled = true,
    bool playing = false,
    bool paused = false,
    bool stopped = false,
  }) => WallpaperGroupFilter(
    groupId: 'group-a',
    number: 1,
    name: 'Group A',
    enabled: enabled,
    playing: playing,
    paused: paused,
    stopped: stopped,
  );

  Widget wrap(Widget tile) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Center(
        child: SizedBox(width: 180, height: 240, child: tile),
      ),
    ),
  );

  Widget tile(WallpaperGroupFilter value) => WallpaperGroupTile(
    filter: value,
    tileLayout: TileLayout.grid,
    tileSize: const Size(180, 240),
    onTap: () {},
  );

  testWidgets('the lamp marks the playing group', (tester) async {
    await tester.pumpWidget(wrap(tile(filter(playing: true))));

    expect(find.byIcon(AIcons.visibleRangeActive), findsOneWidget);
    expect(find.byIcon(AIcons.pause), findsNothing);
    expect(find.byIcon(AIcons.wallpaperStopped), findsNothing);
  });

  testWidgets('an enabled group that is not playing shows pause', (tester) async {
    await tester.pumpWidget(wrap(tile(filter(paused: true))));

    expect(find.byIcon(AIcons.pause), findsOneWidget);
    expect(find.byIcon(AIcons.visibleRangeActive), findsNothing);
    expect(find.byIcon(AIcons.wallpaperStopped), findsNothing);
  });

  testWidgets('a stopped group shows the stop mark', (tester) async {
    await tester.pumpWidget(wrap(tile(filter(stopped: true))));

    expect(find.byIcon(AIcons.wallpaperStopped), findsOneWidget);
    expect(find.byIcon(AIcons.visibleRangeActive), findsNothing);
    expect(find.byIcon(AIcons.pause), findsNothing);
  });

  testWidgets('a disabled group carries no state mark and is dimmed', (tester) async {
    await tester.pumpWidget(wrap(tile(filter(enabled: false))));

    expect(find.byIcon(AIcons.visibleRangeActive), findsNothing);
    expect(find.byIcon(AIcons.pause), findsNothing);
    expect(find.byIcon(AIcons.wallpaperStopped), findsNothing);
    expect(tester.widgetList<Opacity>(find.byType(Opacity)).any((widget) => widget.opacity == .55), isTrue);
  });

  testWidgets('group 0 shows the stop mark while nothing plays', (tester) async {
    await tester.pumpWidget(
      wrap(
        tile(
          const WallpaperGroupFilter(groupId: null, number: 0, name: '@wallpaperGroupNone', stopped: true),
        ),
      ),
    );

    expect(find.byIcon(AIcons.wallpaperStopped), findsOneWidget);
  });
}
