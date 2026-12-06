import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/view/batch_share_confirm_sheet.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common.dart';

/// The confirmation panel is a menu of the run's four facts: each row opens the
/// surface that owns it, and the checkbox remembers a silent run.
void main() {
  setUpAll(setUpAllServices);

  tearDownAll(tearDownAllServices);

  final sink = BatchSink(
    id: BatchSink.shareId,
    relativePath: 'Pictures/aves_copied_to_share',
    namePattern: '{name}_{date}',
    retentionDays: 7,
    capacity: 500,
    builtIn: true,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  Future<void> open(WidgetTester tester, void Function(BatchShareConfirmResult?) onResult) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => onResult(
                await showBatchShareConfirmSheet(
                  context,
                  title: 'Copy & share',
                  presetName: 'Share copy',
                  presetDescription: '2026-01-02',
                  actions: [BatchActions.refreshTime()],
                  groupedWallpaper: false,
                  sink: sink,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('shows the preset, its description, the chain, the folder and the cleanup', (tester) async {
    await open(tester, (_) {});

    expect(find.text('Copy & share'), findsOneWidget);
    expect(find.text('Share copy'), findsOneWidget);
    expect(find.text('2026-01-02'), findsOneWidget);
    expect(find.text('Refresh time'), findsOneWidget);
    expect(find.text('Target folder'), findsOneWidget);
    expect(find.textContaining('Pictures/aves_copied_to_share'), findsOneWidget);
    expect(find.text('Cleanup'), findsOneWidget);
    expect(find.textContaining('Keep 7 days'), findsOneWidget);
    expect(find.textContaining('at most 500 files'), findsOneWidget);
    expect(find.text("Don't show this again"), findsOneWidget);
  });

  testWidgets('the preset row edits the saved preset in place', (tester) async {
    BatchShareConfirmResult? result;
    await open(tester, (value) => result = value);

    await tester.tap(find.text('Preset'));
    await tester.pumpAndSettle();

    expect(result?.action, BatchShareConfirmAction.editPreset);
  });

  testWidgets('each action lists the value it will apply', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showBatchShareConfirmSheet(
                context,
                title: 'Copy & share',
                presetName: 'Share copy',
                presetDescription: '',
                actions: [BatchActions.footer(text: 'Aves'), BatchActions.resize(maxLongEdge: 2048)],
                groupedWallpaper: false,
                sink: sink,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Add filename band'), findsOneWidget);
    expect(find.text('Edge: Bottom'), findsOneWidget);
    expect(find.text('Text (empty uses the file name): Aves'), findsOneWidget);
    expect(find.text('Resize'), findsOneWidget);
    expect(find.text('Long edge (pixels, 0 to disable): 2048 px'), findsOneWidget);
  });

  testWidgets('the target row opens the share settings page', (tester) async {
    BatchShareConfirmResult? result;
    await open(tester, (value) => result = value);

    await tester.tap(find.text('Target folder'));
    await tester.pumpAndSettle();

    expect(result?.action, BatchShareConfirmAction.openTarget);
  });

  testWidgets('the cleanup row opens the share settings page', (tester) async {
    BatchShareConfirmResult? result;
    await open(tester, (value) => result = value);

    await tester.tap(find.text('Cleanup'));
    await tester.pumpAndSettle();

    expect(result?.action, BatchShareConfirmAction.openCleanup);
  });

  testWidgets('the edit button edits the preset', (tester) async {
    BatchShareConfirmResult? result;
    await open(tester, (value) => result = value);

    await tester.tap(find.text('Edit preset'));
    await tester.pumpAndSettle();

    expect(result?.action, BatchShareConfirmAction.editPreset);
  });

  testWidgets('running with the checkbox on remembers a silent run', (tester) async {
    BatchShareConfirmResult? result;
    await open(tester, (value) => result = value);

    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Run'));
    await tester.pumpAndSettle();

    expect(result?.action, BatchShareConfirmAction.run);
    expect(result?.remember, isTrue);
  });
}
