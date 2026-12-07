import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_results_page.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_artwork_open_target.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_surface.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/grouped_wallpaper/view/grouped_wallpaper_settings_page.dart';
import 'package:aves/features/wallpaper_auto_advance/model/wallpaper_advance_interval.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../helpers/sqlite3_loader.dart';

void main() {
  setUpAll(() async {
    await setUpAllServices();
    ensureSqlite3Loaded();
  });

  tearDownAll(() async {
    await tearDownAllServices();
  });

  late AppDatabase db;
  late WallpaperGroupStore store;
  late WallpaperGroupController controller;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    store = WallpaperGroupStore(db);
    await store.writeDefaultsVersion(WallpaperGroupController.defaultsVersion);
    await store.saveGroups([
      const WallpaperGroup(id: 'group-a', number: 1, name: 'Group A', current: true, createdAt: 1, updatedAt: 1),
    ]);
    controller = WallpaperGroupController(injectedDatabase: db, defaultLoader: () async => []);
    getIt.registerSingleton<AppDatabaseProvider>(AppDatabaseProvider(injected: db));
  });

  tearDown(() async {
    await getIt.unregister<AppDatabaseProvider>();
    controller.dispose();
    await db.close();
  });

  Widget wrap(GroupedWallpaperSettingsPage page) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: page,
  );

  testWidgets('the settings page groups the low-frequency view settings', (tester) async {
    await tester.pumpWidget(wrap(GroupedWallpaperSettingsPage(groupId: 'group-a', controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('Grouped wallpaper settings'), findsOneWidget);
    expect(find.text('Current group · Group A'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Auto-advance'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Effects'), findsOneWidget);
    expect(find.text('General settings'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Tap photo title'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Automatic group switching'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Auto-switch to this group…'), findsOneWidget);
    // The page grew past one viewport: assert the rest as it scrolls in.
    await tester.scrollUntilVisible(find.text('Notification surfaces'), 200);
    expect(find.widgetWithText(ListTile, 'Notification surfaces'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Gestures'), 200);
    expect(find.widgetWithText(ListTile, 'Gestures'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Wallpaper view buttons'), 200);
    expect(find.widgetWithText(ListTile, 'Wallpaper view buttons'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Grouped wallpaper batch preset'), 200);
    expect(find.widgetWithText(ListTile, 'Grouped wallpaper batch preset'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Run share copy silently'), 200);
    expect(find.widgetWithText(SwitchListTile, 'Run share copy silently'), findsOneWidget);
  });

  testWidgets('the settings page separates the current group from the general settings', (tester) async {
    await tester.pumpWidget(wrap(GroupedWallpaperSettingsPage(groupId: 'group-a', controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('Current group · Group A'), findsOneWidget);
    expect(find.text('General settings'), findsOneWidget);

    double topOf(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(topOf('Auto-advance'), lessThan(topOf('Effects')));
    expect(topOf('Effects'), lessThan(topOf('General settings')));
    expect(topOf('General settings'), lessThan(topOf('Tap photo title')));
    // The rule shortcut edits the general rule list, so it sits with the
    // auto-switch row it feeds instead of among the group rows.
    expect(topOf('Automatic group switching'), lessThan(topOf('Auto-switch to this group…')));
  });

  testWidgets('the preset tile opens the pool editor directly', (tester) async {
    await batchSettings.setBoundPresetId(BatchProfileKind.groupedWallpaper, BatchProfileStore.defaultIdFor(BatchProfileKind.groupedWallpaper));
    await tester.pumpWidget(wrap(GroupedWallpaperSettingsPage(groupId: 'group-a', controller: controller)));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Grouped wallpaper batch preset'), 200);
    await tester.tap(find.widgetWithText(ListTile, 'Grouped wallpaper batch preset'));
    await tester.pumpAndSettle();

    expect(find.byType(BatchEditorPage), findsOneWidget);
    // One picker for the preset pool; the sink lives in the Output section.
    expect(find.byType(DropdownButton<String>), findsOneWidget);
    expect(find.text('Edit preset'), findsOneWidget);
  });

  testWidgets('the records tile opens the wallpaper copy records', (tester) async {
    await tester.pumpWidget(wrap(GroupedWallpaperSettingsPage(groupId: 'group-a', controller: controller)));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Records'), 200);
    await tester.tap(find.widgetWithText(ListTile, 'Records'));
    await tester.pumpAndSettle();

    expect(find.byType(BatchResultsPage), findsOneWidget);
    // The wallpaper sink is preselected, so its chip is the active one.
    expect(find.text('Wallpaper copy (0)'), findsOneWidget);
  });

  testWidgets('the notification surfaces are chosen with a multi-select', (tester) async {
    await tester.pumpWidget(wrap(GroupedWallpaperSettingsPage(groupId: 'group-a', controller: controller)));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Notification surfaces'), 200);
    await tester.tap(find.widgetWithText(ListTile, 'Notification surfaces'));
    await tester.pumpAndSettle();
    expect(find.text('Lock screen'), findsOneWidget);
    expect(find.text('Notification shade'), findsOneWidget);

    // Clearing a surface is a real answer, not a cancel.
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Notification shade'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(await store.readNotificationSurfaces(), {GroupedWallpaperNotificationSurface.lockScreen});
    expect(find.widgetWithText(ListTile, 'Notification surfaces'), findsOneWidget);
  });

  testWidgets('the artwork title target can be changed from the settings page', (tester) async {
    await tester.pumpWidget(wrap(GroupedWallpaperSettingsPage(groupId: 'group-a', controller: controller)));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ListTile, 'Tap photo title'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open in album'));
    await tester.pumpAndSettle();

    expect(await store.readViewArtworkOpenTarget(), GroupedWallpaperArtworkOpenTarget.album);
    expect(find.widgetWithText(ListTile, 'Tap photo title'), findsOneWidget);
  });

  testWidgets('the auto-advance summary follows controller changes', (tester) async {
    await tester.pumpWidget(wrap(GroupedWallpaperSettingsPage(groupId: 'group-a', controller: controller)));
    await tester.pumpAndSettle();

    await controller.setAutoAdvance('group-a', interval: const WallpaperAdvanceInterval(Duration.secondsPerMinute));
    await tester.pump();

    final tile = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Auto-advance'));
    expect((tile.subtitle as Text).data, 'Every minute');
  });

  testWidgets('group settings are disabled for an unresolved group', (tester) async {
    await tester.pumpWidget(wrap(GroupedWallpaperSettingsPage(groupId: 'missing', controller: controller)));
    await tester.pumpAndSettle();

    expect(find.text('Current group'), findsOneWidget);
    final autoAdvance = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Auto-advance'));
    final effects = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Effects'));
    final notification = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Notification surfaces'));
    expect(autoAdvance.enabled, isFalse);
    expect(effects.enabled, isFalse);
    expect(notification.enabled, isTrue);
  });

  testWidgets('group settings are disabled without a playing group', (tester) async {
    await tester.pumpWidget(wrap(GroupedWallpaperSettingsPage(groupId: WallpaperGroup.none.id, controller: controller)));
    await tester.pumpAndSettle();

    // Group 0 has nothing to name, so the header stays plain instead of
    // borrowing a "none" label that would read as a group.
    expect(find.text('Current group'), findsOneWidget);
    final autoAdvance = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Auto-advance'));
    final effects = tester.widget<ListTile>(find.widgetWithText(ListTile, 'Effects'));
    expect(autoAdvance.enabled, isFalse);
    expect(effects.enabled, isFalse);
  });
}
