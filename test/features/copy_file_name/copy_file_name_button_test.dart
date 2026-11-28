import 'package:aves/features/copy_file_name/view/copy_file_name_button.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/origins.dart';
import 'package:aves/services/common/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../common.dart';
import '../../fake/android_app_service.dart';

AvesEntry _entry({String? path}) => AvesEntry(
  id: 42,
  uri: 'content://media/external/images/media/42',
  path: path,
  contentId: 142,
  pageId: null,
  sourceMimeType: 'image/jpeg',
  width: 10,
  height: 20,
  sourceRotationDegrees: 0,
  sizeBytes: 5,
  sourceTitle: 'title',
  dateAddedSecs: 1,
  dateModifiedMillis: 2,
  sourceDateTakenMillis: 3,
  durationMillis: 0,
  trashed: false,
  origin: EntryOrigins.mediaStoreContent,
);

Future<void> _pumpButton(WidgetTester tester, {required AvesEntry entry}) => tester.pumpWidget(
  MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: CopyFileNameButton(entry: entry)),
  ),
);

void main() {
  setUpAll(() async {
    await setUpAllServices();
  });

  tearDown(() async {
    await setUpServices();
  });

  testWidgets('copies the base name of the file', (tester) async {
    final fake = appService as FakeAppService;
    await _pumpButton(tester, entry: _entry(path: '/storage/emulated/0/DCIM/Camera/IMG_0001.jpg'));

    await tester.tap(find.byKey(const Key('copy-file-name-button')));
    await tester.pump();

    expect(fake.lastCopiedText, 'IMG_0001');
  });

  testWidgets('shows a success message after the clipboard accepts the name', (tester) async {
    await _pumpButton(tester, entry: _entry(path: '/storage/emulated/0/DCIM/Camera/IMG_0001.jpg'));

    await tester.tap(find.byKey(const Key('copy-file-name-button')));
    await tester.pump();

    expect(find.text('File name copied to clipboard'), findsOneWidget);
  });

  testWidgets('does not copy when the entry has no file name', (tester) async {
    final fake = appService as FakeAppService;
    await _pumpButton(tester, entry: _entry(path: null));

    expect(find.byKey(const Key('copy-file-name-button')), findsNothing);
    expect(fake.lastCopiedText, isNull);
  });

  testWidgets('shows a failure message when the clipboard refuses the name', (tester) async {
    (appService as FakeAppService).copyResult = false;
    await _pumpButton(tester, entry: _entry(path: '/storage/emulated/0/DCIM/Camera/IMG_0001.jpg'));

    await tester.tap(find.byKey(const Key('copy-file-name-button')));
    await tester.pump();

    expect(find.text('Failed'), findsOneWidget);
  });
}
