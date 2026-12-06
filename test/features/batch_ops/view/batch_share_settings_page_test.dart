import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/db/batch_sink_store.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_share_settings_page.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common.dart';
import '../../../helpers/sqlite3_loader.dart';

/// The share page owns two things the user can only change here: how long the
/// temporary folder keeps a copy, and which share profiles exist.
///
/// Every database call stays inside the test body: the in-memory connection is
/// opened in the same zone that writes to it, which is what keeps Drift's locks
/// out of a zone mismatch under the widget tester's fake async.
void main() {
  late AppDatabase db;
  late AppDatabaseProvider provider;

  setUpAll(() async {
    await setUpAllServices();
    ensureSqlite3Loaded();
  });

  tearDownAll(() async {
    await tearDownAllServices();
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    provider = AppDatabaseProvider(injected: db);
    getIt.registerSingleton<AppDatabaseProvider>(provider);
  });

  tearDown(() async {
    await getIt.unregister<AppDatabaseProvider>();
  });

  Widget wrap() => const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BatchShareSettingsPage(),
      );

  testWidgets('the policy editor writes the share sink retention', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final sinkStore = BatchSinkStore(db);
    await sinkStore.ensureSeeded();
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.textContaining('Keep 7 days'), findsOneWidget);

    await tester.tap(find.textContaining('Keep 7 days'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DropdownButtonFormField<int>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep 1 day').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final sink = await sinkStore.getSink(BatchSink.shareId);
    expect(sink?.retentionDays, 1);
  });

  testWidgets('lists every preset in the global pool', (tester) async {
    // The profile list sits below the retention block, so the default 800x600
    // test surface would not build those rows.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final store = BatchProfileStore(db);
    await store.ensureAllSeeded();
    final now = DateTime.now();
    for (final (id, name, kind, description) in [
      ('batch-1', 'Batch chain', BatchProfileKind.batch, ''),
      ('share-1', 'Share chain', BatchProfileKind.share, 'A note that does not fit in the name'),
    ]) {
      await store.saveProfile(
        BatchProfile(
          id: id,
          name: name,
          description: description,
          actionsJson: '[]',
          kind: kind,
          sortOrder: 1,
          isActive: true,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.text('Share chain'), findsOneWidget);
    expect(find.text('Batch chain'), findsOneWidget);
    expect(find.widgetWithText(ListTile, 'Share copy'), findsWidgets);
    expect(find.text('Wallpaper copy'), findsOneWidget);
    expect(find.text('sample move 1'), findsOneWidget);
    expect(find.text('A note that does not fit in the name'), findsOneWidget);
  });

  testWidgets('shows the temporary folder the explainer describes', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();

    expect(find.textContaining('Pictures/aves_copied_to_share'), findsOneWidget);
  });

  testWidgets('the wallpaper entry reads the wallpaper sink and its own preset', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final sinkStore = BatchSinkStore(db);
    await sinkStore.ensureSeeded();
    await sinkStore.updatePolicy(BatchSink.wallpaperId, retentionDays: 30, capacity: 100, outputTime: BatchOutputTime.sourceModified);
    await BatchProfileStore(db).ensureAllSeeded();
    final bound = BatchProfileStore.defaultIdFor(BatchProfileKind.groupedWallpaper);
    await batchSettings.setBoundPresetId(BatchProfileKind.groupedWallpaper, bound);

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BatchShareSettingsPage(sinkId: BatchSink.wallpaperId, kind: BatchProfileKind.groupedWallpaper),
      ),
    );
    await tester.pumpAndSettle();

    // The page names the wallpaper sink, not the share one it shares a folder with.
    expect(find.textContaining('Keep 30 days'), findsOneWidget);
    expect(find.textContaining('at most 100 files'), findsOneWidget);
    expect(find.textContaining('Pictures/aves_copied_to_share'), findsOneWidget);
    final profileTile = tester.widgetList<ListTile>(find.byType(ListTile)).firstWhere((tile) {
      final title = tile.title;
      return title is Text && title.data == 'Wallpaper copy' && tile.leading is Icon && (tile.leading! as Icon).icon!.codePoint == Icons.radio_button_checked.codePoint;
    });
    expect((profileTile.leading! as Icon).icon, Icons.radio_button_checked);

    await batchSettings.setBoundPresetId(BatchProfileKind.groupedWallpaper, null);
  });
}
