import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_decision.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:flutter_test/flutter_test.dart';

WallpaperSwitchRule _rule({
  required String id,
  String target = 'group-a',
  int position = 0,
  bool enabled = true,
  WallpaperSwitchLockPolicy lockPolicy = WallpaperSwitchLockPolicy.respect,
  int authorized = 0,
  List<WallpaperSwitchCondition>? conditions,
}) => WallpaperSwitchRule(
  id: id,
  targetGroupId: target,
  position: position,
  enabled: enabled,
  lockPolicy: lockPolicy,
  lockAuthorizedGeneration: authorized,
  conditions: conditions ?? [WallpaperSwitchCondition.weekday(id: 'c', days: workdayNumbers)],
);

WallpaperSwitchMoment _moment({DateTime? now, WallpaperNetworkTransport transport = WallpaperNetworkTransport.wifi, String? ssid, bool readable = true}) => WallpaperSwitchMoment(
  now: now ?? DateTime(2026, 11, 27, 9, 0),
  transport: transport,
  wifiSsid: ssid,
  wifiNameReadable: readable,
);

const _groups = [
  WallpaperSwitchGroupFact(id: 'group-a', enabled: true, current: false),
  WallpaperSwitchGroupFact(id: 'group-b', enabled: true, current: false),
  WallpaperSwitchGroupFact(id: 'group-disabled', enabled: false, current: false),
];

WallpaperSwitchDecision _decide({
  List<WallpaperSwitchRule> rules = const [],
  WallpaperAutoSwitchState state = WallpaperAutoSwitchState.empty,
  WallpaperSwitchMoment? moment,
  List<WallpaperSwitchGroupFact> groups = _groups,
  bool masterEnabled = true,
  bool wallpaperDisabled = false,
  bool locked = false,
  String? lockedGroup = 'group-b',
  int lockGeneration = 0,
  bool draftDirty = false,
  bool force = false,
}) => decideWallpaperSwitch(
  rules: rules,
  state: state,
  moment: moment ?? _moment(),
  groups: groups,
  masterEnabled: masterEnabled,
  wallpaperDisabled: wallpaperDisabled,
  groupSwitchLocked: locked,
  lockedGroupId: lockedGroup,
  lockGeneration: lockGeneration,
  pageDraftDirty: draftDirty,
  force: force,
);

