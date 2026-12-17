import 'dart:async';

import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_switch_network.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the snapshot carries the identity into the moment', () {
    const snapshot = WallpaperNetworkSnapshot(
      transport: WallpaperNetworkTransport.wifi,
      ssid: 'home',
      ssidReadable: true,
      wifiFingerprint: 'fp-home',
    );
    final moment = snapshot.toMoment(DateTime(2026, 11, 28));
    expect(moment.wifiSsid, 'home');
    expect(moment.wifiNameReadable, isTrue);
    expect(moment.wifiFingerprint, 'fp-home');
  });

  test('a snapshot without an identity leaves the moment without one', () {
    const snapshot = WallpaperNetworkSnapshot(transport: WallpaperNetworkTransport.wifi);
    expect(snapshot.toMoment(DateTime(2026, 11, 28)).wifiFingerprint, isNull);
  });

  test('the log line reports the identity without printing it', () {
    final moment = WallpaperSwitchMoment(now: DateTime(2026, 11, 28), transport: WallpaperNetworkTransport.wifi, wifiFingerprint: 'fp-office');
    final line = describeSwitchMoment(moment);
    expect(line, contains('identity=true'));
    expect(line, isNot(contains('fp-office')));
  });

  test('every connectivity update reaches the listener', () async {
    final controller = StreamController<List<ConnectivityResult>>();
    final received = PlatformWallpaperNetworkReader.changesOf(controller.stream).toList();
    controller.add(const [ConnectivityResult.mobile]);
    controller.add(const [ConnectivityResult.mobile]);
    controller.add(const [ConnectivityResult.wifi]);
    await controller.close();
    expect(await received, hasLength(3));
  });

  test('a named Wi-Fi rule is blocked only while the platform hides the name', () {
    final rule = WallpaperSwitchRule(
      id: 'r1',
      targetGroupId: 'group-a',
      enabled: true,
      conditions: [
        WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
      ],
    );
    final now = DateTime(2026, 11, 28);
    expect(
      wallpaperSwitchWifiAccessBlocked(
        rules: [rule],
        moment: WallpaperSwitchMoment(now: now, transport: WallpaperNetworkTransport.wifi),
      ),
      isTrue,
    );
    expect(
      wallpaperSwitchWifiAccessBlocked(
        rules: [rule],
        moment: WallpaperSwitchMoment(now: now, transport: WallpaperNetworkTransport.wifi, wifiSsid: 'home-wifi', wifiNameReadable: true),
      ),
      isFalse,
    );
    expect(
      wallpaperSwitchWifiAccessBlocked(
        rules: [rule],
        moment: WallpaperSwitchMoment(now: now, transport: WallpaperNetworkTransport.mobile),
      ),
      isFalse,
    );

    final anyWifi = WallpaperSwitchRule(
      id: 'r2',
      targetGroupId: 'group-a',
      enabled: true,
      conditions: [WallpaperSwitchCondition.network(id: 'any', transport: WallpaperNetworkTransport.wifi)],
    );
    expect(
      wallpaperSwitchWifiAccessBlocked(
        rules: [anyWifi],
        moment: WallpaperSwitchMoment(now: now, transport: WallpaperNetworkTransport.wifi),
      ),
      isFalse,
    );
  });

  test('a hidden identity that matches is still judgeable without a name', () {
    final rule = WallpaperSwitchRule(
      id: 'r1',
      targetGroupId: 'group-a',
      enabled: true,
      conditions: [
        WallpaperSwitchCondition.network(
          id: 'c',
          transport: WallpaperNetworkTransport.wifi,
          identities: const [WallpaperNetworkIdentity(fingerprint: 'fp-office')],
        ),
      ],
    );
    final now = DateTime(2026, 11, 28);
    expect(
      wallpaperSwitchWifiAccessBlocked(
        rules: [rule],
        moment: WallpaperSwitchMoment(now: now, transport: WallpaperNetworkTransport.wifi, wifiFingerprint: 'fp-office'),
      ),
      isFalse,
    );
    expect(
      wallpaperSwitchWifiAccessBlocked(
        rules: [rule],
        moment: WallpaperSwitchMoment(now: now, transport: WallpaperNetworkTransport.wifi),
      ),
      isTrue,
    );
  });

  test('a silent named Wi-Fi rule does not ask for access', () {
    final rule = WallpaperSwitchRule(
      id: 'r1',
      targetGroupId: 'group-a',
      enabled: true,
      wifiAccessNotice: false,
      conditions: [
        WallpaperSwitchCondition.network(id: 'c', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
      ],
    );
    expect(
      wallpaperSwitchWifiAccessBlocked(
        rules: [rule],
        moment: WallpaperSwitchMoment(now: DateTime(2026, 11, 28), transport: WallpaperNetworkTransport.wifi),
      ),
      isFalse,
    );
  });

  test('a rule whose other kinds already fail is not blocked', () {
    final rule = WallpaperSwitchRule(
      id: 'r1',
      targetGroupId: 'group-a',
      enabled: true,
      conditions: [
        WallpaperSwitchCondition.network(id: 'n', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
        WallpaperSwitchCondition.timeOfDay(id: 't', startMinute: 18 * 60, endMinute: 20 * 60),
      ],
    );
    final unreadable = WallpaperSwitchMoment(now: DateTime(2026, 11, 28, 12), transport: WallpaperNetworkTransport.wifi);
    expect(wallpaperSwitchWifiAccessBlocked(rules: [rule], moment: unreadable), isFalse);
    expect(
      wallpaperSwitchWifiAccessBlocked(
        rules: [rule],
        moment: WallpaperSwitchMoment(now: DateTime(2026, 11, 28, 19), transport: WallpaperNetworkTransport.wifi),
      ),
      isTrue,
    );
  });

  test('any Wi-Fi in the same kind satisfies the rule without the name', () {
    final rule = WallpaperSwitchRule(
      id: 'r1',
      targetGroupId: 'group-a',
      enabled: true,
      conditions: [
        WallpaperSwitchCondition.network(id: 'named', transport: WallpaperNetworkTransport.wifi, ssids: const ['home-wifi']),
        WallpaperSwitchCondition.network(id: 'any', transport: WallpaperNetworkTransport.wifi),
      ],
    );
    expect(
      wallpaperSwitchWifiAccessBlocked(
        rules: [rule],
        moment: WallpaperSwitchMoment(now: DateTime(2026, 11, 28), transport: WallpaperNetworkTransport.wifi),
      ),
      isFalse,
    );
  });
}
