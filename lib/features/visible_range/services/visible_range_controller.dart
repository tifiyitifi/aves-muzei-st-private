import 'dart:async';
import 'dart:math';

import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/logging/log.dart';
import 'package:aves/features/visible_range/data/default_presets.dart';
import 'package:aves/features/visible_range/log.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/entry_set_filter.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/model/visible_range_candidate.dart';
import 'package:aves/features/visible_range/model/visible_range_pin.dart';
import 'package:aves/features/visible_range/model/visible_range_pin_split.dart';
import 'package:aves/features/visible_range/model/visible_range_usage.dart';
import 'package:aves/features/visible_range/model/visible_range_write_back.dart';
import 'package:aves/features/visible_range/services/visible_range_target_source.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

const AreaKeyLog _log = AreaKeyLog(visibleRangeLogKey);

/// How the "current visible range" is presented.
enum VisibleRangeActiveStyle {
  /// Default: the active conditions repeat as a grid section, sharing the
  /// layout, tile size and pinch zoom of the three candidate groups.
  section,
  compactChips,
  tiles;

  static VisibleRangeActiveStyle parse(String? value) {
    for (final style in values) {
      if (style.name == value) return style;
    }
    return section;
  }
}

/// The single source of truth for visibility groups.
///
/// It is a `ChangeNotifier` rather than a provider-held notifier because the
/// current range is consulted from synchronous, non-widget seams (the collection
/// source and the paged engine router). Widgets subscribe through
/// `context.watch`/`AnimatedBuilder`, and the collection surfaces refresh on
/// [notifyListeners] instead of polling.
///
/// The gallery owns N mutually exclusive groups plus one scope-wide outside pool;
/// the wallpaper groups own one pool each and are reached through [targetSource].
/// A gallery lock freezes the whole gallery configuration, not one group: the
/// current group cannot change and no condition, group or outside rule can be
/// written until the PIN unlocks it.
class VisibleRangeController extends ChangeNotifier {
  /// Optional injected database, used by tests (which never register the
  /// app-wide [AppDatabaseProvider]).
  final AppDatabase? injectedDatabase;

  /// Loads the bundled preset definitions. Injectable so tests need no asset
  /// bundle.
  final Future<List<VisibleRangePresetDefinition>> Function() presetLoader;

  /// Wall clock used by expiry, injectable so a test can move time without
  /// waiting for a real timer.
  final int Function() clock;

  /// Whether [presetLoader] is the bundled asset loader. Only the bundled
  /// defaults need the device's standard directories, so only they wait for
  /// storage volumes to be ready.
  final bool _usesBundledDefaults;

  new({this.injectedDatabase, Future<List<VisibleRangePresetDefinition>> Function()? presetLoader, int Function()? clock})
    : _usesBundledDefaults = presetLoader == null,
      presetLoader = presetLoader ?? _loadBundledPresets,
      clock = clock ?? _defaultClock;

  static Future<List<VisibleRangePresetDefinition>> _loadBundledPresets() => loadVisibleRangePresetDefinitions();

  static int _defaultClock() => DateTime.now().millisecondsSinceEpoch;

  VisibleRangeStore? _store;
  List<VisibleRange> _galleryGroups = const [];
  String _currentGalleryGroupId = VisibleRange.galleryRangeId;
  VisibleRange _galleryOutside = VisibleRange.emptyOutside();
  List<VisibleRangePreset> _presets = const [];
  VisibleRangeLockPreset _lastLockPreset = VisibleRangeLockPreset.readOnly;
  VisibleRangeActiveStyle _activeStyle = VisibleRangeActiveStyle.section;
  VisibleRangeInjectionMode _pinInjectionMode = VisibleRangeInjectionMode.auto;
  bool _pinInjectionRemembered = false;
  Future<void>? _initFuture;
  bool _initialized = false;
  int _idCounter = 0;
  Timer? _expiryTimer;

  bool get initialized => _initialized;

  /// The group browsing uses.
  ///
  /// An expired group falls back to the group the session returns to even
  /// before the cleanup write lands: a late timer must never keep restricting
  /// browsing (or keep a PIN lock) past its end.
  VisibleRange get gallery {
    final current = _galleryGroups.firstWhereOrNull((group) => group.id == _currentGalleryGroupId);
    if (current == null || !current.enabled) return _zeroGroup;
    if (!current.isExpired(_now)) return current;
    final returnId = _resolveReturnGroupId(current);
    final target = _galleryGroups.firstWhereOrNull((group) => group.id == returnId && group.enabled);
    return target ?? _zeroGroup;
  }

  VisibleRange get _zeroGroup => _galleryGroups.firstWhereOrNull((group) => isGroupZero(group.id)) ?? VisibleRange.emptyGallery(now: _now);

  /// Every gallery group, in display order.
  List<VisibleRange> get galleryGroups => _galleryGroups;

  String get currentGalleryGroupId => gallery.id;

  /// The scope-wide pool shared by every gallery group.
  VisibleRange get outside => _galleryOutside;

  /// The gallery group at [id], or null when it is unknown.
  VisibleRange? galleryGroupById(String id) => _galleryGroups.firstWhereOrNull((group) => group.id == id);

  /// The permanent collections whose membership is one explicit entry set.
  ///
  /// Locked collections stay listed: the picker shows them disabled instead of
  /// pretending they do not exist.
  List<VisibleRange> get entrySetCollections => [
    for (final group in _galleryGroups)
      if (group.entrySetFilter != null && !group.isTemporary && group.enabled) group,
  ];

  /// The 1-based number shown on a group badge.
  ///
  /// Group 0 is the 「Unrestricted」 sentinel: it is listed but never numbered as
  /// a data group, so the first real group is 1, matching the wallpaper page's
  /// group 0 = "no group".
  int galleryGroupNumber(String id) {
    if (isGroupZero(id)) return 0;
    final dataGroups = _galleryGroups.where((group) => !isGroupZero(group.id)).toList();
    return dataGroups.indexWhere((group) => group.id == id) + 1;
  }

  /// Whether [id] is the gallery's unrestricted sentinel group.
  ///
  /// Group 0 holds no conditions: it is the state browsing starts in, not a
  /// container. Every condition write refuses it, and no save target lists it.
  bool isGroupZero(String id) => id == VisibleRange.galleryRangeId;

  /// Whether the current group accepts condition edits.
  bool get canEditCurrentGroup => canEdit && !isGroupZero(gallery.id);

  /// Whether [id] accepts condition edits.
  bool canEditGroup(String id) => canEdit && !isGroupZero(id);

  /// The legacy template catalog. Groups are the editable form now; the rows are
  /// kept one release so a rollback can still read them.
  List<VisibleRangePreset> get presets => _presets;

  /// The filter resolved from the current group plus the outside pool.
  CollectionFilter? get galleryFilter => gallery.resolve(outside: _galleryOutside);

  /// Whether the current gallery browsing is restricted.
  bool get galleryRestricted => gallery.isRestricted(outside: _galleryOutside);

  /// Whether the gallery visibility configuration is frozen.
  bool get locked => gallery.locked;

  /// Whether the current range accepts mutations from this page.
  bool get canEdit => !gallery.locked;

