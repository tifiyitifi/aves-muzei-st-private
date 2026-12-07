import 'dart:async';

import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/data/default_groups.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_ordering.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_condition_pool.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_group_layout.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_auto_advance.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_effects.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/model/entry_set_filter.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

/// Loads the bundled group defaults; injectable so tests never read assets.
typedef WallpaperGroupDefaultLoader = Future<List<WallpaperGroupDefinition>> Function();

/// Owns the wallpaper group list and each group's visible range.
///
/// The groups are one aggregate: order, numbering, the enabled segments and the
/// single current group are always normalized together, so no caller has to know
/// the invariant rules. Group 0 is [WallpaperGroup.none], never a row.
///
/// Nothing here talks to the live wallpaper: baking, notifications and
/// `isActive` arbitration belong to the engine phase.
class WallpaperGroupController extends ChangeNotifier {
  /// Version of the bundled defaults last applied, mirroring the visible-range
  /// seeding. A bump re-applies the bundle order and prunes built-in groups that
  /// no longer ship, while a renamed or narrowed group keeps what the user made
  /// of it. Seeded rule candidates are pruned on every start instead, so an
  /// older database cannot resurrect them.
  static const defaultsVersion = 5;

  /// Prefix of the built-in group ids, so a bundle bump can tell them apart from
  /// the user's own groups.
  static const bundledGroupIdPrefix = 'wallpaper.group.';

  final AppDatabase? injectedDatabase;
  final WallpaperGroupDefaultLoader defaultLoader;

  /// Whether [defaultLoader] reads the bundled asset. Only bundled defaults need
  /// the device's standard directories, so only they wait for storage to be
  /// ready instead of being seeded closed.
  final bool _usesBundledDefaults;

  new({
    this.injectedDatabase,
    WallpaperGroupDefaultLoader? defaultLoader,
  }) : _usesBundledDefaults = defaultLoader == null,
       defaultLoader = defaultLoader ?? _loadBundledDefaults;

  static Future<List<WallpaperGroupDefinition>> _loadBundledDefaults() => loadWallpaperGroupDefinitions();

  AppDatabase? _db;
  WallpaperGroupStore? _store;
  List<WallpaperGroup> _groups = const [];
  Future<void>? _initFuture;
  bool _initialized = false;
  int _idSequence = 0;

  /// Whether the wallpaper page's in-memory draft owns the groups and ranges.
  ///
  /// The page starts the draft on its first open in a process: from then on all
  /// group edits stay in memory until [saveDraft], so the user can preview
  /// changes without touching the state the live wallpaper uses. Before the
  /// page is ever opened, edits persist immediately (the pin sheet can target a
  /// group without the page).
  bool _draftActive = false;
  bool _dirty = false;
  final Map<String, VisibleRange> _ranges = {};
  final Set<String> _deletedIds = {};

  /// The bundled demonstration conditions, loaded once and shared by every group.
  ///
  /// Null until the bundle has been read. The defaults pass caches it while
  /// seeding; [addGroup] loads it lazily on a start where no defaults bump ran.
  List<WallpaperGroupRuleDefinition>? _defaultRules;

  bool get initialized => _initialized;

  bool get draftActive => _draftActive;

  /// Whether the draft differs from what is saved in the database.
  bool get dirty => _dirty;

  /// Groups in display order; numbers are `1..n`, enabled groups first.
  List<WallpaperGroup> get groups => _groups;

  List<WallpaperGroup> get enabledGroups => enabledWallpaperGroups(_groups);

  /// The group the wallpaper uses, or [WallpaperGroup.none] (group 0).
  WallpaperGroup get current => _groups.firstWhereOrNull((group) => group.current && group.enabled) ?? WallpaperGroup.none;

  Future<void> init() async {
    if (!_initialized) {
      await (_initFuture ??= _init());
      return;
    }
    // Another surface can move the current group without this process (the
    // notification switches it natively), so every open re-reads the saved list
    // instead of trusting the first load.
    await reloadSaved();
  }

  /// Re-reads the saved groups, unless an unsaved draft would be lost.
  ///
  /// The page calls this when it opens or resumes: a notification switch writes
  /// `current` in the database, and the page's cached list would otherwise show
  /// the previous group until the app restarts.
  Future<void> reloadSaved() async {
    if (!_initialized || (_draftActive && _dirty)) return;
    try {
      final store = await _openStore();
      final groups = normalizeWallpaperGroups(await store.loadGroups());
      if (listEquals(groups, _groups)) return;
      _groups = groups;
      notifyListeners();
    } catch (error, stack) {
      // Keep the list already on screen: a failed re-read must not empty the page.
      groupedWallpaperLog.w('failed to reload wallpaper groups', error, stack);
    }
  }

  Future<void> _init() async {
    try {
      final store = await _openStore();
      var groups = normalizeWallpaperGroups(await store.loadGroups());
      // Older builds materialized the gallery's rule catalogue into every group.
      // Prune on every start, not only on a defaults bump: a restored backup or a
      // marker written by an intermediate build must not resurrect those rules on
      // the group page. User-created, activated and renamed rules are kept.
      await _pruneSeededRules(VisibleRangeStore(store.db), groups);
      final storedVersion = await store.readDefaultsVersion();
      if (groups.isEmpty || storedVersion < defaultsVersion) {
        // An unreadable bundle must not burn the version marker: the next start
        // with a readable asset still has to seed.
        groups = await _applyDefaults(store, groups, previousVersion: storedVersion) ?? groups;
      }
      _groups = groups;
    } catch (error, stack) {
      // A broken group store must not block the app: the page simply shows no
      // group, and the wallpaper keeps whatever it already baked.
      groupedWallpaperLog.e('failed to load wallpaper groups', error, stack);
    } finally {
      _initialized = true;
      notifyListeners();
    }
  }

