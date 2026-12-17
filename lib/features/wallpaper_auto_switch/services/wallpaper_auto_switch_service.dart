import 'dart:async';

import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/wallpaper_auto_switch/db/wallpaper_auto_switch_store.dart';
import 'package:aves/features/wallpaper_auto_switch/log.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_decision.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_schedule.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_switch_apply.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_switch_network.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_switch_platform.dart';
import 'package:aves/features/wallpaper_lock/services/wallpaper_lock_service.dart';
import 'package:aves/services/common/services.dart';
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';

/// Makes [groupId] the playing group; injectable so a test never bakes.
typedef WallpaperSwitchApplier = Future<bool> Function(String groupId);

/// Pushes the next boundary to the native scheduler; null cancels it.
typedef WallpaperSwitchScheduler = Future<void> Function({int? nextAtMillis, required bool watchNetwork, bool arm});

/// Reports whether the user needs to grant Wi-Fi access for a named condition.
typedef WallpaperSwitchAccessNotice = Future<void> Function({required bool blocked});

/// The groups a rule can target, reduced to what the decision needs.
typedef WallpaperSwitchGroupsLoader = Future<List<WallpaperSwitchGroupFact>> Function();

/// What the rules look like right now, without applying anything.
@immutable
class WallpaperSwitchPreview {
  final WallpaperSwitchDecision decision;
  final WallpaperSwitchMoment moment;
  final List<WallpaperSwitchGroupFact> groups;
  final bool groupSwitchLocked;
  final String? lockedGroupId;
  final bool wallpaperDisabled;

  const new({
    required this.decision,
    required this.moment,
    required this.groups,
    required this.groupSwitchLocked,
    required this.lockedGroupId,
    required this.wallpaperDisabled,
  });
}

/// The feature's one controller: load, evaluate, apply, reschedule.
///
/// It runs in whichever isolate owns the work: the app when one is alive (so the
/// page and the engine see the switch immediately), the headless refill isolate
/// otherwise. The database is the only shared state; the edge-trigger memory is
/// stored with the rules so both isolates agree on it.
class WallpaperAutoSwitchService extends ChangeNotifier {
  final AppDatabase? injectedDatabase;
  final WallpaperNetworkReader network;
  final WallpaperSwitchApplier apply;
  final WallpaperSwitchScheduler schedule;
  final WallpaperSwitchAccessNotice accessNotice;
  final WallpaperSwitchGroupsLoader loadGroups;
  final Future<int> Function() pinGeneration;
  final bool Function() groupSwitchLocked;
  final String? Function() lockedGroupId;
  final bool Function() wallpaperDisabled;
  final bool Function() pageDraftDirty;
  final DateTime Function() now;

  /// How long to wait after a connectivity event before reading the network.
  ///
  /// Association is not instant: the SSID is often still the previous one (or
  /// unreadable) in the first moment after the callback.
  final Duration networkSettleDelay;

  new({
    this.injectedDatabase,
    WallpaperNetworkReader? network,
    WallpaperSwitchApplier? apply,
    WallpaperSwitchScheduler? schedule,
    WallpaperSwitchAccessNotice? accessNotice,
    WallpaperSwitchGroupsLoader? loadGroups,
    Future<int> Function()? pinGeneration,
    bool Function()? groupSwitchLocked,
    String? Function()? lockedGroupId,
    bool Function()? wallpaperDisabled,
    bool Function()? pageDraftDirty,
    DateTime Function()? now,
    this.networkSettleDelay = const Duration(seconds: 3),
  }) : network = network ?? const PlatformWallpaperNetworkReader(),
       apply = apply ?? applyWallpaperGroupSwitch,
       schedule = schedule ?? scheduleWallpaperAutoSwitch,
       accessNotice = accessNotice ?? updateWallpaperWifiAccessNotice,
       loadGroups = loadGroups ?? _loadWallpaperGroups,
       pinGeneration = pinGeneration ?? wallpaperLockService.pinGeneration,
       groupSwitchLocked = groupSwitchLocked ?? (() => wallpaperLockService.groupSwitchLocked),
       lockedGroupId = lockedGroupId ?? (() => wallpaperLockService.groupSwitchLockedGroupId),
       wallpaperDisabled = wallpaperDisabled ?? (() => wallpaperEngineLink.isDisabled),
       pageDraftDirty = pageDraftDirty ?? (() => wallpaperGroupController.draftActive && wallpaperGroupController.dirty),
       now = now ?? DateTime.now;

  /// Whether evaluations run in the headless refill isolate.
  ///
  /// There, the schedule call must not replace the unique work that is currently
  /// running (it would cancel the very run asking for the next boundary). The
  /// worker arms the stored instant after the run instead.
  bool headlessSchedules = false;