  /// Permissions preset the quick lock reuses.
  VisibleRangeLockPreset get lastLockPreset => _lastLockPreset;

  VisibleRangeActiveStyle get activeStyle => _activeStyle;

  VisibleRangeInjectionMode get pinInjectionMode => _pinInjectionMode;

  bool get pinInjectionRemembered => _pinInjectionRemembered;

  Future<void> setActiveStyle(VisibleRangeActiveStyle style) async {
    if (_activeStyle == style) return;
    _activeStyle = style;
    await _requireStore().writeState(VisibleRangeStore.keyActiveStyle, style.name);
    notifyListeners();
  }

  Future<void> setPinInjection({required VisibleRangeInjectionMode mode, required bool remembered}) async {
    // Clearing the remember option is a write too: store the default mode so a
    // later open really starts from automatic instead of silently restoring an
    // old choice behind an unchecked switch.
    final storedMode = remembered ? mode : VisibleRangeInjectionMode.auto;
    _pinInjectionMode = storedMode;
    _pinInjectionRemembered = remembered;
    final store = _requireStore();
    await store.writeState(VisibleRangeStore.keyPinInjectionMode, storedMode.name);
    await store.writeState(VisibleRangeStore.keyPinInjectionRemembered, remembered ? '1' : '0');
    notifyListeners();
  }

  Future<void> init() => _initFuture ??= _doInit();

  /// Re-reads the store after another writer (an import) changed it.
  ///
  /// The running controller keeps its seeded/expired state otherwise, so the
  /// import would only appear after a restart.
  Future<void> reload() async {
    _initFuture = null;
    await init();
  }

  Future<void> _doInit() async {
    final db = injectedDatabase ?? await getIt<AppDatabaseProvider>().open();
    final store = VisibleRangeStore(db);
    _store = store;
    try {
      await _seedDefaults(store);
    } catch (error, stack) {
      // A failed default seed must not hide an already saved range: keep the
      // stored set, skip the version marker and retry on the next start.
      _log.e('failed to seed visible range defaults, keeping the stored set', error, stack);
    }
    try {
      _presets = await store.loadPresets();
      _galleryGroups = await store.loadGroups(VisibleRangeScope.gallery);
      _galleryOutside = await store.loadOutside(VisibleRangeScope.gallery) ?? VisibleRange.emptyOutside(now: _now);
      if (_galleryGroups.isEmpty) {
        final empty = VisibleRange.emptyGallery(now: _now);
        await store.saveRange(empty);
        _galleryGroups = [empty];
      }
      _galleryGroups = await _normalizeGroups(store, _galleryGroups);
      final storedCurrent = await store.readState(VisibleRangeStore.keyCurrentGalleryGroupId);
      final storedGroup = _galleryGroups.firstWhereOrNull((group) => group.id == storedCurrent);
      _currentGalleryGroupId = storedGroup != null && storedGroup.enabled ? storedCurrent! : VisibleRange.galleryRangeId;
      await _expireStaleGroups(store: store);
      final currentGroup = _galleryGroups.firstWhereOrNull((group) => group.id == _currentGalleryGroupId);
      if (currentGroup == null || !currentGroup.enabled) {
        _currentGalleryGroupId = VisibleRange.galleryRangeId;
      }
      if (storedCurrent != _currentGalleryGroupId) {
        await store.writeState(VisibleRangeStore.keyCurrentGalleryGroupId, _currentGalleryGroupId);
      }
      final lastLockPreset = await store.readState(VisibleRangeStore.keyLastLockPreset);
      _lastLockPreset = VisibleRangeLockPreset.values.firstWhere((v) => v.name == lastLockPreset, orElse: () => VisibleRangeLockPreset.readOnly);
      _activeStyle = VisibleRangeActiveStyle.parse(await store.readState(VisibleRangeStore.keyActiveStyle));
      _pinInjectionMode = VisibleRangeInjectionMode.parse(await store.readState(VisibleRangeStore.keyPinInjectionMode));
      _pinInjectionRemembered = await store.readState(VisibleRangeStore.keyPinInjectionRemembered) == '1';
    } catch (error, stack) {
      // A broken range store must never hide the library: fall back to 「不限」.
      _log.e('failed to load visible ranges, falling back to unrestricted', error, stack);
      _galleryGroups = [VisibleRange.emptyGallery(now: _now)];
      _galleryOutside = VisibleRange.emptyOutside(now: _now);
    }
    _initialized = true;
    _rescheduleExpiry();
    notifyListeners();
  }

  /// Writes the bundled defaults for the current [VisibleRangeStore.defaultsVersion].
  ///
  /// Base definitions become built-in gallery groups (the old mutually exclusive
  /// scenario set); restriction/supplement definitions become inactive rules of
  /// the shared outside pool. Missing defaults are re-added, but a group is never
  /// pruned: deleting user work to follow a bundle change is worse than keeping a
  /// stale default the user can remove.
  Future<void> _seedDefaults(VisibleRangeStore store) async {
    var outside = await store.loadOutside(VisibleRangeScope.gallery);
    if (outside == null) {
      outside = VisibleRange.emptyOutside(now: _now);
      await store.saveRange(outside);
    }
    // A scope always has one group to browse. Fresh installs start on the
    // unrestricted default; the bundled scenarios are added beside it.
    if ((await store.loadGroups(VisibleRangeScope.gallery)).isEmpty) {
      await store.saveRange(VisibleRange.emptyGallery(now: _now));
    }

    final rawVersion = await store.readState(VisibleRangeStore.keyDefaultsVersion);
    // Installs seeded by the first release only have the boolean marker.
    final legacySeeded = await store.readState(VisibleRangeStore.keySeeded) == '1';
    final seededVersion = int.tryParse(rawVersion ?? '') ?? (legacySeeded ? 1 : 0);
    if (seededVersion >= VisibleRangeStore.defaultsVersion) return;

    if (_usesBundledDefaults) {
      try {
        await _ensureStandardPaths();
      } catch (error, stack) {
        // Without the device's standard directories the camera/pictures defaults
        // would be wrong. Leave the old set in place and retry next start.
        _log.e('failed to resolve standard paths, keeping existing defaults', error, stack);
        return;
      }
    }
    final definitions = await presetLoader();
    // An empty bundle must not burn the marker: the next start with a readable
    // asset still has to seed.
    if (definitions.isEmpty) return;

    final baseDefinitions = definitions.where((definition) => definition.kind == VisibleRangePresetKind.base).toList();
    final groups = await store.loadGroups(VisibleRangeScope.gallery);
    // The default group keeps position 0; the bundled scenarios follow it.
    var position = 1;
    for (final definition in baseDefinitions) {
      final id = visibleRangeBuiltinGroupId(definition.id);
      final existing = groups.firstWhereOrNull((group) => group.id == id);
      if (existing == null) {
        await store.saveRange(_builtinGroup(definition, id: id, position: position));
      } else {
        await store.saveRange(
          existing.copyWith(
            // A renamed group keeps its text; a bundled name follows the bundle.
            name: existing.name.isEmpty || existing.name.startsWith('@') ? '@${definition.nameKey}' : existing.name,
            position: position,
            updatedAt: _now,
          ),
        );
      }
      position++;
    }

    // The old global defaults now live in the outside pool, switched off until
    // the user turns them on.
    final outsideRules = [...outside.rules];
    final builtinIds = <String>{};
    final positions = <VisibleRangeRuleKind, int>{};
    for (final definition in definitions) {
      if (definition.kind == VisibleRangePresetKind.base) continue;
      final id = visibleRangeBuiltinRuleId(definition.id);
      builtinIds.add(id);
      final kind = definition.kind == VisibleRangePresetKind.restriction ? VisibleRangeRuleKind.restriction : VisibleRangeRuleKind.supplement;
      final rulePosition = positions[kind] ?? 0;
      positions[kind] = rulePosition + 1;
      final existingIndex = outsideRules.indexWhere((rule) => rule.id == id);
      if (existingIndex < 0) {
        outsideRules.add(
          VisibleRangeRule(
            id: id,
            rangeId: outside.id,
            kind: kind,
            position: rulePosition,
            // `@` marks an ARB key; the page localizes it and a user rename
            // simply replaces the label with plain text.
            label: '@${definition.nameKey}',
            filters: definition.filters,
            active: false,
          ),
        );
      } else {
        outsideRules[existingIndex] = outsideRules[existingIndex].copyWith(position: rulePosition);
      }
    }
    outsideRules.removeWhere((rule) => isVisibleRangeBuiltinRule(rule.id) && !builtinIds.contains(rule.id));
    await store.saveRange(outside.copyWith(rules: outsideRules, updatedAt: _now));

    if (await store.readState(VisibleRangeStore.keyCurrentGalleryGroupId) == null) {
      await store.writeState(VisibleRangeStore.keyCurrentGalleryGroupId, VisibleRange.galleryRangeId);
    }
    await store.writeState(VisibleRangeStore.keyDefaultsVersion, '${VisibleRangeStore.defaultsVersion}');
  }