  /// Applies the bundled groups, returning the resulting list or null when the
  /// bundle could not be read.
  ///
  /// Built-ins already stored are kept as-is, so a rename, a disabled switch and
  /// the activation inside a group's range survive a defaults bump. A built-in
  /// the bundle dropped is deleted together with its range.
  Future<List<WallpaperGroup>?> _applyDefaults(WallpaperGroupStore store, List<WallpaperGroup> groups, {required int previousVersion}) async {
    if (_usesBundledDefaults) {
      try {
        await _ensureStandardPaths();
      } catch (error, stack) {
        // Seeding now would resolve no folder and close every group (a privacy
        // default fails closed), which is wrong while the device is still
        // booting. Leave the list as it is and retry on the next open.
        groupedWallpaperLog.e('failed to resolve standard paths, deferring the group defaults', error, stack);
        return null;
      }
    }
    final definitions = await defaultLoader();
    if (definitions.isEmpty) return null;
    // Every definition carries the same shared list; the first one is the bundle.
    _defaultRules = definitions.first.rules;

    final now = DateTime.now().millisecondsSinceEpoch;
    final ranges = VisibleRangeStore(store.db);
    final byId = {for (final group in groups) group.id: group};
    final bundledIds = definitions.map((definition) => definition.id).toSet();
    final next = <WallpaperGroup>[];
    for (final definition in definitions) {
      final existing = byId[definition.id];
      if (existing != null) {
        next.add(existing);
        continue;
      }
      next.add(
        WallpaperGroup(
          id: definition.id,
          name: '@${definition.nameKey}',
          enabled: definition.enabled,
          createdAt: now,
          updatedAt: now,
        ),
      );
      final poolId = wallpaperGroupRangeId(definition.id);
      await ranges.saveRange(
        VisibleRange(
          id: poolId,
          scope: VisibleRangeScope.wallpaper,
          ownerId: definition.id,
          // The group's filters are its source condition. It starts on home; the
          // seed pass below also marks it for lock, so enabling the split never
          // re-copies the home marks.
          rules: definition.filters.isEmpty
              ? const []
              : [
                  VisibleRangeRule(
                    id: 'builtin.source.${definition.id}',
                    rangeId: poolId,
                    kind: VisibleRangeRuleKind.source,
                    label: '@${definition.nameKey}',
                    filters: definition.filters,
                    surfaces: WallpaperConditionSurfaces.home,
                  ),
                ],
          createdAt: now,
          updatedAt: now,
        ),
      );
    }
    // The user's own groups keep their relative order, after the bundled ones.
    next.addAll(groups.where((group) => !bundledIds.contains(group.id)));
    for (final dropped in groups.where((group) => _isBundledGroup(group.id) && !bundledIds.contains(group.id))) {
      await store.deleteGroup(dropped.id);
    }

    // Seed the demonstration conditions into every group, not only the ones the
    // bundle created: a bump must reach an install that already has its groups.
    // The pass is idempotent and only adds the ids it owns.
    for (final group in next) {
      final pool = await ranges.loadRange(scope: VisibleRangeScope.wallpaper, ownerId: group.id) ?? _emptyPool(group.id);
      final seeded = _seedDefaultRules(pool, groupId: group.id, now: now);
      if (seeded != pool) await ranges.saveRange(seeded);
    }
    var restored = _applyBundledCurrent(normalizeWallpaperGroups(next), definitions, previousVersion: previousVersion);
    if (_defaultRules!.isNotEmpty) {
      // The lock conditions are already marked, so the first split must keep them
      // instead of copying the home marks over them.
      restored = [
        for (final group in restored) group.lockRangeSeeded ? group : group.copyWith(lockRangeSeeded: true),
      ];
    }
    await store.saveGroups(restored);
    await store.writeDefaultsVersion(defaultsVersion);
    return restored;
  }

  /// Adds the bundle's demonstration restrictions to [pool].
  ///
  /// Only ids the pool does not already have are added, so a user's rename,
  /// kind change or surface marks on a seeded rule survive. The lock base mark
  /// and the group's `lockRangeSeeded` flag are prepared together: they are what
  /// make the split use the same base plus the lock rule when the user turns it
  /// on, instead of copying the home marks.
  VisibleRange _seedDefaultRules(VisibleRange pool, {required String groupId, required int now}) {
    final defaults = _defaultRules ?? const <WallpaperGroupRuleDefinition>[];
    if (defaults.isEmpty) return pool;
    final existing = {for (final rule in pool.rules) rule.id};
    var position = pool.rulesOf(VisibleRangeRuleKind.restriction).fold<int>(-1, (max, rule) => rule.position > max ? rule.position : max) + 1;
    final seeded = <VisibleRangeRule>[];
    for (final definition in defaults) {
      final id = definition.idFor(groupId);
      if (existing.contains(id)) continue;
      seeded.add(
        VisibleRangeRule(
          id: id,
          rangeId: wallpaperGroupRangeId(groupId),
          kind: VisibleRangeRuleKind.restriction,
          position: position++,
          label: '@${definition.nameKey}',
          filters: definition.filters,
          active: true,
          surfaces: definition.surfaces,
        ),
      );
    }
    if (seeded.isEmpty) return pool;
    // A lock mark is only meaningful on a source that exists; the source
    // conditions are marked as a set, like the old base slot.
    return pool.copyWith(
      rules: [
        for (final rule in pool.rules) rule.kind == VisibleRangeRuleKind.source ? rule.copyWith(surfaces: WallpaperConditionSurfaces.withSurface(rule.surfaces, WallpaperSurface.lock, true)) : rule,
        ...seeded,
      ],
      updatedAt: now,
    );
  }

