import 'package:aves/features/wallpaper_auto_switch/view/widgets/wallpaper_switch_conditions_help.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The editor hint fits on one line; the help dialog is where the combining
/// rules, the evaluation moments and the location constraint are explained.
void main() {
  Widget wrap(Widget child) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );

  testWidgets('the condition help explains combining, time bounds and manual location turn-off', (tester) async {
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showWallpaperSwitchConditionsHelp(context),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('How conditions work'), findsOneWidget);
    expect(find.textContaining('alternatives'), findsOneWidget);
    expect(find.textContaining('includes its start and excludes its end'), findsOneWidget);
    expect(find.textContaining('cannot turn location off'), findsOneWidget);
    expect(find.textContaining('fail silently'), findsOneWidget);
  });
}
