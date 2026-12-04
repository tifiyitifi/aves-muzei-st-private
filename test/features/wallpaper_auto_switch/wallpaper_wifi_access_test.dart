import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_wifi_access.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  test('every release needs location, and Android 13 and newer also asks for nearby Wi-Fi devices', () {
    expect(wallpaperWifiPermissionsForSdk(32), [Permission.location]);
    expect(wallpaperWifiPermissionsForSdk(33), [Permission.location, Permission.nearbyWifiDevices]);
    expect(wallpaperWifiPermissionsForSdk(36), [Permission.location, Permission.nearbyWifiDevices]);
  });

  test('a granted permission is readable when no other switch stands in the way', () {
    const state = WallpaperWifiAccessState(access: WallpaperWifiAccess.granted);
    expect(state.canReadName, isTrue);
  });

  test('a granted permission still needs location services on every release', () {
    const state = WallpaperWifiAccessState(access: WallpaperWifiAccess.granted, locationServicesEnabled: false);
    expect(state.canReadName, isFalse);
  });

  test('a second denial maps to the settings path', () {
    expect(wallpaperWifiAccessOf(PermissionStatus.denied), WallpaperWifiAccess.denied);
    expect(wallpaperWifiAccessOf(PermissionStatus.permanentlyDenied), WallpaperWifiAccess.permanentlyDenied);
    expect(wallpaperWifiAccessOf(PermissionStatus.restricted), WallpaperWifiAccess.permanentlyDenied);
    expect(wallpaperWifiAccessOf(PermissionStatus.granted), WallpaperWifiAccess.granted);
  });

  test('one denied permission blocks the read, and a permanent denial wins', () {
    expect(wallpaperWifiAccessOfAll([PermissionStatus.granted, PermissionStatus.granted]), WallpaperWifiAccess.granted);
    expect(wallpaperWifiAccessOfAll([PermissionStatus.granted, PermissionStatus.denied]), WallpaperWifiAccess.denied);
    expect(
      wallpaperWifiAccessOfAll([PermissionStatus.granted, PermissionStatus.permanentlyDenied]),
      WallpaperWifiAccess.permanentlyDenied,
    );
    expect(wallpaperWifiAccessOfAll(const []), WallpaperWifiAccess.denied);
  });

  test('a hidden name is told apart from a missing permission and from no Wi-Fi', () {
    const granted = WallpaperWifiAccessState(access: WallpaperWifiAccess.granted);
    expect(classifyWallpaperWifiReadFailure(onWifi: false, state: granted, name: null), WallpaperWifiReadFailure.notOnWifi);
    expect(classifyWallpaperWifiReadFailure(onWifi: true, state: const WallpaperWifiAccessState(access: WallpaperWifiAccess.denied), name: null), WallpaperWifiReadFailure.permission);
    expect(classifyWallpaperWifiReadFailure(onWifi: true, state: granted, name: null), WallpaperWifiReadFailure.hidden);
    expect(classifyWallpaperWifiReadFailure(onWifi: true, state: granted, name: 'home-wifi'), isNull);
  });

  test('location services are the reason a granted read fails on every release', () {
    const state = WallpaperWifiAccessState(access: WallpaperWifiAccess.granted, locationServicesEnabled: false);
    expect(classifyWallpaperWifiReadFailure(onWifi: true, state: state, name: null), WallpaperWifiReadFailure.locationServicesOff);
  });
}