  /// Loads the bundled conditions on a start where the defaults pass did not run.
  Future<List<WallpaperGroupRuleDefinition>> _loadDefaultRules() async {
    final cached = _defaultRules;
    if (cached != null) return cached;
    try {
      final definitions = await defaultLoader();
      return _defaultRules = definitions.firstOrNull?.rules ?? const [];
    } catch (error, stack) {
      // A missing bundle must not block creating a group: it simply starts with
      // no demonstration conditions, exactly like an injected test bundle.
      groupedWallpaperLog.w('failed to load the wallpaper group defaults', error, stack);
      return _defaultRules = const [];
    }
  }

  /// Drops the rule candidates an older defaults version seeded into a group.
  ///
  /// Only rules that are still used by neither surface and still carry their
  /// bundled `@` label go: a mark on a surface or a rename is the user's decision
  /// and outlives the bundle. Ids are prefixed with the group id, so a user rule
  /// is never caught. The current bundle's own ids live under `.default.` and are
  /// kept even without a mark: the page lists those conditions so the user can
  /// switch them on, which is the point of the demonstration set.
  static Future<void> _pruneSeededRules(VisibleRangeStore ranges, Iterable<WallpaperGroup> groups) async {
    for (final group in groups) {
      final range = await ranges.loadRange(scope: VisibleRangeScope.wallpaper, ownerId: group.id);
      if (range == null) continue;
      final prefix = '${group.id}.rule.';
      final defaultPrefix = '${group.id}.rule.default.';
      final kept = [
        for (final rule in range.rules)
          if (!(rule.id.startsWith(prefix) && !rule.id.startsWith(defaultPrefix) && !WallpaperConditionSurfaces.any(rule.surfaces) && rule.label.startsWith('@'))) rule,
      ];
      if (kept.length != range.rules.length) {
        await ranges.saveRange(range.copyWith(rules: kept));
      }
    }
  }

  /// Gives the bundle's declared current group the flag when nothing is current.
  ///
  /// A bump can also move the declared default. An install that still sits on
  /// the previous bundle's default follows it once, so the seeded default moves
  /// with the bundle; a group the user picked explicitly survives the bump.
  List<WallpaperGroup> _applyBundledCurrent(List<WallpaperGroup> groups, List<WallpaperGroupDefinition> definitions, {required int previousVersion}) {
    final wanted = definitions.firstWhereOrNull((definition) => definition.current)?.id;
    if (wanted == null) return groups;
    final currentId = currentWallpaperGroupId(groups);
    final followsBundle = currentId == null || (previousVersion < defaultsVersion && currentId == _previousBundledCurrentId);
    if (!followsBundle) return groups;
    return normalizeWallpaperGroups([
      for (final group in groups) group.copyWith(current: group.id == wanted),
    ]);
  }

  /// The group the previous bundle declared as current.
  ///
  /// Bundle v3 moved it from 「All」 to 「Pictures」: an install that never chose
  /// another group would otherwise keep pointing at the old default.
  static const _previousBundledCurrentId = 'wallpaper.group.all';

  static bool _isBundledGroup(String id) => id.startsWith(bundledGroupIdPrefix);

  /// Starts (or keeps) the wallpaper page's in-memory draft.
  ///
  /// Called on the page's first open in a process, not at startup: the wallpaper
  /// feature may never be visited. Loading all ranges here means the page can
  /// switch groups and toggle conditions without hitting the database, and the
  /// saved state keeps serving the live wallpaper until [saveDraft].
  Future<void> beginDraft() async {
    await init();
    if (_draftActive) return;
    final store = await _openStore();
    await _loadDraftRanges(store);
    _deletedIds.clear();
    _draftActive = true;
    _dirty = false;
    notifyListeners();
  }

  Future<void> _loadDraftRanges(WallpaperGroupStore store) async {
    final ranges = VisibleRangeStore(store.db);
    _ranges.clear();
    for (final group in _groups) {
      // One row per group: its condition pool. Home and lock are projections of
      // it, so there is no second range to load.
      final pool = await ranges.loadRange(scope: VisibleRangeScope.wallpaper, ownerId: group.id);
      if (pool != null) _ranges[group.id] = pool;
    }
  }

  /// Writes the draft back in one transaction: removed groups and their ranges
  /// first, then the group list, then every edited condition pool.
  Future<void> saveDraft() async {
    if (!_draftActive) return;
    final store = await _openStore();
    final ranges = VisibleRangeStore(store.db);
    await store.db.transaction(() async {
      for (final id in _deletedIds) {
        await store.deleteGroup(id);
      }
      await store.saveGroups(_groups);
      for (final pool in _ranges.values) {
        await ranges.saveRange(pool);
      }
    });
    _deletedIds.clear();
    _dirty = false;
    notifyListeners();
  }

  /// Drops the draft and reloads the saved state.
  Future<void> discardDraft() async {
    if (!_draftActive) return;
    final store = await _openStore();
    _groups = normalizeWallpaperGroups(await store.loadGroups());
    await _loadDraftRanges(store);
    _deletedIds.clear();
    _dirty = false;
    notifyListeners();
  }

  /// Makes the standard directories available before the asset is resolved.
  ///
  /// `androidFileUtils.init` runs after the first frame otherwise. A device that
  /// is still booting reports no storage volume: skip the seed instead of
  /// blocking the first frame on its retry loop, and try again next time.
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

