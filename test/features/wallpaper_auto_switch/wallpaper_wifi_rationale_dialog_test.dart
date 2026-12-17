import 'package:aves/features/wallpaper_auto_switch/view/widgets/wallpaper_wifi_rationale_dialog.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The request for precise location is introduced by the feature's own dialog:
/// the system prompt cannot say what is read or which rules stop working.
void main() {
  Widget wrap(Widget child) => MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );

  Future<Future<bool>> open(WidgetTester tester) async {
    late Future<bool> result;
    await tester.pumpWidget(
      wrap(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => result = showWallpaperWifiPermissionRationale(context),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('the rationale explains the permission and continues on demand', (tester) async {
    final result = await open(tester);

    expect(find.text('Why Aves needs location access for Wi-Fi rules'), findsOneWidget);
    expect(find.textContaining('precise location'), findsOneWidget);
    expect(find.textContaining('cannot match'), findsOneWidget);
    expect(find.textContaining('cannot turn location off'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
  });

  testWidgets('a dismissed rationale does not ask for the permission', (tester) async {
    final result = await open(tester);

    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });
}
