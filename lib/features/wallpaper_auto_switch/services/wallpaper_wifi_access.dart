import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_switch_platform.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

/// Whether the app may read the connected Wi-Fi name.
///
/// Android reports `denied` for both "never asked" and "permanently denied" when
/// checking a status; only a request tells the two apart. The editor keeps the
/// result of the latest request, so the settings action appears as soon as the
/// platform stops showing a dialog.
enum WallpaperWifiAccess { granted, denied, permanentlyDenied }

/// Why the current Wi-Fi name could not be read.
enum WallpaperWifiReadFailure {
  /// The device is not on Wi-Fi, so there is no name to match.
  notOnWifi,

  /// The precise location or nearby-Wi-Fi permission is missing.
  permission,

  /// Android redacts the name while location services are off.
  locationServicesOff,

  /// The platform still redacts the name although access was granted.
  hidden,
}

/// The permission and location-service facts behind one read.
///
/// The connected name and the saved-network identity are location sensitive on
/// every Android release: `WifiServiceImpl` only unredacts them when the caller
/// holds precise location and location services are on (decision 0009). Android
/// 13+ additionally needs nearby Wi-Fi devices on some OEM builds.
@immutable
class WallpaperWifiAccessState extends Equatable {
  final WallpaperWifiAccess access;

  /// Whether location services are on; a read is redacted without them.
  final bool locationServicesEnabled;

  const new({required this.access, this.locationServicesEnabled = true});

  /// Whether a granted permission is enough to read the name right now.
  bool get canReadName => access == WallpaperWifiAccess.granted && locationServicesEnabled;

  @override
  List<Object?> get props => [access, locationServicesEnabled];
}

/// The platform seam, so the editor's states are host-testable.
abstract interface class WallpaperWifiAccessGateway {
  /// Reads the current permission without asking.
  Future<WallpaperWifiAccessState> read();

  /// Asks for the permission, or returns at once when the platform will not ask.
  Future<WallpaperWifiAccessState> request();

  /// Opens this app's system settings page.
  Future<bool> openSettings();

  /// Opens the system location settings, where the toggle that unredacts the
  /// Wi-Fi name lives.
  Future<bool> openLocationSettings();
}

/// Android 13 (API 33) added `NEARBY_WIFI_DEVICES`, required by some OEM builds
/// in addition to the location permission every release needs.
const int wallpaperWifiNearbyPermissionSdk = 33;

/// The permissions that expose the connected Wi-Fi name and identity on [sdkInt].
///
/// Precise location is required on every release, not only before Android 13:
/// the platform gates `WifiInfo.getSSID()` (and `networkId`) on the same access
/// check as scan results. The nearby permission is requested from Android 13 on
/// because some OEM builds hide the name without it.
List<Permission> wallpaperWifiPermissionsForSdk(int sdkInt) {
  final permissions = <Permission>[Permission.location];
  if (sdkInt >= wallpaperWifiNearbyPermissionSdk) {
    permissions.add(Permission.nearbyWifiDevices);
  }
  return permissions;
}

/// Maps one platform status to what the editor can tell the user.
WallpaperWifiAccess wallpaperWifiAccessOf(PermissionStatus status) => switch (status) {
  PermissionStatus.granted || PermissionStatus.limited || PermissionStatus.provisional => WallpaperWifiAccess.granted,
  PermissionStatus.denied => WallpaperWifiAccess.denied,
  PermissionStatus.restricted || PermissionStatus.permanentlyDenied => WallpaperWifiAccess.permanentlyDenied,
};

/// Combines the statuses of the permissions a read needs.
///
/// A permanent denial wins because asking again is a dead end; any other denial
/// keeps the request path available. An empty set is a denial: a read must never
/// look granted without evidence.
WallpaperWifiAccess wallpaperWifiAccessOfAll(Iterable<PermissionStatus> statuses) {
  var access = WallpaperWifiAccess.granted;
  var any = false;
  for (final status in statuses) {
    any = true;
    final value = wallpaperWifiAccessOf(status);
    if (value == WallpaperWifiAccess.permanentlyDenied) return WallpaperWifiAccess.permanentlyDenied;
    if (value == WallpaperWifiAccess.denied) access = WallpaperWifiAccess.denied;
  }
  return any ? access : WallpaperWifiAccess.denied;
}

/// Classifies a failed read, or null when [name] is usable.
WallpaperWifiReadFailure? classifyWallpaperWifiReadFailure({
  required bool onWifi,
  required WallpaperWifiAccessState state,
  required String? name,
}) {
  if (name != null && name.isNotEmpty) return null;
  if (!onWifi) return WallpaperWifiReadFailure.notOnWifi;
  if (state.access != WallpaperWifiAccess.granted) return WallpaperWifiReadFailure.permission;
  if (!state.locationServicesEnabled) return WallpaperWifiReadFailure.locationServicesOff;
  return WallpaperWifiReadFailure.hidden;
}

/// Production gateway built on the app's existing permission and device plugins.
class PlatformWallpaperWifiAccessGateway implements WallpaperWifiAccessGateway {
  int? _sdkInt;

  new();

  Future<int> _androidSdk() async => _sdkInt ??= (await DeviceInfoPlugin().androidInfo).version.sdkInt;

  Future<WallpaperWifiAccessState> _stateOf(Iterable<PermissionStatus> statuses) async {
    var locationServicesEnabled = true;
    try {
      // Android redacts the connected name while location services are off, on
      // every release. The user has to turn the system switch on themselves.
      locationServicesEnabled = await Permission.location.serviceStatus == ServiceStatus.enabled;
    } catch (_) {
      // An unreadable service status must not block a request; the read itself
      // reports the failure when the name stays hidden.
    }
    return WallpaperWifiAccessState(
      access: wallpaperWifiAccessOfAll(statuses),
      locationServicesEnabled: locationServicesEnabled,
    );
  }

  @override
  Future<WallpaperWifiAccessState> read() async {
    try {
      final sdkInt = await _androidSdk();
      final permissions = wallpaperWifiPermissionsForSdk(sdkInt);
      final statuses = await Future.wait(permissions.map((permission) => permission.status));
      return await _stateOf(statuses);
    } catch (_) {
      // An unreadable status is "not granted": the user can still request it.
      return const WallpaperWifiAccessState(access: WallpaperWifiAccess.denied);
    }
  }

  @override
  Future<WallpaperWifiAccessState> request() async {
    try {
      final sdkInt = await _androidSdk();
      final permissions = wallpaperWifiPermissionsForSdk(sdkInt);
      final statuses = await permissions.request();
      return await _stateOf(statuses.values);
    } catch (_) {
      return const WallpaperWifiAccessState(access: WallpaperWifiAccess.denied);
    }
  }

  @override
  Future<bool> openSettings() async {
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openLocationSettings() async {
    try {
      return await openWallpaperLocationSettings();
    } catch (_) {
      return false;
    }
  }
}

/// The process-wide gateway, matching the slice's other service singletons.
final wallpaperWifiAccess = PlatformWallpaperWifiAccessGateway();