  /// Materializes one base definition as a gallery group.
  ///
  /// A definition may declare several OR-ed sources (the two Camera album
  /// variants, the two Screenshots folders). Each source becomes its own rule so
  /// the group editor keeps them independently editable; a legacy definition
  /// with one filter set still becomes one source.
  VisibleRange _builtinGroup(VisibleRangePresetDefinition definition, {required String id, required int position}) {
    final sources = definition.effectiveSources;
    return VisibleRange.emptyGroup(
      scope: VisibleRangeScope.gallery,
      id: id,
      name: '@${definition.nameKey}',
      position: position,
      now: _now,
    ).copyWith(
      enabled: definition.enabled,
      rules: [
        for (var i = 0; i < sources.length; i++)
          VisibleRangeRule(
            id: _newId('rule'),
            rangeId: id,
            kind: VisibleRangeRuleKind.source,
            position: i,
            filters: sources[i],
          ),
      ],
    );
  }

  /// Makes the stored group list match the sentinel layout.
  ///
  /// Group 0 is always present, empty, enabled and first: it is 「Unrestricted」,
  /// not a container, so a pre-refactor base (or a dev build's own rules) must
  /// not linger there. The data groups keep their relative order and are
  /// renumbered from 1.
  Future<List<VisibleRange>> _normalizeGroups(VisibleRangeStore store, List<VisibleRange> groups) async {
    final existingZero = groups.firstWhereOrNull((group) => isGroupZero(group.id));
    var zero = existingZero ?? VisibleRange.emptyGallery(now: _now);
    if (existingZero == null) {
      await store.saveRange(zero);
    } else if (zero.rules.isNotEmpty || zero.position != 0 || !zero.enabled) {
      zero = zero.copyWith(rules: const [], position: 0, enabled: true);
      await store.saveRange(zero);
    }
    final dataGroups = groups.where((group) => !isGroupZero(group.id) && group.kind == VisibleRangeGroupKind.group).toList()
      ..sort((a, b) {
        final byPosition = a.position.compareTo(b.position);
        // A bundle bump can leave a removed group on a position a new default
        // also claims; creation order keeps the result deterministic.
        return byPosition != 0 ? byPosition : a.createdAt.compareTo(b.createdAt);
      });
    final result = <VisibleRange>[zero];
    for (final group in dataGroups) {
      final position = result.length;
      if (group.position != position) {
        final next = group.copyWith(position: position);
        await store.saveRange(next);
        result.add(next);
      } else {
        result.add(group);
      }
    }
    return result;
  }

  /// Whether the scope-wide outside pool currently narrows anything.
  bool get outsideRestricted => _galleryOutside.hasOwnRestriction;

  /// Persists a whole group as saved by the editor.
  ///
  /// The editor works on a draft, so this is the only write: the group and its
  /// rules are replaced together. A group switched or deleted meanwhile is
  /// refused instead of resurrected.
  Future<void> saveGalleryGroup(VisibleRange group) async {
    _ensureEditable();
    if (isGroupZero(group.id)) return;
    if (!_galleryGroups.any((candidate) => candidate.id == group.id)) return;
    await _saveRange(group.copyWith(updatedAt: _now));
    notifyListeners();
  }

  /// Makes the standard directories available before the asset is parsed.
  Future<void> _ensureStandardPaths() async {
    try {
      androidFileUtils.dcimPath;
      return;
    } catch (_) {
      // Not initialized yet.
    }
    if (androidFileUtils.storageVolumes.isEmpty) {
      final volumes = await storageService.getStorageVolumes();
      if (volumes.isEmpty) throw StateError('storage volumes are not ready');
    }
    await androidFileUtils.init();
  }

  // groups

  /// Adds a gallery group, optionally making it current.
  ///
  /// A group created by a pin keeps [makeCurrent] false: the confirmation only
  /// adds data, so the user's browsing choice must not change under it.
  Future<VisibleRange> addGalleryGroup({String name = '', Set<CollectionFilter> filters = const {}, bool makeCurrent = true}) async {
    _ensureEditable();
    final store = _requireStore();
    final id = _newId('group');
    final group =
        VisibleRange.emptyGroup(
          scope: VisibleRangeScope.gallery,
          id: id,
          name: name.trim(),
          position: _galleryGroups.length,
          now: _now,
        ).copyWith(
          rules: filters.isEmpty
              ? const []
              : [
                  VisibleRangeRule(
                    id: _newId('rule'),
                    rangeId: id,
                    kind: VisibleRangeRuleKind.source,
                    label: name.trim(),
                    filters: filters,
                  ),
                ],
        );
    await store.saveRange(group);
    _galleryGroups = [..._galleryGroups, group];
    if (makeCurrent) {
      _currentGalleryGroupId = id;
      await store.writeState(VisibleRangeStore.keyCurrentGalleryGroupId, id);
    }
    notifyListeners();
    return group;
  }

  Future<void> renameGalleryGroup(String id, {required String name}) async {
    _ensureEditable();
    if (isGroupZero(id)) return;
    final group = galleryGroupById(id);
    if (group == null) return;
    await _saveRange(group.copyWith(name: name.trim(), updatedAt: _now));
    notifyListeners();
  }

