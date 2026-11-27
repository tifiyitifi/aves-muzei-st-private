import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/view/batch_preset_editor_page.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../common.dart';
import '../../../helpers/sqlite3_loader.dart';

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
    getIt.unregister<AppDatabaseProvider>();
    await db.close();
  });

  Widget wrap(BatchProfile? profile) => MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BatchPresetEditorPage(kind: BatchProfileKind.batch, profile: profile),
      );

  testWidgets('a new preset starts with a serial and the current time', (tester) async {
    await tester.pumpWidget(wrap(null));
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, startsWith('Preset '));
    expect(field.controller!.text, contains('·'));
  });

  testWidgets('editing a seeded default does not need a new name', (tester) async {
    final store = BatchProfileStore(db);
    await store.ensureSeeded(BatchProfileKind.batch);
    final profile = (await store.getProfilesOf(BatchProfileKind.batch)).single;
    expect(profile.name, isEmpty);

    await tester.pumpWidget(wrap(profile));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, 'Default');

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = (await store.getProfilesOf(BatchProfileKind.batch)).single;
    expect(saved.name, isEmpty, reason: 'the localized seed label is not persisted as a name');
  });
}
