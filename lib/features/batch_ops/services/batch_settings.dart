import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_run_history.dart';
import 'package:aves/features/batch_ops/model/preset_save_binding.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_store.dart';
import 'package:aves/services/common/services.dart';
import 'package:flutter/foundation.dart';

/// Small, cached view of the batch settings that are not part of the v1/v2
/// settings catalog.
///
/// They live in `appMeta` (the fork's key/value bookkeeping) because both are
/// run-time facts rather than user preferences with a default: the result mode
/// is read on every recorded item, and the pin marker must survive a preference
/// reset without re-pinning a folder the user unpinned.
class BatchSettings extends ChangeNotifier {
  static const String resultModeKey = 'batch.resultMode';
  static const String resultsPinnedKey = 'batch.resultsPinned';
  static const String shareRetentionDaysKey = 'batch.shareRetentionDays';
  static const String shareIntroSeenKey = 'batch.shareIntroSeen';
  static const String shareCopyButtonVisibleKey = 'batch.shareCopyButtonVisible';
  static const String shareCopySilentKey = 'batch.shareCopySilent';
  static const String groupedShareCopySilentKey = 'wallpaper.groupedShareCopySilent';
  static const String actionOrderKey = 'batch.actionOrder';
  static const String presetBindingsMigratedKey = 'batch.presetBindingsMigrated';
  static const String doneAutoCloseKey = 'batch.doneAutoClose';
  static const String runHistoryLimitKey = 'batch.runHistoryLimit';
  static const String presetSerialReuseGapsKey = 'batch.presetSerialReuseGaps';

  /// The stored key for one entry point's save policy.
  static String presetSaveBindingKey(BatchProfileKind kind) => 'batch.presetSaveBinding.${kind.name}';

  /// The preset id bound to one shortcut.
  ///
  /// Bindings are stored per entry point rather than per row: the preset pool is
  /// global, so the same row can serve several shortcuts or each can own a
  /// different row.
  static String boundPresetKey(BatchProfileKind kind) => 'batch.boundPreset.${kind.name}';

  /// Retention choices for the share folder, in days; `0` keeps output forever.
  static const List<int> shareRetentionOptions = [0, 1, 7, 30];

  /// A week covers the usual "process, share, come back later" window without
  /// letting the temporary folder grow unbounded.
  static const int defaultShareRetentionDays = 7;

  final AppDatabaseProvider? provider;

  new({this.provider});

  BatchResultMode _resultMode = BatchResultMode.replacePrevious;
  int _shareRetentionDays = defaultShareRetentionDays;
  bool _shareCopyButtonVisible = true;
  bool _shareCopySilent = false;
  bool _groupedShareCopySilent = true;
  bool _doneAutoClose = false;
  int _runHistoryLimit = BatchRunHistoryLimit.defaultLimit;
  bool _presetSerialReuseGaps = false;
  final Map<BatchProfileKind, PresetSaveBinding> _presetSaveBindings = {};
  final Map<BatchProfileKind, String?> _boundPresetIds = {};
  List<BatchToolKind> _actionOrder = const [];
  bool _presetBindingsMigrated = false;
  bool _loaded = false;
  Future<void>? _loading;

  BatchResultMode get resultMode => _resultMode;

  int get shareRetentionDays => _shareRetentionDays;

  /// The preset a shortcut should run, or null when none was ever bound.
  String? boundPresetId(BatchProfileKind kind) => _boundPresetIds[kind];

  /// Whether the old per-kind `isActive` rows were already turned into bindings.
  ///
  /// A marker is needed because a user can delete the bound preset: a null
  /// binding after the migration must stay null, not re-adopt an old active row.
  bool get presetBindingsMigrated => _presetBindingsMigrated;

  /// The user's global action order, empty until they drag a row.
  ///
  /// The view owns the catalog order and appends any kind this list omits, so a
  /// newer tool still appears after an upgrade.
  List<BatchToolKind> get actionOrder => _actionOrder;

  /// Whether the normal action surfaces offer the independent Share copy button.
  bool get shareCopyButtonVisible => _shareCopyButtonVisible;

  /// Whether the normal Share copy action skips its confirmation panel.
  bool get shareCopySilent => _shareCopySilent;

  /// Whether the grouped wallpaper pad's Share copy action skips confirmation.
  bool get groupedShareCopySilent => _groupedShareCopySilent;

  /// Whether the progress dialog closes itself as soon as a run is done.
  ///
  /// Off by default: the first completed run keeps its completion page so the
  /// user can see what was written and opt into auto-closing it.
  bool get doneAutoClose => _doneAutoClose;