  /// Makes [id] the current group; browsing re-resolves on the notification.
  ///
  /// A disabled group is not a browsing choice: it is kept as data for the
  /// management page, so selecting it is refused instead of reviving it silently.
  Future<void> selectGalleryGroup(String id) async {
    _ensureEditable();
    final group = galleryGroupById(id);
    if (group == null || !group.enabled || id == _currentGalleryGroupId) return;
    _currentGalleryGroupId = id;
    await _requireStore().writeState(VisibleRangeStore.keyCurrentGalleryGroupId, id);
    notifyListeners();
  }

  /// Enables or disables [id] without losing its conditions.
  ///
  /// Disabling the current group returns browsing to 「Unrestricted」, so a
  /// hidden group can never keep restricting the library.
  Future<void> setGalleryGroupEnabled(String id, bool enabled) async {
    _ensureEditable();
    if (isGroupZero(id)) return;
    final group = galleryGroupById(id);
    if (group == null || group.enabled == enabled) return;
    await _saveRange(group.copyWith(enabled: enabled, updatedAt: _now));
    if (!enabled && _currentGalleryGroupId == id) {
      _currentGalleryGroupId = VisibleRange.galleryRangeId;
      await _requireStore().writeState(VisibleRangeStore.keyCurrentGalleryGroupId, _currentGalleryGroupId);
    }
    notifyListeners();
  }

  /// Copies [id] into a new group inserted after it.
  ///
  /// The copy keeps the source's conditions, order and enabled state, but never
  /// becomes current and never copies a temporary session, a lock or a range
  /// shortcut. Rule ids are fresh so the two groups never share a row. Returns
  /// null for group 0 or an unknown id.
  Future<VisibleRange?> duplicateGalleryGroup(String id, {required String name}) async {
    _ensureEditable();
    final source = galleryGroupById(id);
    if (source == null || isGroupZero(id)) return null;
    final store = _requireStore();
    final now = _now;
    final copyId = _newId('group');
    final copy = VisibleRange.emptyGroup(
      scope: VisibleRangeScope.gallery,
      id: copyId,
      name: name.trim().isEmpty ? source.name : name.trim(),
      position: source.position + 1,
      now: now,
    ).copyWith(
      enabled: source.enabled,
      order: source.order,
      rules: [
        for (final rule in source.rules)
          VisibleRangeRule(
            id: _newId('rule'),
            rangeId: copyId,
            kind: rule.kind,
            position: rule.position,
            label: rule.label,
            description: rule.description,
            filters: rule.filters,
            active: rule.active,
            surfaces: rule.surfaces,
          ),
      ],
    );
    final index = _galleryGroups.indexWhere((group) => group.id == id);
    final reordered = [..._galleryGroups]..insert(index + 1, copy);
    final saved = <VisibleRange>[];
    for (var i = 0; i < reordered.length; i++) {
      final group = reordered[i];
      final next = group.position == i ? group : group.copyWith(position: i);
      await store.saveRange(next);
      saved.add(next);
    }
    _galleryGroups = saved;
    notifyListeners();
    return saved.firstWhereOrNull((group) => group.id == copyId);
  }

  /// Deletes data groups, keeping group 0 and the current pointer valid.
  Future<bool> deleteGalleryGroups(Set<String> ids) async {
    _ensureEditable();
    final deletable = ids.where((id) => !isGroupZero(id)).toSet();
    if (deletable.isEmpty) return false;
    final remaining = _galleryGroups.where((group) => !deletable.contains(group.id)).toList();
    if (remaining.where((group) => !isGroupZero(group.id)).isEmpty) return false;
    final store = _requireStore();
    // Deleting the current temporary group is an explicit end of its session:
    // return where the session would have returned, not to the first group.
    final currentGroup = galleryGroupById(_currentGalleryGroupId);
    final returnId = currentGroup != null && currentGroup.isTemporary && deletable.contains(currentGroup.id) ? _resolveReturnGroupId(currentGroup) : null;
    for (final id in deletable) {
      await store.deleteRange(id);
    }
    _galleryGroups = remaining;
    for (var i = 0; i < remaining.length; i++) {
      if (remaining[i].position != i) {
        remaining[i] = remaining[i].copyWith(position: i);
        await store.saveRange(remaining[i]);
      }
    }
    if (!remaining.any((group) => group.id == _currentGalleryGroupId)) {
      final returnTarget = remaining.firstWhereOrNull((group) => group.id == returnId && group.enabled);
      _currentGalleryGroupId = returnTarget?.id ?? remaining.firstWhere((group) => group.enabled, orElse: () => remaining.first).id;
      await store.writeState(VisibleRangeStore.keyCurrentGalleryGroupId, _currentGalleryGroupId);
    }
    _rescheduleExpiry();
    notifyListeners();
    return true;
  }

  /// Moves a group by [delta] inside the display order, never across group 0.
  Future<void> moveGalleryGroup(String id, int delta) async {
    _ensureEditable();
    if (isGroupZero(id)) return;
    final index = _galleryGroups.indexWhere((group) => group.id == id);
    final target = index + delta;
    if (index < 0 || target < 1 || target >= _galleryGroups.length) return;
    final reordered = [..._galleryGroups];
    final moved = reordered.removeAt(index);
    reordered.insert(target, moved);
    _galleryGroups = reordered;
    for (var i = 0; i < reordered.length; i++) {
      await _saveRange(reordered[i].copyWith(position: i, updatedAt: _now));
    }
    notifyListeners();
  }

  // temporary visibility

  /// Creates a gallery group whose source is exactly [entryIds].
  ///
  /// A temporary group is made current and records where browsing returns when
  /// it ends. `lifetime == null` keeps it temporary without a clock, so the user
  /// ends it by hand. A persistent collection is the same group without the
  /// temporary flags.
  Future<VisibleRange> createEntrySetGroup({
    required Set<int> entryIds,
    bool temporary = true,
    Duration? lifetime,
    String name = '',
    bool lock = false,
  }) async {
    _ensureEditable();
    if (entryIds.isEmpty) throw ArgumentError.value(entryIds, 'entryIds', 'must not be empty');
    final store = _requireStore();
    final now = _now;
    final id = _newId('group');
    final lockSession = temporary && lock;
    final group = VisibleRange.emptyGroup(
      scope: VisibleRangeScope.gallery,
      id: id,
      name: name.trim(),
      position: _galleryGroups.length,
      now: now,
    ).copyWith(
      rules: [
        VisibleRangeRule(
          id: _newId('rule'),
          rangeId: id,
          kind: VisibleRangeRuleKind.source,
          filters: {EntrySetFilter(entryIds)},
        ),
      ],
      expiresAt: temporary && lifetime != null ? now + lifetime.inMilliseconds : null,
      transient: temporary,
      returnToGroupId: temporary ? _returnTargetForCurrent() : null,
      locked: lockSession,
    );
    await store.saveRange(group);
    _galleryGroups = [..._galleryGroups, group];
    _currentGalleryGroupId = id;
    await store.writeState(VisibleRangeStore.keyCurrentGalleryGroupId, id);
    _rescheduleExpiry();
    notifyListeners();
    return group;
  }

  // collection membership

