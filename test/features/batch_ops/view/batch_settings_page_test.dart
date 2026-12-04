import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/preset_save_binding.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_settings_page.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common.dart';
import '../../../helpers/sqlite3_loader.dart';

void main() {
  late AppDatabase db;

  setUpAll(() async {
    await setUpAllServices();
    ensureSqlite3Loaded();
  });

  tearDownAll(() async {
    await tearDownAllServices();
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    getIt.registerSingleton<AppDatabaseProvider>(AppDatabaseProvider(injected: db));
  });

  tearDown(() async {
    await getIt.unregister<AppDatabaseProvider>();
    await db.close();
  });

  Widget wrap() => const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BatchSettingsPage(),
      );

  testWidgets('the save binding rows list and write the per-entry choice', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Grouped wallpaper'), 200);
    expect(find.text('When a preset is saved'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Batch processing'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Share copy'), findsWidgets);

    await tester.tap(find.widgetWithText(ListTile, 'Grouped wallpaper'));
    await tester.pumpAndSettle();
    final dialog = find.byType(AlertDialog);
    expect(find.descendant(of: dialog, matching: find.text('Never')), findsOneWidget);
    expect(find.descendant(of: dialog, matching: find.text('New preset only')), findsOneWidget);
    expect(find.descendant(of: dialog, matching: find.text('Always')), findsOneWidget);

    await tester.tap(find.descendant(of: dialog, matching: find.text('Never')));
    await tester.pumpAndSettle();

    expect(batchSettings.presetSaveBinding(BatchProfileKind.groupedWallpaper), PresetSaveBinding.never);
    expect(find.widgetWithText(ListTile, 'Grouped wallpaper'), findsOneWidget);
    expect(find.text('Never'), findsOneWidget);
  });
}
