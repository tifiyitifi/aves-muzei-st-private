import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_store.dart';
import 'package:aves/features/wallpaper_auto_switch/db/wallpaper_auto_switch_store.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

void main() {
  setUpAll(ensureSqlite3Loaded);

  late AppDatabase db;
  late WallpaperAutoSwitchStore store;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    store = WallpaperAutoSwitchStore(db);
  });

  tearDown(() => db.close());

  WallpaperSwitchRule rule(String id, {int position = 0, bool enabled = true}) => WallpaperSwitchRule(
    id: id,
    targetGroupId: 'group-a',
    name: id,
    enabled: enabled,
    position: position,
    conditions: [
      WallpaperSwitchCondition.weekday(id: '$id.c', days: workdayNumbers),
      WallpaperSwitchCondition.network(id: '$id.n', transport: WallpaperNetworkTransport.wifi, ssids: ['home']),
    ],
  );

  test('rules round-trip with their conditions in list order', () async {
    await store.saveRules([rule('a', position: 0), rule('b', position: 1, enabled: false)]);
    final loaded = await store.load();
    expect(loaded.rules.map((rule) => rule.id), ['a', 'b']);
    expect(loaded.rules[1].enabled, isFalse);
    expect(loaded.rules[0].conditions[0].weekdays, workdayNumbers);
    expect(loaded.rules[0].conditions[1].networkSsids, ['home']);
  });

  test('the Wi-Fi access notice flag round-trips and defaults to on', () async {
    final silent = WallpaperSwitchRule(
      id: 'silent',
      targetGroupId: 'group-a',
      enabled: true,
      wifiAccessNotice: false,
      conditions: [
        WallpaperSwitchCondition.network(id: 'silent.n', transport: WallpaperNetworkTransport.wifi, ssids: const ['home']),
      ],
    );
    await store.saveRules([silent]);
    expect((await store.load()).rules.single.wifiAccessNotice, isFalse);

    final legacy = WallpaperAutoSwitchStore.decodeRules(
      '[{"id":"old","target":"group-a","enabled":true,"conditions":[{"id":"old.n","kind":"network","enabled":true,"settings":{"transport":"wifi","ssids":["home"]}}]}]',
    );
    expect(legacy.single.wifiAccessNotice, isTrue);
    expect(legacy.single.hasNamedWifiCondition, isTrue);
    final anyWifi = legacy.single.copyWith(
      conditions: [WallpaperSwitchCondition.network(id: 'old.n', transport: WallpaperNetworkTransport.wifi)],
    );
    expect(anyWifi.hasNamedWifiCondition, isFalse);
  });

  test('identities round-trip with their labels', () async {
    final withIdentity = WallpaperSwitchRule(
      id: 'c',
      targetGroupId: 'group-a',
      enabled: true,
      conditions: [
        WallpaperSwitchCondition.network(
          id: 'c.n',
          transport: WallpaperNetworkTransport.wifi,
          identities: const [WallpaperNetworkIdentity(fingerprint: 'fp-office', label: 'Office')],
        ),
      ],
    );
    await store.saveRules([withIdentity]);
    final loaded = await store.load();
    expect(loaded.rules.single.conditions.single.networkIdentities, const [WallpaperNetworkIdentity(fingerprint: 'fp-office', label: 'Office')]);
  });

  test('encoding normalizes positions to the list order', () async {
    final encoded = WallpaperAutoSwitchStore.encodeRules([rule('a', position: 9), rule('b', position: 2)]);
    final decoded = WallpaperAutoSwitchStore.decodeRules(encoded);
    expect(decoded.map((rule) => rule.position), [0, 1]);
  });

  test('the master switch and the edge state persist', () async {
    await store.saveMaster(enabled: true);
    await store.saveState(const WallpaperAutoSwitchState(lastMatchedRuleId: 'a', lastAppliedRuleId: 'a', lastAppliedAt: 100));
    final loaded = await store.load();
    expect(loaded.masterEnabled, isTrue);
    expect(loaded.state.lastMatchedRuleId, 'a');
    expect(loaded.state.lastAppliedAt, 100);
  });

  test('a corrupt rule list reads as no rules instead of throwing', () async {
    await AppMetaStore(db).write({WallpaperAutoSwitchStore.keyRules: '{not json'});
    expect(await store.load(), isA<WallpaperAutoSwitchSettings>().having((value) => value.rules, 'rules', isEmpty));
  });

  test('duplicate ids are dropped', () async {
    final encoded = WallpaperAutoSwitchStore.encodeRules([rule('a'), rule('a', position: 1)]);
    expect(WallpaperAutoSwitchStore.decodeRules(encoded).length, 1);
  });

  test('an empty or missing value reads as no rules', () async {
    expect(WallpaperAutoSwitchStore.decodeRules(null), isEmpty);
    expect(WallpaperAutoSwitchStore.decodeRules(''), isEmpty);
    expect(WallpaperAutoSwitchStore.decodeRules('[]'), isEmpty);
  });
}
