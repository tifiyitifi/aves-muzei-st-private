import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/preset_save_binding.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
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

  Widget wrap(BatchProfile? profile, {BatchProfileKind kind = BatchProfileKind.batch, bool bindEntryPoint = true}) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BatchPresetEditorPage(kind: kind, profile: profile, bindEntryPoint: bindEntryPoint),
      );

  List<TextField> fields(WidgetTester tester) => tester.widgetList<TextField>(find.byType(TextField)).toList(growable: false);

  Future<BatchProfile> saveProfile(
    BatchProfileStore store, {
    required String id,
    required String name,
    BatchProfileKind kind = BatchProfileKind.batch,
    int sortOrder = 10,
  }) async {
    final now = DateTime(2026);
    final profile = BatchProfile(
      id: id,
      name: name,
      actionsJson: encodeBatchActions([BatchActions.refreshTime()]),
      kind: kind,
      sortOrder: sortOrder,
      isActive: false,
      createdAt: now,
      updatedAt: now,
    );
    await store.saveProfile(profile);
    return profile;
  }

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
    final store = BatchProfileStore(db);
    final profile = await saveProfile(store, id: 'batch-row', name: 'Batch row');

    // The share settings page lists the global pool, so it can open a batch row.
    await tester.pumpWidget(wrap(profile, kind: BatchProfileKind.share));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = (await store.getProfiles()).firstWhere((profile) => profile.id == 'batch-row');
    expect(saved.kind, BatchProfileKind.batch);
  });

  testWidgets('the editor lists the whole preset pool and selects the opened one', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    await saveProfile(store, id: 'two', name: 'Two', sortOrder: 11);

    await tester.pumpWidget(wrap(one));
    await tester.pumpAndSettle();

    expect(find.text('One'), findsWidgets);
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();

    expect(find.text('One'), findsWidgets);
    expect(find.text('Two'), findsWidgets);
  });

  testWidgets('switching loads the selected preset without changing the binding', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    await saveProfile(store, id: 'two', name: 'Two', sortOrder: 11);
    await batchSettings.setBoundPresetId(BatchProfileKind.batch, one.id);

    await tester.pumpWidget(wrap(one));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two').last);
    await tester.pumpAndSettle();

    expect(fields(tester).first.controller!.text, 'Two');
    expect(batchSettings.boundPresetId(BatchProfileKind.batch), one.id);
  });

  testWidgets('adding a preset creates it and binds it without leaving the page', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    await batchSettings.setPresetSaveBinding(BatchProfileKind.batch, PresetSaveBinding.newOnly);
    await batchSettings.setBoundPresetId(BatchProfileKind.batch, one.id);

    await tester.pumpWidget(wrap(one));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Fresh');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = (await store.getProfiles()).firstWhere((profile) => profile.name == 'Fresh');
    expect(saved.kind, BatchProfileKind.batch);
    expect(batchSettings.boundPresetId(BatchProfileKind.batch), saved.id);
    expect(find.text('Save'), findsOneWidget, reason: 'the pool editor stays open');
  });

  testWidgets('saving keeps the editor open and updates the selection', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    await batchSettings.setPresetSaveBinding(BatchProfileKind.batch, PresetSaveBinding.newOnly);
    await batchSettings.setBoundPresetId(BatchProfileKind.batch, one.id);

    await tester.pumpWidget(wrap(one));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Save'), findsOneWidget);
    expect(fields(tester).first.controller!.text, 'One');
    expect(find.text('Updated preset One'), findsOneWidget);
  });

  testWidgets('switching with unsaved edits asks before discarding', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    await saveProfile(store, id: 'two', name: 'Two', sortOrder: 11);

    await tester.pumpWidget(wrap(one));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'One edited');
    await tester.pump();
    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Two').last);
    await tester.pumpAndSettle();

    expect(find.text('Unsaved changes'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(fields(tester).first.controller!.text, 'Two');
    final saved = (await store.getProfiles()).firstWhere((profile) => profile.id == 'one');
    expect(saved.name, 'One');
  });

  testWidgets('the explicit Use action binds the selected row when saving would not', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    final two = await saveProfile(store, id: 'two', name: 'Two', sortOrder: 11);
    await batchSettings.setPresetSaveBinding(BatchProfileKind.batch, PresetSaveBinding.never);
    await batchSettings.setBoundPresetId(BatchProfileKind.batch, one.id);

    await tester.pumpWidget(wrap(two));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this preset'));
    await tester.pumpAndSettle();

    expect(batchSettings.boundPresetId(BatchProfileKind.batch), two.id);
  });

  testWidgets('saving from the grouped editor rebinds the pad', (tester) async {
    final store = BatchProfileStore(db);
    final old = await saveProfile(store, id: 'old', name: 'Old', kind: BatchProfileKind.groupedWallpaper, sortOrder: 10);
    final next = await saveProfile(store, id: 'next', name: 'Next', kind: BatchProfileKind.groupedWallpaper, sortOrder: 11);
    await batchSettings.setPresetSaveBinding(BatchProfileKind.groupedWallpaper, PresetSaveBinding.always);
    await batchSettings.setBoundPresetId(BatchProfileKind.groupedWallpaper, old.id);

    await tester.pumpWidget(wrap(next, kind: BatchProfileKind.groupedWallpaper));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(batchSettings.boundPresetId(BatchProfileKind.groupedWallpaper), next.id);
  });

  testWidgets('save as new forks the current chain under a new name', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    await batchSettings.setPresetSaveBinding(BatchProfileKind.batch, PresetSaveBinding.newOnly);
    await batchSettings.setBoundPresetId(BatchProfileKind.batch, one.id);

    await tester.pumpWidget(wrap(one));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save as new preset'));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), 'Copy');
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Save')));
    await tester.pumpAndSettle();

    final profiles = await store.getProfiles();
    expect(profiles.any((profile) => profile.name == 'One'), isTrue);
    final copy = profiles.firstWhere((profile) => profile.name == 'Copy');
    expect(copy.kind, BatchProfileKind.batch);
    expect(batchSettings.boundPresetId(BatchProfileKind.batch), copy.id);
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('deleting the selected row keeps the editor open and selects another', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    await saveProfile(store, id: 'two', name: 'Two', sortOrder: 11);

    await tester.pumpWidget(wrap(one));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('DELETE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('DELETE'));
    await tester.pumpAndSettle();

    expect((await store.getProfiles()).any((profile) => profile.id == 'one'), isFalse);
    expect(find.text('Save'), findsOneWidget);
  });

  testWidgets('closing returns the row the editor was opened with', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    String? result;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await Navigator.of(context).push<String>(
                    MaterialPageRoute(builder: (_) => BatchPresetEditorPage(kind: BatchProfileKind.batch, profile: one)),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(BatchPresetEditorPage), findsNothing);
    expect(result, one.id);
  });
}
