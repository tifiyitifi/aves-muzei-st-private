import 'dart:async';
import 'dart:convert';

import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/db/batch_run_history_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_action_list.dart';
import 'package:aves/features/batch_ops/view/batch_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_results_page.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common.dart';
import '../../../helpers/sqlite3_loader.dart';

/// The editor is one page for every entry point: it edits the pool and, when
/// entries are passed, also runs the chain.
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

  Widget wrap(
    BatchProfile? profile, {
    BatchProfileKind kind = BatchProfileKind.batch,
    bool bindEntryPoint = true,
    Set<AvesEntry>? entries,
    String? initialSinkId,
  }) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BatchEditorPage(
          kind: kind,
          profile: profile,
          bindEntryPoint: bindEntryPoint,
          entries: entries,
          initialSinkId: initialSinkId,
        ),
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

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
  }

  Future<void> saveAsNew(WidgetTester tester, {String? name}) async {
    await openMenu(tester);
    await tester.tap(find.text('Save as new preset'));
    await tester.pumpAndSettle();
    if (name != null) {
      await tester.enterText(find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)), name);
    }
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Save')));
    await tester.pumpAndSettle();
  }

  AvesEntry entry() => AvesEntry(
    id: 1,
    uri: 'content://media/1',
    path: '/storage/emulated/0/DCIM/Camera/IMG_0001.jpg',
    contentId: 1,
    pageId: null,
    mimeType: 'image/jpeg',
    width: 10,
    height: 20,
    rotationDegrees: 0,
    sizeBytes: 5,
    sourceTitle: 'IMG_0001.jpg',
    dateAddedSecs: 1,
    dateModifiedMillis: 2,
    sourceDateTakenMillis: 3,
    durationMillis: 0,
    trashed: false,
    origin: EntryOrigins.mediaStoreContent,
  );

  // -- edit mode -------------------------------------------------------------

  testWidgets('a new preset starts with a serial and a description', (tester) async {
    await tester.pumpWidget(wrap(null));
    await tester.pumpAndSettle();

    final inputs = fields(tester);
    expect(inputs, hasLength(2));
    expect(inputs[0].controller!.text, 'Preset 1');
    expect(inputs[1].controller!.text, isNotEmpty);
    expect(inputs[1].controller!.text, contains('${DateTime.now().year}'));
  });

  testWidgets('a new preset starts with every action off', (tester) async {
    await tester.pumpWidget(wrap(null));
    await tester.pumpAndSettle();

    final switches = tester
        .widgetList<Switch>(find.descendant(of: find.byType(BatchActionReorderableList), matching: find.byType(Switch)))
        .toList(growable: false);
    expect(switches, hasLength(batchRunnableCatalog.length));
    expect(switches.where((toggle) => toggle.value), isEmpty);
  });

  testWidgets('saving a new preset claims the next serial and keeps the default description derived', (tester) async {
    await tester.pumpWidget(wrap(null));
    await tester.pumpAndSettle();

    await saveAsNew(tester);

    final saved = (await BatchProfileStore(db).getProfiles()).firstWhere((profile) => profile.serial == 1);
    expect(saved.name, 'Preset 1');
    expect(saved.description, isEmpty, reason: 'the creation time is derived, not frozen into the row');
  });

  testWidgets('stores a custom description', (tester) async {
    await tester.pumpWidget(wrap(null));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'Kept for sharing');
    await saveAsNew(tester);

    final saved = (await BatchProfileStore(db).getProfiles()).firstWhere((profile) => profile.serial == 1);
    expect(saved.description, 'Kept for sharing');
  });

  testWidgets('the empty default preset cannot be overwritten', (tester) async {
    final store = BatchProfileStore(db);
    await store.ensureSeeded(BatchProfileKind.batch);
    final profile = (await store.getProfilesOf(BatchProfileKind.batch)).single;

    await tester.pumpWidget(wrap(profile));
    await tester.pumpAndSettle();
    expect(fields(tester).first.controller!.text, 'Default');

    await openMenu(tester);
    expect(find.text('Update Default'), findsNothing);
    expect(find.text('Save as new preset'), findsOneWidget);
  });

  testWidgets('editing preserves the row kind even from another entry point', (tester) async {
    final store = BatchProfileStore(db);
    final profile = await saveProfile(store, id: 'batch-row', name: 'Batch row');

    // The share settings page lists the global pool, so it can open a batch row.
    await tester.pumpWidget(wrap(profile, kind: BatchProfileKind.share));
    await tester.pumpAndSettle();
    await openMenu(tester);
    await tester.tap(find.text('Update Batch row'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));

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
    await batchSettings.setBoundPresetId(BatchProfileKind.batch, one.id);

    await tester.pumpWidget(wrap(one));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Fresh');
    await saveAsNew(tester);

    final saved = (await store.getProfiles()).firstWhere((profile) => profile.name == 'Fresh');
    expect(saved.kind, BatchProfileKind.batch);
    expect(batchSettings.boundPresetId(BatchProfileKind.batch), saved.id);
    expect(find.byType(BatchEditorPage), findsOneWidget, reason: 'the pool editor stays open');
  });

  testWidgets('updating a preset never changes the binding', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    final two = await saveProfile(store, id: 'two', name: 'Two', sortOrder: 11);
    await batchSettings.setBoundPresetId(BatchProfileKind.batch, one.id);

    await tester.pumpWidget(wrap(two));
    await tester.pumpAndSettle();
    await openMenu(tester);
    await tester.tap(find.text('Update Two'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));

    expect(batchSettings.boundPresetId(BatchProfileKind.batch), one.id);
  });

  testWidgets('saving keeps the editor open and updates the selection', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');

    await tester.pumpWidget(wrap(one));
    await tester.pumpAndSettle();
    await openMenu(tester);
    await tester.tap(find.text('Update One'));
    await tester.pumpAndSettle();

    expect(find.byType(BatchEditorPage), findsOneWidget);
    expect(fields(tester).first.controller!.text, 'One');
    expect(find.text('Updated preset One'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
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
    await batchSettings.setBoundPresetId(BatchProfileKind.batch, one.id);

    await tester.pumpWidget(wrap(two));
    await tester.pumpAndSettle();
    await openMenu(tester);
    await tester.tap(find.text('Use this preset'));
    await tester.pumpAndSettle();

    expect(batchSettings.boundPresetId(BatchProfileKind.batch), two.id);
  });

  testWidgets('save as new forks the current chain under a new name', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    await batchSettings.setBoundPresetId(BatchProfileKind.batch, one.id);

    await tester.pumpWidget(wrap(one));
    await tester.pumpAndSettle();
    await saveAsNew(tester, name: 'Copy');

    final profiles = await store.getProfiles();
    expect(profiles.any((profile) => profile.name == 'One'), isTrue);
    final copy = profiles.firstWhere((profile) => profile.name == 'Copy');
    expect(copy.kind, BatchProfileKind.batch);
    expect(batchSettings.boundPresetId(BatchProfileKind.batch), copy.id);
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
    expect(find.byType(BatchEditorPage), findsOneWidget);
  });

  testWidgets('closing returns the row the editor was opened with', (tester) async {
    final store = BatchProfileStore(db);
    final one = await saveProfile(store, id: 'one', name: 'One');
    BatchEditorOutcome? result;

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
                  result = await Navigator.of(context).push<BatchEditorOutcome>(
                    MaterialPageRoute(builder: (_) => BatchEditorPage(kind: BatchProfileKind.batch, profile: one)),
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

    expect(find.byType(BatchEditorPage), findsNothing);
    expect(result?.lastSavedId, one.id);
  });

  // -- run mode --------------------------------------------------------------

  testWidgets('the output section offers the results and share folders', (tester) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(null, entries: {entry()}, initialSinkId: BatchSink.resultsId));
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Output')).value, isFalse);

    await tester.ensureVisible(find.widgetWithText(SwitchListTile, 'Output'));
    await tester.tap(find.widgetWithText(SwitchListTile, 'Output'));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Output')).value, isTrue);

    expect(find.text('Batch results'), findsWidgets);
    expect(find.textContaining('Pictures/aves_batch_results'), findsOneWidget);
    expect(find.textContaining('Keep 7 days'), findsNothing);

    await tester.tap(find.byType(DropdownButton<String>).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share copy').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Pictures/aves_copied_to_share'), findsOneWidget);
    expect(find.textContaining('Keep 7 days'), findsOneWidget);
    expect(find.textContaining('at most 500 files'), findsOneWidget);
  });

  testWidgets('ignores a profile action this build cannot show', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    await BatchProfileStore(db).saveProfile(
      BatchProfile(
        id: 'share-1',
        name: 'Share chain',
        actionsJson: jsonEncode([
          {'kind': 'rotate', 'settings': {'angle': 180.0}, 'enabled': true},
          {'kind': 'not-a-tool', 'settings': <String, Object?>{}, 'enabled': true},
        ]),
        kind: BatchProfileKind.share,
        sortOrder: 1,
        isActive: true,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await batchSettings.setBoundPresetId(BatchProfileKind.batch, 'share-1');

    await tester.pumpWidget(wrap(null, entries: {entry()}));
    await tester.pumpAndSettle();

    final switches = tester
        .widgetList<Switch>(find.descendant(of: find.byType(BatchActionReorderableList), matching: find.byType(Switch)))
        .toList(growable: false);
    expect(switches, hasLength(batchRunnableCatalog.length));
    expect(switches.where((toggle) => toggle.value), hasLength(1));
    expect(find.text('Rotate'), findsOneWidget);

    final runButton = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Run'));
    expect(runButton.onPressed, isNotNull, reason: 'the rest of the chain still runs');

    await batchSettings.setBoundPresetId(BatchProfileKind.batch, null);
  });

  testWidgets('a run history entry restores its chain and sink', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await BatchRunHistoryStore(db).record(
      actions: [BatchActions.copyName()],
      sinkId: BatchSink.resultsId,
      fileCount: 5,
      limit: 10,
      now: DateTime(2026, 1, 1, 12),
    );

    await tester.pumpWidget(wrap(null, entries: {entry()}, initialSinkId: BatchSink.resultsId));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open run history'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('5 files'));
    await tester.pumpAndSettle();

    final copyName = tester.widget<Switch>(
      find.descendant(of: find.widgetWithText(ListTile, 'Copy file names'), matching: find.byType(Switch)),
    );
    expect(copyName.value, isTrue);
  });

  testWidgets('a preset fills the page and leaves the other rows off', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(null, kind: BatchProfileKind.share, entries: {entry()}, initialSinkId: BatchSink.shareId));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Copy with fresh dates'));
    await tester.pumpAndSettle();

    Switch switchFor(String title) => tester.widget<Switch>(
          find.descendant(of: find.widgetWithText(ListTile, title), matching: find.byType(Switch)),
        );

    expect(switchFor('Add filename band').value, isFalse);
    expect(switchFor('Resize').value, isFalse);
    expect(tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Output')).value, isTrue, reason: 'output stays on for a share copy');
    final copyRun = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Run'));
    expect(copyRun.onPressed, isNotNull);

    await tester.tap(find.text('Filename band (bottom)'));
    await tester.pumpAndSettle();

    expect(switchFor('Add filename band').value, isTrue);
    expect(switchFor('Resize').value, isFalse);
  });

  testWidgets('a pixel action needs the output row', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(null, entries: {entry()}));
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'Rotate'), matching: find.byType(Switch)));
    await tester.pumpAndSettle();

    // Enabling a pixel tool turns the output on with the caller's sink.
    final output = tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, 'Output'));
    expect(output.value, isTrue);
    final runButton = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Run'));
    expect(runButton.onPressed, isNotNull);
  });

  testWidgets('updating a preset overwrites its chain and keeps its identity', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime(2026);
    final store = BatchProfileStore(db);
    await store.saveProfile(
      BatchProfile(
        id: 'share-1',
        name: 'Share chain',
        description: 'Keep me',
        serial: 7,
        actionsJson: encodeBatchActions([BatchActions.refreshTime()]),
        kind: BatchProfileKind.share,
        sortOrder: 1,
        isActive: false,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await batchSettings.setBoundPresetId(BatchProfileKind.share, 'share-1');

    await tester.pumpWidget(wrap(null, kind: BatchProfileKind.share, entries: {entry()}, initialSinkId: BatchSink.shareId));
    await tester.pumpAndSettle();

    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'Resize'), matching: find.byType(Switch)));
    await tester.pumpAndSettle();

    await openMenu(tester);
    await tester.tap(find.text('Update Share chain'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));

    final updated = (await store.getProfiles()).firstWhere((profile) => profile.id == 'share-1');
    expect(updated.name, 'Share chain');
    expect(updated.description, 'Keep me');
    expect(updated.serial, 7);
    expect(updated.kind, BatchProfileKind.share);
    expect(updated.actions.any((action) => action.kind == BatchToolKind.resize && action.enabled), isTrue);

    await batchSettings.setBoundPresetId(BatchProfileKind.share, null);
  });

  testWidgets('the app bar opens the recorded results', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(null));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Records'));
    await tester.pumpAndSettle();

    expect(find.byType(BatchResultsPage), findsOneWidget);
  });

  testWidgets('an empty selection opens the editor without a run', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => unawaited(startBatch(context, const {})),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(BatchEditorPage), findsOneWidget);
    expect(find.text('Run'), findsNothing);
  });
}
