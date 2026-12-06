import 'dart:async';

import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/db/batch_run_history_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/model/batch_presets.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_run_history.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/batch_ops/view/batch_action_editor.dart';
import 'package:aves/features/batch_ops/view/batch_action_list.dart';
import 'package:aves/features/batch_ops/view/batch_preset_catalog.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/batch_ops/view/batch_results_page.dart';
import 'package:aves/features/batch_ops/view/batch_run_history_dialog.dart';
import 'package:aves/features/batch_ops/view/batch_share_runner.dart';
import 'package:aves/features/batch_ops/view/batch_sink_name.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/behaviour/pop/scope.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// What the editor hands back.
@immutable
class BatchEditorOutcome {
  /// The run the user asked for; null in edit mode.
  final BatchRunSelection? selection;

  /// The row last saved, for the triage pad's slot.
  final String? lastSavedId;

  const new({this.selection, this.lastSavedId});
}

/// Entry point for the normal Batch process action.
Future<void> startBatch(
  BuildContext context,
  Set<AvesEntry> entries, {
  String initialSinkId = BatchSink.resultsId,
  String? initialPresetId,
  List<BatchAction>? presetActions,
}) async {
  final l10n = context.l10n;
  final images = entries.where((entry) => entry.isImage && !entry.isRaw).toSet();
  // An empty set is the browsing entry point: open the editor to prepare
  // presets. A non-empty set with no usable image is a real refusal.
  if (images.isEmpty && entries.isNotEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(initialSinkId == BatchSink.resultsId ? l10n.batchNoImageFeedback : l10n.batchShareNoImageFeedback)));
    return;
  }

  await batchSettings.ensureLoaded();
  if (!context.mounted) return;
  final outcome = await Navigator.of(context).push<BatchEditorOutcome>(
    MaterialPageRoute(
      settings: const RouteSettings(name: BatchEditorPage.routeName),
      builder: (_) => BatchEditorPage(
        kind: BatchProfileKind.batch,
        entries: images.isEmpty ? null : images,
        initialSinkId: initialSinkId,
        initialPresetId: initialPresetId,
        presetActions: presetActions,
      ),
    ),
  );
  final selection = outcome?.selection;
  if (selection == null || !context.mounted) return;
  final sink = await batchSinkService.resolve(selection.sinkId);
  if (!context.mounted) return;
  await runBatchSelection(context, images, sink: sink, actions: selection.actions, recordHistory: selection.recordHistory);
}

/// The one editor every entry point shares.
///
/// It edits the whole preset pool (switch, add, delete, save, save as new, use)
/// and, when [entries] is not null, also runs the result. The normal batch
/// action opens it directly; share and wallpaper open it from their info panel;
/// settings and the triage pad open it without entries.
class BatchEditorPage extends StatefulWidget {
  static const routeName = '/settings/batch/editor';

  final BatchProfileKind kind;
  final BatchProfile? profile;
  final Set<AvesEntry>? entries;
  final String? initialSinkId;
  final String? initialPresetId;
  final List<BatchAction>? presetActions;
  final bool bindEntryPoint;

  const new({
    super.key,
    required this.kind,
    this.profile,
    this.entries,
    this.initialSinkId,
    this.initialPresetId,
    this.presetActions,
    this.bindEntryPoint = true,
  });

  @override
  State<BatchEditorPage> createState() => _BatchEditorPageState();
}