  /// Adds [entryIds] to the collection at [groupId].
  ///
  /// Returns null when the group is not an editable collection, and a result
  /// with `changed == 0` when every id was already a member. Membership edits
  /// rewrite the one entry set in place: a second source rule would turn the
  /// collection into a union that cannot be subtracted from.
  Future<({VisibleRange group, int changed})?> addEntrySetMembers(String groupId, Set<int> entryIds) {
    return _editEntrySet(groupId, (ids) => {...ids, ...entryIds});
  }

  /// Removes [entryIds] from the collection at [groupId].
  ///
  /// An empty result is a valid empty collection; the user deletes the group to
  /// remove the container itself.
  Future<({VisibleRange group, int changed})?> removeEntrySetMembers(String groupId, Set<int> entryIds) {
    return _editEntrySet(groupId, (ids) => ids.difference(entryIds));
  }

  Future<({VisibleRange group, int changed})?> _editEntrySet(String groupId, Set<int> Function(Set<int> ids) edit) async {
    _ensureEditable();
    final group = galleryGroupById(groupId);
    final filter = group?.entrySetFilter;
    if (group == null || filter == null || group.isTemporary || group.locked) return null;
    final before = filter.ids.toSet();
    final after = edit(before);
    if (setEquals(after, before)) return (group: group, changed: 0);
    final changed = after.difference(before).length + before.difference(after).length;
    final updated = group.copyWith(
      rules: [group.rules.single.copyWith(filters: {EntrySetFilter(after)})],
      updatedAt: _now,
    );
    await _saveRange(updated);
    notifyListeners();
    return (group: updated, changed: changed);
  }

  /// Turns a temporary group into an ordinary collection and stops its clock.
  Future<void> keepTemporaryGroup(String id) async {
    _ensureEditable();
    final group = galleryGroupById(id);
    if (group == null || !group.isTemporary) return;
    // Keeping ends the session's lock: the collection is data now, not a mode
    // the user is being held in.
    await _saveRange(
      group.copyWith(
        clearExpiresAt: true,
        transient: false,
        clearReturnToGroupId: true,
        locked: false,
        updatedAt: _now,
      ),
    );
    _rescheduleExpiry();
    notifyListeners();
  }

  /// Ends a temporary group now: restore its return target, then delete a
  /// transient group or keep a user-created one as a permanent collection.
  Future<void> endTemporaryGroup(String id) async {
    _ensureEditable();
    final group = galleryGroupById(id);
    if (group == null || !group.isTemporary) return;
    await _endTemporaryGroup(group);
    notifyListeners();
  }

  /// Clears every expired temporary group.
  ///
  /// The timer calls this; tests can move the injected clock and call it
  /// directly. It is also the startup cleanup, so a process death cannot leave a
  /// temporary view active forever.
  Future<void> checkExpiry() async {
    if (!_initialized) return;
    final changed = await _expireStaleGroups(store: _requireStore());
    _rescheduleExpiry();
    if (changed) notifyListeners();
  }

  // conditions

  /// Adds a condition to [rangeId] (default: the current group).
  Future<VisibleRangeRule?> addRule({
    required VisibleRangeRuleKind kind,
    required Set<CollectionFilter> filters,
    String label = '',
    String? rangeId,
  }) async {
    _ensureEditable();
    if (filters.isEmpty) return null;
    final range = await _requireRange(rangeId ?? gallery.id);
    if (range == null || isGroupZero(range.id)) return null;
    if (range.isOutside && !kind.isOutsideAllowed) return null;
    final rule = VisibleRangeRule(
      id: _newId('rule'),
      rangeId: range.id,
      kind: kind,
      position: range.rulesOf(kind).length,
      label: label,
      filters: filters,
    );
    await _saveRange(range.copyWith(rules: [...range.rules, rule], updatedAt: _now));
    notifyListeners();
    return rule;
  }

  Future<void> updateRule(VisibleRangeRule rule) async {
    _ensureEditable();
    final range = await _requireRange(rule.rangeId);
    if (range == null || isGroupZero(range.id)) return;
    await _saveRange(range.copyWith(rules: [for (final candidate in range.rules) candidate.id == rule.id ? rule : candidate], updatedAt: _now));
    notifyListeners();
  }

  Future<void> toggleRule(String id) async {
    _ensureEditable();
    final range = await _rangeOfRule(id);
    if (range == null || isGroupZero(range.id)) return;
    await _saveRange(
      range.copyWith(
        rules: [for (final rule in range.rules) rule.id == id ? rule.copyWith(active: !rule.active) : rule],
        updatedAt: _now,
      ),
    );
    notifyListeners();
  }

  Future<void> deleteRules(Set<String> ids) async {
    _ensureEditable();
    if (ids.isEmpty) return;
    for (final range in [..._galleryGroups, _galleryOutside]) {
      if (isGroupZero(range.id)) continue;
      if (!range.rules.any((rule) => ids.contains(rule.id))) continue;
      await _saveRange(range.copyWith(rules: range.rules.where((rule) => !ids.contains(rule.id)).toList(), updatedAt: _now));
    }
    notifyListeners();
  }

  /// Moves a condition to another role, appended after the rules already there.
  Future<void> moveRuleToKind(String rangeId, String ruleId, VisibleRangeRuleKind kind) async {
    _ensureEditable();
    final range = await _requireRange(rangeId);
    final rule = range?.ruleById(ruleId);
    if (range == null || rule == null || rule.kind == kind || isGroupZero(range.id)) return;
    if (range.isOutside && !kind.isOutsideAllowed) return;
    final moved = rule.copyWith(kind: kind, position: range.rulesOf(kind).length);
    await _saveRange(range.copyWith(rules: [for (final candidate in range.rules) candidate.id == ruleId ? moved : candidate], updatedAt: _now));
    notifyListeners();
  }

  Future<void> setOrder(VisibleRangeOrder order, {String? rangeId}) async {
    _ensureEditable();
    final range = await _requireRange(rangeId ?? gallery.id);
    if (range == null || isGroupZero(range.id)) return;
    await _saveRange(range.copyWith(order: order, updatedAt: _now));
    notifyListeners();
  }

  /// Replaces the current group's source conditions with [filters].
  Future<void> selectBase({required String presetId, required String name, required Set<CollectionFilter> filters}) => _replaceSources(gallery.id, filters, name);

  Future<void> clearBase() => _replaceSources(gallery.id, const {}, '');

  /// Clears the source conditions of [rangeId] (the current group by default).
  Future<void> clearSources([String? rangeId]) => _replaceSources(rangeId ?? gallery.id, const {}, '');

  /// Adds [filters] as one source condition of [rangeId].
  Future<void> addSource(String rangeId, Set<CollectionFilter> filters, {String label = ''}) async {
    _ensureEditable();
    final range = await _requireRange(rangeId);
    if (range == null || isGroupZero(range.id) || filters.isEmpty) return;
    final rule = VisibleRangeRule(
      id: _newId('rule'),
      rangeId: range.id,
      kind: VisibleRangeRuleKind.source,
      position: range.rulesOf(VisibleRangeRuleKind.source).length,
      label: label,
      filters: filters,
    );
    await _saveRange(range.copyWith(rules: [...range.rules, rule], updatedAt: _now));
    notifyListeners();
  }

