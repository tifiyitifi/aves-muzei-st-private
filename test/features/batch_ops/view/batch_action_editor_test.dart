import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/view/batch_action_editor.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The editor is the only place the user chooses a band edge and rotation; a
/// model-only test would miss a control that never appears.
void main() {
  Future<void> openEditor(WidgetTester tester, BatchAction action) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showBatchActionEditor(context, action),
              child: const Text('edit'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('edit'));
    await tester.pumpAndSettle();
  }

  testWidgets('a bottom band hides the rotation control', (tester) async {
    await openEditor(tester, BatchActions.footer());

    expect(find.text('Edge'), findsOneWidget);
    expect(find.text('Bottom'), findsOneWidget);
    expect(find.text('Text direction'), findsNothing);
    expect(find.textContaining('Band height'), findsOneWidget);
  });

  testWidgets('a side band shows the rotation and the width', (tester) async {
    await openEditor(tester, BatchActions.footer(edge: BandEdge.left));

    expect(find.text('Left'), findsOneWidget);
    expect(find.text('Text direction'), findsOneWidget);
    expect(find.text('Counterclockwise'), findsOneWidget);
    expect(find.textContaining('Band width'), findsOneWidget);
  });

  testWidgets('the removal editor offers all four edges', (tester) async {
    await openEditor(tester, BatchActions.footerTrim());

    expect(find.text('Edges'), findsOneWidget);
    for (final label in ['Top', 'Bottom', 'Left', 'Right']) {
      expect(find.text(label), findsOneWidget);
    }
  });
}