class _BatchEditorPageState extends State<BatchEditorPage> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();

  List<BatchProfile> _profiles = const [];
  List<BatchSink> _sinks = const [];
  List<BatchRunHistoryEntry>? _history;
  BatchProfile? _selected;
  bool _isNew = true;
  bool _initialized = false;
  bool _applying = false;
  bool _dirty = false;
  bool _saving = false;
  DateTime _createdAt = DateTime.now();
  String _defaultDescriptionText = '';
  int? _suggestedSerial;
  List<BatchAction> _actions = const [];
  BatchAction _output = const BatchAction(kind: BatchToolKind.output, settings: {'mode': 'none'}, enabled: false);
  String _sinkId = BatchSink.resultsId;
  String? _boundId;
  String? _lastSavedId;
  String _initialSinkId = BatchSink.resultsId;
  String? _initialPresetId;
  List<BatchAction>? _initialPresetActions;

  bool get _isRun => widget.entries != null;
  bool get _canBind => widget.bindEntryPoint && widget.kind != BatchProfileKind.triage;
  bool get _canDelete => _selected != null && !_isNew;
  bool get _canUse => _canBind && _selected != null && !_isNew;

  /// The empty normal-batch seed is a starting point, not a row to overwrite.
  bool get _isProtectedDefault =>
      _selected?.id == BatchProfileStore.defaultProfileId && _selected?.kind == BatchProfileKind.batch && (_selected?.actions.isEmpty ?? true);

  bool get _canUpdate => _selected != null && !_isNew && !_isProtectedDefault;

  bool get _hasProcess => _actions.any((action) => action.enabled && action.producesRunOutput);

  BatchSink? get _sink => _sinks.firstWhereOrNull((sink) => sink.id == _effectiveSinkId);

  String get _effectiveSinkId => _output.outputMode == BatchOutputMode.sink && _output.outputSinkId.isNotEmpty ? _output.outputSinkId : _sinkId;

  List<BatchAction> get _chain => [..._actions, _output];

  List<BatchAction> get _enabledChain => _chain.where((action) => action.enabled && action.isConfigured).toList(growable: false);

  @override
  void initState() {
    super.initState();
    _name.addListener(_markDirty);
    _description.addListener(_markDirty);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    unawaited(_load());
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (_applying || _saving || _dirty) return;
    _dirty = true;
  }

  Future<void> _load() async {
    try {
      await batchSettings.ensureLoaded();
      final sinks = await batchSinkService.sinks();
      final profiles = await batchPresetService.profiles();
      if (!mounted) return;
      final requestedSink = widget.initialSinkId ?? BatchSink.defaultIdForKind(widget.kind.name);
      setState(() {
        _sinks = sinks;
        _profiles = profiles;
        _sinkId = sinks.any((sink) => sink.id == requestedSink) ? requestedSink : BatchSink.defaultIdForKind(widget.kind.name);
        _boundId = _canBind ? batchSettings.boundPresetId(widget.kind) : null;
        _initialSinkId = _sinkId;
        _initialPresetId = widget.initialPresetId;
        _initialPresetActions = widget.presetActions;
      });
      await _loadHistory();
      if (!mounted) return;
      await _chooseInitial();
    } catch (_) {
      if (mounted) setState(() => _profiles = const []);
    }
  }

  Future<void> _loadHistory() async {
    if (!_isRun) return;
    try {
      final db = await getIt<AppDatabaseProvider>().open();
      final history = await BatchRunHistoryStore(db).list(limit: batchSettings.runHistoryLimit);
      if (mounted) setState(() => _history = history);
    } catch (_) {
      if (mounted) setState(() => _history = const []);
    }
  }

  Future<void> _chooseInitial() async {
    if (!mounted) return;
    final presetActions = _initialPresetActions;
    if (presetActions != null) {
      setState(() {
        _applyChain(presetActions);
        if (_initialPresetId != null) {
          _selected = _profiles.firstWhereOrNull((profile) => profile.id == _initialPresetId);
          _isNew = _selected == null;
          _lastSavedId = _selected?.id;
          _applyProfileFields(_selected);
        }
        _dirty = false;
      });
      return;
    }

    BatchProfile? profile = widget.profile;
    final requestedId = _initialPresetId;
    if (profile == null && requestedId != null) profile = _profiles.firstWhereOrNull((candidate) => candidate.id == requestedId);
    // A run has no row passed in: it starts from the shortcut's binding.
    if (profile == null && _isRun) profile = await batchPresetService.boundProfile(widget.kind);
    if (!mounted) return;
    setState(() {
      if (profile != null) {
        _applyProfile(profile, notify: false);
      } else {
        _applyEmpty();
      }
    });
  }

  /// The output row a chain without one starts with.
  ///
  /// A share or wallpaper copy has always been "an empty chain into its sink",
  /// so its output is on by default; the normal batch starts with no output
  /// until an image action or the user turns it on.
  BatchAction _defaultOutputFor(BatchProfileKind kind, String sinkId) {
    final enabled = kind == BatchProfileKind.share || kind == BatchProfileKind.groupedWallpaper;
    return BatchActions.outputSink(sinkId).copyWith(enabled: enabled);
  }

  void _applyProfileFields(BatchProfile? profile) {
    _createdAt = profile?.createdAt ?? DateTime.now();
    _defaultDescriptionText = batchPresetDefaultDescription(context, _createdAt);
    _applying = true;
    _name.text = profile == null ? '' : (profile.name.isEmpty ? batchPresetDisplayName(context, profile) : profile.name);
    _description.text = profile == null ? _defaultDescriptionText : (profile.description.isNotEmpty ? profile.description : _defaultDescriptionText);
    _applying = false;
    _sinkId = profile?.sinkId ?? _initialSinkId;
  }

  void _applyEmpty() {
    _selected = null;
    _isNew = true;
    _lastSavedId = null;
    _applyProfileFields(null);
    final defaults = _orderedDefaults(batchSettings.actionOrder);
    _actions = defaults;
    _output = _defaultOutputFor(widget.kind, _sinkId);
    _dirty = false;
    unawaited(_loadNewDefaults());
  }

  void _applyProfile(BatchProfile profile, {bool notify = true}) {
    void apply() {
      _selected = profile;
      _isNew = false;
      _lastSavedId = profile.id;
      _applyProfileFields(profile);
      _applyChain(profile.actions);
      _dirty = false;
    }

    if (notify) {
      setState(apply);
    } else {
      apply();
    }
  }

  void _applyChain(List<BatchAction> chain) {
    final normalized = normalizeBatchActions(chain);
    final output = normalized.firstWhereOrNull((action) => action.isOutput);
    final rest = normalized.where((action) => !action.isOutput).toList(growable: false);
    _actions = _orderedFromChain(rest);
    if (output == null) {
      // A chain that processes pixels needs somewhere to write; a saved chain
      // from before the output action still runs into the caller's sink.
      final base = _defaultOutputFor(widget.kind, _sinkId);
      final hasProcess = _actions.any((action) => action.enabled && action.producesRunOutput);
      _output = hasProcess ? base.copyWith(enabled: true) : base;
    } else {
      _output = output;
    }
    if (_output.outputMode == BatchOutputMode.sink && _output.outputSinkId.isNotEmpty) _sinkId = _output.outputSinkId;
  }

  /// One row per runnable tool, in the user's saved order, all disabled.
  List<BatchAction> _orderedDefaults(List<BatchToolKind> order) {
    final byKind = {for (final info in batchRunnableCatalog) info.kind: info.createDefault().copyWith(enabled: false)};
    final actions = <BatchAction>[];
    for (final kind in order) {
      final action = byKind.remove(kind);
      if (action != null) actions.add(action);
    }
    for (final info in batchRunnableCatalog) {
      final action = byKind.remove(info.kind);
      if (action != null) actions.add(action);
    }
    return actions;
  }

  List<BatchAction> _orderedFromChain(List<BatchAction> chain) {
    final byKind = {for (final info in batchRunnableCatalog) info.kind: info.createDefault().copyWith(enabled: false)};
    final actions = <BatchAction>[];
    for (final action in chain) {
      if (byKind.remove(action.kind) != null) actions.add(action);
    }
    for (final info in batchRunnableCatalog) {
      final action = byKind.remove(info.kind);
      if (action != null) actions.add(action);
    }
    return actions;
  }

  Future<void> _loadNewDefaults() async {
    try {
      final serial = await batchPresetService.peekNextSerial();
      if (!mounted) return;
      _suggestedSerial = serial;
      if (_name.text.isEmpty) {
        _applying = true;
        _name.text = batchPresetDefaultName(context, serial);
        _applying = false;
      }
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _selectProfile(BatchProfile? profile) async {
    if ((_selected?.id == profile?.id) && _isNew == (profile == null)) return;
    if (!await _guardUnsaved()) return;
    if (!mounted) return;
    if (profile == null) {
      _applyEmpty();
    } else {
      _applyProfile(profile);
    }
  }

  Future<void> _edit(int index) async {
    final edited = await showBatchActionEditor(context, _actions[index]);
    if (edited == null || !mounted) return;
    setState(() {
      _actions[index] = edited.copyWith(enabled: true);
      _dirty = true;
      _syncOutputWithChain();
    });
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      reorderBatchItems(_actions, oldIndex, newIndex);
      _dirty = true;
    });
    unawaited(batchSettings.setActionOrder(_actions.map((action) => action.kind).toList(growable: false)));
  }

  void _setEnabled(int index, bool value) {
    setState(() {
      _actions[index] = _actions[index].copyWith(enabled: value);
      _dirty = true;
      _syncOutputWithChain();
    });
  }

  /// A process action needs a destination; turn the output row on with the
  /// caller's sink when it was off, but never force it back off.
  void _syncOutputWithChain() {
    if (!_hasProcess || _output.enabled) return;
    _output = (_output.outputMode == BatchOutputMode.none ? BatchActions.outputSink(_sinkId) : _output).copyWith(enabled: true);
  }

  void _applyPreset(BatchPreset preset) {
    final saved = {for (final action in batchPresetActions(preset)) action.kind: action};
    final defaults = {for (final info in batchRunnableCatalog) info.kind: info.createDefault().copyWith(enabled: false)};
    setState(() {
      for (var index = 0; index < _actions.length; index++) {
        final kind = _actions[index].kind;
        final presetAction = saved[kind];
        _actions[index] = presetAction != null ? presetAction.copyWith(enabled: true) : defaults[kind]!;
      }
      _dirty = true;
      _syncOutputWithChain();
    });
  }

  Future<void> _openHistory() async {
    final entries = _history ?? const <BatchRunHistoryEntry>[];
    final entry = await showBatchRunHistoryDialog(context, entries: entries);
    if (entry == null || !mounted) return;
    setState(() {
      _selected = null;
      _isNew = true;
      _lastSavedId = null;
      _applyProfileFields(null);
      _sinkId = entry.sinkId;
      _applyChain(entry.actions);
      _dirty = true;
    });
  }

  Future<void> _openResults() => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => BatchResultsPage(initialSinkId: _effectiveSinkId)),
  );

  String _profileName(BatchProfile? profile) => batchPresetDisplayName(context, profile);

  Future<bool> _guardUnsaved() async {
    if (!_dirty) return true;
    final action = await showDialog<_UnsavedAction>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.batchPresetUnsavedTitle),
        content: Text(context.l10n.batchPresetUnsavedBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(_UnsavedAction.cancel), child: Text(context.l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(_UnsavedAction.discard), child: Text(context.l10n.batchPresetDiscard)),
          FilledButton(onPressed: () => Navigator.of(context).pop(_UnsavedAction.save), child: Text(context.l10n.saveTooltip)),
        ],
      ),
    );
    switch (action) {
      case _UnsavedAction.save:
        return _save();
      case _UnsavedAction.discard:
        if (mounted) setState(() => _dirty = false);
        return true;
      case _UnsavedAction.cancel:
      case null:
        return false;
    }
  }

  Future<void> _requestClose() async {
    if (_saving) return;
    if (!await _guardUnsaved()) return;
    if (!mounted) return;
    Navigator.of(context).pop(BatchEditorOutcome(selection: null, lastSavedId: _lastSavedId));
  }

  Future<void> _promptProtectedDefault() async {
    final saveAsNew = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.batchPresetDefaultLockedTitle),
        content: Text(context.l10n.batchPresetDefaultLockedBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(context.l10n.cancelTooltip)),
          FilledButton(onPressed: () => Navigator.of(context).pop(true), child: Text(context.l10n.batchPresetSaveAsNew)),
        ],
      ),
    );
    if (saveAsNew == true && mounted) await _saveAsNew();
  }

  Future<void> _saveAction({bool asNew = false}) async {
    if (asNew) {
      await _saveAsNew();
      return;
    }
    if (_isProtectedDefault) {
      await _promptProtectedDefault();
      return;
    }
    if (_canUpdate) await _save();
  }

  Future<void> _saveAsNew() async {
    if (_saving) return;
    final serial = await batchPresetService.peekNextSerial();
    if (!mounted) return;
    // The name already typed in the page is the best suggestion; the serial is
    // the fallback for a fresh form.
    final typed = _name.text.trim();
    final initialName = typed.isEmpty || (_suggestedSerial != null && typed == batchPresetDefaultName(context, _suggestedSerial!)) ? batchPresetDefaultName(context, serial) : typed;
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _PresetNameDialog(initialName: initialName),
    );
    if (name == null || !mounted) return;
    _applying = true;
    _name.text = name;
    _applying = false;
    await _save(asNew: true);
  }

  Future<bool> _save({bool asNew = false}) async {
    if (_saving) return false;
    if (_isProtectedDefault && !asNew) {
      await _promptProtectedDefault();
      return false;
    }
    setState(() => _saving = true);
    try {
      final store = BatchProfileStore(await getIt<AppDatabaseProvider>().open());
      final profiles = await batchPresetService.profiles();
      await batchSettings.ensureLoaded();
      if (!mounted) return false;
      final now = DateTime.now();
      final existing = asNew ? null : (_canUpdate ? _selected : null);
      var name = _name.text.trim();
      final enteredDescription = _description.text.trim();
      final description = enteredDescription == _defaultDescriptionText ? '' : enteredDescription;

      final int serial;
      if (existing != null) {
        serial = existing.serial;
      } else {
        final suggested = _suggestedSerial;
        serial = await batchPresetService.claimNextSerial();
        if (!mounted) return false;
        if (name.isEmpty || (suggested != null && name == batchPresetDefaultName(context, suggested))) {
          name = batchPresetDefaultName(context, serial);
        }
      }

      final keepsSeedName = existing != null && existing.name.isEmpty && name == batchPresetDisplayName(context, existing);
      if (keepsSeedName) {
        name = '';
      } else if (name.isEmpty) {
        name = existing != null && existing.name.isNotEmpty ? existing.name : batchPresetDefaultName(context, serial);
      }

      final profile = BatchProfile(
        id: existing?.id ?? 'preset-${now.microsecondsSinceEpoch}',
        name: name,
        description: description,
        serial: serial,
        actionsJson: encodeBatchActions(_chain),
        kind: existing?.kind ?? widget.kind,
        sinkId: _effectiveSinkId,
        sortOrder: existing?.sortOrder ?? profiles.length + 1,
        isActive: false,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      await store.saveProfile(profile);
      // New binds, update never changes a binding, Use is the explicit switch.
      if (existing == null && _canBind) await batchPresetService.bind(widget.kind, profile.id);
      if (!mounted) return false;
      final refreshed = await batchPresetService.profiles();
      if (!mounted) return false;
      final saved = refreshed.firstWhereOrNull((candidate) => candidate.id == profile.id) ?? profile;
      setState(() {
        _profiles = refreshed;
        _lastSavedId = saved.id;
        _selected = saved;
        _isNew = false;
        _boundId = _canBind ? batchSettings.boundPresetId(widget.kind) : null;
        _applyProfileFields(saved);
        _actions = _initialActions(saved);
        _output = _initialOutput(saved);
        _suggestedSerial = null;
        _dirty = false;
        _saving = false;
      });
      final displayName = batchPresetDisplayName(context, saved);
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(existing == null ? context.l10n.batchProfileSaved(displayName) : context.l10n.batchPresetUpdated(displayName))),
      );
      return true;
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(context.l10n.genericFailureFeedback)));
      }
      return false;
    }
  }

  List<BatchAction> _initialActions(BatchProfile profile) {
    final normalized = normalizeBatchActions(profile.actions);
    return _orderedFromChain(normalized.where((action) => !action.isOutput).toList(growable: false));
  }

  BatchAction _initialOutput(BatchProfile profile) {
    final normalized = normalizeBatchActions(profile.actions);
    return normalized.firstWhereOrNull((action) => action.isOutput) ?? BatchActions.outputSink(profile.sinkId).copyWith(enabled: false);
  }

  Future<void> _useSelected() async {
    if (!_canUse) return;
    if (!await _guardUnsaved()) return;
    if (!mounted) return;
    final profile = _selected;
    if (profile == null || _isNew) return;
    await batchPresetService.bind(widget.kind, profile.id);
    if (!mounted) return;
    setState(() => _boundId = batchSettings.boundPresetId(widget.kind));
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(context.l10n.batchPresetUsing(batchPresetDisplayName(context, profile)))));
  }

  Future<void> _delete() async {
    final profile = _selected;
    if (profile == null || _isNew) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.batchProfileDeleteTitle),
        content: Text(l10n.batchProfileDeleteBody(batchPresetDisplayName(context, profile))),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.deleteButtonLabel)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await batchPresetService.deleteProfile(profile.id);
    if (!mounted) return;
    final profiles = await batchPresetService.profiles();
    if (!mounted) return;
    final boundId = _canBind ? batchSettings.boundPresetId(widget.kind) : null;
    final next = profiles.firstWhereOrNull((candidate) => candidate.id == boundId) ?? profiles.firstOrNull;
    if (_lastSavedId == profile.id) _lastSavedId = null;
    setState(() {
      _profiles = profiles;
      _boundId = boundId;
    });
    if (next == null) {
      _applyEmpty();
    } else {
      _applyProfile(next);
    }
  }

  bool get _canRun {
    if (!_isRun) return false;
    final enabled = _enabledChain;
    if (enabled.isEmpty) return false;
    if (_output.enabled) {
      if (_output.outputMode == BatchOutputMode.sink && _effectiveSinkId.isEmpty) return false;
      if (_output.outputMode.isAlbum && _output.outputRelativePath.isEmpty) return false;
    }
    if (_hasProcess) {
      if (!_output.enabled || _output.outputMode == BatchOutputMode.none) return false;
      if (_output.outputMode == BatchOutputMode.albumMove) return false;
    }
    return true;
  }

  String? get _runBlockedReason {
    if (!_isRun) return null;
    final enabled = _enabledChain;
    if (enabled.isEmpty) return context.l10n.batchRunNothingSelected;
    if (_hasProcess && (!_output.enabled || _output.outputMode == BatchOutputMode.none)) return context.l10n.batchRunNeedsSink;
    if (_hasProcess && _output.outputMode == BatchOutputMode.albumMove) return context.l10n.batchOutputMoveWithProcess;
    if (_output.enabled && _output.outputMode.isAlbum && _output.outputRelativePath.isEmpty) return context.l10n.batchOutputPickAlbum;
    return null;
  }

  void _run() {
    if (!_canRun) return;
    final selection = BatchRunSelection(
      actions: _enabledChain,
      sinkId: _effectiveSinkId,
      recordHistory: shouldRecordBatchRunHistory(sinkId: _effectiveSinkId, fromSavedPreset: _selected != null && !_isNew),
    );
    Navigator.of(context).pop(BatchEditorOutcome(selection: selection, lastSavedId: _lastSavedId));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final selectedId = _selected?.id;
    final dropdownValue = _profiles.any((profile) => profile.id == selectedId) ? selectedId : null;
    final page = AvesScaffold(
      appBar: AppBar(
        title: Text(_isRun ? l10n.batchRunSheetTitle : (_isNew ? l10n.batchPresetNewTitle : l10n.batchPresetEditTitle)),
        actions: [
          IconButton(
            tooltip: l10n.batchRecordsTitle,
            icon: const Icon(Icons.inbox_outlined),
            onPressed: _saving ? null : () => unawaited(_openResults()),
          ),
          if (_isRun)
            IconButton(
              tooltip: l10n.batchRunHistoryOpen,
              icon: const Icon(AIcons.history),
              onPressed: _history == null ? null : () => unawaited(_openHistory()),
            ),
          if (_canDelete)
            IconButton(
              icon: const Icon(AIcons.delete),
              tooltip: l10n.deleteButtonLabel,
              onPressed: _saving ? null : () => unawaited(_delete()),
            ),
          PopupMenuButton<_EditorMenuAction>(
            enabled: !_saving,
            onSelected: (action) {
              switch (action) {
                case _EditorMenuAction.update:
                  unawaited(_saveAction());
                case _EditorMenuAction.saveAsNew:
                  unawaited(_saveAction(asNew: true));
                case _EditorMenuAction.use:
                  unawaited(_useSelected());
              }
            },
            itemBuilder: (context) => [
              if (_canUpdate) PopupMenuItem(value: _EditorMenuAction.update, child: Text(l10n.batchPresetUpdateNamed(_profileName(_selected)))),
              PopupMenuItem(value: _EditorMenuAction.saveAsNew, child: Text(l10n.batchPresetSaveAsNew)),
              if (_canUse) PopupMenuItem(value: _EditorMenuAction.use, child: Text(l10n.batchPresetUse)),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          itemHeight: 64,
                          value: dropdownValue,
                          hint: Text(l10n.batchPresetNewTitle),
                          disabledHint: Text(l10n.batchPresetNewTitle),
                          onChanged: _saving
                              ? null
                              : (id) {
                                  final profile = _profiles.firstWhereOrNull((candidate) => candidate.id == id);
                                  if (profile != null) unawaited(_selectProfile(profile));
                                },
                          items: [
                            for (final profile in _profiles)
                              DropdownMenuItem(
                                value: profile.id,
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 18,
                                      child: profile.id == _boundId ? Icon(Icons.check, size: 18, color: theme.colorScheme.primary) : null,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(batchPresetDisplayName(context, profile), maxLines: 1, overflow: TextOverflow.ellipsis),
                                          Text(batchPresetDisplayDescription(context, profile), style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                          selectedItemBuilder: (context) => [
                            for (final profile in _profiles)
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 18,
                                      child: profile.id == _boundId ? Icon(Icons.check, size: 18, color: theme.colorScheme.primary) : null,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(child: Text(batchPresetDisplayName(context, profile), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add),
                        tooltip: l10n.batchPresetAdd,
                        onPressed: _saving ? null : () => unawaited(_selectProfile(null)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _name,
                    decoration: InputDecoration(labelText: l10n.batchProfileNameLabel, border: const OutlineInputBorder()),
                  ),
                  if (_isProtectedDefault)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(l10n.batchPresetDefaultLockedBody, style: theme.textTheme.bodySmall),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _description,
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: l10n.batchProfileDescriptionLabel, border: const OutlineInputBorder()),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(l10n.batchPresetsSectionTitle, style: theme.textTheme.labelLarge),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  for (final info in batchPresetCatalog)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(label: Text(info.title(context)), tooltip: info.description(context), onPressed: () => _applyPreset(info.preset)),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Row(
                children: [
                  Expanded(child: Text(l10n.batchPresetActionsSection, style: theme.textTheme.titleMedium)),
                  Text(l10n.batchActionsReorderHint, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(l10n.batchEditorFileStageHint, style: theme.textTheme.bodySmall),
            ),
            BatchActionReorderableList(
              actions: _actions,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              onEdit: (index) => unawaited(_edit(index)),
              onEnabledChanged: _setEnabled,
              onReorder: _reorder,
            ),
            _buildOutputSection(context),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: _isRun
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(l10n.batchRunSelectedCount(widget.entries!.length)),
                          if (_runBlockedReason != null) Text(_runBlockedReason!, style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    FilledButton(onPressed: _canRun ? _run : null, child: Text(l10n.batchRunButton)),
                  ],
                ),
              ),
            )
          : null,
    );
    return AvesPopScope(
      handlers: [
        APopHandler(
          canPop: (context) => false,
          onPopBlocked: (context) => unawaited(_requestClose()),
        ),
      ],
      child: page,
    );
  }

  Widget _buildOutputSection(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final sink = _sink;
    final mode = _output.outputMode;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.output),
            title: Text(l10n.batchToolOutput),
            subtitle: Text(l10n.batchToolOutputDescription),
            value: _output.enabled,
            onChanged: (value) => setState(() {
              _output = value ? (_output.outputMode == BatchOutputMode.none ? BatchActions.outputSink(_sinkId) : _output).copyWith(enabled: true) : _output.copyWith(enabled: false);
              _dirty = true;
            }),
          ),
          if (_output.enabled) ...[
            SegmentedButton<BatchOutputMode>(
              segments: [
                ButtonSegment(value: BatchOutputMode.sink, label: Text(l10n.batchOutputModeSink)),
                ButtonSegment(value: BatchOutputMode.albumCopy, label: Text(l10n.batchOutputModeAlbumCopy)),
                ButtonSegment(value: BatchOutputMode.albumMove, label: Text(l10n.batchOutputModeAlbumMove), enabled: !_hasProcess),
              ],
              selected: {mode == BatchOutputMode.none ? BatchOutputMode.sink : mode},
              onSelectionChanged: (values) {
                final next = values.first;
                setState(() {
                  _output = next == BatchOutputMode.sink
                      ? BatchActions.outputSink(_sinkId)
                      : next == BatchOutputMode.albumCopy
                      ? BatchActions.outputAlbumCopy(_output.outputRelativePath)
                      : BatchActions.outputAlbumMove(_output.outputRelativePath);
                  _dirty = true;
                });
              },
            ),
            const SizedBox(height: 12),
            if (mode == BatchOutputMode.sink || mode == BatchOutputMode.none) ...[
              Text(l10n.batchSinkLabel, style: theme.textTheme.labelLarge),
              DropdownButton<String>(
                isExpanded: true,
                value: _sinks.any((candidate) => candidate.id == _effectiveSinkId) ? _effectiveSinkId : null,
                items: [
                  for (final candidate in _sinks) DropdownMenuItem(value: candidate.id, child: Text(batchSinkDisplayName(context, candidate))),
                ],
                onChanged: (id) {
                  if (id == null) return;
                  setState(() {
                    _sinkId = id;
                    _output = BatchActions.outputSink(id).copyWith(enabled: _output.enabled);
                    _dirty = true;
                  });
                },
              ),
              if (sink != null)
                Text(
                  sink.isNone ? l10n.batchSinkNoOutput : l10n.batchSinkFolder(batchSinkService.directoryOf(sink)),
                  style: theme.textTheme.bodySmall,
                ),
              if (sink != null && !sink.isNone) ...[
                Text(batchSinkPolicyLabel(context, sink), style: theme.textTheme.bodySmall),
                Text(sink.outputTime == BatchOutputTime.now ? l10n.batchSinkOutputTimeNow : l10n.batchSinkOutputTimeSource, style: theme.textTheme.bodySmall),
              ],
            ] else ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(AIcons.folder),
                title: Text(l10n.batchOutputAlbum),
                subtitle: Text(_output.outputRelativePath.isEmpty ? l10n.batchOutputPickAlbum : _output.outputRelativePath),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final path = await pickBatchAlbumPath(context, copy: !mode.isMove);
                  if (path == null || !mounted) return;
                  setState(() {
                    _output = BatchAction(
                      kind: BatchToolKind.output,
                      settings: {..._output.settings, 'relativePath': path},
                    );
                    _dirty = true;
                  });
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.batchOutputUseRunTime),
                subtitle: Text(l10n.batchOutputUseRunTimeDescription),
                value: _output.outputUsesRunTime,
                onChanged: (value) => setState(() {
                  _output = BatchAction(
                    kind: BatchToolKind.output,
                    settings: {..._output.settings, 'outputTime': value ? 'now' : 'source'},
                  );
                  _dirty = true;
                }),
              ),
            ],
            if (_hasProcess && mode == BatchOutputMode.albumMove)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l10n.batchOutputMoveWithProcess, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
              ),
          ],
          if (_hasProcess && !_output.enabled)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(l10n.batchOutputNeedsProcess, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error)),
            ),
        ],
      ),
    );
  }
}

enum _EditorMenuAction { update, saveAsNew, use }

enum _UnsavedAction { save, discard, cancel }

class _PresetNameDialog extends StatefulWidget {
  final String initialName;

  const new({required this.initialName});

  @override
  State<_PresetNameDialog> createState() => _PresetNameDialogState();
}

class _PresetNameDialogState extends State<_PresetNameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.batchPresetSaveAsNew),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.batchProfileNameLabel),
        onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancelTooltip)),
        FilledButton(onPressed: () => Navigator.of(context).pop(_controller.text.trim()), child: Text(l10n.saveTooltip)),
      ],
    );
  }
}
