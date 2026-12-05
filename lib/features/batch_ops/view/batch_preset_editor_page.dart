import 'dart:async';

import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/model/preset_save_binding.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/batch_ops/view/batch_action_editor.dart';
import 'package:aves/features/batch_ops/view/batch_action_list.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/batch_ops/view/batch_sink_name.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/behaviour/pop/scope.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Edits a saved batch profile's action chain and name.
///
/// The page is a view of the whole global pool, not just the row it was opened
/// with: the user can switch rows, add one, and keep editing without leaving.
/// Saving never changes the binding by itself; [BatchSettings.presetSaveBinding]
/// decides whether the saved row also becomes the entry point's preset, and the
/// explicit Use action binds it regardless.
class BatchPresetEditorPage extends StatefulWidget {
  static const routeName = '/settings/batch/preset';

  /// The entry point this page was opened for. A new row is created under this
  /// kind; an existing row keeps its own kind. It is also the binding target.
  final BatchProfileKind kind;

  /// The profile being edited; null starts a new one.
  final BatchProfile? profile;

  /// False when the page only edits a chain (the triage pad): saving and Use never
  /// change a binding, because the pad assigns the row to a slot itself.
  final bool bindEntryPoint;

  const new({
    super.key,
    required this.kind,
    this.profile,
    this.bindEntryPoint = true,
  });

  @override
  State<BatchPresetEditorPage> createState() => _BatchPresetEditorPageState();
}

