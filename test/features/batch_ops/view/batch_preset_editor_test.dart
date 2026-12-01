import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/view/batch_preset_editor_page.dart';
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

  Widget wrap(BatchProfile? profile, {BatchProfileKind kind = BatchProfileKind.batch}) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BatchPresetEditorPage(kind: kind, profile: profile),
      );

  List<TextField> fields(WidgetTester tester) => tester.widgetList<TextField>(find.byType(TextField)).toList(growable: false);

  testWidgets('a new preset starts with a serial and a description', (tester) async {
    await tester.pumpWidget(wrap(null));
    await tester.pumpAndSettle();

    final inputs = fields(tester);
    expect(inputs, hasLength(2));
    expect(inputs[0].controller!.text, 'Preset 1');
    expect(inputs[1].controller!.text, isNotEmpty);
    expect(inputs[1].controller!.text, contains('${DateTime.now().year}'));
  });

  testWidgets('saving a new preset claims the next serial and keeps the default description derived', (tester) async {
    await tester.pumpWidget(wrap(null));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = (await BatchProfileStore(db).getProfiles()).firstWhere((profile) => profile.serial == 1);
    expect(saved.name, 'Preset 1');
    expect(saved.description, isEmpty, reason: 'the creation time is derived, not frozen into the row');
  });

  testWidgets('stores a custom description', (tester) async {
    await tester.pumpWidget(wrap(null));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'Kept for sharing');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = (await BatchProfileStore(db).getProfiles()).firstWhere((profile) => profile.serial == 1);
    expect(saved.description, 'Kept for sharing');
  });

  testWidgets('editing a seeded default does not need a new name', (tester) async {
    final store = BatchProfileStore(db);
    await store.ensureSeeded(BatchProfileKind.batch);
    final profile = (await store.getProfilesOf(BatchProfileKind.batch)).single;
    expect(profile.name, isEmpty);

    await tester.pumpWidget(wrap(profile));
    await tester.pumpAndSettle();
    expect(fields(tester).first.controller!.text, 'Default');

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = (await store.getProfilesOf(BatchProfileKind.batch)).single;
    expect(saved.name, isEmpty, reason: 'the localized seed label is not persisted as a name');
  });

  testWidgets('editing preserves the row kind even from another entry point', (tester) async {
    final now = DateTime(2026);
    final store = BatchProfileStore(db);
    await store.saveProfile(
      BatchProfile(
        id: 'batch-row',
        name: 'Batch row',
        actionsJson: encodeBatchActions([BatchActions.footer()]),
        kind: BatchProfileKind.batch,
        sortOrder: 10,
        isActive: false,
        createdAt: now,
        updatedAt: now,
      ),
    );
    final profile = (await store.getProfiles()).single;

    // The share settings page lists the global pool, so it can open a batch row.
    await tester.pumpWidget(wrap(profile, kind: BatchProfileKind.share));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = (await store.getProfiles()).firstWhere((profile) => profile.id == 'batch-row');
    expect(saved.kind, BatchProfileKind.batch);
  });
}
