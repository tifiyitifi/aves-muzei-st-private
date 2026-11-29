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

  /// The nearby-Wi-Fi (13+) or location (12-) permission is missing.
  permission,

  /// Android 12 and older redact the name while location services are off.
  locationServicesOff,

  /// The network does not broadcast its name, or the platform still redacts it.
  hidden,
}

/// The permission and location-service facts behind one read.
@immutable
class WallpaperWifiAccessState extends Equatable {
  final WallpaperWifiAccess access;

  /// Whether this Android release reads the name through fine location.
  final bool needsLocation;

  /// Whether location services are on; only meaningful when [needsLocation].
  final bool locationServicesEnabled;

  const new({required this.access, this.needsLocation = false, this.locationServicesEnabled = true});

  /// Whether a granted permission is enough to read the name right now.
  bool get canReadName => access == WallpaperWifiAccess.granted && (!needsLocation || locationServicesEnabled);

  @override
  List<Object?> get props => [access, needsLocation, locationServicesEnabled];
}

/// The platform seam, so the editor's states are host-testable.
abstract interface class WallpaperWifiAccessGateway {
  /// Reads the current permission without asking.
  Future<WallpaperWifiAccessState> read();

  /// Asks for the permission, or returns at once when the platform will not ask.
  Future<WallpaperWifiAccessState> request();

  /// Opens this app's system settings page.
  Future<bool> openSettings();
}

/// Android 13 (API 33) replaced the location requirement with nearby Wi-Fi.
const int wallpaperWifiNearbyPermissionSdk = 33;

/// The permission that exposes the connected Wi-Fi name on [sdkInt].
Permission wallpaperWifiPermissionForSdk(int sdkInt) => sdkInt >= wallpaperWifiNearbyPermissionSdk ? Permission.nearbyWifiDevices : Permission.location;

/// Maps a platform status to what the editor can tell the user.
WallpaperWifiAccess wallpaperWifiAccessOf(PermissionStatus status) => switch (status) {
  PermissionStatus.granted || PermissionStatus.limited || PermissionStatus.provisional => WallpaperWifiAccess.granted,
  PermissionStatus.denied => WallpaperWifiAccess.denied,
  PermissionStatus.restricted || PermissionStatus.permanentlyDenied => WallpaperWifiAccess.permanentlyDenied,
};

/// Classifies a failed read, or null when [name] is usable.
WallpaperWifiReadFailure? classifyWallpaperWifiReadFailure({
  required bool onWifi,
  required WallpaperWifiAccessState state,
  required String? name,
}) {
  if (name != null && name.isNotEmpty) return null;
  if (!onWifi) return WallpaperWifiReadFailure.notOnWifi;
  if (state.access != WallpaperWifiAccess.granted) return WallpaperWifiReadFailure.permission;
  if (state.needsLocation && !state.locationServicesEnabled) return WallpaperWifiReadFailure.locationServicesOff;
  return WallpaperWifiReadFailure.hidden;
}

/// Production gateway built on the app's existing permission and device plugins.
class PlatformWallpaperWifiAccessGateway implements WallpaperWifiAccessGateway {
  int? _sdkInt;

  new();

  Future<int> _androidSdk() async => _sdkInt ??= (await DeviceInfoPlugin().androidInfo).version.sdkInt;

  Future<WallpaperWifiAccessState> _stateOf({required int sdkInt, required PermissionStatus status}) async {
    final needsLocation = sdkInt < wallpaperWifiNearbyPermissionSdk;
    var locationServicesEnabled = true;
    if (needsLocation) {
      // The name is redacted without location services even when the permission
      // is granted, and the user has to turn the system switch on themselves.
      final service = await Permission.location.serviceStatus;
      locationServicesEnabled = service == ServiceStatus.enabled;
    }
    return WallpaperWifiAccessState(
      access: wallpaperWifiAccessOf(status),
      needsLocation: needsLocation,
      locationServicesEnabled: locationServicesEnabled,
    );
  }

  @override
  Future<WallpaperWifiAccessState> read() async {
    try {
      final sdkInt = await _androidSdk();
      final permission = wallpaperWifiPermissionForSdk(sdkInt);
      return await _stateOf(sdkInt: sdkInt, status: await permission.status);
    } catch (_) {
      // An unreadable status is "not granted": the user can still request it.
      return const WallpaperWifiAccessState(access: WallpaperWifiAccess.denied);
    }
  }

  @override
  Future<WallpaperWifiAccessState> request() async {
    try {
      final sdkInt = await _androidSdk();
      final permission = wallpaperWifiPermissionForSdk(sdkInt);
      return await _stateOf(sdkInt: sdkInt, status: await permission.request());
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
}

/// The process-wide gateway, matching the slice's other service singletons.
final wallpaperWifiAccess = PlatformWallpaperWifiAccessGateway();
