import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

WallpaperSwitchRule _rule({
  String id = 'r1',
  bool enabled = true,
  required List<WallpaperSwitchCondition> conditions,
}) => WallpaperSwitchRule(id: id, targetGroupId: 'group-a', enabled: enabled, conditions: conditions);

void main() {
  test('the next boundary is the end of the open window', () {
    final rule = _rule(
      conditions: [WallpaperSwitchCondition.timeOfDay(id: 'c', startMinute: 8 * 60, endMinute: 10 * 60)],
    );
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 11, 27, 9)), DateTime(2026, 11, 27, 10));
  });

  test('before the window the boundary is its start', () {
    final rule = _rule(
      conditions: [WallpaperSwitchCondition.timeOfDay(id: 'c', startMinute: 8 * 60, endMinute: 10 * 60)],
    );
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 11, 27, 7)), DateTime(2026, 11, 27, 8));
  });

  test('a boundary exactly now moves to the next day', () {
    final rule = _rule(
      conditions: [WallpaperSwitchCondition.timeOfDay(id: 'c', startMinute: 8 * 60, endMinute: 10 * 60)],
    );
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 11, 27, 10)), DateTime(2026, 11, 28, 8));
  });

  test('a window crossing midnight closes the next morning', () {
    final rule = _rule(
      conditions: [WallpaperSwitchCondition.timeOfDay(id: 'c', startMinute: 22 * 60, endMinute: 6 * 60)],
    );
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 11, 27, 23)), DateTime(2026, 11, 28, 6));
  });

  test('a weekday rule changes at the next local midnight', () {
    final rule = _rule(
      conditions: [WallpaperSwitchCondition.weekday(id: 'c', days: workdayNumbers)],
    );
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 11, 27, 9)), DateTime(2026, 11, 28));
  });

  test('a date window opens and closes at local midnight', () {
    final rule = _rule(
      conditions: [WallpaperSwitchCondition.dateRange(id: 'c', from: DateTime(2026, 12, 24), to: DateTime(2026, 12, 26))],
    );
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 12, 20)), DateTime(2026, 12, 24));
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 12, 25)), DateTime(2026, 12, 27));
  });

  test('same-kind alternative windows still arm their earliest boundary', () {
    final rule = _rule(
      conditions: [
        WallpaperSwitchCondition.timeOfDay(id: 't1', startMinute: 8 * 60, endMinute: 10 * 60),
        WallpaperSwitchCondition.timeOfDay(id: 't2', startMinute: 18 * 60, endMinute: 20 * 60),
      ],
    );
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 11, 27, 12)), DateTime(2026, 11, 27, 18));
  });

  test('the earliest boundary across rules wins', () {
    final rules = [
      _rule(
        id: 'r1',
        conditions: [WallpaperSwitchCondition.timeOfDay(id: 'c1', startMinute: 9 * 60, endMinute: 11 * 60)],
      ),
      _rule(
        id: 'r2',
        conditions: [WallpaperSwitchCondition.timeOfDay(id: 'c2', startMinute: 10 * 60, endMinute: 12 * 60)],
      ),
    ];
    expect(nextWallpaperSwitchBoundary(rules: rules, now: DateTime(2026, 11, 27, 8)), DateTime(2026, 11, 27, 9));
  });

  test('a network-only rule has no clock boundary and watches the network', () {
    final rule = _rule(
      conditions: [WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.wifi)],
    );
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 11, 27, 9)), isNull);
    expect(wallpaperSwitchWatchesNetwork([rule]), isTrue);
  });

  test('a disabled rule contributes neither a boundary nor a network watch', () {
    final rule = _rule(
      enabled: false,
      conditions: [
        WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.wifi),
        WallpaperSwitchCondition.timeOfDay(id: 't', startMinute: 8 * 60, endMinute: 10 * 60),
      ],
    );
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 11, 27, 9)), isNull);
    expect(wallpaperSwitchWatchesNetwork([rule]), isFalse);
    expect(wallpaperSwitchHasEnabledRules([rule]), isFalse);
  });

  test('a parked condition contributes nothing', () {
    final rule = _rule(
      conditions: [
        WallpaperSwitchCondition.timeOfDay(id: 't', startMinute: 8 * 60, endMinute: 10 * 60, enabled: false),
        WallpaperSwitchCondition.network(id: 'n', transport: WallpaperNetworkTransport.mobile, enabled: false),
      ],
    );
    expect(nextWallpaperSwitchBoundary(rules: [rule], now: DateTime(2026, 11, 27, 9)), isNull);
    expect(wallpaperSwitchWatchesNetwork([rule]), isFalse);
    expect(wallpaperSwitchHasEnabledRules([rule]), isFalse);
  });
}