  AppDatabase? _db;
  bool _loaded = false;
  bool _started = false;
  bool _evaluating = false;
  Future<void> _queue = Future.value();
  WallpaperAutoSwitchSettings _settings = const WallpaperAutoSwitchSettings();
  WallpaperSwitchPreview? _preview;
  DateTime? _nextBoundary;
  Timer? _networkDebounce;
  Timer? _boundaryTimer;
  StreamSubscription<void>? _networkSubscription;

  bool get initialized => _loaded;

  bool get masterEnabled => _settings.masterEnabled;

  List<WallpaperSwitchRule> get rules => _settings.rules;

  WallpaperAutoSwitchState get state => _settings.state;

  /// Re-reads the edge memory another isolate may have written.
  ///
  /// The headless worker is a separate isolate: it consumes a rule and stores
  /// `lastMatchedRuleId` in the database, while this isolate keeps the list it
  /// loaded at startup. Rules and master stay in memory so a page draft is not
  /// clobbered; only the persisted decision state is refreshed.
  Future<void> _refreshPersistedState() async {
    final db = _db;
    if (db == null) return;
    try {
      final stored = await WallpaperAutoSwitchStore(db).load();
      _settings = WallpaperAutoSwitchSettings(masterEnabled: _settings.masterEnabled, rules: _settings.rules, state: stored.state);
    } catch (error, stack) {
      wallpaperAutoSwitchLog.w('failed to refresh the automatic switch state', error, stack);
    }
  }

  /// The last evaluation's snapshot, for the page's live hints.
  WallpaperSwitchPreview? get preview => _preview;

  /// When the background wake-up is due, or null when the clock cannot change
  /// the match.
  DateTime? get nextBoundary => _nextBoundary;

  /// Loads the stored rules once.
  Future<void> init() async {
    if (_loaded) return;
    try {
      final db = _db ??= injectedDatabase ?? await getIt<AppDatabaseProvider>().open();
      _settings = await WallpaperAutoSwitchStore(db).load();
    } catch (error, stack) {
      // A broken store leaves the feature off, never switching from a guess.
      wallpaperAutoSwitchLog.e('failed to load the automatic switch rules', error, stack);
      _settings = const WallpaperAutoSwitchSettings();
    }
    _loaded = true;
    notifyListeners();
  }

  /// Wires the long-lived signals: connectivity changes, lock changes and the
  /// clock. Idempotent, so both the app start and a page open can call it.
  Future<void> start() async {
    await init();
    if (!_started) {
      _started = true;
      _networkSubscription = network.changes.listen((_) => _onNetworkChanged());
      wallpaperLockService.addListener(_onLockChanged);
    }
    await refreshSchedule();
    // A lock change or a resume is also an opportunity: the app may have been
    // away while a window opened.
    await evaluate();
  }

  Future<void> setMaster(bool enabled) async {
    await init();
    if (_settings.masterEnabled == enabled) return;
    _settings = WallpaperAutoSwitchSettings(masterEnabled: enabled, rules: _settings.rules, state: _settings.state);
    await _writeMaster(enabled);
    notifyListeners();
    if (enabled) {
      // Turning the feature on is an explicit action: apply the current match
      // now instead of waiting for its next edge.
      await evaluate(force: true);
    } else {
      await refreshSchedule();
      await _updateAccessNotice(blocked: false);
    }
  }

  /// Inserts or updates [rule] and re-evaluates.
  ///
  /// Saving a rule is the user's explicit intent, so an enabled rule that
  /// matches now is applied at once; a disabled one is stored and does nothing.
  Future<void> saveRule(WallpaperSwitchRule rule) async {
    await init();
    final existing = _settings.rules.where((candidate) => candidate.id == rule.id).firstOrNull;
    final next = <WallpaperSwitchRule>[
      for (final candidate in _settings.rules)
        if (candidate.id != rule.id) candidate else rule,
      if (existing == null) rule,
    ];
    final normalized = [
      for (var index = 0; index < next.length; index++) next[index].copyWith(position: index),
    ];
    await _writeRules(normalized);
    if (rule.enabled) {
      await evaluate(force: true);
    } else {
      await _refreshAccessNotice();
    }
  }

  Future<void> deleteRule(String id) async {
    await init();
    final kept = _settings.rules.where((rule) => rule.id != id).toList();
    final next = [
      for (var index = 0; index < kept.length; index++) kept[index].copyWith(position: index),
    ];
    final clearedMatched = _settings.state.lastMatchedRuleId == id;
    await _writeRules(next);
    if (clearedMatched) {
      await _writeState(_settings.state.copyWith(clearLastMatched: true));
    }
    await evaluate();
  }

