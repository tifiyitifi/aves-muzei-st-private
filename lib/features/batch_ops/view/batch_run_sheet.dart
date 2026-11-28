import 'dart:async';

import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/db/batch_run_history_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/model/batch_presets.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_run_history.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_share_service.dart';
import 'package:aves/features/batch_ops/view/batch_action_editor.dart';
import 'package:aves/features/batch_ops/view/batch_action_list.dart';
import 'package:aves/features/batch_ops/view/batch_preset_catalog.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/batch_ops/view/batch_run_history_dialog.dart';
import 'package:aves/features/batch_ops/view/batch_share_runner.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Entry point for the normal Batch process action.
///
/// The sheet only selects and configures actions; the run itself lives in
/// [runBatchSelection] so the same flow can be driven by a saved preset or by a
/// quick share shortcut without a second engine. The target decides only where
/// the output goes; the preset is a run parameter, and every preset is listed.
Future<void> startBatch(
  BuildContext context,
  Set<AvesEntry> entries, {
  BatchRunTarget initialTarget = BatchRunTarget.batchResults,
  String? initialPresetId,
  List<BatchAction>? presetActions,
}) async {
  final l10n = context.l10n;
  final images = entries.where((entry) => entry.isImage && !entry.isRaw).toSet();
  if (images.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(initialTarget.isShareCopy ? l10n.batchShareNoImageFeedback : l10n.batchNoImageFeedback)));
    return;
  }

  await batchSettings.ensureLoaded();
  final selection = await showBatchRunSheet(context, images.length, initialTarget: initialTarget, initialPresetId: initialPresetId, presetActions: presetActions);
  if (selection == null || selection.actions.isEmpty || !context.mounted) return;
  await runBatchSelection(context, images, target: selection.target, actions: selection.actions, recordHistory: selection.recordHistory);
}

Future<BatchRunSelection?> showBatchRunSheet(
  BuildContext context,
  int entryCount, {
  BatchRunTarget initialTarget = BatchRunTarget.batchResults,
  String? initialPresetId,
  List<BatchAction>? presetActions,
}) {
  return showModalBottomSheet<BatchRunSelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => BatchRunSheet(entryCount: entryCount, initialTarget: initialTarget, initialPresetId: initialPresetId, presetActions: presetActions),
  );
}

class BatchRunSheet extends StatefulWidget {
  final int entryCount;
  final BatchRunTarget initialTarget;
  final String? initialPresetId;
  final List<BatchAction>? presetActions;

  const new({
    super.key,
    required this.entryCount,
    this.initialTarget = BatchRunTarget.batchResults,
    this.initialPresetId,
    this.presetActions,
  });

  @override
  State<BatchRunSheet> createState() => _BatchRunSheetState();
}

class _BatchRunSheetState extends State<BatchRunSheet> {
  final List<BatchAction> _actions = [];
  late BatchRunTarget _target = widget.initialTarget;
  List<BatchProfile>? _profiles;
  List<BatchRunHistoryEntry>? _history;
  String? _selectedProfileId;

  /// The saved preset the sheet started from. It survives edits so "Update
  /// preset" still knows which row to overwrite after the chain diverges.
  String? _baseProfileId;
  BatchPreset? _selectedPreset;

  List<BatchAction> get _enabledActions => _actions
      .where((action) => action.enabled && action.isConfigured && (action.kind != BatchToolKind.fileTrash || settings.enableBin))
      .toList();