  /// The stored range with [rangeId], or null when it belongs to no group.
  ///
  /// This is the historical per-surface lookup: a group owns one derived id per
  /// surface, so this is the reverse lookup a surface-addressed writer (the
  /// compatibility path around [saveGroupRange]) still uses. Pin targets and the
  /// write-back list address the shared pool instead, see [loadPoolByRangeId].
  Future<VisibleRange?> loadRangeById(String rangeId) async {
    for (final group in _groups) {
      if (wallpaperGroupRangeId(group.id) == rangeId) return groupRange(group.id);
      if (group.separateLockRange && wallpaperGroupLockRangeId(group.id) == rangeId) {
        return groupRange(group.id, surface: WallpaperSurface.lock);
      }
    }
    return null;
  }

  /// The condition pool [rangeId] addresses, or null when it belongs to no group.
  ///
  /// External owners pin and write back by range id, and a group still has two
  /// historical ids (home and lock). Both resolve to the one pool, so a pin adds a
  /// shared, unmarked condition instead of activating it on a single surface.
  Future<VisibleRange?> loadPoolByRangeId(String rangeId) async {
    final groupId = _groupIdOfRangeId(rangeId);
    return groupId == null ? null : groupPool(groupId);
  }

  /// Saves a pool written by an external owner through a historical range id.
  ///
  /// The value is normalized to the pool's own id and owner, so a caller that
  /// still addresses the lock id cannot create a second row or mark a surface.
  Future<void> savePoolByRangeId(VisibleRange range) async {
    final groupId = _groupIdOfRangeId(range.id);
    if (groupId == null) throw ArgumentError.value(range.id, 'range.id', 'not a wallpaper group range');
    final poolId = wallpaperGroupRangeId(groupId);
    await saveGroupPool(
      VisibleRange(
        id: poolId,
        scope: VisibleRangeScope.wallpaper,
        ownerId: groupId,
        // Rules must carry the pool's id: the store inserts them under
        // `rule.rangeId`, so a legacy lock-addressed rule would otherwise be
        // written where reading the pool never finds it.
        rules: [
          for (final rule in range.rules)
            if (rule.rangeId == poolId)
              rule
            else
              VisibleRangeRule(
                id: rule.id,
                rangeId: poolId,
                kind: rule.kind,
                position: rule.position,
                label: rule.label,
                description: rule.description,
                filters: rule.filters,
                active: rule.active,
                surfaces: rule.surfaces,
              ),
        ],
        order: range.order,
        locked: range.locked,
        permissions: range.permissions,
        createdAt: range.createdAt,
        updatedAt: range.updatedAt,
      ),
    );
  }

  /// The group that owns [rangeId] under either of its historical range ids.
  String? _groupIdOfRangeId(String rangeId) {
    for (final group in _groups) {
      if (wallpaperGroupRangeId(group.id) == rangeId || wallpaperGroupLockRangeId(group.id) == rangeId) return group.id;
    }
    return null;
  }

  /// Adds a group at the end of the enabled segment.
  ///
  /// A new group starts unrestricted: the user just created it, so showing every
  /// image until they narrow it is the expected behaviour. Failing closed only
  /// applies to a bundled group whose folder could not be resolved. It receives
  /// the same demonstration restrictions as every other group, so the empty-group
  /// path is reachable without hand-editing a range first.
  Future<WallpaperGroup> addGroup({String name = '', String description = ''}) async {
    _requireInitialized();
    await _loadDefaultRules();
    final now = _now;
    final hasDefaults = _defaultRules?.isNotEmpty ?? false;
    final group = WallpaperGroup(
      id: 'group.$now.${_idSequence++}',
      name: name.trim(),
      description: description.trim(),
      enabled: true,
      // The lock conditions are prepared even though the split stays off.
      lockRangeSeeded: hasDefaults,
      createdAt: now,
      updatedAt: now,
    );
    final pool = _seedDefaultRules(_emptyPool(group.id), groupId: group.id, now: now);
    final next = normalizeWallpaperGroups([..._groups, group]);
    if (_draftActive) {
      _groups = next;
      _ranges[group.id] = pool;
      _dirty = true;
      notifyListeners();
      return _groups.firstWhere((candidate) => candidate.id == group.id);
    }
    final store = await _openStore();
    await store.db.transaction(() async {
      await store.saveGroups(next);
      await VisibleRangeStore(store.db).saveRange(pool);
    });
    _groups = next;
    notifyListeners();
    return _groups.firstWhere((candidate) => candidate.id == group.id);
  }

  /// Adds a data-only group whose first condition pool is [pool].
  ///
  /// The save sheet creates this group to hold a pin, not to play it: it starts
  /// off the rotation, is never current and carries no demonstration rules. The
  /// write is immediate even while the page's draft is open, so a page discard
  /// cannot throw the pin away; mirroring the group into the draft keeps a later
  /// [saveDraft] from writing a list that forgot it.
  Future<WallpaperGroup?> createDataGroup({required String name, required VisibleRange pool}) async {
    _requireInitialized();
    final now = _now;
    final group = WallpaperGroup(
      id: 'group.$now.${_idSequence++}',
      name: name.trim(),
      enabled: false,
      current: false,
      createdAt: now,
      updatedAt: now,
    );
    final rangeId = wallpaperGroupRangeId(group.id);
    // Rebuild instead of copyWith: the pool arrives under a temporary owner and
    // its rules must point at the real range id before the store inserts them.
    final nextPool = VisibleRange(
      id: rangeId,
      scope: VisibleRangeScope.wallpaper,
      ownerId: group.id,
      rules: [
        for (final rule in pool.rules)
          VisibleRangeRule(
            id: rule.id,
            rangeId: rangeId,
            kind: rule.kind,
            position: rule.position,
            label: rule.label,
            description: rule.description,
            filters: rule.filters,
            active: rule.active,
            surfaces: rule.surfaces,
          ),
      ],
      order: pool.order,
      createdAt: now,
      updatedAt: now,
    );
    final next = normalizeWallpaperGroups([..._groups, group]);
    // Rows removed in an open draft still occupy positions until saveDraft, so
    // the new row goes behind every stored row rather than colliding with one.
    final position = _groups.length + _deletedIds.length;
    final store = await _openStore();
    await store.db.transaction(() async {
      await store.insertGroup(next.firstWhere((candidate) => candidate.id == group.id), position: position);
      await VisibleRangeStore(store.db).saveRange(nextPool);
    });
    _groups = next;
    if (_draftActive) _ranges[group.id] = nextPool;
    // The new group is already saved: an otherwise clean page must not start
    // asking to save a draft it did not make.
    notifyListeners();
    return next.firstWhere((candidate) => candidate.id == group.id);
  }