  /// How many ad-hoc normal batch runs the history keeps; `0` turns it off.
  int get runHistoryLimit => _runHistoryLimit;

  /// Whether a new preset fills the lowest free serial instead of taking the
  /// next monotonic one. Off by default: a deleted number is not reused, so two
  /// different presets never share a name in the list or in a history row.
  bool get presetSerialReuseGaps => _presetSerialReuseGaps;

  /// Whether saving a preset also binds it to [kind].
  ///
  /// The default preserves the per-entry behaviour: the grouped wallpaper pad is
  /// the entry point whose editor is also its picker, so it binds on any save;
  /// batch and share keep their own radio list and only bind a new row.
  PresetSaveBinding presetSaveBinding(BatchProfileKind kind) => _presetSaveBindings[kind] ?? PresetSaveBinding.defaultFor(kind);

  /// Reads a stored retention choice, falling back to the default.
  ///
  /// Only an offered value is honoured: a hand-edited or older row must not
  /// silently disable the cleanup or pick an arbitrary window.
  static int parseShareRetentionDays(String? value) {
    final days = int.tryParse(value ?? '');
    return days != null && shareRetentionOptions.contains(days) ? days : defaultShareRetentionDays;
  }

  /// Reads the stored action order, dropping tool names this build no longer has.
  /// Reads the stored run-history limit, falling back to the default for a
  /// missing or malformed row.
  static int parseRunHistoryLimit(String? value) {
    final limit = int.tryParse(value ?? '');
    return limit == null ? BatchRunHistoryLimit.defaultLimit : BatchRunHistoryLimit.sanitize(limit);
  }

  static List<BatchToolKind> parseActionOrder(String? value) {
    if (value == null || value.isEmpty) return const [];
    return value.split(',').map(BatchToolKind.tryParse).whereType<BatchToolKind>().toList(growable: false);
  }

  /// Loads the persisted values once; concurrent callers share the attempt.
  Future<void> ensureLoaded() {
    if (_loaded) return Future.value();
    return _loading ??= _load();
  }

  Future<void> _load() async {
    try {
      final meta = AppMetaStore(await (provider ?? getIt<AppDatabaseProvider>()).open());
      final bindingKeys = {for (final kind in BatchProfileKind.values) boundPresetKey(kind)};
      final saveBindingKeys = {for (final kind in BatchProfileKind.values) presetSaveBindingKey(kind)};
      final values = await meta.read({
        resultModeKey,
        shareRetentionDaysKey,
        shareCopyButtonVisibleKey,
        shareCopySilentKey,
        groupedShareCopySilentKey,
        actionOrderKey,
        presetBindingsMigratedKey,
        doneAutoCloseKey,
        runHistoryLimitKey,
        presetSerialReuseGapsKey,
        ...bindingKeys,
        ...saveBindingKeys,
      });
      _resultMode = BatchResultMode.parse(values[resultModeKey]);
      _shareRetentionDays = parseShareRetentionDays(values[shareRetentionDaysKey]);
      _shareCopyButtonVisible = _parseBool(values[shareCopyButtonVisibleKey], defaultValue: true);
      _shareCopySilent = _parseBool(values[shareCopySilentKey], defaultValue: false);
      _groupedShareCopySilent = _parseBool(values[groupedShareCopySilentKey], defaultValue: true);
      _doneAutoClose = _parseBool(values[doneAutoCloseKey], defaultValue: false);
      _runHistoryLimit = parseRunHistoryLimit(values[runHistoryLimitKey]);
      _presetSerialReuseGaps = _parseBool(values[presetSerialReuseGapsKey], defaultValue: false);
      for (final kind in BatchProfileKind.values) {
        _presetSaveBindings[kind] = PresetSaveBinding.tryParse(values[presetSaveBindingKey(kind)]) ?? PresetSaveBinding.defaultFor(kind);
      }
      for (final kind in BatchProfileKind.values) {
        final id = values[boundPresetKey(kind)];
        _boundPresetIds[kind] = id == null || id.isEmpty ? null : id;
      }
      _actionOrder = parseActionOrder(values[actionOrderKey]);
      _presetBindingsMigrated = values[presetBindingsMigratedKey] == 'true';
    } catch (error, stack) {
      // A settings read must never block a run: fall back to the defaults.
      batchLog.w('failed to read batch settings', error, stack);
    } finally {
      _loaded = true;
      _loading = null;
      notifyListeners();
    }
  }

  Future<void> setResultMode(BatchResultMode mode) async {
    if (_resultMode == mode) return;
    _resultMode = mode;
    notifyListeners();
    await _write({resultModeKey: mode.name});
  }