  Future<void> _replaceSources(String rangeId, Set<CollectionFilter> filters, String label) async {
    _ensureEditable();
    final range = await _requireRange(rangeId);
    if (range == null || isGroupZero(range.id)) return;
    final kept = range.rules.where((rule) => rule.kind != VisibleRangeRuleKind.source).toList();
    final rules = filters.isEmpty
        ? kept
        : [
            ...kept,
            VisibleRangeRule(
              id: _newId('rule'),
              rangeId: range.id,
              kind: VisibleRangeRuleKind.source,
              label: label,
              filters: filters,
            ),
          ];
    await _saveRange(range.copyWith(rules: rules, updatedAt: _now));
    notifyListeners();
  }

  // defaults

  /// Re-adds the bundled groups and outside rules, skipping what is present.
  Future<({int added, int skipped})> reAddDefaultPresets() async {
    _ensureEditable();
    if (_usesBundledDefaults) {
      try {
        await _ensureStandardPaths();
      } catch (error, stack) {
        _log.e('failed to resolve standard paths, cannot re-add defaults', error, stack);
        return (added: 0, skipped: 0);
      }
    }
    final definitions = await presetLoader();
    var added = 0;
    var skipped = 0;
    final groups = _galleryGroups;
    for (final definition in definitions.where((definition) => definition.kind == VisibleRangePresetKind.base)) {
      final id = visibleRangeBuiltinGroupId(definition.id);
      if (groups.any((group) => group.id == id)) {
        skipped++;
        continue;
      }
      final group = _builtinGroup(definition, id: id, position: _galleryGroups.length);
      await _requireStore().saveRange(group);
      _galleryGroups = [..._galleryGroups, group];
      added++;
    }
    final outside = _galleryOutside;
    final rules = [...outside.rules];
    for (final definition in definitions.where((definition) => definition.kind != VisibleRangePresetKind.base)) {
      final id = visibleRangeBuiltinRuleId(definition.id);
      if (rules.any((rule) => rule.id == id)) {
        skipped++;
        continue;
      }
      final kind = definition.kind == VisibleRangePresetKind.restriction ? VisibleRangeRuleKind.restriction : VisibleRangeRuleKind.supplement;
      rules.add(
        VisibleRangeRule(
          id: id,
          rangeId: outside.id,
          kind: kind,
          position: rules.where((rule) => rule.kind == kind).length,
          label: '@${definition.nameKey}',
          filters: definition.filters,
          active: false,
        ),
      );
      added++;
    }
    if (added > 0) {
      await _saveRange(outside.copyWith(rules: rules, updatedAt: _now));
    }
    notifyListeners();
    return (added: added, skipped: skipped);
  }

  /// Group templates are groups now; the action creates one from the filters.
  Future<void> saveBasePreset({required String name, String description = '', required Set<CollectionFilter> filters}) => addGalleryGroup(name: name, filters: filters);

  Future<void> updateBasePreset(String id, {required String name, required String description}) => renameGalleryGroup(id, name: name);

  Future<void> deleteBasePreset(String id) => deleteGalleryGroups({id});

  // lock

  Future<void> lockWithPreset(VisibleRangeLockPreset preset) async {
    _lastLockPreset = preset;
    await _requireStore().writeState(VisibleRangeStore.keyLastLockPreset, preset.name);
    await lock(permissions: VisibleRangePermissions.of(preset));
  }

  Future<void> lock({required VisibleRangePermissions permissions}) async {
    final group = gallery;
    await _saveRange(group.copyWith(locked: true, permissions: permissions, updatedAt: _now));
    notifyListeners();
  }

  Future<void> unlock() async {
    final group = gallery;
    if (!group.locked) return;
    await _saveRange(group.copyWith(locked: false, updatedAt: _now));
    notifyListeners();
  }

  // targets

  /// Extra range surfaces (the wallpaper groups), set by the composition root.
  VisibleRangeTargetSource? targetSource;

  /// Every place the current filters can be saved to.
  ///
  /// Group 0 is not a target: it is 「Unrestricted」, so writing conditions into
  /// it would make the state it stands for impossible. The wallpaper group 0 is
  /// excluded by its own source for the same reason.
  Future<List<VisibleRangePinTarget>> loadPinTargets() async {
    final extra = targetSource == null ? const <VisibleRangePinTarget>[] : await targetSource!.loadPinTargets();
    final galleryLocked = gallery.locked;
    return [
      for (final group in _galleryGroups)
        if (!isGroupZero(group.id) && group.enabled)
          VisibleRangePinTarget(
            id: group.id,
            rangeId: group.id,
            kind: VisibleRangePinTargetKind.galleryGroup,
            number: galleryGroupNumber(group.id),
            name: group.name,
            locked: galleryLocked,
          ),
      for (final role in VisibleRangeRuleKind.outsideRoles)
        VisibleRangePinTarget(
          id: '${_galleryOutside.id}.${role.name}',
          rangeId: _galleryOutside.id,
          kind: VisibleRangePinTargetKind.outside,
          role: role,
          number: 0,
          locked: galleryLocked,
        ),
      ...extra,
    ];
  }

  /// Pins [request.filters] to every selected target and staged group.
  ///
  /// A staged group is created with its first conditions in the same request:
  /// there is no window where an empty group exists but the pin has not landed.
  Future<VisibleRangePinResult> pinFilters(VisibleRangePinRequest request) async {
    if (request.isEmpty) return const VisibleRangePinResult(pinned: 0, skipped: 0);
    final requested = request.targetIds;
    final targets = (await loadPinTargets()).where((target) => requested.contains(target.id) && !target.locked).toList();
    var skipped = requested.length - targets.length;
    var pinned = 0;
    var created = 0;
    for (final target in targets) {
      final range = await _loadRangeById(target.rangeId);
      if (range == null || isGroupZero(range.id)) {
        skipped++;
        continue;
      }
      await _saveRange(_pinToRange(range, target, request));
      pinned++;
    }
    for (final group in request.newGroups) {
      final createdTarget = switch (group.kind) {
        VisibleRangeNewGroupKind.gallery => await _pinNewGalleryGroup(group, request),
        VisibleRangeNewGroupKind.wallpaper => await _pinNewWallpaperGroup(group, request),
      };
      if (createdTarget == null) {
        skipped++;
        continue;
      }
      pinned++;
      created++;
    }
    notifyListeners();
    return VisibleRangePinResult(pinned: pinned, skipped: skipped, created: created);
  }

  /// Creates a gallery group whose only content is this pin, without switching
  /// browsing to it. Returns null when the gallery lock refuses the write.
  Future<VisibleRange?> _pinNewGalleryGroup(VisibleRangeNewGroup group, VisibleRangePinRequest request) async {
    if (!canEdit) return null;
    final store = _requireStore();
    final id = _newId('group');
    final empty = VisibleRange.emptyGroup(
      scope: VisibleRangeScope.gallery,
      id: id,
      name: group.name.trim(),
      position: _galleryGroups.length,
      now: _now,
    );
    final target = VisibleRangePinTarget(
      id: id,
      rangeId: id,
      kind: VisibleRangePinTargetKind.galleryGroup,
      number: _galleryGroups.length,
      name: group.name.trim(),
    );
    final created = _pinToRange(empty, target, request);
    await store.saveRange(created);
    _galleryGroups = [..._galleryGroups, created];
    return created;
  }