  /// Copies [id] into a new group and returns the copy.
  ///
  /// The copy is never enabled, current or locked: it is a starting point, not a
  /// second player, and a locked range is read-only, so copying it would clone
  /// content the user froze. Conditions get fresh ids so the two groups never
  /// share a row, while the effects, the auto-advance contract and both surface
  /// marks are deep-copied. Returns null when the group is unknown or its pool is
  /// locked.
  Future<WallpaperGroup?> duplicateGroup(String id, {required String name}) async {
    _requireInitialized();
    final source = _groups.firstWhereOrNull((group) => group.id == id);
    if (source == null) return null;
    final pool = await groupPool(id);
    if (pool.locked) return null;

    final now = _now;
    final copy = WallpaperGroup(
      id: 'group.$now.${_idSequence++}',
      name: name.trim(),
      description: source.description,
      enabled: false,
      current: false,
      effects: source.effects,
      interval: source.interval,
      ordering: source.ordering,
      separateLockRange: source.separateLockRange,
      lockRangeSeeded: source.lockRangeSeeded,
      createdAt: now,
      updatedAt: now,
    );
    final copiedPool = _copyPool(pool, groupId: copy.id, now: now);

    // Insert right after the source, then normalize: normalization owns the
    // enabled/disabled segments, so a disabled copy lands at the start of the
    // disabled segment rather than necessarily next to its source.
    final index = _groups.indexWhere((group) => group.id == id);
    final next = normalizeWallpaperGroups([..._groups]..insert(index + 1, copy));
    if (_draftActive) {
      _groups = next;
      _ranges[copy.id] = copiedPool;
      _dirty = true;
      notifyListeners();
      return next.firstWhereOrNull((group) => group.id == copy.id);
    }
    final store = await _openStore();
    await store.db.transaction(() async {
      await store.saveGroups(next);
      await VisibleRangeStore(store.db).saveRange(copiedPool);
    });
    _groups = next;
    notifyListeners();
    return next.firstWhereOrNull((group) => group.id == copy.id);
  }

