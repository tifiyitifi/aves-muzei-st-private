import 'package:aves/features/grouped_wallpaper/view/widgets/wallpaper_menu_row.dart';
import 'package:aves/theme/icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a setting row ends with a chevron while an action row does not', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              WallpaperMenuRow.setting(AIcons.settings, 'Shared settings', subtitle: 'Effects, gestures'),
              WallpaperMenuRow.action(AIcons.sync, 'Sync now'),
            ],
          ),
        ),
      ),
    );

    // The chevron is the one mark that says "opens a settings surface", so it
    // must belong to the setting row only.
    expect(
      find.descendant(of: find.widgetWithText(WallpaperMenuRow, 'Shared settings'), matching: find.byIcon(AIcons.next)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.widgetWithText(WallpaperMenuRow, 'Sync now'), matching: find.byIcon(AIcons.next)),
      findsNothing,
    );
    // A subtitle explains a setting's scope; an action keeps its verb short.
    expect(find.text('Effects, gestures'), findsOneWidget);
  });
}
