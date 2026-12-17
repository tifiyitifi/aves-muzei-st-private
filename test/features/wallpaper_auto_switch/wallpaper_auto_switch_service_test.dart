import 'dart:async';

import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/wallpaper_auto_switch/db/wallpaper_auto_switch_store.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_decision.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_auto_switch_service.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_switch_network.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/sqlite3_loader.dart';

class _FakeNetwork implements WallpaperNetworkReader {
  WallpaperNetworkSnapshot snapshot;
  final _controller = StreamController<void>.broadcast();

  new(this.snapshot);

  @override
  Future<WallpaperNetworkSnapshot> read() async => snapshot;

  @override
  Stream<void> get changes => _controller.stream;

  Future<void> dispose() => _controller.close();
}

void main() {
  setUpAll(ensureSqlite3Loaded);

  late AppDatabase db;
  late WallpaperAutoSwitchStore store;
  late _FakeNetwork network;
  late DateTime now;
  late List<String> applied;
  late List<({int? nextAtMillis, bool watchNetwork, bool arm})> schedules;
  late List<bool> accessNotices;
  late bool locked;
  late String? lockedGroup;
  late List<WallpaperSwitchGroupFact> groups;

  WallpaperSwitchRule rule({
    String id = 'r1',
    String target = 'group-a',
    bool enabled = true,
    bool wifiAccessNotice = true,
    WallpaperSwitchLockPolicy lockPolicy = WallpaperSwitchLockPolicy.respect,
    int authorized = 0,
    List<WallpaperSwitchCondition>? conditions,
  }) => WallpaperSwitchRule(
    id: id,
    targetGroupId: target,
    enabled: enabled,
    wifiAccessNotice: wifiAccessNotice,
    lockPolicy: lockPolicy,
    lockAuthorizedGeneration: authorized,
    conditions: conditions ?? [WallpaperSwitchCondition.weekday(id: '$id.c', days: workdayNumbers)],
  );

  Future<WallpaperAutoSwitchService> buildService({List<WallpaperSwitchRule> rules = const [], bool master = true, bool applyResult = true}) async {
    await store.saveMaster(enabled: master);
    await store.saveRules(rules);
    return WallpaperAutoSwitchService(
      injectedDatabase: db,
      network: network,
      apply: (groupId) async {
        applied.add(groupId);
        if (applyResult) {
          groups = [
            for (final group in groups) WallpaperSwitchGroupFact(id: group.id, enabled: group.enabled, current: group.id == groupId),
          ];
        }
        return applyResult;
      },
      schedule: ({nextAtMillis, required watchNetwork, arm = true}) async => schedules.add((nextAtMillis: nextAtMillis, watchNetwork: watchNetwork, arm: arm)),
      accessNotice: ({required blocked}) async => accessNotices.add(blocked),
      loadGroups: () async => groups,
      pinGeneration: () async => 0,
      groupSwitchLocked: () => locked,
      lockedGroupId: () => lockedGroup,
      wallpaperDisabled: () => false,
      pageDraftDirty: () => false,
      now: () => now,
    );
  }

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.customSelect('SELECT 1').get();
    store = WallpaperAutoSwitchStore(db);
    network = _FakeNetwork(const WallpaperNetworkSnapshot(transport: WallpaperNetworkTransport.wifi));
    // 2026-11-27 is a Friday, so the weekday rule holds.
    now = DateTime(2026, 11, 27, 9);
    applied = [];
    schedules = [];
    accessNotices = [];
    locked = false;
    lockedGroup = null;
    groups = const [
      WallpaperSwitchGroupFact(id: 'group-a', enabled: true, current: false),
      WallpaperSwitchGroupFact(id: 'group-b', enabled: true, current: false),
    ];
  });

  tearDown(() async {
    await network.dispose();
    await db.close();
  });

  test('an unreadable named Wi-Fi raises the access notice and does not switch', () async {
    final service = await buildService(
      rules: [
        rule(
          conditions: [
            WallpaperSwitchCondition.network(id: 'r1.n', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
          ],
        ),
      ],
    );
    final decision = await service.evaluate();
    expect(decision.skip, WallpaperSwitchSkip.noMatch);
    expect(applied, isEmpty);
    expect(accessNotices, [true]);
    expect((await store.load()).state.lastMatchedRuleId, isNull);

    network.snapshot = const WallpaperNetworkSnapshot(
      transport: WallpaperNetworkTransport.wifi,
      ssid: 'home-wifi',
      ssidReadable: true,
    );
    final readable = await service.evaluate();
    expect(readable.applies, isTrue);
    expect(applied, ['group-a']);
    expect(accessNotices, [true, false]);
  });

  test('turning the master switch off clears the Wi-Fi access notice', () async {
    final service = await buildService(
      rules: [
        rule(
          conditions: [
            WallpaperSwitchCondition.network(id: 'r1.n', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
          ],
        ),
      ],
    );
    await service.evaluate();
    expect(accessNotices.last, isTrue);
    await service.setMaster(false);
    expect(accessNotices.last, isFalse);
  });

  test('saving a parked rule rechecks the access notice', () async {
    network.snapshot = const WallpaperNetworkSnapshot(transport: WallpaperNetworkTransport.wifi);
    final service = await buildService();
    await service.saveRule(
      rule(
        enabled: false,
        conditions: [
          WallpaperSwitchCondition.network(id: 'r1.n', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
        ],
      ),
    );
    expect(accessNotices, [false]);
    expect(applied, isEmpty);
  });

  test('a silent named Wi-Fi rule fails without switching or reminding', () async {
    final service = await buildService(
      rules: [
        rule(
          wifiAccessNotice: false,
          conditions: [
            WallpaperSwitchCondition.network(id: 'r1.n', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
          ],
        ),
      ],
    );
    final decision = await service.evaluate();
    expect(decision.skip, WallpaperSwitchSkip.noMatch);
    expect(applied, isEmpty);
    expect(accessNotices, [false]);
    expect((await store.load()).state.lastMatchedRuleId, isNull);

    network.snapshot = const WallpaperNetworkSnapshot(
      transport: WallpaperNetworkTransport.wifi,
      ssid: 'home-wifi',
      ssidReadable: true,
    );
    expect((await service.evaluate()).applies, isTrue);
    expect(applied, ['group-a']);
  });

  test('turning the rule notice off clears the access notice', () async {
    final named = rule(
      conditions: [
        WallpaperSwitchCondition.network(id: 'r1.n', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
      ],
    );
    final service = await buildService(rules: [named]);
    await service.evaluate();
    expect(accessNotices.last, isTrue);
    await service.saveRule(named.copyWith(wifiAccessNotice: false));
    expect(accessNotices.last, isFalse);
    expect(applied, isEmpty);
  });

  test('another notifying rule keeps the access notice alive', () async {
    final named = [
      WallpaperSwitchCondition.network(id: 'n', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
    ];
    final service = await buildService(
      rules: [
        rule(id: 'silent', wifiAccessNotice: false, conditions: named),
        rule(id: 'loud', target: 'group-b', conditions: named),
      ],
    );
    await service.evaluate();
    expect(accessNotices.last, isTrue);

    final bothSilent = await buildService(
      rules: [
        rule(id: 'silent', wifiAccessNotice: false, conditions: named),
        rule(id: 'loud', target: 'group-b', wifiAccessNotice: false, conditions: named),
      ],
    );
    await bothSilent.evaluate();
    expect(accessNotices.last, isFalse);
  });

  test('a rule whose other conditions fail does not raise the access notice', () async {
    final service = await buildService(
      rules: [
        rule(
          conditions: [
            WallpaperSwitchCondition.network(id: 'r1.n', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
            WallpaperSwitchCondition.timeOfDay(id: 'r1.t', startMinute: 18 * 60, endMinute: 20 * 60),
          ],
        ),
      ],
    );
    await service.evaluate();
    expect(accessNotices.last, isFalse);

    now = DateTime(2026, 11, 27, 19);
    await service.evaluate();
    expect(accessNotices.last, isTrue);
  });

  test('a matching rule is applied once and remembered', () async {
    final service = await buildService(rules: [rule()]);
    final decision = await service.evaluate();
    expect(decision.applies, isTrue);
    expect(applied, ['group-a']);
    expect((await store.load()).state.lastMatchedRuleId, 'r1');
    expect((await store.load()).state.lastAppliedRuleId, 'r1');
  });

  test('a refused switch does not consume the edge', () async {
    final service = await buildService(rules: [rule()], applyResult: false);

    final first = await service.evaluate();
    expect(first.applies, isTrue);
    expect(applied, ['group-a']);
    final state = (await store.load()).state;
    expect(state.lastMatchedRuleId, isNull);
    expect(state.lastAppliedRuleId, isNull);

    // The edge is still available, so the next event tries again.
    final second = await service.evaluate();
    expect(second.applies, isTrue);
    expect(applied, ['group-a', 'group-a']);
  });

  test('an evaluation reads the edge state the headless worker wrote', () async {
    final service = await buildService(rules: [rule()]);
    await service.init();
    // Another isolate consumed the edge and stored it after this service loaded
    // its own copy of the state.
    final current = (await store.load()).state;
    await store.saveState(current.copyWith(lastMatchedRuleId: 'r1', lastAppliedRuleId: 'r1'));
    applied.clear();

    final decision = await service.evaluate();

    expect(decision.skip, WallpaperSwitchSkip.edgeConsumed);
    expect(applied, isEmpty, reason: 'the app must not re-apply an edge another isolate consumed');
  });

  test('a hidden network matched by identity switches once per edge', () async {
    network.snapshot = const WallpaperNetworkSnapshot(transport: WallpaperNetworkTransport.wifi, wifiFingerprint: 'fp-office');
    final service = await buildService(
      rules: [
        rule(
          conditions: [
            WallpaperSwitchCondition.network(
              id: 'r1.n',
              transport: WallpaperNetworkTransport.wifi,
              identities: const [WallpaperNetworkIdentity(fingerprint: 'fp-office', label: 'Office')],
            ),
          ],
        ),
      ],
    );
    final first = await service.evaluate();
    expect(first.applies, isTrue);
    expect(applied, ['group-a']);
    final second = await service.evaluate();
    expect(second.skip, WallpaperSwitchSkip.edgeConsumed);
    expect(applied, ['group-a']);
  });

  test('a still-matching rule is not applied twice', () async {
    final service = await buildService(rules: [rule()]);
    await service.evaluate();
    final second = await service.evaluate();
    expect(second.skip, WallpaperSwitchSkip.edgeConsumed);
    expect(applied, ['group-a']);
  });

  test('a rule that already names the current group bakes nothing', () async {
    groups = const [
      WallpaperSwitchGroupFact(id: 'group-a', enabled: true, current: true),
      WallpaperSwitchGroupFact(id: 'group-b', enabled: true, current: false),
    ];
    final service = await buildService(rules: [rule()]);
    final decision = await service.evaluate();
    expect(decision.alreadyCurrent, isTrue);
    expect(decision.applies, isFalse);
    expect(applied, isEmpty);
    // The edge is still consumed, so the same match does not retry forever.
    expect((await store.load()).state.lastMatchedRuleId, 'r1');
  });

  test('leaving the match clears the edge so re-entering switches again', () async {
    final service = await buildService(rules: [rule()]);
    await service.evaluate();
    now = DateTime(2026, 11, 28, 9); // Saturday
    final outside = await service.evaluate();
    expect(outside.skip, WallpaperSwitchSkip.noMatch);
    expect((await store.load()).state.lastMatchedRuleId, isNull);
    // The user picked another group while no rule matched.
    groups = const [
      WallpaperSwitchGroupFact(id: 'group-a', enabled: true, current: false),
      WallpaperSwitchGroupFact(id: 'group-b', enabled: true, current: true),
    ];
    now = DateTime(2026, 11, 30, 9); // Monday
    await service.evaluate();
    expect(applied, ['group-a', 'group-a']);
  });

  test('a rule that respects the lock is blocked and can retry after unlocking', () async {
    locked = true;
    lockedGroup = 'group-b';
    final service = await buildService(rules: [rule()]);
    final blocked = await service.evaluate();
    expect(blocked.skip, WallpaperSwitchSkip.groupLocked);
    expect(applied, isEmpty);
    expect((await store.load()).state.lastMatchedRuleId, isNull);
    locked = false;
    final retried = await service.evaluate();
    expect(retried.applies, isTrue);
    expect(applied, ['group-a']);
  });

  test('a disabled rule is stored but never applied', () async {
    final service = await buildService(rules: [rule(enabled: false)]);
    final decision = await service.evaluate();
    expect(decision.skip, WallpaperSwitchSkip.noMatch);
    expect(applied, isEmpty);
  });

  test('the master switch off stops every evaluation', () async {
    final service = await buildService(rules: [rule()], master: false);
    expect((await service.evaluate()).skip, WallpaperSwitchSkip.masterOff);
    expect(applied, isEmpty);
  });

  test('saving an enabled rule applies it at once', () async {
    final service = await buildService();
    await service.saveRule(rule());
    expect(applied, ['group-a']);
  });

  test('saving a disabled rule keeps the wallpaper alone', () async {
    final service = await buildService();
    await service.saveRule(rule(enabled: false));
    expect(applied, isEmpty);
    expect((await store.load()).rules.single.enabled, isFalse);
  });

  test('the next clock boundary is pushed to the native scheduler', () async {
    final service = await buildService(
      rules: [
        WallpaperSwitchRule(
          id: 'r1',
          targetGroupId: 'group-a',
          enabled: true,
          conditions: [
            WallpaperSwitchCondition.timeOfDay(id: 'c', startMinute: 8 * 60, endMinute: 10 * 60),
          ],
        ),
      ],
    );
    await service.evaluate();
    expect(schedules, isNotEmpty);
    expect(schedules.last.nextAtMillis, DateTime(2026, 11, 27, 10).millisecondsSinceEpoch);
    expect(schedules.last.watchNetwork, isFalse);
  });

  test('a network rule asks the native side to watch the network', () async {
    final service = await buildService(
      rules: [
        WallpaperSwitchRule(
          id: 'r1',
          targetGroupId: 'group-a',
          enabled: true,
          conditions: [WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.wifi)],
        ),
      ],
    );
    await service.evaluate();
    expect(schedules.last.watchNetwork, isTrue);
    expect(schedules.last.nextAtMillis, isNull);
  });

  test('a headless evaluation stores the boundary without arming it', () async {
    final service = await buildService(
      rules: [
        WallpaperSwitchRule(
          id: 'r1',
          targetGroupId: 'group-a',
          enabled: true,
          conditions: [WallpaperSwitchCondition.timeOfDay(id: 'c', startMinute: 8 * 60, endMinute: 10 * 60)],
        ),
      ],
    );
    service.headlessSchedules = true;
    await service.evaluate();
    // Replacing the unique work from inside the run would cancel the run itself;
    // the worker arms the stored value once the evaluation returns.
    expect(schedules.last.arm, isFalse);
  });

  test('a rule whose target is disabled is blocked without consuming the edge', () async {
    groups = const [
      WallpaperSwitchGroupFact(id: 'group-a', enabled: false, current: false),
      WallpaperSwitchGroupFact(id: 'group-b', enabled: true, current: false),
    ];
    final service = await buildService(rules: [rule()]);
    final decision = await service.evaluate();
    expect(decision.skip, WallpaperSwitchSkip.targetDisabled);
    expect((await store.load()).state.lastMatchedRuleId, isNull);
  });

  test('an unsaved draft postpones the switch', () async {
    await store.saveMaster(enabled: true);
    await store.saveRules([rule()]);
    final service = WallpaperAutoSwitchService(
      injectedDatabase: db,
      network: network,
      apply: (groupId) async {
        applied.add(groupId);
        return true;
      },
      schedule: ({nextAtMillis, required watchNetwork, arm = true}) async {},
      loadGroups: () async => groups,
      pinGeneration: () async => 0,
      groupSwitchLocked: () => false,
      lockedGroupId: () => null,
      wallpaperDisabled: () => false,
      pageDraftDirty: () => true,
      now: () => now,
    );
    expect((await service.evaluate()).skip, WallpaperSwitchSkip.pageDraft);
    expect(applied, isEmpty);
  });
}
