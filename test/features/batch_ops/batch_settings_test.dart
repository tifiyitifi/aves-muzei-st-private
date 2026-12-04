import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_run_history.dart';
import 'package:aves/features/batch_ops/model/preset_save_binding.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

void main() {
  setUpAll(ensureSqlite3Loaded);

  late AppDatabase db;
  late AppDatabaseProvider provider;
  late BatchSettings settings;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    provider = AppDatabaseProvider(injected: db);
    settings = BatchSettings(provider: provider);
    await settings.ensureLoaded();
  });

  tearDown(() => db.close());

  test('parses only an offered retention value', () {
    expect(BatchSettings.parseShareRetentionDays('0'), 0);
    expect(BatchSettings.parseShareRetentionDays('1'), 1);
    expect(BatchSettings.parseShareRetentionDays('30'), 30);
    expect(BatchSettings.parseShareRetentionDays(null), BatchSettings.defaultShareRetentionDays);
    expect(BatchSettings.parseShareRetentionDays('365'), BatchSettings.defaultShareRetentionDays);
    expect(BatchSettings.parseShareRetentionDays('soon'), BatchSettings.defaultShareRetentionDays);
  });

  test('round-trips the retention choice', () async {
    expect(settings.shareRetentionDays, BatchSettings.defaultShareRetentionDays);

    await settings.setShareRetentionDays(30);

    expect(settings.shareRetentionDays, 30);
    final reloaded = BatchSettings(provider: provider);
    await reloaded.ensureLoaded();
    expect(reloaded.shareRetentionDays, 30);
  });

  test('round-trips the share copy switches independently', () async {
    expect(settings.shareCopyButtonVisible, isTrue);
    expect(settings.shareCopySilent, isFalse);
    expect(settings.groupedShareCopySilent, isTrue);

    await settings.setShareCopyButtonVisible(false);
    await settings.setShareCopySilent(true);
    await settings.setGroupedShareCopySilent(false);

    final reloaded = BatchSettings(provider: provider);
    await reloaded.ensureLoaded();
    expect(reloaded.shareCopyButtonVisible, isFalse);
    expect(reloaded.shareCopySilent, isTrue);
    expect(reloaded.groupedShareCopySilent, isFalse);
  });

  test('round-trips the bound preset ids independently', () async {
    await settings.setBoundPresetId(BatchProfileKind.share, 'share-row');
    await settings.setBoundPresetId(BatchProfileKind.groupedWallpaper, 'grouped-row');

    final reloaded = BatchSettings(provider: provider);
    await reloaded.ensureLoaded();
    expect(reloaded.boundPresetId(BatchProfileKind.share), 'share-row');
    expect(reloaded.boundPresetId(BatchProfileKind.groupedWallpaper), 'grouped-row');
    expect(reloaded.boundPresetId(BatchProfileKind.batch), isNull);
  });

  test('round-trips the global action order', () async {
    await settings.setActionOrder([BatchToolKind.refreshTime, BatchToolKind.footer, BatchToolKind.footerTrim]);

    final reloaded = BatchSettings(provider: provider);
    await reloaded.ensureLoaded();
    expect(reloaded.actionOrder, [BatchToolKind.refreshTime, BatchToolKind.footer, BatchToolKind.footerTrim]);
  });

  test('drops a tool this build no longer knows from the stored order', () {
    expect(BatchSettings.parseActionOrder('refreshTime,not-a-tool,footer'), [BatchToolKind.refreshTime, BatchToolKind.footer]);
  });

  test('remembers the share explainer once shown', () async {
    expect(await settings.hasSeenShareIntro(), isFalse);

    await settings.markShareIntroSeen();

    expect(await settings.hasSeenShareIntro(), isTrue);
    final reloaded = BatchSettings(provider: provider);
    expect(await reloaded.hasSeenShareIntro(), isTrue);
  });

  test('parses the run-history limit and clamps it to the supported range', () {
    expect(BatchSettings.parseRunHistoryLimit('0'), 0);
    expect(BatchSettings.parseRunHistoryLimit('250'), 250);
    expect(BatchSettings.parseRunHistoryLimit(null), BatchRunHistoryLimit.defaultLimit);
    expect(BatchSettings.parseRunHistoryLimit('soon'), BatchRunHistoryLimit.defaultLimit);
    expect(BatchSettings.parseRunHistoryLimit('9999'), BatchRunHistoryLimit.maxLimit);
  });

  test('round-trips the run-history limit', () async {
    expect(settings.runHistoryLimit, BatchRunHistoryLimit.defaultLimit);

    await settings.setRunHistoryLimit(25);

    expect(settings.runHistoryLimit, 25);
    final reloaded = BatchSettings(provider: provider);
    await reloaded.ensureLoaded();
    expect(reloaded.runHistoryLimit, 25);

    await settings.setRunHistoryLimit(-5);
    expect(settings.runHistoryLimit, 0);
  });

  test('round-trips the completion page auto-close choice', () async {
    expect(settings.doneAutoClose, isFalse);

    await settings.setDoneAutoClose(true);

    expect(settings.doneAutoClose, isTrue);
    final reloaded = BatchSettings(provider: provider);
    await reloaded.ensureLoaded();
    expect(reloaded.doneAutoClose, isTrue);
  });

  test('keeps preset serials monotonic unless gap filling is chosen', () async {
    expect(settings.presetSerialReuseGaps, isFalse);

    await settings.setPresetSerialReuseGaps(true);

    expect(settings.presetSerialReuseGaps, isTrue);
    final reloaded = BatchSettings(provider: provider);
    await reloaded.ensureLoaded();
    expect(reloaded.presetSerialReuseGaps, isTrue);
  });

  test('defaults the preset save binding per entry point', () {
    expect(settings.presetSaveBinding(BatchProfileKind.batch), PresetSaveBinding.newOnly);
    expect(settings.presetSaveBinding(BatchProfileKind.share), PresetSaveBinding.newOnly);
    expect(settings.presetSaveBinding(BatchProfileKind.groupedWallpaper), PresetSaveBinding.always);
    expect(settings.presetSaveBinding(BatchProfileKind.triage), PresetSaveBinding.newOnly);
  });

  test('round-trips the preset save binding independently', () async {
    await settings.setPresetSaveBinding(BatchProfileKind.batch, PresetSaveBinding.always);
    await settings.setPresetSaveBinding(BatchProfileKind.share, PresetSaveBinding.never);
    await settings.setPresetSaveBinding(BatchProfileKind.groupedWallpaper, PresetSaveBinding.newOnly);

    final reloaded = BatchSettings(provider: provider);
    await reloaded.ensureLoaded();
    expect(reloaded.presetSaveBinding(BatchProfileKind.batch), PresetSaveBinding.always);
    expect(reloaded.presetSaveBinding(BatchProfileKind.share), PresetSaveBinding.never);
    expect(reloaded.presetSaveBinding(BatchProfileKind.groupedWallpaper), PresetSaveBinding.newOnly);
  });

  test('parses a known save binding and rejects an unknown one', () {
    expect(PresetSaveBinding.tryParse('never'), PresetSaveBinding.never);
    expect(PresetSaveBinding.tryParse('newOnly'), PresetSaveBinding.newOnly);
    expect(PresetSaveBinding.tryParse('always'), PresetSaveBinding.always);
    expect(PresetSaveBinding.tryParse('soon'), isNull);
    expect(PresetSaveBinding.tryParse(null), isNull);
  });
}