  /// Turns one rule on or off without touching its conditions.
  Future<void> setRuleEnabled(String id, bool enabled) async {
    await init();
    WallpaperSwitchRule? updated;
    final next = [
      for (final rule in _settings.rules)
        if (rule.id == id) updated = rule.copyWith(enabled: enabled, updatedAt: now().millisecondsSinceEpoch) else rule,
    ];
    if (updated == null) return;
    await _writeRules(next);
    if (enabled) {
      await evaluate(force: true);
    } else {
      if (_settings.state.lastMatchedRuleId == id) await _writeState(_settings.state.copyWith(clearLastMatched: true));
      await evaluate();
    }
  }

  Future<void> reorderRules(int oldIndex, int newIndex) async {
    await init();
    final rules = [..._settings.rules];
    if (oldIndex < 0 || oldIndex >= rules.length) return;
    final rule = rules.removeAt(oldIndex);
    rules.insert(newIndex.clamp(0, rules.length), rule);
    final normalized = [
      for (var index = 0; index < rules.length; index++) rules[index].copyWith(position: index),
    ];
    await _writeRules(normalized);
    await evaluate();
  }

  /// Applies the current match even if its edge was already consumed.
  Future<WallpaperSwitchDecision> applyNow() => evaluate(force: true);

  /// One evaluation. Serialized: a connectivity event and a timer must never
  /// apply two different rules at the same time.
  Future<WallpaperSwitchDecision> evaluate({bool force = false}) {
    final next = _queue.then((_) => _evaluateOnce(force: force));
    _queue = next.then((_) {}, onError: (Object _) {});
    return next;
  }

  Future<WallpaperSwitchDecision> _evaluateOnce({required bool force}) async {
    await init();
    await _refreshPersistedState();
    if (_evaluating) {
      // Only reachable if a caller bypassed the queue; the guard keeps a runaway
      // listener from stacking evaluations.
      return const WallpaperSwitchDecision(skip: WallpaperSwitchSkip.invalid);
    }
    _evaluating = true;
    try {
      final moment = (await network.read()).toMoment(now());
      final groups = await loadGroups();
      final generation = await pinGeneration();
      final locked = groupSwitchLocked();
      final lockedGroup = lockedGroupId();
      final disabled = wallpaperDisabled();
      await _updateAccessNotice(
        blocked: _settings.masterEnabled && !disabled && wallpaperSwitchWifiAccessBlocked(rules: _settings.rules, moment: moment),
      );
      final decision = decideWallpaperSwitch(
        rules: _settings.rules,
        state: _settings.state,
        moment: moment,
        groups: groups,
        masterEnabled: _settings.masterEnabled,
        wallpaperDisabled: disabled,
        groupSwitchLocked: locked,
        lockedGroupId: lockedGroup,
        lockGeneration: generation,
        pageDraftDirty: pageDraftDirty(),
        force: force,
      );
      _preview = WallpaperSwitchPreview(
        decision: decision,
        moment: moment,
        groups: groups,
        groupSwitchLocked: locked,
        lockedGroupId: lockedGroup,
        wallpaperDisabled: disabled,
      );
      wallpaperAutoSwitchLog.d(
        'evaluate ${describeSwitchMoment(moment)} match=${decision.rule?.id} skip=${decision.skip?.name} current=${groups.where((group) => group.current).map((group) => group.id).join(',')}',
      );
      final rule = decision.rule;
      if (rule != null && decision.applies) {
        var applied = false;
        try {
          applied = await apply(rule.targetGroupId);
        } catch (error, stack) {
          wallpaperAutoSwitchLog.e('failed to switch to group ${rule.targetGroupId}', error, stack);
        }
        if (!applied) {
          wallpaperAutoSwitchLog.w('the engine refused the switch to group ${rule.targetGroupId}');
        }
        if (applied) {
          // An override the user authorized keeps the lock, but on the group now
          // showing: a lock pointing at a group that is no longer on screen would
          // freeze the group buttons with nothing to protect.
          if (locked && lockedGroup != rule.targetGroupId) {
            try {
              await wallpaperLockService.init();
              await wallpaperLockService.lockGroup(rule.targetGroupId);
            } catch (error, stack) {
              wallpaperAutoSwitchLog.w('failed to move the group lock to ${rule.targetGroupId}', error, stack);
            }
          }
          await _writeState(
            _settings.state.copyWith(
              lastMatchedRuleId: rule.id,
              lastAppliedRuleId: rule.id,
              lastAppliedAt: now().millisecondsSinceEpoch,
            ),
          );
          wallpaperAutoSwitchLog.i('applied rule=${rule.id} group=${rule.targetGroupId}');
        }
      } else if (decision.consumesEdge) {
        if (_settings.state.lastMatchedRuleId != rule!.id) {
          await _writeState(_settings.state.copyWith(lastMatchedRuleId: rule.id));
        }
      } else if (decision.skip == WallpaperSwitchSkip.noMatch) {
        if (_settings.state.lastMatchedRuleId != null) {
          await _writeState(_settings.state.copyWith(clearLastMatched: true));
        }
      } else if (decision.skip != null) {
        wallpaperAutoSwitchLog.d('rule=${rule?.id} not applied: ${decision.skip!.name}');
      }
      await refreshSchedule();
      notifyListeners();
      return decision;
    } catch (error, stack) {
      // A failing evaluation must not crash the caller: the next event retries,
      // and the page keeps describing the last snapshot.
      wallpaperAutoSwitchLog.e('failed to evaluate the automatic switch rules', error, stack);
      return const WallpaperSwitchDecision(skip: WallpaperSwitchSkip.invalid);
    } finally {
      _evaluating = false;
    }
  }