class _BatchPresetEditorPageState extends State<BatchPresetEditorPage> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _description = TextEditingController();

  List<BatchProfile> _profiles = const [];
  BatchProfile? _selected;
  bool _isNew = false;
  bool _initialized = false;
  bool _applying = false;
  bool _dirty = false;
  bool _saving = false;
  DateTime _createdAt = DateTime.now();
  String _defaultDescriptionText = '';
  int? _suggestedSerial;
  List<BatchAction> _actions = const [];
  String? _boundId;
  List<BatchSink>? _sinks;
  String _sinkId = BatchSink.resultsId;

  /// The row this page last saved, returned to the caller on exit. The triage
  /// pad uses it to fill the slot that opened the editor.
  String? _lastSavedId;

  bool get _canBind => widget.bindEntryPoint && widget.kind != BatchProfileKind.triage;

  bool get _canDelete => _selected != null && !_isNew;

  bool get _canUse => _canBind && _selected != null && !_isNew;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _selected = profile;
    _isNew = profile == null;
    _profiles = profile == null ? const [] : [profile];
    _lastSavedId = profile?.id;
    _createdAt = profile?.createdAt ?? DateTime.now();
    _name.addListener(_markDirty);
    _description.addListener(_markDirty);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _applySelection(widget.profile, notify: false);
    if (widget.profile == null) unawaited(_loadNewDefaults());
    unawaited(_loadPool());
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  void _markDirty() {
    if (_applying || _saving || _dirty) return;
    // Dirty is only read when the page is about to switch or close, so a
    // keystroke must not rebuild the whole action list.
    _dirty = true;
  }

  Future<void> _loadPool() async {
    try {
      await batchSettings.ensureLoaded();
      final profiles = await batchPresetService.profiles();
      final sinks = await batchSinkService.sinks();
      if (!mounted) return;
      setState(() {
        _profiles = profiles;
        _sinks = sinks;
        _boundId = _canBind ? batchSettings.boundPresetId(widget.kind) : null;
        // A caller can pass a row the pool read has not seen yet (a row just
        // created on another page); keep it selectable instead of dropping it.
        final selected = _selected;
        if (selected != null && !profiles.any((profile) => profile.id == selected.id)) {
          _profiles = [...profiles, selected];
        }
      });
    } catch (error, stack) {
      batchLog.w('failed to load the batch preset pool', error, stack);
    }
  }

  /// Fills a new preset's name with the next serial, while leaving anything the
  /// user has already typed alone.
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
    } catch (error) {
      batchLog.w('failed to suggest a batch preset name', error);
    }
  }

  /// Loads one row (or a fresh new row) into the form.
  ///
  /// [notify] is false while the page is still initialising, because the first
  /// build follows the dependency change that calls this.
  void _applySelection(BatchProfile? profile, {bool notify = true}) {
    _applying = true;
    _selected = profile;
    _isNew = profile == null;
    _createdAt = profile?.createdAt ?? DateTime.now();
    _defaultDescriptionText = batchPresetDefaultDescription(context, _createdAt);
    _name.text = profile == null ? '' : (profile.name.isEmpty ? batchPresetDisplayName(context, profile) : profile.name);
    _description.text = profile == null ? _defaultDescriptionText : (profile.description.isNotEmpty ? profile.description : _defaultDescriptionText);
    _actions = _initialActions(profile);
    _sinkId = profile?.sinkId ?? BatchSink.defaultIdForKind(widget.kind.name);
    _suggestedSerial = null;
    _dirty = false;
    _applying = false;
    if (notify && mounted) setState(() {});
  }

  List<BatchAction> _initialActions(BatchProfile? profile) {
    final saved = profile?.actions;
    if (saved != null && saved.isNotEmpty) {
      final runnableKinds = {for (final info in batchRunnableCatalog) info.kind};
      final byKind = {for (final action in saved) action.kind: action};
      final actions = <BatchAction>[];
      for (final action in saved) {
        if (runnableKinds.contains(action.kind) && byKind.remove(action.kind) != null) actions.add(action);
      }
      for (final info in batchRunnableCatalog) {
        if (actions.any((action) => action.kind == info.kind)) continue;
        actions.add(info.createDefault().copyWith(enabled: false));
      }
      return actions;
    }
    return _orderedDefaults(batchSettings.actionOrder);
  }

  /// One row per runnable tool, in the user's global order.
  List<BatchAction> _orderedDefaults(List<BatchToolKind> order) {
    final byKind = {for (final info in batchRunnableCatalog) info.kind: info};
    final actions = <BatchAction>[];
    for (final kind in order) {
      final info = byKind.remove(kind);
      if (info != null) actions.add(info.createDefault());
    }
    for (final info in batchRunnableCatalog) {
      final current = byKind.remove(info.kind);
      if (current != null) actions.add(current.createDefault());
    }
    return actions;
  }

  Future<void> _selectProfile(BatchProfile? profile) async {
    if ((_selected?.id == profile?.id) && _isNew == (profile == null)) return;
    if (!await _guardUnsaved()) return;
    if (!mounted) return;
    _applySelection(profile);
    if (profile == null) unawaited(_loadNewDefaults());
  }

  Future<void> _edit(int index) async {
    final edited = await showBatchActionEditor(context, _actions[index]);
    if (edited == null || !mounted) return;
    setState(() {
      _actions[index] = edited.copyWith(enabled: true);
      _dirty = true;
    });
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      reorderBatchItems(_actions, oldIndex, newIndex);
      _dirty = true;
    });
    unawaited(batchSettings.setActionOrder(_actions.map((action) => action.kind).toList(growable: false)));
  }

  /// Saves the form. Stays on the page so the pool can be browsed further.
  ///
  /// Returns whether the save succeeded, so a caller that is about to switch
  /// rows or close the page can proceed only after a successful write.
  Future<bool> _save({bool asNew = false}) async {
    if (_saving) return false;
    setState(() => _saving = true);
    try {
      final store = BatchProfileStore(await getIt<AppDatabaseProvider>().open());
      final profiles = await batchPresetService.profiles();
      await batchSettings.ensureLoaded();
      if (!mounted) return false;
      final now = DateTime.now();
      final existing = asNew ? null : _selected;
      var name = _name.text.trim();
      final enteredDescription = _description.text.trim();
      // The default is derived from the creation time, so storing the unchanged
      // text would freeze one locale into the row. Keep it empty instead.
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
        // The displayed text is the localized seed label, not a new name: keep
        // the row nameless so the label keeps following the locale.
        name = '';
      } else if (name.isEmpty) {
        name = existing != null && existing.name.isNotEmpty ? existing.name : batchPresetDefaultName(context, serial);
      }
      final profile = BatchProfile(
        id: existing?.id ?? 'preset-${now.microsecondsSinceEpoch}',
        name: name,
        description: description,
        serial: serial,
        actionsJson: encodeBatchActions(_actions),
        // Preserve a row's seed origin even when it is edited from a page for a
        // different entry point; the pool is global, the origin is not.
        kind: existing?.kind ?? widget.kind,
        sinkId: _sinkId,
        sortOrder: existing?.sortOrder ?? profiles.length + 1,
        isActive: false,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      await store.saveProfile(profile);
      await _bindAfterSave(profile, isNew: existing == null);
      if (!mounted) return false;
      final refreshed = await batchPresetService.profiles();
      if (!mounted) return false;
      final saved = refreshed.firstWhereOrNull((candidate) => candidate.id == profile.id) ?? profile;
      setState(() {
        _profiles = refreshed;
        _lastSavedId = saved.id;
        _selected = saved;
        _isNew = false;
        _createdAt = saved.createdAt;
        _defaultDescriptionText = batchPresetDefaultDescription(context, saved.createdAt);
        _applying = true;
        _name.text = saved.name.isEmpty ? batchPresetDisplayName(context, saved) : saved.name;
        _description.text = saved.description.isNotEmpty ? saved.description : _defaultDescriptionText;
        _applying = false;
        _actions = _initialActions(saved);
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
      batchLog.w('failed to save batch preset', error);
      return false;
    }
  }

  Future<void> _bindAfterSave(BatchProfile profile, {required bool isNew}) async {
    if (!_canBind) return;
    final mode = batchSettings.presetSaveBinding(widget.kind);
    final shouldBind = mode == PresetSaveBinding.always || (mode == PresetSaveBinding.newOnly && isNew);
    if (!shouldBind) return;
    await batchPresetService.bind(widget.kind, profile.id);
    _boundId = batchSettings.boundPresetId(widget.kind);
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
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(content: Text(context.l10n.batchPresetUsing(batchPresetDisplayName(context, profile)))),
    );
  }

  /// Forks the current chain into a new row without overwriting the source.
  ///
  /// The name is asked for first: keeping the current name would make two rows
  /// look identical in every pool picker.
  Future<void> _saveAsNew() async {
    if (_saving) return;
    final serial = await batchPresetService.peekNextSerial();
    if (!mounted) return;
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _PresetNameDialog(initialName: batchPresetDefaultName(context, serial)),
    );
    if (name == null || !mounted) return;
    _applying = true;
    _name.text = name;
    _applying = false;
    await _save(asNew: true);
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
    _applySelection(next);
    if (next == null) unawaited(_loadNewDefaults());
  }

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
    Navigator.of(context).pop(_lastSavedId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final selectedId = _selected?.id;
    final dropdownValue = _profiles.any((profile) => profile.id == selectedId) ? selectedId : null;
    final page = AvesScaffold(
      appBar: AppBar(
        title: Text(_isNew ? l10n.batchPresetNewTitle : l10n.batchPresetEditTitle),
        actions: [
          if (_canDelete)
            IconButton(
              icon: const Icon(AIcons.delete),
              tooltip: l10n.deleteButtonLabel,
              onPressed: _saving ? null : () => unawaited(_delete()),
            ),
          TextButton(
            onPressed: _saving ? null : () => unawaited(_save()),
            child: Text(l10n.saveTooltip),
          ),
          PopupMenuButton<_EditorMenuAction>(
            enabled: !_saving && (_canUse || !_isNew),
            onSelected: (action) {
              switch (action) {
                case _EditorMenuAction.use:
                  unawaited(_useSelected());
                case _EditorMenuAction.saveAsNew:
                  unawaited(_saveAsNew());
              }
            },
            itemBuilder: (context) => [
              if (_canUse) PopupMenuItem(value: _EditorMenuAction.use, child: Text(l10n.batchPresetUse)),
              if (!_isNew) PopupMenuItem(value: _EditorMenuAction.saveAsNew, child: Text(l10n.batchPresetSaveAsNew)),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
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
                                          Text(
                                            batchPresetDisplayDescription(context, profile),
                                            style: theme.textTheme.bodySmall,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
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
                                    Expanded(
                                      child: Text(batchPresetDisplayName(context, profile), maxLines: 1, overflow: TextOverflow.ellipsis),
                                    ),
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
                    autofocus: _isNew,
                    decoration: InputDecoration(labelText: l10n.batchProfileNameLabel, border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _description,
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(labelText: l10n.batchProfileDescriptionLabel, border: const OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.batchSinkLabel, style: theme.textTheme.labelLarge),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: _sinks?.any((sink) => sink.id == _sinkId) == true ? _sinkId : null,
                    items: [
                      for (final sink in _sinks ?? const <BatchSink>[])
                        DropdownMenuItem(value: sink.id, child: Text(batchSinkDisplayName(context, sink))),
                    ],
                    onChanged: _saving
                        ? null
                        : (id) {
                            if (id != null) {
                              setState(() {
                                _sinkId = id;
                                _dirty = true;
                              });
                            }
                          },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(l10n.batchPresetActionsSection, style: theme.textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: Text(l10n.batchActionsReorderHint, style: theme.textTheme.bodySmall),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(l10n.batchEditorFileStageHint, style: theme.textTheme.bodySmall),
            ),
            BatchActionReorderableList(
              actions: _actions,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              onEdit: (index) => unawaited(_edit(index)),
              onEnabledChanged: (index, value) => setState(() {
                _actions[index] = _actions[index].copyWith(enabled: value);
                _dirty = true;
              }),
              onReorder: _reorder,
            ),
          ],
        ),
      ),
    );
    return AvesPopScope(
      handlers: [
        APopHandler(
          // Every close goes through the guard so the pool editor can save
          // before leaving, and so the triage pad receives the row it opened.
          canPop: (context) => false,
          onPopBlocked: (context) => unawaited(_requestClose()),
        ),
      ],
      child: page,
    );
  }
}

enum _UnsavedAction { save, discard, cancel }

enum _EditorMenuAction { use, saveAsNew }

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
