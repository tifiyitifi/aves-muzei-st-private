import 'package:aves/features/batch_ops/view/batch_share_done_snack_bar.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// A share run ends at the share album, not in the system share sheet: the user
/// may want to review the copies first, or share only some of them.
void main() {
  testWidgets('offers to open the share album when a share run finishes', (tester) async {
    var viewed = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                batchShareDoneSnackBar(context, 2, onView: () => viewed++),
              ),
              child: const Text('run'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('run'));
    await tester.pumpAndSettle();

    expect(find.text('2 copies ready to share'), findsOneWidget);
    expect(find.text('VIEW'), findsOneWidget);
    expect(viewed, 0, reason: 'the folder is offered, not opened');

    await tester.tap(find.text('VIEW'));
    await tester.pumpAndSettle();

    expect(viewed, 1);
  });

  testWidgets('a wallpaper run offers its records instead of the album', (tester) async {
    var viewed = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                batchShareDoneSnackBar(context, 1, actionLabel: 'RECORDS', onView: () => viewed++),
              ),
              child: const Text('run'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('run'));
    await tester.pumpAndSettle();

    expect(find.text('1 copy ready to share'), findsOneWidget);
    expect(find.text('RECORDS'), findsOneWidget);

    await tester.tap(find.text('RECORDS'));
    await tester.pumpAndSettle();

    expect(viewed, 1);
  });

  testWidgets('a normal batch run reports what it did, not a ready state', (tester) async {
    var viewed = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                batchRunDoneSnackBar(context, 3, onView: () => viewed++),
              ),
              child: const Text('run'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('run'));
    await tester.pumpAndSettle();

    expect(find.text('Done with 3 items'), findsOneWidget);
    expect(find.text('3 results ready'), findsNothing);

    await tester.tap(find.text('VIEW'));
    await tester.pumpAndSettle();

    expect(viewed, 1);
  });

  testWidgets('auto-dismisses after the display duration', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                batchShareDoneSnackBar(context, 2, onView: () {}),
              ),
              child: const Text('run'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('run'));
    await tester.pumpAndSettle();
    expect(find.text('2 copies ready to share'), findsOneWidget);

    // The bar points at the result; it must not stay up until VIEW is tapped.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('2 copies ready to share'), findsNothing);
  });
}