  Future<void> setShareRetentionDays(int days) async {
    if (_shareRetentionDays == days || !shareRetentionOptions.contains(days)) return;
    _shareRetentionDays = days;
    notifyListeners();
    await _write({shareRetentionDaysKey: '$days'});
  }

  Future<void> setShareCopyButtonVisible(bool value) async {
    if (_shareCopyButtonVisible == value) return;
    _shareCopyButtonVisible = value;
    notifyListeners();
    await _write({shareCopyButtonVisibleKey: '$value'});
  }

  Future<void> setShareCopySilent(bool value) async {
    if (_shareCopySilent == value) return;
    _shareCopySilent = value;
    notifyListeners();
    await _write({shareCopySilentKey: '$value'});
  }

  Future<void> setGroupedShareCopySilent(bool value) async {
    if (_groupedShareCopySilent == value) return;
    _groupedShareCopySilent = value;
    notifyListeners();
    await _write({groupedShareCopySilentKey: '$value'});
  }

  Future<void> setDoneAutoClose(bool value) async {
    if (_doneAutoClose == value) return;
    _doneAutoClose = value;
    notifyListeners();
    await _write({doneAutoCloseKey: '$value'});
  }

  Future<void> setRunHistoryLimit(int limit) async {
    final value = BatchRunHistoryLimit.sanitize(limit);
    if (_runHistoryLimit == value) return;
    _runHistoryLimit = value;
    notifyListeners();
    await _write({runHistoryLimitKey: '$value'});
  }

  Future<void> setPresetSerialReuseGaps(bool value) async {
    if (_presetSerialReuseGaps == value) return;
    _presetSerialReuseGaps = value;
    notifyListeners();
    await _write({presetSerialReuseGapsKey: '$value'});
  }

  Future<void> setPresetSaveBinding(BatchProfileKind kind, PresetSaveBinding mode) async {
    if (presetSaveBinding(kind) == mode) return;
    _presetSaveBindings[kind] = mode;
    notifyListeners();
    await _write({presetSaveBindingKey(kind): mode.name});
  }

  Future<void> setBoundPresetId(BatchProfileKind kind, String? id) async {
    if (_boundPresetIds[kind] == id) return;
    _boundPresetIds[kind] = id;
    notifyListeners();
    await _write({boundPresetKey(kind): id ?? ''});
  }

  Future<void> setActionOrder(List<BatchToolKind> order) async {
    if (listEquals(_actionOrder, order)) return;
    _actionOrder = List.unmodifiable(order);
    notifyListeners();
    await _write({actionOrderKey: order.map((kind) => kind.name).join(',')});
  }

  Future<void> markPresetBindingsMigrated() async {
    if (_presetBindingsMigrated) return;
    _presetBindingsMigrated = true;
    notifyListeners();
    await _write({presetBindingsMigratedKey: 'true'});
  }

  static bool _parseBool(String? value, {required bool defaultValue}) => value == null ? defaultValue : value == 'true';

  /// Whether the one-time share explainer has been shown.
  ///
  /// The marker lives in `appMeta`, like the results pin, so resetting the
  /// preferences does not teach the same folder twice.
  Future<bool> hasSeenShareIntro() async {
    try {
      final meta = AppMetaStore(await (provider ?? getIt<AppDatabaseProvider>()).open());
      final values = await meta.read({shareIntroSeenKey});
      return values[shareIntroSeenKey] == 'true';
    } catch (error, stack) {
      batchLog.w('failed to read the share explainer marker', error, stack);
      // A missing marker must not block the run; the dialog is the lesser cost.
      return false;
    }
  }

  Future<void> markShareIntroSeen() => _write({shareIntroSeenKey: 'true'});

  /// Claims the one-time "pin the results folder" action.
  ///
  /// Returns true only for the first successful run on this install. The marker
  /// is written before the caller pins, so a user who unpins the folder later is
  /// not overruled by a second claim.
  Future<bool> claimResultsPin() async {
    final meta = AppMetaStore(await (provider ?? getIt<AppDatabaseProvider>()).open());
    final values = await meta.read({resultsPinnedKey});
    if (values[resultsPinnedKey] == 'true') return false;
    await meta.write({resultsPinnedKey: 'true'});
    return true;
  }

  Future<void> _write(Map<String, String> values) async {
    try {
      final meta = AppMetaStore(await (provider ?? getIt<AppDatabaseProvider>()).open());
      await meta.write(values);
    } catch (error, stack) {
      batchLog.w('failed to write batch settings', error, stack);
    }
  }
}

/// Process-wide instance: the recorder, the settings page and the run sheet must
/// see the same cached mode.
final BatchSettings batchSettings = BatchSettings();
