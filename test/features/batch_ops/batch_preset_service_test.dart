import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

/// Presets live in one global pool; the entry points only own an id. These tests
/// pin the two halves apart: adding or editing a preset is global, while the
/// normal share shortcut and the grouped wallpaper pad start from their own row.
void main() {
  setUpAll(ensureSqlite3Loaded);

  late AppDatabase db;
  late AppDatabaseProvider provider;
  late BatchSettings settings;
  late BatchPresetService service;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    provider = AppDatabaseProvider(injected: db);
    settings = BatchSettings(provider: provider);
    service = BatchPresetService(provider: provider, settings: settings);
  });

  tearDown(() => db.close());

  Future<BatchProfile> customProfile(String id, {BatchProfileKind kind = BatchProfileKind.share, bool active = false}) async {
    final now = DateTime(2026);
    final profile = BatchProfile(
      id: id,
      name: id,
      actionsJson: encodeBatchActions([BatchActions.footer()]),
      kind: kind,
      sortOrder: 10,
      isActive: active,
      createdAt: now,
      updatedAt: now,
    );
    await BatchProfileStore(db).saveProfile(profile);
    return profile;
  }

  test('seeds the three defaults and the triage buckets into one global list', () async {
    final profiles = await service.profiles();

    expect({for (final profile in profiles) profile.id}, {
      BatchProfileStore.defaultIdFor(BatchProfileKind.batch),
      BatchProfileStore.defaultIdFor(BatchProfileKind.share),
      BatchProfileStore.defaultIdFor(BatchProfileKind.groupedWallpaper),
      ...BatchProfileStore.triageSeedIds,
    });
    final defaults = profiles.where((profile) => profile.kind != BatchProfileKind.triage);
    expect(defaults.every((profile) => profile.name.isEmpty), isTrue);
  });

  test('each entry point keeps its own bound preset', () async {
    final profiles = await service.profiles();
    final share = profiles.firstWhere((profile) => profile.id == BatchProfileStore.defaultIdFor(BatchProfileKind.share));
    final grouped = profiles.firstWhere((profile) => profile.id == BatchProfileStore.defaultIdFor(BatchProfileKind.groupedWallpaper));

    await service.bind(BatchProfileKind.share, share.id);
    await service.bind(BatchProfileKind.groupedWallpaper, grouped.id);

    expect((await service.boundProfile(BatchProfileKind.share))?.id, share.id);
    expect((await service.boundProfile(BatchProfileKind.groupedWallpaper))?.id, grouped.id);
    expect(await service.boundActions(BatchProfileKind.share), hasLength(1));
    expect((await service.boundActions(BatchProfileKind.share)).single.kind, BatchToolKind.refreshTime);
  });

  test('the same preset can serve two entry points without a copy', () async {
    final profile = await customProfile('shared');
    await service.bind(BatchProfileKind.share, profile.id);
    await service.bind(BatchProfileKind.groupedWallpaper, profile.id);

    expect((await service.boundProfile(BatchProfileKind.share))?.id, profile.id);
    expect((await service.boundProfile(BatchProfileKind.groupedWallpaper))?.id, profile.id);
  });

  test('deleting a bound preset clears the binding and does not resurrect it', () async {
    // Trigger the one-time migration first, as a real install would before the
    // user ever creates a custom preset.
    await service.boundProfile(BatchProfileKind.share);
    final profile = await customProfile('gone');
    await service.bind(BatchProfileKind.share, profile.id);

    await service.deleteProfile(profile.id);

    expect(settings.boundPresetId(BatchProfileKind.share), isNull);
    expect(await service.boundProfile(BatchProfileKind.share), isNull);
    expect((await service.boundActions(BatchProfileKind.share)).single.kind, BatchToolKind.refreshTime);
  });

  test('migrates the old active row into the binding once', () async {
    final profile = await customProfile('legacy', active: true);

    final bound = await service.boundProfile(BatchProfileKind.share);

    expect(bound?.id, profile.id);
    expect(settings.boundPresetId(BatchProfileKind.share), profile.id);
    expect(settings.presetBindingsMigrated, isTrue);
  });

  test('a stale binding falls back to the role default and rebinds', () async {
    await service.profiles();
    await service.bind(BatchProfileKind.share, 'missing');

    final bound = await service.boundProfile(BatchProfileKind.share);

    expect(bound?.id, BatchProfileStore.defaultIdFor(BatchProfileKind.share));
    expect(settings.boundPresetId(BatchProfileKind.share), bound!.id);
  });

  test('the serial mode setting drives the next suggested number', () async {
    await service.profiles();
    for (final serial in [1, 3]) {
      final now = DateTime(2026);
      await BatchProfileStore(db).saveProfile(
        BatchProfile(
          id: 'p$serial',
          name: 'P$serial',
          serial: serial,
          actionsJson: '[]',
          kind: BatchProfileKind.batch,
          sortOrder: serial,
          isActive: false,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    await settings.setPresetSerialReuseGaps(true);
    expect(await service.peekNextSerial(), 2);

    await settings.setPresetSerialReuseGaps(false);
    expect(await service.peekNextSerial(), 4);
  });
}
