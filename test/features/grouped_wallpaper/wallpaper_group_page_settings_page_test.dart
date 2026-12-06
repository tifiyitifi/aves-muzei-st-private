import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_store.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group_switcher.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_page_session.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_range_controller.dart';
import 'package:aves/features/grouped_wallpaper/view/wallpaper_group_page_settings_page.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart' show VisibleRangeActiveStyle;
import 'package:aves/l10n/l10n.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../helpers/sqlite3_loader.dart';

/// The group page's own settings: presentation choices of the page and the
/// split of its range editor.
void main() {
  setUpAll(() {
    ensureSqlite3Loaded();
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  late AppDatabase db;
  late WallpaperGroupController groupController;
  late WallpaperGroupRangeController controller;

  setUp(() async {
    // The selected-group session is process-wide; a fresh test starts cold.
    wallpaperGroupPageSession
      ..initialized = false
      ..selectedGroupId = null;
    db = AppDatabase(NativeDatabase.memory());
    final store = WallpaperGroupStore(db);
    await store.writeDefaultsVersion(WallpaperGroupController.defaultsVersion);
    await store.saveGroups([
      const WallpaperGroup(id: 'group-a', number: 1, name: 'Group A', current: true, createdAt: 1, updatedAt: 1),
    ]);
    groupController = WallpaperGroupController(injectedDatabase: db, defaultLoader: () async => []);
    controller = WallpaperGroupRangeController(groupController: groupController, injectedDatabase: db);
    getIt.registerSingleton<AppDatabaseProvider>(AppDatabaseProvider(injected: db));
    await controller.init();
    await controller.selectGroup('group-a');
  });

  tearDown(() async {
    await getIt.unregister<AppDatabaseProvider>();
    controller.dispose();
    groupController.dispose();
    await db.close();
  });

  Widget wrap(WallpaperGroupPageSettingsPage page) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: page,
  );

  testWidgets('the switcher style is chosen from the page settings', (tester) async {
    await tester.pumpWidget(wrap(WallpaperGroupPageSettingsPage(controller: controller)));
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: find.byType(SegmentedButton<WallpaperGroupSwitcherStyle>), matching: find.text('Section')));
    await tester.pumpAndSettle();

    expect(controller.switcherStyle, WallpaperGroupSwitcherStyle.sections);
    // It is this page's preference, stored under its own key.
    final meta = await AppMetaStore(db).read({WallpaperGroupRangeController.keySwitcherStyle});
    expect(meta[WallpaperGroupRangeController.keySwitcherStyle], WallpaperGroupSwitcherStyle.sections.name);
  });

  testWidgets('the active range style is chosen from the page settings', (tester) async {
    await tester.pumpWidget(wrap(WallpaperGroupPageSettingsPage(controller: controller)));
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: find.byType(SegmentedButton<VisibleRangeActiveStyle>), matching: find.text('Tiles')));
    await tester.pumpAndSettle();

    expect(controller.activeStyle, VisibleRangeActiveStyle.tiles);
    final meta = await AppMetaStore(db).read({WallpaperGroupRangeController.keyActiveStyle});
    expect(meta[WallpaperGroupRangeController.keyActiveStyle], VisibleRangeActiveStyle.tiles.name);
  });

  testWidgets('the separate lock switch edits the page draft', (tester) async {
    await tester.pumpWidget(wrap(WallpaperGroupPageSettingsPage(controller: controller)));
    await tester.pumpAndSettle();

    expect(controller.separateLockRange, isFalse);
    await tester.tap(find.widgetWithText(SwitchListTile, 'Separate lock'));
    await tester.pumpAndSettle();

    expect(controller.separateLockRange, isTrue);
    // The split is a group edit, so it waits for the page's own save.
    expect(controller.dirty, isTrue);
  });

  testWidgets('the surface selector follows the split', (tester) async {
    await tester.pumpWidget(wrap(WallpaperGroupPageSettingsPage(controller: controller)));
    await tester.pumpAndSettle();

    // Without a lock range there is nothing to switch to.
    final lockSegment = find.descendant(of: find.byType(SegmentedButton<WallpaperSurface>), matching: find.text('Lock screen'));
    await tester.tap(lockSegment);
    await tester.pumpAndSettle();
    expect(controller.surface, WallpaperSurface.home);

    await tester.tap(find.widgetWithText(SwitchListTile, 'Separate lock'));
    await tester.pumpAndSettle();
    await tester.tap(lockSegment);
    await tester.pumpAndSettle();
    expect(controller.surface, WallpaperSurface.lock);
  });

  testWidgets('group settings are disabled without a selected group', (tester) async {
    await controller.selectGroup(null);
    await tester.pumpWidget(wrap(WallpaperGroupPageSettingsPage(controller: controller)));
    await tester.pumpAndSettle();

    final separateLock = tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Separate lock'));
    expect(separateLock.onChanged, isNull);
  });
}