  /// One row per runnable tool, in the user's saved order (catalog order for any
  /// kind the saved order predates).
  static List<BatchAction> _orderedDefaults(List<BatchToolKind> order) {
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

  /// A saved chain reordered by its own JSON, with any tool it omits appended
  /// disabled so the sheet still offers it.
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

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await batchSettings.ensureLoaded();
      final profiles = await batchPresetService.profiles();
      if (!mounted) return;
      setState(() {
        _profiles = profiles;
        _actions..clear()..addAll(_orderedDefaults(batchSettings.actionOrder));
      });

      try {
        final db = await getIt<AppDatabaseProvider>().open();
        final history = await BatchRunHistoryStore(db).list(limit: batchSettings.runHistoryLimit);
        if (mounted) setState(() => _history = history);
      } catch (_) {
        if (mounted) setState(() => _history = const []);
      }

      final preset = widget.presetActions;
      if (preset != null) {
        setState(() {
          _applyActions(preset);
          if (widget.initialPresetId != null) {
            _selectedProfileId = widget.initialPresetId;
            _baseProfileId = widget.initialPresetId;
          }
        });
        _ensureShareBaseline();
        return;
      }

      BatchProfile? bound;
      final requestedId = widget.initialPresetId;
      if (requestedId != null) bound = profiles.firstWhereOrNull((profile) => profile.id == requestedId);
      // The shortcut's bound preset is the starting point; the user can still
      // change every row before running.
      bound ??= await batchPresetService.boundProfile(widget.initialTarget.profileKind);
      if (!mounted) return;
      if (bound != null) _applyProfile(bound);
      _ensureShareBaseline();
    } catch (_) {
      if (mounted) setState(() => _profiles = const []);
    }
  }

  Future<void> _refreshProfiles() async {
    final profiles = await batchPresetService.profiles();
    if (mounted) setState(() => _profiles = profiles);
  }

  /// A share run with no enabled action would be refused by the run button.
  /// Refresh time is the meaningful default: copy the bytes and make the copy
  /// visible to other apps' recent pickers.
  void _ensureShareBaseline() {
    if (!_target.isShareCopy || _enabledActions.isNotEmpty) return;
    final index = _actions.indexWhere((action) => action.kind == BatchToolKind.refreshTime);
    if (index < 0) return;
    setState(() => _actions[index] = _actions[index].copyWith(enabled: true));
  }

  void _changeTarget(BatchRunTarget target) {
    if (_target == target) return;
    // The preset is a run parameter, not part of the target: keep the chain the
    // user sees and only switch the destination.
    setState(() => _target = target);
    _ensureShareBaseline();
  }

  Future<void> _edit(int index) async {
    final edited = await showBatchActionEditor(context, _actions[index]);
    if (edited == null || !mounted) return;
    setState(() {
      _actions[index] = edited.copyWith(enabled: true);
      _selectedPreset = null;
      // An edited chain is no longer the saved preset it started from, so the
      // run becomes an ad-hoc configuration the history should keep.
      _selectedProfileId = null;
    });
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() {
      reorderBatchItems(_actions, oldIndex, newIndex);
      _selectedPreset = null;
      _selectedProfileId = null;
    });
    unawaited(batchSettings.setActionOrder(_actions.map((action) => action.kind).toList(growable: false)));
  }

  /// Fills the sheet from a built-in preset.
  ///
  /// Unlike a profile, a preset is a starting point: every other row goes back
  /// to its default and is disabled, so two presets never blend by accident.
  void _applyPreset(BatchPreset preset) {
    final saved = {for (final action in batchPresetActions(preset)) action.kind: action};
    final defaults = {for (final info in batchRunnableCatalog) info.kind: info.createDefault()};
    setState(() {
      _selectedPreset = preset;
      _selectedProfileId = null;
      _baseProfileId = null;
      for (var index = 0; index < _actions.length; index++) {
        final kind = _actions[index].kind;
        final presetAction = saved[kind];
        _actions[index] = presetAction != null ? presetAction.copyWith(enabled: true) : defaults[kind]!.copyWith(enabled: false);
      }
    });
  }

  void _applyActions(List<BatchAction> actions) {
    _actions..clear()..addAll(_orderedFromChain(actions));
    _selectedPreset = null;
    _selectedProfileId = null;
    _baseProfileId = null;
  }

  void _applyProfile(BatchProfile profile) {
    setState(() {
      _selectedProfileId = profile.id;
      _baseProfileId = profile.id;
      _selectedPreset = null;
      _actions..clear()..addAll(_orderedFromChain(profile.actions));
    });
  }

  Future<void> _openHistory() async {
    final entries = _history ?? const <BatchRunHistoryEntry>[];
    final entry = await showBatchRunHistoryDialog(context, entries: entries);
    if (entry == null || !mounted) return;
    setState(() {
      _target = entry.target;
      _selectedProfileId = null;
      _baseProfileId = null;
      _selectedPreset = null;
      _actions..clear()..addAll(_orderedFromChain(entry.actions));
    });
  }

  BatchProfile? get _baseProfile {
    final id = _baseProfileId;
    if (id == null) return null;
    return _profiles?.firstWhereOrNull((profile) => profile.id == id);
  }

  Future<void> _updateProfile() async {
    final base = _baseProfile;
    if (base == null) return;
    final l10n = context.l10n;
    final store = BatchProfileStore(await getIt<AppDatabaseProvider>().open());
    final updated = base.copyWith(actionsJson: encodeBatchActions(_actions), updatedAt: DateTime.now());
    await store.saveProfile(updated);
    if (!mounted) return;
    setState(() {
      _selectedProfileId = updated.id;
      _baseProfileId = updated.id;
    });
    await _refreshProfiles();
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l10n.batchPresetUpdated(_profileName(updated)))));
  }

  Future<void> _saveNewProfile() async {
    final l10n = context.l10n;
    final suggestedSerial = await batchPresetService.peekNextSerial();
    if (!mounted) return;
    final defaultName = batchPresetDefaultName(context, suggestedSerial);
    final entered = await showDialog<String>(
      context: context,
      // Always a new profile: re-using the current name would silently create a
      // duplicate, and updating a saved profile is a separate menu action.
      builder: (context) => _ProfileNameDialog(initialName: defaultName),
    );
    if (entered == null || !mounted) return;
    final serial = await batchPresetService.claimNextSerial();
    if (!mounted) return;
    final name = entered.isEmpty || entered == defaultName ? batchPresetDefaultName(context, serial) : entered.trim();
    if (name.isEmpty) return;

    final role = _target.profileKind;
    final store = BatchProfileStore(await getIt<AppDatabaseProvider>().open());
    final now = DateTime.now();
    final profile = BatchProfile(
      id: 'preset-${now.microsecondsSinceEpoch}',
      name: name,
      // Empty means "show the creation time", so the default follows the locale.
      description: '',
      serial: serial,
      actionsJson: encodeBatchActions(_actions),
      kind: role,
      sortOrder: (_profiles?.length ?? 0) + 1,
      isActive: false,
      createdAt: now,
      updatedAt: now,
    );
    await store.saveProfile(profile);
    await batchPresetService.bind(role, profile.id);
    if (!mounted) return;
    setState(() {
      _selectedProfileId = profile.id;
      _baseProfileId = profile.id;
    });
    await _refreshProfiles();
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l10n.batchProfileSaved(name))));
  }

  String _profileName(BatchProfile? profile) => batchPresetDisplayName(context, profile);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final share = _target.isShareCopy;
    final profiles = _profiles;
    final retention = batchSettings.shareRetentionDays;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(share ? l10n.batchShareRunSheetTitle : l10n.batchRunSheetTitle, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(share ? l10n.batchShareRunSheetExplanation : l10n.batchRunSheetExplanation),
              const SizedBox(height: 12),
              SegmentedButton<BatchRunTarget>(
                segments: [
                  ButtonSegment(
                    value: BatchRunTarget.batchResults,
                    icon: const Icon(AIcons.folder),
                    label: Text(l10n.batchTargetBatchResults),
                  ),
                  ButtonSegment(
                    value: BatchRunTarget.shareCopy,
                    icon: const Icon(AIcons.copy),
                    label: Text(l10n.batchTargetShareCopy),
                  ),
                ],
                selected: {_target},
                onSelectionChanged: (selection) {
                  final target = selection.firstOrNull;
                  if (target != null) _changeTarget(target);
                },
              ),
              const SizedBox(height: 8),
              Text(
                share ? l10n.batchShareRunSheetOutputFolder(batchShareService.directory) : l10n.batchRunSheetOutputFolder(batchResultsService.resultsDirectory),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (share)
                Text(
                  retention <= 0 ? l10n.batchTargetNoExpiry : l10n.batchTargetRetention(retention),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.batchPresetsSectionTitle, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final info in batchPresetCatalog)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(info.title(context)),
                          tooltip: info.description(context),
                          selected: _selectedPreset == info.preset,
                          onSelected: (_) => _applyPreset(info.preset),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (profiles != null && profiles.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    itemHeight: 64,
                    value: profiles.any((profile) => profile.id == _selectedProfileId) ? _selectedProfileId : null,
                    hint: Text(l10n.batchProfilePickerHint),
                    selectedItemBuilder: (context) => [
                      for (final profile in profiles) Text(_profileName(profile), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                    items: [
                      for (final profile in profiles)
                        DropdownMenuItem(
                          value: profile.id,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_profileName(profile), maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text(
                                batchPresetDisplayDescription(context, profile),
                                style: Theme.of(context).textTheme.bodySmall,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (id) {
                      final profile = profiles.firstWhereOrNull((profile) => profile.id == id);
                      if (profile != null) _applyProfile(profile);
                    },
                  ),
                ),
                if (_baseProfile == null)
                  TextButton.icon(
                    onPressed: () => unawaited(_saveNewProfile()),
                    icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                    label: Text(l10n.batchProfileSave),
                  )
                else
                  PopupMenuButton<_SaveAction>(
                    tooltip: l10n.batchProfileSave,
                    onSelected: (action) {
                      switch (action) {
                        case _SaveAction.update:
                          unawaited(_updateProfile());
                        case _SaveAction.saveAsNew:
                          unawaited(_saveNewProfile());
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: _SaveAction.update,
                        child: Text(l10n.batchPresetUpdateNamed(_profileName(_baseProfile))),
                      ),
                      PopupMenuItem(value: _SaveAction.saveAsNew, child: Text(l10n.batchProfileSave)),
                    ],
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.bookmark_add_outlined, size: 18),
                          const SizedBox(width: 4),
                          Text(l10n.batchProfileSave),
                        ],
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: l10n.batchRunHistoryOpen,
                  icon: const Icon(AIcons.history),
                  onPressed: _history == null ? null : () => unawaited(_openHistory()),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            children: [
              Expanded(child: Text(l10n.batchPresetActionsSection, style: Theme.of(context).textTheme.labelLarge)),
              Text(l10n.batchActionsReorderHint, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Flexible(
          child: BatchActionReorderableList(
            actions: _actions,
            onEdit: (index) => unawaited(_edit(index)),
            onEnabledChanged: (index, value) => setState(() {
              _actions[index] = _actions[index].copyWith(enabled: value);
              _selectedPreset = null;
              _selectedProfileId = null;
            }),
            onReorder: _reorder,
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(l10n.batchRunSelectedCount(widget.entryCount)),
                    if (_enabledActions.isEmpty)
                      Text(l10n.batchRunNothingSelected, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              FilledButton(
                onPressed: _enabledActions.isEmpty
                    ? null
                    : () => Navigator.pop(
                          context,
                          BatchRunSelection(
                            actions: _enabledActions,
                            target: _target,
                            recordHistory: shouldRecordBatchRunHistory(target: _target, fromSavedPreset: _selectedProfileId != null),
                          ),
                        ),
                child: Text(l10n.batchRunButton),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

enum _SaveAction { update, saveAsNew }

class _ProfileNameDialog extends StatefulWidget {
  final String initialName;

  const new({required this.initialName});

  @override
  State<_ProfileNameDialog> createState() => _ProfileNameDialogState();
}

class _ProfileNameDialogState extends State<_ProfileNameDialog> {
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
      title: Text(l10n.batchProfileSave),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.batchProfileNameLabel),
        onSubmitted: (value) => Navigator.pop(context, value.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        FilledButton(onPressed: () => Navigator.pop(context, _controller.text.trim()), child: Text(l10n.saveTooltip)),
      ],
    );
  }
}
