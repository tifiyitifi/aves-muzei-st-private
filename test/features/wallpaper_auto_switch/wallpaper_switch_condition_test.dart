import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:flutter_test/flutter_test.dart';

WallpaperSwitchMoment _moment({
  required DateTime now,
  WallpaperNetworkTransport transport = WallpaperNetworkTransport.none,
  String? ssid,
  bool readable = false,
  String? fingerprint,
}) => WallpaperSwitchMoment(now: now, transport: transport, wifiSsid: ssid, wifiNameReadable: readable, wifiFingerprint: fingerprint);

void main() {
  group('network condition', () {
    test('any Wi-Fi matches the Wi-Fi transport without a readable name', () {
      final condition = WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.wifi);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28), transport: WallpaperNetworkTransport.wifi)), isTrue);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28), transport: WallpaperNetworkTransport.mobile)), isFalse);
    });

    test('a named network only matches the same readable name', () {
      final condition = WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.wifi, ssids: ['home']);
      final now = DateTime(2026, 11, 28);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi, ssid: 'home', readable: true)), isTrue);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi, ssid: 'office', readable: true)), isFalse);
      // An unknown name is not a match: the rule must not fire on a guess.
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi, readable: false)), isFalse);
    });

    test('a hidden network matches a stored identity', () {
      final condition = WallpaperSwitchCondition.network(
        id: 'c',
        transport: WallpaperNetworkTransport.wifi,
        identities: const [WallpaperNetworkIdentity(fingerprint: 'fp-office', label: 'Office')],
      );
      final now = DateTime(2026, 11, 28);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi, fingerprint: 'fp-office')), isTrue);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi, fingerprint: 'fp-home')), isFalse);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi)), isFalse);
    });

    test('a hidden network without a stored identity never matches', () {
      final condition = WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.wifi, ssids: ['home']);
      final now = DateTime(2026, 11, 28);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi, fingerprint: 'fp-office')), isFalse);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi)), isFalse);
    });

    test('an identity keeps matching after the network broadcasts its name', () {
      final condition = WallpaperSwitchCondition.network(
        id: 'c',
        transport: WallpaperNetworkTransport.wifi,
        identities: const [WallpaperNetworkIdentity(fingerprint: 'fp-office')],
      );
      expect(
        condition.matches(_moment(now: DateTime(2026, 11, 28), transport: WallpaperNetworkTransport.wifi, ssid: 'office', readable: true, fingerprint: 'fp-office')),
        isTrue,
      );
    });

    test('an identity captured on another device never matches', () {
      final condition = WallpaperSwitchCondition.network(
        id: 'c',
        transport: WallpaperNetworkTransport.wifi,
        identities: const [WallpaperNetworkIdentity(fingerprint: 'fp-restored')],
      );
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28), transport: WallpaperNetworkTransport.wifi, fingerprint: 'fp-office')), isFalse);
    });

    test('an identity-only condition does not match any other Wi-Fi', () {
      final condition = WallpaperSwitchCondition.network(
        id: 'c',
        transport: WallpaperNetworkTransport.wifi,
        identities: const [WallpaperNetworkIdentity(fingerprint: 'fp-office')],
      );
      final now = DateTime(2026, 11, 28);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi, ssid: 'cafe', readable: true, fingerprint: 'fp-cafe')), isFalse);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi, ssid: 'cafe', readable: true)), isFalse);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.mobile, fingerprint: 'fp-office')), isFalse);
    });

    test('a stored identity round-trips with its label', () {
      final condition = WallpaperSwitchCondition.network(
        id: 'c',
        transport: WallpaperNetworkTransport.wifi,
        identities: const [WallpaperNetworkIdentity(fingerprint: 'fp-office', label: 'Office')],
      );
      final decoded = WallpaperSwitchCondition.tryFromJson(condition.toJson());
      expect(decoded?.networkIdentities, const [WallpaperNetworkIdentity(fingerprint: 'fp-office', label: 'Office')]);
      expect(WallpaperNetworkIdentity.tryFromJson({'fingerprint': 'fp', 'label': 3})?.label, '');
      expect(WallpaperNetworkIdentity.tryFromJson({'fingerprint': '  '}), isNull);
    });

    test('a transport round trip keeps the saved networks', () {
      final wifi = WallpaperSwitchCondition.network(
        id: 'c',
        transport: WallpaperNetworkTransport.wifi,
        ssids: const ['home'],
        identities: const [WallpaperNetworkIdentity(fingerprint: 'fp-office', label: 'Office')],
      );
      final mobile = WallpaperSwitchCondition.network(
        id: 'c',
        transport: WallpaperNetworkTransport.mobile,
        ssids: wifi.networkSsids,
        identities: wifi.networkIdentities,
      );
      final back = WallpaperSwitchCondition.network(
        id: 'c',
        transport: WallpaperNetworkTransport.wifi,
        ssids: mobile.networkSsids,
        identities: mobile.networkIdentities,
      );

      expect(back.networkSsids, ['home']);
      expect(back.networkIdentities, const [WallpaperNetworkIdentity(fingerprint: 'fp-office', label: 'Office')]);
    });

    test('mobile data matches only the mobile transport', () {
      final condition = WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.mobile);
      final now = DateTime(2026, 11, 28);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.mobile)), isTrue);
      expect(condition.matches(_moment(now: now, transport: WallpaperNetworkTransport.wifi)), isFalse);
      expect(condition.matches(_moment(now: now)), isFalse);
    });

    test('a condition with no transport never matches', () {
      const condition = WallpaperSwitchCondition(id: 'c', kind: WallpaperSwitchConditionKind.network);
      expect(condition.networkTransport, isNull);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28), transport: WallpaperNetworkTransport.wifi)), isFalse);
    });

    test('only network conditions that name Wi-Fi need the readable name', () {
      final named = WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.wifi, ssids: ['home']);
      final identity = WallpaperSwitchCondition.network(
        id: 'c',
        transport: WallpaperNetworkTransport.wifi,
        identities: const [WallpaperNetworkIdentity(fingerprint: 'fp-home')],
      );
      final anyWifi = WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.wifi);
      final mobile = WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.mobile);
      expect(named.namesWifiNetwork, isTrue);
      expect(identity.namesWifiNetwork, isTrue);
      expect(anyWifi.namesWifiNetwork, isFalse);
      expect(mobile.namesWifiNetwork, isFalse);
    });
  });

  group('time of day condition', () {
    WallpaperSwitchCondition window(int start, int end) => WallpaperSwitchCondition.timeOfDay(id: 'c', startMinute: start, endMinute: end);

    test('includes the start and excludes the end', () {
      final condition = window(8 * 60, 10 * 60);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28, 7, 59))), isFalse);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28, 8, 0))), isTrue);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28, 9, 59))), isTrue);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28, 10, 0))), isFalse);
    });

    test('a range crossing midnight matches on both sides', () {
      final condition = window(22 * 60, 6 * 60);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28, 23, 0))), isTrue);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28, 2, 0))), isTrue);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28, 12, 0))), isFalse);
    });

    test('an empty window matches nothing', () {
      expect(window(600, 600).matches(_moment(now: DateTime(2026, 11, 28, 10, 0))), isFalse);
    });

    test('a malformed window matches nothing', () {
      const condition = WallpaperSwitchCondition(id: 'c', kind: WallpaperSwitchConditionKind.timeOfDay);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28, 10, 0))), isFalse);
    });
  });

  group('weekday condition', () {
    test('workdays match Monday to Friday', () {
      final condition = WallpaperSwitchCondition.weekday(id: 'c', days: workdayNumbers);
      // 2026-11-28 is a Saturday.
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28))), isFalse);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 27))), isTrue);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 30))), isTrue);
    });

    test('the weekend preset matches Saturday and Sunday', () {
      final condition = WallpaperSwitchCondition.weekday(id: 'c', days: weekendNumbers);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28))), isTrue);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 29))), isTrue);
      expect(condition.matches(_moment(now: DateTime(2026, 11, 27))), isFalse);
    });

    test('an empty day set matches nothing', () {
      final condition = WallpaperSwitchCondition.weekday(id: 'c', days: const {});
      expect(condition.matches(_moment(now: DateTime(2026, 11, 28))), isFalse);
    });
  });

  group('date range condition', () {
    test('both endpoints are included', () {
      final condition = WallpaperSwitchCondition.dateRange(id: 'c', from: DateTime(2026, 12, 24), to: DateTime(2026, 12, 26));
      expect(condition.matches(_moment(now: DateTime(2026, 12, 23, 23, 59))), isFalse);
      expect(condition.matches(_moment(now: DateTime(2026, 12, 24, 0, 0))), isTrue);
      expect(condition.matches(_moment(now: DateTime(2026, 12, 26, 23, 59))), isTrue);
      expect(condition.matches(_moment(now: DateTime(2026, 12, 27))), isFalse);
    });

    test('a reversed range never matches', () {
      final condition = WallpaperSwitchCondition.dateRange(id: 'c', from: DateTime(2026, 12, 26), to: DateTime(2026, 12, 24));
      expect(condition.matches(_moment(now: DateTime(2026, 12, 25))), isFalse);
    });

    test('an unparseable date never matches', () {
      const condition = WallpaperSwitchCondition(id: 'c', kind: WallpaperSwitchConditionKind.dateRange);
      expect(condition.matches(_moment(now: DateTime(2026, 12, 25))), isFalse);
    });
  });

  test('date parsing rejects rolled-over dates', () {
    expect(parseSwitchDate('2026-02-31'), isNull);
    expect(parseSwitchDate('2026-13-01'), isNull);
    expect(parseSwitchDate('2026-2-1'), isNull);
    expect(parseSwitchDate('2026-02-28'), DateTime(2026, 2, 28));
    expect(formatSwitchDate(DateTime(2026, 2, 3)), '2026-02-03');
  });
}
