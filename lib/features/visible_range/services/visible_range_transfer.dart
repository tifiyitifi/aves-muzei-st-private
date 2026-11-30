import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/model/filters/filters.dart';

/// Portable JSON for the gallery's visibility groups.
///
/// The export carries the group definitions and the scope-wide outside pool,
/// not the current selection or a temporary session: those describe this
/// device's browsing state, and a restored file must not move the user into a
/// group they did not choose. Import appends with fresh ids so a repeated file
/// never overwrites what is already on the device.
class VisibleRangeTransfer {
  static const int schemaVersion = 1;

  final VisibleRangeStore store;

  new(this.store);

  Future<Map<String, Object?>> export() async {
    final groups = await store.loadGroups(VisibleRangeScope.gallery);
    final outside = await store.loadOutside(VisibleRangeScope.gallery);
    final presets = await store.loadPresets();
    return {
      'schema': schemaVersion,
      'groups': [
        for (final group in groups)
          if (group.id != VisibleRange.galleryRangeId && !group.isTemporary) _rangeJson(group),
      ],
      if (outside != null) 'outside': _rangeJson(outside),
      'presets': [
        for (final preset in presets)
          if (!preset.builtin)
            {
              'name': preset.name,
              'description': preset.description,
              'filters': [for (final filter in preset.filters) filter.toJsonMap()],
              'position': preset.position,
            },
      ],
    };
  }

  /// Appends the exported groups and presets; returns the number of groups.
  Future<int> import(Object? json) async {
    if (json is! Map) throw const FormatException('visibility ranges: not an object');
    final map = json.cast<String, Object?>();
    final schema = map['schema'];
    if (schema != schemaVersion) {
      throw FormatException('visibility ranges: unsupported schema $schema');
    }

    final stamp = DateTime.now().millisecondsSinceEpoch;
    final nonce = DateTime.now().microsecondsSinceEpoch;
    var sequence = 0;
    final existing = await store.loadGroups(VisibleRangeScope.gallery);
    var position = existing.fold<int>(-1, (max, group) => group.position > max ? group.position : max) + 1;

    final rawGroups = map['groups'];
    final imported = <VisibleRange>[];
    if (rawGroups is List) {
      for (final raw in rawGroups) {
        if (raw is! Map) continue;
        final body = raw.cast<String, Object?>();
        final id = 'group.$nonce.${sequence++}';
        imported.add(
          VisibleRange(
            id: id,
            scope: VisibleRangeScope.gallery,
            ownerId: id,
            name: _string(body['name']),
            position: position++,
            rules: _rules(body['rules'], id, nonce, sequence),
            order: VisibleRangeOrder.parse(_stringOrNull(body['order'])),
            enabled: body['enabled'] is bool ? body['enabled'] as bool : true,
            createdAt: stamp,
            updatedAt: stamp,
          ),
        );
      }
    }

    for (final group in imported) {
      await store.saveRange(group);
    }
    await _importOutside(map['outside'], stamp, nonce, sequence);

    final rawPresets = map['presets'];
    if (rawPresets is List) {
      final presets = await store.loadPresets();
      var presetPosition = presets.fold<int>(-1, (max, preset) => preset.position > max ? preset.position : max) + 1;
      for (final raw in rawPresets) {
        if (raw is! Map) continue;
        final body = raw.cast<String, Object?>();
        await store.savePreset(
          VisibleRangePreset(
            id: 'preset.$nonce.${sequence++}',
            name: _string(body['name']),
            description: _string(body['description']),
            filters: _filters(body['filters']),
            position: presetPosition++,
          ),
        );
      }
    }

    return imported.length;
  }

  /// Appends the imported outside rules to the existing pool.
  ///
  /// The outside pool is a singleton, so replacing it would silently remove the
  /// user's own cross-group restrictions. Appending keeps both sets and leaves
  /// the existing rule ids (and their write-back targets) alone.
  Future<void> _importOutside(Object? raw, int stamp, int nonce, int sequence) async {
    if (raw is! Map) return;
    final body = raw.cast<String, Object?>();
    final current = await store.loadOutside(VisibleRangeScope.gallery) ?? VisibleRange.emptyOutside(now: stamp);
    final rules = await store.loadRules(current.id);
    var position = rules.fold<int>(-1, (max, rule) => rule.position > max ? rule.position : max) + 1;
    final imported = _rules(body['rules'], current.id, nonce, sequence, startPosition: position);
    if (imported.isEmpty) return;
    await store.saveRange(
      current.copyWith(rules: [...rules, ...imported], updatedAt: stamp),
    );
  }

  List<VisibleRangeRule> _rules(Object? raw, String rangeId, int nonce, int sequence, {int startPosition = 0}) {
    if (raw is! List) return const [];
    final rules = <VisibleRangeRule>[];
    var position = startPosition;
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
    'id': range.id,
    'name': range.name,
    'order': range.order.name,
    'position': range.position,
    'enabled': range.enabled,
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

  static String _string(Object? value) => value is String ? value : '';

  static String? _stringOrNull(Object? value) => value is String ? value : null;
}
