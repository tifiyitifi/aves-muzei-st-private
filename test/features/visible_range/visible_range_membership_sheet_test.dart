import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/visible_range/data/default_presets.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/entry_set_filter.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/features/visible_range/view/visible_range_membership_sheet.dart';
import 'package:aves/l10n/l10n.dart';
import 'package:aves/services/common/services.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../helpers/sqlite3_loader.dart';

/// The add-to-collection picker lists only pure entry-set collections, shows a
/// locked one disabled, and returns the ticked targets without writing itself.
void main() {
  setUpAll(() {
    ensureSqlite3Loaded();
    getIt.registerLazySingleton<p.Context>(() => p.Context(style: p.Style.posix));
  });

  tearDownAll(getIt.reset);

  late AppDatabase db;
  late VisibleRangeController controller;
  late int now;

  List<VisibleRangePresetDefinition> definitions() => const [];

  setUp(() async {
    now = DateTime.now().millisecondsSinceEpoch;
    db = AppDatabase(NativeDatabase.memory());
    controller = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions(), clock: () => now);
    addTearDown(controller.dispose);
    await controller.init();
  });

  tearDown(() => db.close());

  Future<void> pumpPicker(WidgetTester tester, {required VisibleRangeController controller, required void Function(Set<String>?) onPicked}) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                onPicked(
                  await showModalBottomSheet<Set<String>>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    builder: (_) => VisibleRangeMembershipSheet(entryIds: const {1}, controller: controller),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('lists editable collections and disables a locked one', (tester) async {
    const lockedId = 'group.locked';
    await VisibleRangeStore(db).saveRange(
      VisibleRange.emptyGroup(scope: VisibleRangeScope.gallery, id: lockedId, name: 'Locked', position: 1, now: now).copyWith(
        rules: [
          VisibleRangeRule(id: 'rule.locked', rangeId: lockedId, kind: VisibleRangeRuleKind.source, filters: {EntrySetFilter(const {7})}),
        ],
        locked: true,
      ),
    );
    final restarted = VisibleRangeController(injectedDatabase: db, presetLoader: () async => definitions(), clock: () => now);
    addTearDown(restarted.dispose);
    await restarted.init();
    final unlocked = await restarted.createEntrySetGroup(entryIds: {2, 3}, temporary: false, name: 'Unlocked');

    Set<String>? picked;
    await pumpPicker(tester, controller: restarted, onPicked: (value) => picked = value);

    expect(find.text('Locked'), findsOneWidget);
    expect(find.text('Unlocked'), findsOneWidget);
    expect(find.text('1 member'), findsOneWidget);
    expect(find.text('2 members'), findsOneWidget);
    final lockedRow = tester.widget<CheckboxListTile>(find.byKey(const Key('visible-range-collection-$lockedId')));
    expect(lockedRow.onChanged, isNull);

    await tester.tap(find.byKey(Key('visible-range-collection-${unlocked.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('visible-range-collection-confirm')));
    await tester.pumpAndSettle();

    expect(picked, {unlocked.id});
  });

  testWidgets('an empty picker explains that no collection exists', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: VisibleRangeMembershipSheet(entryIds: const {1}, controller: controller)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No collection yet.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byKey(const Key('visible-range-collection-confirm'))).onPressed, isNull);
  });
}
