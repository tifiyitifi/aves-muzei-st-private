import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_switch_network.dart';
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
}