  /// Delegates a wallpaper group's creation and first pin to its owner.
  ///
  /// The pool is built here so the split and injection rules stay in one place;
  /// the owner allocates the real ids and commits the group and the pool together.
  Future<VisibleRangePinTarget?> _pinNewWallpaperGroup(VisibleRangeNewGroup group, VisibleRangePinRequest request) async {
    final source = targetSource;
    if (source == null) return null;
    final id = _newId('wallpaper.pending');
    final target = VisibleRangePinTarget(
      id: id,
      rangeId: id,
      kind: VisibleRangePinTargetKind.wallpaperGroup,
      number: 0,
      name: group.name.trim(),
    );
    final empty = VisibleRange(
      id: id,
      scope: VisibleRangeScope.wallpaper,
      ownerId: '',
      createdAt: _now,
      updatedAt: _now,
    );
    return source.createDataGroup(group, _pinToRange(empty, target, request));
  }

  /// Applies one pin request to a single range.
  ///
  /// New conditions follow [VisibleRangePinRequest.injection]: [auto] enables
  /// everything only when the target group has no conditions yet, so a second pin
  /// lands parked and the user turns it on deliberately. Re-pinning an existing
  /// condition keeps its state. The outside pool has no attributes: its two
  /// targets put every filter in their own role.
  VisibleRange _pinToRange(VisibleRange range, VisibleRangePinTarget target, VisibleRangePinRequest request) {
    final name = request.name.trim();
    final isWallpaper = range.scope == VisibleRangeScope.wallpaper;
    final existingRules = request.writeMode == VisibleRangePinWriteMode.replace ? <VisibleRangeRule>[] : [...range.rules];
    final enableNew = switch (request.injection) {
      VisibleRangeInjectionMode.enable => true,
      VisibleRangeInjectionMode.park => false,
      VisibleRangeInjectionMode.auto => target.isOutside || existingRules.every((rule) => rule.filters.isEmpty),
    };

    var rules = existingRules;
    void upsert(VisibleRangeRuleKind kind, Set<CollectionFilter> filters, {String label = ''}) {
      if (filters.isEmpty) return;
      final fingerprint = filterFingerprint(filters);
      final existing = rules.firstWhereOrNull((rule) => rule.kind == kind && filterFingerprint(rule.filters) == fingerprint);
      if (existing != null) {
        rules = [
          for (final rule in rules) rule.id == existing.id ? rule.copyWith(label: label.isEmpty ? rule.label : label, description: request.description) : rule,
        ];
        return;
      }
      rules = [
        ...rules,
        VisibleRangeRule(
          id: _newId('rule'),
          rangeId: range.id,
          kind: kind,
          position: rules.where((rule) => rule.kind == kind).length,
          label: label,
          description: request.description,
          filters: filters,
          // A wallpaper condition is enabled per surface; a parked one keeps 0
          // and stays listed in the pool.
          active: isWallpaper ? true : enableNew,
          surfaces: isWallpaper ? (enableNew ? 3 : 0) : 0,
        ),
      ];
    }

    if (target.isOutside) {
      final role = target.role ?? VisibleRangeRuleKind.restriction;
      for (final filter in request.filters) {
        upsert(role, {filter}, label: name);
      }
      return range.copyWith(rules: rules, updatedAt: _now);
    }

    // A whole-library image filter is 「All images」 on a wallpaper group: the
    // generic split would file it as an AND restriction, which narrows nothing.
    // It belongs in the base union, where the user explicitly adds it to the
    // groups that should use every image.
    final split = isWallpaper && request.filters.length == 1 && request.filters.first == MimeFilter.image ? VisibleRangePinSplit(sources: [request.filters]) : splitVisibleRangePin(request.filters, forcedRole: request.forcedRole);
    final oneRule = split.sources.length + split.restrictions.length + split.supplements.length == 1;
    for (final source in split.sources) {
      upsert(VisibleRangeRuleKind.source, source, label: oneRule ? name : '');
    }
    for (final filter in split.restrictions) {
      upsert(VisibleRangeRuleKind.restriction, {filter}, label: oneRule ? name : '');
    }
    for (final filter in split.supplements) {
      upsert(VisibleRangeRuleKind.supplement, {filter}, label: oneRule ? name : '');
    }
    return range.copyWith(rules: rules, updatedAt: _now);
  }

  // applied targets

  /// Remembers that [candidates] opened a media set, so the pin sheet can offer
  /// to write the current filters back to them later.
  Future<void> markAppliedTargets({required String rangeId, required Iterable<VisibleRangeCandidate> candidates}) async {
    final store = _requireStore();
    final now = _now;
    for (final candidate in candidates) {
      final rule = candidate.rule;
      final usage = rule != null ? VisibleRangeRuleUsage.forRule(ruleId: rule.id, rangeId: rangeId, kind: rule.kind, usedAt: now) : VisibleRangeRuleUsage.forBase(rangeId: rangeId, usedAt: now);
      await store.saveUsage(usage);
    }
  }

  /// Every remembered target, resolved for the write-back list.
  Future<List<VisibleRangeWriteBackTarget>> loadAppliedTargets() async {
    final store = _requireStore();
    final usages = await store.loadUsages();
    if (usages.isEmpty) return const [];
    final targets = await loadPinTargets();
    final owners = {for (final target in targets) target.rangeId: target};
    final ranges = <String, VisibleRange?>{};
    final result = <VisibleRangeWriteBackTarget>[];
    for (final usage in usages) {
      final range = ranges[usage.rangeId] ??= await _loadRangeById(usage.rangeId);
      if (range == null) continue;
      // A legacy base usage addresses the source the base migrated to.
      final rule = usage.isBase ? range.rulesOf(VisibleRangeRuleKind.source).firstOrNull : range.ruleById(usage.targetId);
      if (rule == null) continue;
      final owner = owners[range.id] ?? owners[usage.rangeId];
      result.add(
        VisibleRangeWriteBackTarget(
          usageId: usage.id,
          rangeId: usage.rangeId,
          targetId: usage.targetId,
          kind: usage.kind,
          isGallery: range.scope == VisibleRangeScope.gallery,
          number: owner?.number ?? 0,
          ownerName: owner?.name ?? '',
          label: rule.label,
          filters: rule.filters,
          locked: !_canWrite(range),
        ),
      );
    }
    return result;
  }

  /// Writes [filters] over the selected remembered targets.
  Future<VisibleRangeWriteBackResult> writeBackTargets({
    required Set<String> usageIds,
    required Set<CollectionFilter> filters,
    required String baseName,
  }) async {
    if (usageIds.isEmpty || filters.isEmpty) return const VisibleRangeWriteBackResult(written: 0, skipped: 0);
    final store = _requireStore();
    final usages = (await store.loadUsages()).where((usage) => usageIds.contains(usage.id)).toList();
    final byRange = groupBy(usages, (usage) => usage.rangeId);
    var written = 0;
    var skipped = 0;
    for (final entry in byRange.entries) {
      final range = await _loadRangeById(entry.key);
      if (range == null || !_canWrite(range)) {
        skipped += entry.value.length;
        continue;
      }
      var next = range;
      for (final usage in entry.value) {
        final rule = usage.isBase ? next.rulesOf(VisibleRangeRuleKind.source).firstOrNull : next.ruleById(usage.targetId);
        if (rule == null) {
          skipped++;
          continue;
        }
        next = next.copyWith(
          rules: [
            for (final candidate in next.rules)
              if (candidate.id == rule.id) candidate.copyWith(filters: filters, label: candidate.label.isEmpty ? baseName.trim() : candidate.label) else candidate,
          ],
        );
        written++;
      }
      if (next == range) continue;
      await _saveRange(next.copyWith(updatedAt: _now));
    }
    if (written > 0) notifyListeners();
    return VisibleRangeWriteBackResult(written: written, skipped: skipped);
  }

