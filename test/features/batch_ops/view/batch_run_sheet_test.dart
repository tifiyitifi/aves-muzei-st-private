import 'dart:convert';

import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/db/batch_run_history_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_run_sheet.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common.dart';
import '../../../helpers/sqlite3_loader.dart';

/// A profile is a saved chain, not a schema: an action this build no longer
/// offers is dropped, and the rows the sheet does know still run.
///
/// Every database call stays inside the test body: the in-memory connection is
/// opened in the same zone that writes to it, which is what keeps Drift's locks
/// out of a zone mismatch under the widget tester's fake async.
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
  });

  Widget wrap({String sinkId = BatchSink.shareId}) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BatchRunSheet(entryCount: 1, initialSinkId: sinkId),
        ),
      );

  testWidgets('the sink selector offers the results and share folders', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(sinkId: BatchSink.resultsId));
    await tester.pumpAndSettle();

    expect(find.text('Batch results'), findsWidgets);
    expect(find.textContaining('Pictures/aves_batch_results'), findsOneWidget);
    expect(find.textContaining('Keep 7 days'), findsNothing);

    await tester.tap(find.byType(DropdownButton<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share copy').last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Pictures/aves_copied_to_share'), findsOneWidget);
    expect(find.textContaining('Keep 7 days'), findsOneWidget);
    expect(find.textContaining('at most 500 files'), findsOneWidget);
  });

  testWidgets('ignores a profile action this build cannot show', (tester) async {
    // The sheet scrolls its tool rows, so a tall surface builds them all and the
    // row count is what the catalog says, not what fits on screen.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    await BatchProfileStore(db).saveProfile(
      BatchProfile(
        id: 'share-1',
        name: 'Share chain',
        // The second entry is what an older or newer build could have written.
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

    await tester.pumpWidget(wrap(sinkId: BatchSink.shareId));
    await tester.pumpAndSettle();

    // One row per runnable tool, and only the action this build knows is on.
    final switches = tester.widgetList<Switch>(find.byType(Switch)).toList(growable: false);
    expect(switches, hasLength(batchRunnableCatalog.length));
    expect(switches.where((toggle) => toggle.value), hasLength(1));
    expect(find.text('Rotate'), findsOneWidget);

    final runButton = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Run'));
    expect(runButton.onPressed, isNotNull, reason: 'the rest of the chain still runs');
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

    await tester.pumpWidget(wrap(sinkId: BatchSink.resultsId));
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

  testWidgets('a preset fills the sheet and leaves the other rows off', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(wrap(sinkId: BatchSink.shareId));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Copy with fresh dates'));
    await tester.pumpAndSettle();

    Switch switchFor(String title) => tester.widget<Switch>(
          find.descendant(of: find.widgetWithText(ListTile, title), matching: find.byType(Switch)),
        );

    expect(switchFor('Add filename band').value, isFalse);
    expect(switchFor('Resize').value, isFalse);
    // An empty chain with a non-`none` sink is a copy: the run stays available.
    final copyRun = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Run'));
    expect(copyRun.onPressed, isNotNull);

    await tester.tap(find.text('Filename band (bottom)'));
    await tester.pumpAndSettle();

    expect(switchFor('Add filename band').value, isTrue);
    expect(switchFor('Resize').value, isFalse);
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

    await tester.pumpWidget(wrap(sinkId: BatchSink.shareId));
    await tester.pumpAndSettle();

    // The sheet starts from the bound preset; enable a tool so the chain differs.
    await tester.tap(find.descendant(of: find.widgetWithText(ListTile, 'Resize'), matching: find.byType(Switch)));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save as profile').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Update Share chain'));
    await tester.pumpAndSettle();
    // Let the update snackbar time out; a pending timer outlives the test body.
    await tester.pump(const Duration(seconds: 5));

    final updated = (await store.getProfiles()).firstWhere((profile) => profile.id == 'share-1');
    expect(updated.name, 'Share chain');
    expect(updated.description, 'Keep me');
    expect(updated.serial, 7);
    expect(updated.kind, BatchProfileKind.share);
    expect(updated.actions.any((action) => action.kind == BatchToolKind.resize && action.enabled), isTrue);

    await batchSettings.setBoundPresetId(BatchProfileKind.share, null);
  });
}
