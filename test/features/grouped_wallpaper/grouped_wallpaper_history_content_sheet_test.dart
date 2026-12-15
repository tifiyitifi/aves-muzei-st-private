import 'dart:async';

import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_history_filter.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/view/widgets/grouped_wallpaper_history_content_sheet.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const groups = [
    WallpaperGroup(id: 'a', number: 1, name: 'Alpha'),
    WallpaperGroup(id: 'b', number: 2, name: 'Beta'),
  ];

  Widget wrap(void Function(BuildContext context) onOpen) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => onOpen(context),
              child: const Text('open'),
            ),
          ),
        ),
      );

  testWidgets('all groups is the first row and counts every record', (tester) async {
    final requested = <Set<WallpaperSurface>>[];
    await tester.pumpWidget(
      wrap(
        (context) => unawaited(
          showGroupedWallpaperHistoryContentSheet(
            context,
            initial: GroupedWallpaperHistoryFilter(groupIds: const {'a'}, surfaces: const {WallpaperSurface.home, WallpaperSurface.lock}),
            groups: groups,
            loadCounts: (surfaces) async {
              requested.add({...surfaces});
              return (all: 5, byGroup: {'a': 3, 'b': 2});
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('All groups'), findsOneWidget);
    expect(find.text('5 records'), findsOneWidget);
    final allTop = tester.getTopLeft(find.byKey(const Key('history-content-all-groups'))).dy;
    final alphaTop = tester.getTopLeft(find.byKey(const ValueKey('history-content-group-a'))).dy;
    expect(allTop, lessThan(alphaTop));
    expect(requested, [
      {WallpaperSurface.home, WallpaperSurface.lock},
    ]);
  });

  testWidgets('clearing every group in multiple mode disables apply', (tester) async {
    await tester.pumpWidget(
      wrap(
        (context) => unawaited(
          showGroupedWallpaperHistoryContentSheet(
            context,
            initial: GroupedWallpaperHistoryFilter(groupIds: const {'a'}, surfaces: const {WallpaperSurface.home, WallpaperSurface.lock}),
            groups: groups,
            loadCounts: (surfaces) async => (all: 3, byGroup: {'a': 3, 'b': 0}),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('history-content-mode-multiple')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('history-content-group-a')));
    await tester.pumpAndSettle();

    final apply = tester.widget<FilledButton>(find.byKey(const Key('history-content-apply')));
    expect(apply.onPressed, isNull);
    expect(find.text('Select at least one group.'), findsOneWidget);
  });

  testWidgets('toggling a surface reloads counts and applies the chosen content', (tester) async {
    final requested = <Set<WallpaperSurface>>[];
    GroupedWallpaperHistoryFilter? result;
    await tester.pumpWidget(
      wrap(
        (context) => unawaited(
          showGroupedWallpaperHistoryContentSheet(
            context,
            initial: GroupedWallpaperHistoryFilter(groupIds: const {'a'}, surfaces: const {WallpaperSurface.home, WallpaperSurface.lock}),
            groups: groups,
            loadCounts: (surfaces) async {
              requested.add({...surfaces});
              final home = surfaces.contains(WallpaperSurface.home);
              return (all: home ? 3 : 1, byGroup: {'a': home ? 3 : 1, 'b': 0});
            },
          ).then((value) => result = value),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('history-content-surface-lock')));
    await tester.pumpAndSettle();

    expect(requested.last, {WallpaperSurface.home});
    expect(find.text('3 records'), findsWidgets);

    await tester.tap(find.byKey(const Key('history-content-apply')));
    await tester.pumpAndSettle();
    expect(result, isNotNull);
    expect(result!.surfaces, {WallpaperSurface.home});
    expect(result!.groupIds, {'a'});
  });
}