  Future<void> _refreshAccessNotice() async {
    try {
      final moment = (await network.read()).toMoment(now());
      await _updateAccessNotice(
        blocked: _settings.masterEnabled && !wallpaperDisabled() && wallpaperSwitchWifiAccessBlocked(rules: _settings.rules, moment: moment),
      );
    } catch (error, stack) {
      wallpaperAutoSwitchLog.w('failed to refresh the Wi-Fi access notice', error, stack);
    }
  }

  Future<void> _updateAccessNotice({required bool blocked}) async {
    try {
      await accessNotice(blocked: blocked);
    } catch (error, stack) {
      wallpaperAutoSwitchLog.w('failed to update the Wi-Fi access notice', error, stack);
    }
  }

  /// Recomputes the next clock boundary and hands it to the native scheduler.
  Future<void> refreshSchedule() async {
    await init();
    final boundary = _settings.masterEnabled ? nextWallpaperSwitchBoundary(rules: _settings.rules, now: now()) : null;
    _nextBoundary = boundary;
    final watchNetwork = _settings.masterEnabled && wallpaperSwitchWatchesNetwork(_settings.rules);
    _armBoundaryTimer(boundary);
    try {
      await schedule(nextAtMillis: boundary?.millisecondsSinceEpoch, watchNetwork: watchNetwork, arm: !headlessSchedules);
    } catch (error, stack) {
      // A failing channel call must not break the evaluation; the next start
      // re-schedules.
      wallpaperAutoSwitchLog.w('failed to schedule the next automatic switch', error, stack);
    }
  }

  void _armBoundaryTimer(DateTime? boundary) {
    _boundaryTimer?.cancel();
    _boundaryTimer = null;
    if (boundary == null) return;
    final delay = boundary.difference(now());
    if (delay.isNegative) return;
    // The extra second keeps the timer outside the boundary itself, where the
    // matcher still sees the previous window.
    _boundaryTimer = Timer(delay + const Duration(seconds: 1), () {
      unawaited(evaluate());
    });
  }

  void _onNetworkChanged() {
    _networkDebounce?.cancel();
    _networkDebounce = Timer(networkSettleDelay, () {
      unawaited(evaluate());
    });
  }

  void _onLockChanged() {
    unawaited(evaluate());
  }

  Future<void> _writeRules(List<WallpaperSwitchRule> rules) async {
    _settings = WallpaperAutoSwitchSettings(masterEnabled: _settings.masterEnabled, rules: rules, state: _settings.state);
    notifyListeners();
    final db = _db;
    if (db == null) return;
    await WallpaperAutoSwitchStore(db).saveRules(rules);
  }

  Future<void> _writeMaster(bool enabled) async {
    final db = _db;
    if (db == null) return;
    await WallpaperAutoSwitchStore(db).saveMaster(enabled: enabled);
  }

  Future<void> _writeState(WallpaperAutoSwitchState state) async {
    _settings = WallpaperAutoSwitchSettings(masterEnabled: _settings.masterEnabled, rules: _settings.rules, state: state);
    final db = _db;
    if (db == null) return;
    await WallpaperAutoSwitchStore(db).saveState(state);
  }

  @override
  void dispose() {
    _networkSubscription?.cancel();
    _networkDebounce?.cancel();
    _boundaryTimer?.cancel();
    wallpaperLockService.removeListener(_onLockChanged);
    super.dispose();
  }

  static Future<List<WallpaperSwitchGroupFact>> _loadWallpaperGroups() async {
    await wallpaperGroupController.init();
    return [
      for (final group in wallpaperGroupController.groups) WallpaperSwitchGroupFact(id: group.id, enabled: group.enabled, current: group.current),
    ];
  }
}

/// The process-wide service (the same singleton style as the other controllers).
final wallpaperAutoSwitchService = WallpaperAutoSwitchService();