  // internals

  /// Ends one temporary group, bypassing the user lock on purpose.
  ///
  /// The lock freezes user actions, not the session's own end; otherwise a
  /// temporary view could never expire. A transient group is deleted; a
  /// user-created one keeps its filters and only loses the session fields.
  Future<void> _endTemporaryGroup(VisibleRange group, {VisibleRangeStore? store}) async {
    final targetStore = store ?? _requireStore();
    final isCurrent = group.id == _currentGalleryGroupId;
    final returnId = isCurrent ? _resolveReturnGroupId(group) : null;
    if (group.transient) {
      await targetStore.deleteRange(group.id);
      _galleryGroups = _galleryGroups.where((candidate) => candidate.id != group.id).toList();
      await _renumberGroups(targetStore);
    } else {
      final next = group.copyWith(
        clearExpiresAt: true,
        clearReturnToGroupId: true,
        locked: false,
        updatedAt: _now,
      );
      await targetStore.saveRange(next);
      _galleryGroups = [for (final candidate in _galleryGroups) candidate.id == group.id ? next : candidate];
    }
    if (isCurrent) {
      final returnTarget = _galleryGroups.firstWhereOrNull((candidate) => candidate.id == returnId && candidate.enabled);
      final target = returnTarget?.id ?? _galleryGroups.firstWhere((candidate) => candidate.enabled, orElse: () => _galleryGroups.first).id;
      _currentGalleryGroupId = target;
      await targetStore.writeState(VisibleRangeStore.keyCurrentGalleryGroupId, target);
    }
    _rescheduleExpiry();
  }

  Future<bool> _expireStaleGroups({required VisibleRangeStore store}) async {
    final expired = _galleryGroups.where((group) => group.isExpired(_now)).toList();
    if (expired.isEmpty) return false;
    for (final group in expired) {
      // A group may have been removed as an earlier group's transient return
      // target; the list is the only source of truth.
      if (!_galleryGroups.any((candidate) => candidate.id == group.id)) continue;
      await _endTemporaryGroup(group, store: store);
    }
    if (!_galleryGroups.any((group) => group.id == _currentGalleryGroupId)) {
      _currentGalleryGroupId = _galleryGroups.first.id;
      await store.writeState(VisibleRangeStore.keyCurrentGalleryGroupId, _currentGalleryGroupId);
    }
    return true;
  }

  /// The group a session returns to, skipping the temporary groups that would
  /// otherwise form a chain and fall back to 「Unrestricted」 when the target is
  /// gone or cyclic.
  String _resolveReturnGroupId(VisibleRange group) {
    var id = group.returnToGroupId;
    final visited = <String>{};
    while (id != null && id.isNotEmpty && visited.add(id)) {
      final target = _galleryGroups.firstWhereOrNull((candidate) => candidate.id == id);
      if (target == null) return VisibleRange.galleryRangeId;
      if (isGroupZero(target.id)) return target.id;
      if (!target.enabled) return VisibleRange.galleryRangeId;
      if (target.isTemporary) {
        id = target.returnToGroupId;
        continue;
      }
      return target.id;
    }
    return VisibleRange.galleryRangeId;
  }

  String _returnTargetForCurrent() {
    final current = gallery;
    return current.isTemporary ? _resolveReturnGroupId(current) : current.id;
  }

  Future<void> _renumberGroups(VisibleRangeStore store) async {
    final renumbered = <VisibleRange>[];
    for (var i = 0; i < _galleryGroups.length; i++) {
      final group = _galleryGroups[i];
      if (group.position == i) {
        renumbered.add(group);
        continue;
      }
      final next = group.copyWith(position: i);
      await store.saveRange(next);
      renumbered.add(next);
    }
    _galleryGroups = renumbered;
  }

  /// Schedules the cleanup for the earliest clock in the group list.
  void _rescheduleExpiry() {
    _expiryTimer?.cancel();
    _expiryTimer = null;
    if (!_initialized) return;
    final now = _now;
    int? next;
    for (final group in _galleryGroups) {
      final expiresAt = group.expiresAt;
      if (expiresAt == null) continue;
      if (next == null || expiresAt < next) next = expiresAt;
    }
    if (next == null) return;
    _expiryTimer = Timer(Duration(milliseconds: max(0, next - now)), () => unawaited(checkExpiry()));
  }

  bool _canWrite(VisibleRange range) => range.scope == VisibleRangeScope.gallery ? !gallery.locked : !range.locked || range.permissions.edit;

  Future<VisibleRange?> _requireRange(String id) async => _loadRangeById(id);

  Future<VisibleRange?> _rangeOfRule(String ruleId) async {
    for (final range in [..._galleryGroups, _galleryOutside]) {
      if (range.rules.any((rule) => rule.id == ruleId)) return range;
    }
    return null;
  }

  /// Loads a range by id from whichever surface owns it.
  Future<VisibleRange?> _loadRangeById(String rangeId) async {
    if (rangeId == _galleryOutside.id) return _galleryOutside;
    final group = _galleryGroups.firstWhereOrNull((candidate) => candidate.id == rangeId);
    if (group != null) return group;
    return targetSource?.loadRange(rangeId);
  }

  /// Persists a range back to its owner, keeping the in-memory list in sync.
  Future<void> _saveRange(VisibleRange range) async {
    // Group 0 stands for 「Unrestricted」: a stray condition would make the
    // sentinel mean nothing, so it is refused rather than stored and hidden.
    if (isGroupZero(range.id) && range.rules.isNotEmpty) return;
    final store = _requireStore();
    if (range.id == _galleryOutside.id) {
      await store.saveRange(range);
      _galleryOutside = range;
      return;
    }
    final index = _galleryGroups.indexWhere((group) => group.id == range.id);
    if (index >= 0) {
      await store.saveRange(range);
      _galleryGroups = [for (final group in _galleryGroups) group.id == range.id ? range : group];
      return;
    }
    await targetSource?.saveRange(range);
  }

  void _ensureEditable() {
    if (!canEdit) throw StateError('visible range is locked');
  }

  VisibleRangeStore _requireStore() {
    final store = _store;
    if (store != null) return store;
    throw StateError('VisibleRangeController is not initialized');
  }

  int get _now => clock();

  String _newId(String prefix) => '$prefix.$_now.${_idCounter++}';

  @override
  void dispose() {
    _expiryTimer?.cancel();
    super.dispose();
  }
}

/// The process-wide controller.
final visibleRangeController = VisibleRangeController();
