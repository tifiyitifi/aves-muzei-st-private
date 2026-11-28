import 'package:aves/features/logging/log.dart';
import 'package:aves/features/visible_range/model/range_shortcut.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/services/common/channel.dart';
import 'package:aves/services/common/services.dart';
import 'package:flutter/services.dart';

const AreaKeyLog _log = AreaKeyLog(visibleRangeLogKey);

/// Whether the platform can pin and later update range shortcuts.
class RangeShortcutCapability {
  /// Android 8+, where pinned shortcuts can be read back and updated.
  final bool sdkOk;

  /// The launcher accepts a pin request.
  final bool launcherSupportsPin;

  const new({this.sdkOk = false, this.launcherSupportsPin = false});

  bool get available => sdkOk && launcherSupportsPin;

  static RangeShortcutCapability fromPlatformMap(Map<String, Object?>? raw) {
    return RangeShortcutCapability(
      sdkOk: raw?['sdkOk'] == true,
      launcherSupportsPin: raw?['launcherSupportsPin'] == true,
    );
  }
}

/// One already-pinned range shortcut as the platform reports it.
class PinnedRangeShortcut {
  final String id;
  final String label;
  final RangeShortcutSpec spec;

  const new({required this.id, required this.label, required this.spec});

  /// Parses one platform row, skipping an entry whose payload is unreadable.
  static PinnedRangeShortcut? fromPlatformMap(Object? raw) {
    if (raw is! Map) return null;
    final map = raw.cast<String, Object?>();
    final id = map['id'];
    final rawSpec = map['spec'];
    final spec = RangeShortcutSpec.fromJsonString(rawSpec is String ? rawSpec : null);
    if (id is! String || id.isEmpty || spec == null) return null;
    return PinnedRangeShortcut(
      id: id,
      label: map['label'] is String ? map['label'] as String : '',
      spec: spec,
    );
  }
}

/// Pins, updates and lists home-screen shortcuts that carry a range.
///
/// The platform part is deliberately thin: the pinned intent payload stays a
/// Dart-owned JSON string, so the feature can add a field without a native
/// change and the native side only matches and stores it.
abstract class RangeShortcutService {
  Future<RangeShortcutCapability> capability();

  Future<List<PinnedRangeShortcut>> list();

  /// Pins [spec] as a new shortcut or updates the one already pinned for its
  /// group. A null [iconBytes] keeps the existing icon on an update.
  Future<bool> pin({required RangeShortcutSpec spec, required String label, Uint8List? iconBytes});
}

class PlatformRangeShortcutService implements RangeShortcutService {
  static const _platform = AvesMethodChannel('deckers.thibault/aves/range_shortcut');

  @override
  Future<RangeShortcutCapability> capability() async {
    try {
      final raw = await _platform.invokeMapMethod<String, Object?>('capability');
      return RangeShortcutCapability.fromPlatformMap(raw);
    } on MissingPluginException {
      // The host and the desktop builds have no channel: the action is hidden
      // there, so an unavailable answer is the expected one.
      return const RangeShortcutCapability();
    } on PlatformException catch (error, stack) {
      _log.w('failed to probe range shortcut capability', error, stack);
      return const RangeShortcutCapability();
    }
  }

  @override
  Future<List<PinnedRangeShortcut>> list() async {
    try {
      final raw = await _platform.invokeListMethod<Object?>('list');
      if (raw == null) return const [];
      return [for (final item in raw) PinnedRangeShortcut.fromPlatformMap(item)].nonNulls.toList();
    } on MissingPluginException {
      return const [];
    } on PlatformException catch (error, stack) {
      _log.w('failed to list range shortcuts', error, stack);
      return const [];
    }
  }

  @override
  Future<bool> pin({required RangeShortcutSpec spec, required String label, Uint8List? iconBytes}) async {
    try {
      final result = await _platform.invokeMethod<bool>('pin', <String, Object?>{
        'id': spec.shortcutId,
        'label': label,
        'spec': spec.toJsonString(),
        'iconBytes': iconBytes,
      });
      return result == true;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (error, stack) {
      _log.w('failed to pin range shortcut group=${spec.groupId}', error, stack);
      return false;
    }
  }
}

RangeShortcutService get rangeShortcutService => getIt<RangeShortcutService>();
