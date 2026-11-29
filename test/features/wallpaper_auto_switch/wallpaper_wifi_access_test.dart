import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_wifi_access.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  test('the nearby permission replaces location from Android 13', () {
    expect(wallpaperWifiPermissionForSdk(32), Permission.location);
    expect(wallpaperWifiPermissionForSdk(33), Permission.nearbyWifiDevices);
    expect(wallpaperWifiPermissionForSdk(36), Permission.nearbyWifiDevices);
  });

  test('a granted permission is readable when no other switch stands in the way', () {
    const state = WallpaperWifiAccessState(access: WallpaperWifiAccess.granted);
    expect(state.canReadName, isTrue);
  });

  test('a granted permission still needs location services before Android 13', () {
    const state = WallpaperWifiAccessState(access: WallpaperWifiAccess.granted, needsLocation: true, locationServicesEnabled: false);
    expect(state.canReadName, isFalse);
  });

  test('a second denial maps to the settings path', () {
    expect(wallpaperWifiAccessOf(PermissionStatus.denied), WallpaperWifiAccess.denied);
    expect(wallpaperWifiAccessOf(PermissionStatus.permanentlyDenied), WallpaperWifiAccess.permanentlyDenied);
    expect(wallpaperWifiAccessOf(PermissionStatus.restricted), WallpaperWifiAccess.permanentlyDenied);
    expect(wallpaperWifiAccessOf(PermissionStatus.granted), WallpaperWifiAccess.granted);
  });

  test('a hidden name is told apart from a missing permission and from no Wi-Fi', () {
    const granted = WallpaperWifiAccessState(access: WallpaperWifiAccess.granted);
    expect(classifyWallpaperWifiReadFailure(onWifi: false, state: granted, name: null), WallpaperWifiReadFailure.notOnWifi);
    expect(classifyWallpaperWifiReadFailure(onWifi: true, state: const WallpaperWifiAccessState(access: WallpaperWifiAccess.denied), name: null), WallpaperWifiReadFailure.permission);
    expect(classifyWallpaperWifiReadFailure(onWifi: true, state: granted, name: null), WallpaperWifiReadFailure.hidden);
    expect(classifyWallpaperWifiReadFailure(onWifi: true, state: granted, name: 'home-wifi'), isNull);
  });

  test('location services are the reason a granted read fails before Android 13', () {
    const state = WallpaperWifiAccessState(access: WallpaperWifiAccess.granted, needsLocation: true, locationServicesEnabled: false);
    expect(classifyWallpaperWifiReadFailure(onWifi: true, state: state, name: null), WallpaperWifiReadFailure.locationServicesOff);
  });
}