  /// Copies a condition pool into a new group, with fresh rule ids.
  ///
  /// The surface marks travel with the conditions: a copy of a split group keeps
  /// the same home/lock split instead of starting unrestricted on the lock side.
  VisibleRange _copyPool(VisibleRange source, {required String groupId, required int now}) {
    final id = wallpaperGroupRangeId(groupId);
    return VisibleRange(
      id: id,
      scope: VisibleRangeScope.wallpaper,
      ownerId: groupId,
      name: source.name,
      rules: [
        for (final rule in source.rules)
          VisibleRangeRule(
            id: 'rule.$now.${_idSequence++}',
            rangeId: id,
            kind: rule.kind,
            position: rule.position,
            label: rule.label,
            description: rule.description,
            filters: rule.filters,
            active: true,
            surfaces: rule.surfaces,
          ),
      ],
      order: source.order,
      locked: false,
      permissions: source.permissions,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Updates the user text of a group. An empty name keeps the current one, so
  /// the dialog cannot leave a group nameless.
  Future<void> updateGroup(String id, {required String name, String? description}) async {
    _requireInitialized();
    final trimmed = name.trim();
    final nextDescription = description?.trim();
    final group = _groups.firstWhereOrNull((candidate) => candidate.id == id);
    if (group == null) return;
    final nextName = trimmed.isEmpty ? group.name : trimmed;
    final resolvedDescription = nextDescription ?? group.description;
    if (group.name == nextName && group.description == resolvedDescription) return;
    await _writeGroups([
      for (final candidate in _groups)
        if (candidate.id == id) candidate.copyWith(name: nextName, description: resolvedDescription, updatedAt: _now) else candidate,
    ]);
  }

  /// Deletes a group together with its visible range.
  Future<bool> deleteGroup(String id) => deleteGroups({id});

  /// Deletes [ids] together with their visible ranges.
  ///
  /// All-or-nothing, and refuses to remove every group: the page and the
  /// notification need one concrete group to fall back to, even when every group
  /// is disabled. While the draft is active this only updates memory;
  /// [saveDraft] is what deletes from the database.
  Future<bool> deleteGroups(Set<String> ids) async {
    _requireInitialized();
    final targets = ids.where((id) => _groups.any((group) => group.id == id)).toSet();
    if (targets.isEmpty || _groups.length - targets.length < 1) return false;
    final next = normalizeWallpaperGroups(_groups.where((group) => !targets.contains(group.id)).toList());
    if (_draftActive) {
      _groups = next;
      for (final id in targets) {
        _ranges.remove(id);
        _deletedIds.add(id);
      }
      _dirty = true;
      notifyListeners();
      return true;
    }
    final store = await _openStore();
    await store.db.transaction(() async {
      for (final id in targets) {
        await store.deleteGroup(id);
      }
      await store.saveGroups(next);
    });
    _groups = next;
    notifyListeners();
    return true;
  }

  Future<void> setEnabled(String id, bool enabled) async {
    _requireInitialized();
    final next = setWallpaperGroupEnabled(_groups, id, enabled);
    if (listEquals(next, _groups)) return;
    await _writeGroups(next);
  }

  /// The group's effects, or identity when the group is unknown.
  WallpaperEffectsConfig effectsOf(String id) => _groups.firstWhereOrNull((group) => group.id == id)?.effects ?? const WallpaperEffectsConfig();

  /// Applies [effects] to [id] immediately, bypassing the page's draft.
  Future<void> setEffects(String id, WallpaperEffectsConfig effects) => setEffectsFor({id}, effects);

  /// Applies [effects] to every group in [ids] in one write.
  ///
  /// Effects are display preferences, not range edits: the effects page applies
  /// them as the sliders move, so they are written even while a range draft is
  /// open. The in-memory list is updated too, so a later [saveDraft] writes the
  /// same values instead of resurrecting the old ones.
  Future<void> setEffectsFor(Set<String> ids, WallpaperEffectsConfig effects) async {
    _requireInitialized();
    final targets = ids.where((id) => _groups.any((group) => group.id == id)).toSet();
    if (targets.isEmpty) return;
    final now = _now;
    final store = await _openStore();
    await store.writeEffectsFor(targets, effects, updatedAt: now);
    _groups = [
      for (final group in _groups)
        if (targets.contains(group.id)) group.copyWith(effects: effects, updatedAt: now) else group,
    ];
    notifyListeners();
  }

  /// Applies [id]'s interval and/or ordering immediately, bypassing the draft.
  ///
  /// Like effects, they are preferences rather than range edits, and they only
  /// affect future picks: `updatedAt` is deliberately left alone so the frame on
  /// screen is not re-baked just because the interval changed.
  Future<void> setAutoAdvance(String id, {WallpaperAdvanceInterval? interval, GroupedWallpaperOrdering? ordering}) async {
    _requireInitialized();
    if (interval == null && ordering == null) return;
    final group = _groups.firstWhereOrNull((candidate) => candidate.id == id);
    if (group == null) return;
    if (group.interval == interval && group.ordering == ordering) return;
    final store = await _openStore();
    await store.writeAutoAdvance(id, interval: interval, ordering: ordering);
    _groups = [
      for (final candidate in _groups)
        if (candidate.id == id) candidate.copyWith(interval: interval, ordering: ordering) else candidate,
    ];
    notifyListeners();
  }

  /// Resets per-group intervals after the shared option list changed.
  ///
  /// [all] resets every group to [fallback]; otherwise only groups whose current
  /// interval is in [removed] are reset. Deliberately does not bump `updatedAt`:
  /// the photo on screen is unchanged, so there is nothing to re-bake.
  Future<void> resetIntervals({
    required Set<WallpaperAdvanceInterval> removed,
    required WallpaperAdvanceInterval fallback,
    bool all = false,
  }) async {
    await init();
    final targets = [
      for (final group in _groups)
        if ((all || removed.contains(group.interval)) && group.interval != fallback) group,
    ];
    if (targets.isEmpty) return;
    final store = await _openStore();
    for (final group in targets) {
      await store.writeAutoAdvance(group.id, interval: fallback);
    }
    _groups = [
      for (final group in _groups)
        if (targets.any((target) => target.id == group.id)) group.copyWith(interval: fallback) else group,
    ];
    notifyListeners();
  }

  Future<void> moveGroup(String id, int delta) async {
    _requireInitialized();
    final next = moveWallpaperGroup(_groups, id, delta);
    if (listEquals(next, _groups)) return;
    await _writeGroups(next);
  }

  /// Makes [id] the current group, or group 0 when null.
  ///
  /// [markDirty] is false for a switch the user did not make (an automatic
  /// trigger): with a draft open the list and the page follow the new group, but
  /// the page must not claim the user has unsaved range edits.
  Future<void> selectCurrent(String? id, {bool markDirty = true}) async {
    _requireInitialized();
    if (id != null && !_groups.any((group) => group.id == id && group.enabled)) return;
    final next = normalizeWallpaperGroups([
      for (final group in _groups) group.copyWith(current: id != null && group.id == id),
    ]);
    if (listEquals(next, _groups)) return;
    await _writeGroups(next, markDirty: markDirty);
  }

  /// Makes [id] current even while the page's draft is open.
  ///
  /// An automatic switch is not a page edit: it must reach the saved list and
  /// the engine even while [beginDraft] is active, or the draft would swallow it
  /// and the rule would record an apply that never happened. Only the `current`
  /// flag is written, and the draft list mirrors it so a later [saveDraft]
  /// cannot put the previous group back. Returns false when the saved list has
  /// no enabled group with that id.
  Future<bool> applyCurrent(String id) async {
    _requireInitialized();
    final store = await _openStore();
    final saved = normalizeWallpaperGroups(await store.loadGroups());
    if (!saved.any((group) => group.id == id && group.enabled)) return false;
    await store.setCurrentGroup(id);
    final next = normalizeWallpaperGroups([
      for (final group in _groups) group.copyWith(current: group.id == id),
    ]);
    if (!listEquals(next, _groups)) {
      _groups = next;
      notifyListeners();
    }
    return true;
  }

  /// The group's condition pool, or a fresh empty one when it has none.
  ///
  /// Home and lock share this one row: every base and rule is stored once and
  /// carries a mark per surface ([WallpaperConditionSurfaces]). The page edits the
  /// pool; the engine and the pin sheet consume its [projectWallpaperGroupRange]
  /// projections.
  Future<VisibleRange> groupPool(String groupId) async {
    if (_draftActive) {
      return _ranges[groupId] ?? _emptyPool(groupId);
    }
    return await _loadPool(groupId) ?? _emptyPool(groupId);
  }

  /// The group's visible range for [surface], projected from its condition pool.
  Future<VisibleRange> groupRange(String groupId, {WallpaperSurface surface = WallpaperSurface.home}) async {
    final pool = await groupPool(groupId);
    return projectWallpaperGroupRange(pool, groupId: groupId, surface: surface);
  }

  /// Adds [entryId] as a one-entry source to the group's condition pool.
  ///
  /// A photo picked outside the group (from the viewer or the usage history) has
  /// to become part of the group before the engine can show it. The rule is the
  /// same explicit set a temporary collection uses; [surface] only records which
  /// wallpaper mark uses it. Idempotent per entry and surface.
  Future<bool> ensureEntrySource({
    required String groupId,
    required int entryId,
    required WallpaperSurface surface,
    String label = '',
  }) async {
    _requireInitialized();
    if (entryId <= 0) return false;
    if (!_groups.any((group) => group.id == groupId)) return false;
    final pool = await groupPool(groupId);
    final mask = WallpaperConditionSurfaces.of(surface);
    for (final rule in pool.rules) {
      if (rule.kind != VisibleRangeRuleKind.source || !rule.active) continue;
      final covers = rule.filters.any((filter) => filter is EntrySetFilter && filter.ids.contains(entryId));
      if (!covers) continue;
      if (rule.surfaces & mask != 0) return false;
      final marked = rule.copyWith(surfaces: rule.surfaces | mask);
      await saveGroupPool(
        pool.copyWith(rules: [for (final candidate in pool.rules) candidate.id == rule.id ? marked : candidate]),
        bumpGroup: !surface.isLock,
        touch: !surface.isLock,
      );
      return true;
    }
    var ruleId = 'source.$entryId';
    for (var suffix = 1; pool.rules.any((rule) => rule.id == ruleId); suffix++) {
      ruleId = 'source.$entryId.$suffix';
    }
    await saveGroupPool(
      pool.copyWith(
        rules: [
          ...pool.rules,
          VisibleRangeRule(
            id: ruleId,
            rangeId: pool.id,
            kind: VisibleRangeRuleKind.source,
            position: pool.rules.length,
            label: label,
            filters: {EntrySetFilter({entryId})},
            surfaces: mask,
          ),
        ],
      ),
      bumpGroup: !surface.isLock,
      touch: !surface.isLock,
    );
    return true;
  }

  VisibleRange _emptyPool(String groupId) => VisibleRange(
    id: wallpaperGroupRangeId(groupId),
    scope: VisibleRangeScope.wallpaper,
    ownerId: groupId,
    createdAt: _now,
    updatedAt: _now,
  );

  /// Saves a group's condition pool after checking it belongs to a group.
  ///
  /// Every write bumps the pool's `updatedAt` so the engine re-bakes; [bumpGroup]
  /// additionally moves the group's own timestamp, which is what makes the home
  /// queue re-evaluate. Only seeding the lock surface skips it: that changes the
  /// decoy alone and must not restart the home walk. [touch] is the same
  /// distinction for the pool itself, used when the edit is marked for the lock
  /// surface only.
  Future<VisibleRange> saveGroupPool(VisibleRange pool, {bool bumpGroup = true, bool touch = true}) async {
    _requireInitialized();
    if (pool.scope != VisibleRangeScope.wallpaper) {
      throw ArgumentError.value(pool.scope, 'pool.scope', 'only wallpaper ranges are accepted');
    }
    final groupId = pool.ownerId;
    if (pool.id != wallpaperGroupRangeId(groupId)) {
      throw ArgumentError.value(pool.id, 'pool.id', 'the pool id must be derived from the group');
    }
    if (!_groups.any((group) => group.id == groupId)) {
      throw ArgumentError.value(groupId, 'pool.ownerId', 'unknown wallpaper group');
    }
    final now = _now;
    // A wallpaper condition is switched on a surface by its mark, so `active`
    // stays true: the pool never hides a condition behind a second switch.
    final next = pool.copyWith(
      updatedAt: touch ? now : pool.updatedAt,
      rules: [
        for (final rule in pool.rules) rule.copyWith(active: true),
      ],
    );
    if (_draftActive) {
      _ranges[groupId] = next;
      if (bumpGroup) _groups = _bumpGroupUpdatedAt(groupId, now);
      _dirty = true;
      notifyListeners();
      return next;
    }
    final store = await _openStore();
    await VisibleRangeStore(store.db).saveRange(next);
    if (bumpGroup) {
      _groups = _bumpGroupUpdatedAt(groupId, now);
      await store.saveGroups(_groups);
    }
    notifyListeners();
    return next;
  }

  List<WallpaperGroup> _bumpGroupUpdatedAt(String groupId, int now) => [
    for (final candidate in _groups)
      if (candidate.id == groupId) candidate.copyWith(updatedAt: now) else candidate,
  ];

  /// Saves one surface of a group's range by merging it back into the pool.
  ///
  /// External writers (the pin sheet, the write-back list) address a range by its
  /// per-surface id and know nothing about the pool, so this is the adapter: the
  /// projection's conditions update the shared rows, the surface's mark follows
  /// what the projection kept, and the other surface is left as it was.
  Future<void> saveGroupRange(VisibleRange range) async {
    _requireInitialized();
    if (range.scope != VisibleRangeScope.wallpaper) {
      throw ArgumentError.value(range.scope, 'range.scope', 'only wallpaper ranges are accepted');
    }
    final lockGroupId = wallpaperGroupIdOfLockOwner(range.ownerId);
    final groupId = lockGroupId ?? range.ownerId;
    final surface = lockGroupId == null ? WallpaperSurface.home : WallpaperSurface.lock;
    if (range.id != _rangeIdOf(groupId, surface)) {
      throw ArgumentError.value(range.id, 'range.id', 'the range id must be derived from the owner');
    }
    final group = _groups.firstWhereOrNull((candidate) => candidate.id == groupId);
    if (group == null) {
      throw ArgumentError.value(range.ownerId, 'range.ownerId', 'unknown wallpaper group');
    }
    if (surface.isLock && !group.separateLockRange) {
      throw ArgumentError.value(range.ownerId, 'range.ownerId', 'the group has no separate lock range');
    }
    final pool = await groupPool(groupId);
    await saveGroupPool(mergeWallpaperGroupRange(pool, range, surface: surface));
  }

  /// Turns a group's decoy lock surface on or off.
  ///
  /// The first enable marks every condition the home surface uses for the lock
  /// surface too, so the lock screen starts by showing exactly what the home
  /// screen shows. Later toggles only hide the lock marks: the narrowing the user
  /// made survives, and re-enabling never resurrects conditions they removed.
  Future<void> setSeparateLockRange(String id, bool enabled) async {
    _requireInitialized();
    final group = _groups.firstWhereOrNull((candidate) => candidate.id == id);
    if (group == null || group.separateLockRange == enabled) return;
    if (enabled && !group.lockRangeSeeded) {
      await saveGroupPool(_seedLockSurface(await groupPool(id)), bumpGroup: false);
    }
    final next = [
      for (final candidate in _groups)
        if (candidate.id == id) candidate.copyWith(separateLockRange: enabled, lockRangeSeeded: candidate.lockRangeSeeded || enabled) else candidate,
    ];
    if (_draftActive) {
      _groups = next;
      _dirty = true;
      notifyListeners();
      return;
    }
    final store = await _openStore();
    await store.saveGroups(next);
    _groups = next;
    notifyListeners();
  }

  /// Marks every condition the home surface uses for the lock surface.
  static VisibleRange _seedLockSurface(VisibleRange pool) {
    const home = WallpaperSurface.home;
    const lock = WallpaperSurface.lock;
    return pool.copyWith(
      rules: [
        for (final rule in pool.rules)
          rule.copyWith(
            surfaces: WallpaperConditionSurfaces.withSurface(
              rule.surfaces,
              lock,
              WallpaperConditionSurfaces.contains(rule.surfaces, home),
            ),
          ),
      ],
    );
  }

  /// Updates the group list in memory (draft) or in the database.
  Future<void> _writeGroups(List<WallpaperGroup> groups, {bool markDirty = true}) async {
    final next = normalizeWallpaperGroups(groups);
    if (_draftActive) {
      _groups = next;
      if (markDirty) _dirty = true;
      notifyListeners();
      return;
    }
    final store = await _openStore();
    _groups = next;
    await store.saveGroups(_groups);
    notifyListeners();
  }

  /// Whether the page should warn that another wallpaper replaced this one.
  ///
  /// The system keeps a single wallpaper, so another wallpaper, or an app that
  /// changes it on a schedule, silently turns this one off. That looks exactly
  /// like a wallpaper the user never set, so the controller records "this one has
  /// been the system wallpaper" while it is active: only then is its disappearance
  /// someone else's doing. The marker is cleared when the warning is taken, so one
  /// replacement warns once.
  Future<bool> takeOverwriteWarning({required bool active, required bool disabled, required bool hasFrame}) async {
    final store = await _openStore();
    if (active) {
      // Written on the transition only, so opening the page does not touch the
      // database every time.
      if (!await store.readWasActive()) await store.writeWasActive(true);
      return false;
    }
    if (disabled || !hasFrame) {
      // A user who turned the feature off is not being surprised by anything.
      if (await store.readWasActive()) await store.writeWasActive(false);
      return false;
    }
    if (!await store.readWasActive()) return false;
    await store.writeWasActive(false);
    return !await store.readOverwriteDismissed();
  }

  /// Records that the user does not want the replacement warning again.
  Future<void> dismissOverwriteWarning() async => (await _openStore()).writeOverwriteDismissed(true);

  /// Whether the capability warning still has to be shown for [deviceKey].
  ///
  /// The answer is stored rather than kept in memory: the point is to warn once
  /// per device across restarts, and the key names the device and launcher so a
  /// different launcher asks again.
  Future<bool> shouldWarnCapability(String deviceKey) async {
    final store = await _openStore();
    return await store.readCapabilityWarned() != deviceKey;
  }

  Future<void> markCapabilityWarned(String deviceKey) async => (await _openStore()).writeCapabilityWarned(deviceKey);

  Future<WallpaperGroupStore> _openStore() async {
    final existing = _store;
    if (existing != null) return existing;
    final db = _db ??= injectedDatabase ?? await getIt<AppDatabaseProvider>().open();
    return _store = WallpaperGroupStore(db);
  }

  /// The range stored for [groupId], without building an empty fallback.
  Future<VisibleRange?> _loadPool(String groupId) async {
    final store = await _openStore();
    return VisibleRangeStore(store.db).loadRange(scope: VisibleRangeScope.wallpaper, ownerId: groupId);
  }

  static String _rangeIdOf(String groupId, WallpaperSurface surface) => surface.isLock ? wallpaperGroupLockRangeId(groupId) : wallpaperGroupRangeId(groupId);

  void _requireInitialized() {
    if (!_initialized) throw StateError('WallpaperGroupController is not initialized');
  }

  int get _now => DateTime.now().millisecondsSinceEpoch;
}

/// The app-wide group controller (the same singleton style as
/// `visibleRangeController`).
///
/// The pin sheet, the write-back list and, later, the wallpaper engine read the
/// groups without a page being open, so the list has one owner for the whole
/// process. The page keeps only its scoped range editor.
final WallpaperGroupController wallpaperGroupController = WallpaperGroupController();
