import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_artwork_open_target.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_gestures.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_nav_mode.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_notification_actions.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_pad_config.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_transition.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_effects.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/features/wallpaper_auto_advance/model/wallpaper_advance_interval.dart';

/// Portable JSON for the grouped wallpaper's groups and settings.
///
/// Device-local state is deliberately absent: whether this install has ever
/// been the system wallpaper, the launcher capability warning, the pad's stored
/// position, the defaults marker and the frame cache are facts about this
/// device, not preferences a backup should carry. Import appends groups with
/// fresh ids and never makes an imported group current.
class GroupedWallpaperTransfer {
  static const int schemaVersion = 1;

  final WallpaperGroupStore store;
  final VisibleRangeStore ranges;

  new(this.store) : ranges = VisibleRangeStore(store.db);

  Future<Map<String, Object?>> export() async {
    final groups = await store.loadGroups();
    final groupMaps = <Map<String, Object?>>[];
    for (final group in groups) {
      groupMaps.add(await _groupJson(group));
    }
    return {
      'schema': schemaVersion,
      'groups': groupMaps,
      'settings': await _settingsJson(),
    };
  }

  /// Appends the exported groups and applies the portable settings; returns the
  /// number of groups.
  Future<int> import(Object? json) async {
    if (json is! Map) throw const FormatException('wallpaper groups: not an object');
    final map = json.cast<String, Object?>();
    final schema = map['schema'];
    if (schema != schemaVersion) {
      throw FormatException('wallpaper groups: unsupported schema $schema');
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final nonce = DateTime.now().microsecondsSinceEpoch;
    var sequence = 0;
    final existing = await store.loadGroups();
    var position = existing.length;

    var imported = 0;
    final rawGroups = map['groups'];
    if (rawGroups is List) {
      for (final raw in rawGroups) {
        if (raw is! Map) continue;
        final body = raw.cast<String, Object?>();
        final id = 'group.$nonce.${sequence++}';
        final separateLockRange = body['separateLockRange'] is bool ? body['separateLockRange'] as bool : false;
        final group = WallpaperGroup(
          id: id,
          name: _string(body['name']),
          description: _string(body['description']),
          enabled: body['enabled'] is bool ? body['enabled'] as bool : true,
          current: false,
          createdAt: stamp,
          updatedAt: stamp,
          effects: WallpaperEffectsConfig.fromJsonMap(_map(body['effects'])),
          interval: WallpaperAdvanceInterval.fromSeconds(body['interval']),
          ordering: GroupedWallpaperOrdering.tryParse(body['ordering']),
          separateLockRange: separateLockRange,
          lockRangeSeeded: separateLockRange || (body['lockRangeSeeded'] is bool && body['lockRangeSeeded'] as bool),
        );
        await store.insertGroup(group, position: position++);
        final range = _range(body['range'], id, stamp, nonce, sequence);
        if (range != null) await ranges.saveRange(range);
        imported++;
      }
    }

    await _importSettings(map['settings']);
    return imported;
  }

  Future<Map<String, Object?>> _groupJson(WallpaperGroup group) async {
    final pool = await ranges.loadRange(scope: VisibleRangeScope.wallpaper, ownerId: group.id);
    return {
      'name': group.name,
      'description': group.description,
      'enabled': group.enabled,
      'effects': group.effects.toJsonMap(),
      'interval': group.interval.seconds,
      'ordering': group.ordering.name,
      'separateLockRange': group.separateLockRange,
      'lockRangeSeeded': group.lockRangeSeeded,
      if (pool != null) 'range': _rangeJson(pool),
    };
  }

  Future<Map<String, Object?>> _settingsJson() async {
    final settings = <String, Object?>{
      'notification': await store.readNotification(),
      'notificationActions': (await store.readNotificationActions()).name,
      'scrollEffect': await store.readScrollEffect(),
      'historyLimit': await store.readHistoryLimit(),
      'historyClearSkipConfirm': await store.readHistoryClearSkipConfirm(),
      'gestures': (await store.readGestures()).toJsonMap(),
      'navMode': (await store.readNavMode()).name,
      'transition': (await store.readTransition()).name,
      'viewPadConfig': (await store.readViewPadConfig()).encode(),
      'viewArtworkOpenTarget': (await store.readViewArtworkOpenTarget()).name,
    };
    settings.removeWhere((key, value) => value == null);
    return settings;
  }

  Future<void> _importSettings(Object? raw) async {
    if (raw is! Map) return;
    final body = raw.cast<String, Object?>();
    if (body['notification'] is bool) {
      await store.writeNotification(body['notification'] as bool);
    }
    if (body['notificationActions'] is String) {
      await store.writeNotificationActions(GroupedWallpaperNotificationActions.tryParse(body['notificationActions']));
    }
    if (body['scrollEffect'] is bool) {
      await store.writeScrollEffect(body['scrollEffect'] as bool);
    }
    if (body['historyLimit'] is num) {
      await store.writeHistoryLimit((body['historyLimit'] as num).toInt());
    }
    if (body['historyClearSkipConfirm'] is bool) {
      await store.writeHistoryClearSkipConfirm(body['historyClearSkipConfirm'] as bool);
    }
    if (body['gestures'] is Map) {
      await store.writeGestures(GroupedWallpaperGestures.fromJsonMap(_map(body['gestures'])));
    }
    if (body['navMode'] is String) {
      await store.writeNavMode(groupedWallpaperNavModeFrom(body['navMode'] as String));
    }
    if (body['transition'] is String) {
      await store.writeTransition(GroupedWallpaperTransition.tryParse(body['transition']));
    }
    if (body['viewPadConfig'] is String) {
      final config = GroupedWallpaperPadConfig.tryParse(body['viewPadConfig'] as String);
      if (config != null) await store.writeViewPadConfig(config);
    }
    if (body['viewArtworkOpenTarget'] is String) {
      await store.writeViewArtworkOpenTarget(GroupedWallpaperArtworkOpenTarget.tryParse(body['viewArtworkOpenTarget']));
    }
  }

  VisibleRange? _range(Object? raw, String groupId, int stamp, int nonce, int sequence) {
    if (raw is! Map) return null;
    final body = raw.cast<String, Object?>();
    final id = wallpaperGroupRangeId(groupId);
    return VisibleRange(
      id: id,
      scope: VisibleRangeScope.wallpaper,
      ownerId: groupId,
      name: '',
      rules: _rules(body['rules'], id, nonce, sequence),
      order: VisibleRangeOrder.parse(_stringOrNull(body['order'])),
      createdAt: stamp,
      updatedAt: stamp,
    );
  }

  List<VisibleRangeRule> _rules(Object? raw, String rangeId, int nonce, int sequence) {
    if (raw is! List) return const [];
    final rules = <VisibleRangeRule>[];
    var position = 0;
    for (final item in raw) {
      if (item is! Map) continue;
      final body = item.cast<String, Object?>();
      final filters = _filters(body['filters']);
      if (filters.isEmpty) continue;
      rules.add(
        VisibleRangeRule(
          id: '$rangeId.rule.$nonce.${sequence++}',
          rangeId: rangeId,
          kind: VisibleRangeRuleKind.parse(_stringOrNull(body['kind'])),
          position: position++,
          label: _string(body['label']),
          description: _string(body['description']),
          filters: filters,
          active: body['active'] is bool ? body['active'] as bool : true,
          surfaces: body['surfaces'] is num ? (body['surfaces'] as num).toInt() : 0,
        ),
      );
    }
    return rules;
  }

  static Set<CollectionFilter> _filters(Object? raw) {
    if (raw is! List) return const {};
    final filters = <CollectionFilter>{};
    for (final item in raw) {
      final filter = CollectionFilter.fromJson(item);
      if (filter != null) filters.add(filter);
    }
    return filters;
  }

  static Map<String, Object?> _rangeJson(VisibleRange range) => {
    'order': range.order.name,
    'rules': [
      for (final rule in range.rules)
        {
          'kind': rule.kind.name,
          'position': rule.position,
          'label': rule.label,
          'description': rule.description,
          'filters': [for (final filter in rule.filters) filter.toJsonMap()],
          'active': rule.active,
          'surfaces': rule.surfaces,
        },
    ],
  };

  static Map<String, Object?> _map(Object? value) => value is Map ? value.map((key, value) => MapEntry(key.toString(), value)) : const {};

  static String _string(Object? value) => value is String ? value : '';

  static String? _stringOrNull(Object? value) => value is String ? value : null;
}
