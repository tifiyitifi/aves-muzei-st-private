import 'package:aves/features/visible_range/view/visible_range_temporary_sheet.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The temporary-visible sheet chooses the lifecycle, not a different entity:
/// temporary shows the clock and lock, permanent hides them.
void main() {
  Future<void> pumpSheet(WidgetTester tester, {bool initialTemporary = true}) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: VisibleRangeTemporarySheet(entryIds: const {1, 2, 3}, initialTemporary: initialTemporary)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts temporary with the lock on', (tester) async {
    await pumpSheet(tester);

    expect(find.text('3 selected photos'), findsOneWidget);
    expect(find.text('Temporary'), findsOneWidget);
    expect(find.text('Lock while shown'), findsOneWidget);
    expect(find.text('Show temporarily'), findsOneWidget);
  });

  testWidgets('turning temporary off becomes a permanent collection', (tester) async {
    await pumpSheet(tester);

    await tester.tap(find.byKey(const Key('temporary-visible-mode')));
    await tester.pumpAndSettle();

    expect(find.text('Lock while shown'), findsNothing);
    expect(find.text('Keep visible for'), findsNothing);
    expect(find.text('Keep as a collection'), findsOneWidget);
  });

  testWidgets('opening in permanent mode names a new collection', (tester) async {
    await pumpSheet(tester, initialTemporary: false);

    expect(find.text('New collection'), findsOneWidget);
    expect(find.text('Keep as a collection'), findsOneWidget);
    expect(find.text('Lock while shown'), findsNothing);
  });
}