void main() {
  test('a single enabled formula must be fully true', () {
    final rule = _rule(
      id: 'r1',
      conditions: [
        WallpaperSwitchCondition.weekday(id: 'c1', days: workdayNumbers),
        WallpaperSwitchCondition.timeOfDay(id: 'c2', startMinute: 8 * 60, endMinute: 10 * 60),
      ],
    );
    expect(_decide(rules: [rule]).applies, isTrue);
    // Friday 11:00: the weekday holds, the window does not.
    expect(
      _decide(
        rules: [rule],
        moment: _moment(now: DateTime(2026, 11, 27, 11)),
      ).skip,
      WallpaperSwitchSkip.noMatch,
    );
  });

  test('multiple network conditions are alternatives', () {
    final rule = _rule(
      id: 'r1',
      conditions: [
        WallpaperSwitchCondition.network(id: 'c1', transport: WallpaperNetworkTransport.wifi, ssids: const ['CMCC-zAne']),
        WallpaperSwitchCondition.network(id: 'c2', transport: WallpaperNetworkTransport.wifi, ssids: const ['CMCC-nVen']),
      ],
    );
    expect(
      _decide(
        rules: [rule],
        moment: _moment(ssid: 'CMCC-nVen', readable: true),
      ).applies,
      isTrue,
    );
    expect(
      _decide(
        rules: [rule],
        moment: _moment(ssid: 'CMCC-other', readable: true),
      ).skip,
      WallpaperSwitchSkip.noMatch,
    );
  });

  test('Wi-Fi and mobile conditions are alternatives', () {
    final rule = _rule(
      id: 'r1',
      conditions: [
        WallpaperSwitchCondition.network(id: 'c1', transport: WallpaperNetworkTransport.wifi, ssids: const ['CMCC-nVen']),
        WallpaperSwitchCondition.network(id: 'c2', transport: WallpaperNetworkTransport.mobile),
      ],
    );
    expect(
      _decide(
        rules: [rule],
        moment: _moment(transport: WallpaperNetworkTransport.mobile, readable: false),
      ).applies,
      isTrue,
    );
    expect(
      _decide(
        rules: [rule],
        moment: _moment(ssid: 'CMCC-nVen', readable: true),
      ).applies,
      isTrue,
    );
  });

  test('same-kind time, weekday and date conditions are alternatives', () {
    final now = DateTime(2026, 11, 28, 19); // Saturday
    final rule = _rule(
      id: 'r1',
      conditions: [
        WallpaperSwitchCondition.timeOfDay(id: 't1', startMinute: 8 * 60, endMinute: 10 * 60),
        WallpaperSwitchCondition.timeOfDay(id: 't2', startMinute: 18 * 60, endMinute: 20 * 60),
        WallpaperSwitchCondition.weekday(id: 'd1', days: {1}),
        WallpaperSwitchCondition.weekday(id: 'd2', days: {6}),
        WallpaperSwitchCondition.dateRange(id: 'r1.date1', from: DateTime(2026, 12, 1), to: DateTime(2026, 12, 2)),
        WallpaperSwitchCondition.dateRange(id: 'r1.date2', from: DateTime(2026, 11, 28), to: DateTime(2026, 11, 29)),
      ],
    );
    expect(
      _decide(
        rules: [rule],
        moment: _moment(now: now),
      ).applies,
      isTrue,
    );
    expect(
      _decide(
        rules: [rule],
        moment: _moment(now: DateTime(2026, 11, 28, 12)),
      ).skip,
      WallpaperSwitchSkip.noMatch,
    );
  });

  test('different kinds still have to hold together', () {
    final rule = _rule(
      id: 'r1',
      conditions: [
        WallpaperSwitchCondition.network(id: 'c1', transport: WallpaperNetworkTransport.wifi, ssids: const ['CMCC-nVen']),
        WallpaperSwitchCondition.timeOfDay(id: 't1', startMinute: 18 * 60, endMinute: 20 * 60),
      ],
    );
    expect(
      _decide(
        rules: [rule],
        moment: _moment(now: DateTime(2026, 11, 27, 19), ssid: 'CMCC-nVen', readable: true),
      ).applies,
      isTrue,
    );
    expect(
      _decide(
        rules: [rule],
        moment: _moment(now: DateTime(2026, 11, 27, 12), ssid: 'CMCC-nVen', readable: true),
      ).skip,
      WallpaperSwitchSkip.noMatch,
    );
  });

  test('a parked condition does not have to hold', () {
    final rule = _rule(
      id: 'r1',
      conditions: [
        WallpaperSwitchCondition.weekday(id: 'c1', days: workdayNumbers),
        WallpaperSwitchCondition.timeOfDay(id: 'c2', startMinute: 20 * 60, endMinute: 21 * 60, enabled: false),
      ],
    );
    expect(_decide(rules: [rule], force: true).applies, isTrue);
  });

  test('a rule with no enabled condition never matches', () {
    final rule = _rule(
      id: 'r1',
      conditions: [WallpaperSwitchCondition.weekday(id: 'c', days: workdayNumbers, enabled: false)],
    );
    expect(_decide(rules: [rule]).skip, WallpaperSwitchSkip.noMatch);
  });

  test('the first matching rule in list order wins', () {
    final first = _rule(id: 'r1', target: 'group-a', position: 0);
    final second = _rule(id: 'r2', target: 'group-b', position: 1);
    final decision = _decide(rules: [second, first]);
    expect(decision.rule?.id, 'r1');
    expect(decision.applies, isTrue);
  });

  test('a disabled rule never wins even when its conditions hold', () {
    final disabled = _rule(id: 'r1', enabled: false, position: 0);
    final enabled = _rule(id: 'r2', target: 'group-b', position: 1);
    expect(_decide(rules: [disabled, enabled]).rule?.id, 'r2');
  });

  test('a consumed edge is not applied again', () {
    final rule = _rule(id: 'r1');
    final decision = _decide(
      rules: [rule],
      state: const WallpaperAutoSwitchState(lastMatchedRuleId: 'r1'),
    );
    expect(decision.skip, WallpaperSwitchSkip.edgeConsumed);
    expect(decision.applies, isFalse);
    expect(decision.consumesEdge, isFalse);
  });

  test('a forced evaluation bypasses the consumed edge', () {
    final rule = _rule(id: 'r1');
    expect(
      _decide(
        rules: [rule],
        state: const WallpaperAutoSwitchState(lastMatchedRuleId: 'r1'),
        force: true,
      ).applies,
      isTrue,
    );
  });

  test('a rule that already names the current group consumes the edge without a switch', () {
    final rule = _rule(id: 'r1', target: 'group-a');
    final decision = _decide(
      rules: [rule],
      groups: const [WallpaperSwitchGroupFact(id: 'group-a', enabled: true, current: true)],
    );
    expect(decision.applies, isFalse);
    expect(decision.consumesEdge, isTrue);
    expect(decision.alreadyCurrent, isTrue);
  });

  test('a missing or disabled target is refused and records nothing', () {
    expect(
      _decide(
        rules: [_rule(id: 'r1', target: 'group-gone')],
      ).skip,
      WallpaperSwitchSkip.targetMissing,
    );
    final disabled = _decide(
      rules: [_rule(id: 'r1', target: 'group-disabled')],
    );
    expect(disabled.skip, WallpaperSwitchSkip.targetDisabled);
    expect(disabled.consumesEdge, isFalse);
  });

  test('respecting the group lock blocks a switch to another group', () {
    final decision = _decide(
      rules: [_rule(id: 'r1', target: 'group-a')],
      locked: true,
      lockedGroup: 'group-b',
    );
    expect(decision.skip, WallpaperSwitchSkip.groupLocked);
    expect(decision.consumesEdge, isFalse);
  });

  test('a locked group is allowed to switch to itself', () {
    final decision = _decide(
      rules: [_rule(id: 'r1', target: 'group-b')],
      locked: true,
      lockedGroup: 'group-b',
    );
    expect(decision.applies, isTrue);
  });

  test('an authorized override switches while the lock protects another group', () {
    final rule = _rule(id: 'r1', target: 'group-a', lockPolicy: WallpaperSwitchLockPolicy.ignore, authorized: 3);
    expect(_decide(rules: [rule], locked: true, lockedGroup: 'group-b', lockGeneration: 3).applies, isTrue);
  });

  test('an override authorized before a PIN change is stale', () {
    final rule = _rule(id: 'r1', target: 'group-a', lockPolicy: WallpaperSwitchLockPolicy.ignore, authorized: 2);
    expect(_decide(rules: [rule], locked: true, lockedGroup: 'group-b', lockGeneration: 3).skip, WallpaperSwitchSkip.lockAuthorizationStale);
  });

  test('an override with no authorization is stale', () {
    final rule = _rule(id: 'r1', target: 'group-a', lockPolicy: WallpaperSwitchLockPolicy.ignore);
    expect(_decide(rules: [rule], locked: true, lockedGroup: 'group-b').skip, WallpaperSwitchSkip.lockAuthorizationStale);
  });

  test('an unsaved wallpaper draft postpones the switch', () {
    final decision = _decide(rules: [_rule(id: 'r1')], draftDirty: true);
    expect(decision.skip, WallpaperSwitchSkip.pageDraft);
    expect(decision.consumesEdge, isFalse);
  });

  test('the master switch and the wallpaper off switch both stop evaluation', () {
    expect(_decide(rules: [_rule(id: 'r1')], masterEnabled: false).skip, WallpaperSwitchSkip.masterOff);
    expect(_decide(rules: [_rule(id: 'r1')], wallpaperDisabled: true).skip, WallpaperSwitchSkip.wallpaperDisabled);
  });

  test('no match is reported instead of an error', () {
    final decision = _decide(
      rules: [_rule(id: 'r1')],
      moment: _moment(now: DateTime(2026, 11, 28, 9)),
    );
    expect(decision.skip, WallpaperSwitchSkip.noMatch);
    expect(decision.rule, isNull);
  });
}
