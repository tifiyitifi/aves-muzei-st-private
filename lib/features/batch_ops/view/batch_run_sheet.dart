import 'dart:async';

import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_job.dart';
import 'package:aves/features/batch_ops/model/batch_presets.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_share_service.dart';
import 'package:aves/features/batch_ops/view/batch_action_editor.dart';
import 'package:aves/features/batch_ops/view/batch_preset_catalog.dart';
import 'package:aves/features/batch_ops/view/batch_share_runner.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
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
/// the output goes and which preset kind the sheet offers.
Future<void> startBatch(
  BuildContext context,
  Set<AvesEntry> entries, {
  BatchRunTarget initialTarget = BatchRunTarget.batchResults,
  List<BatchAction>? presetActions,
}) async {
  final l10n = context.l10n;
  final images = entries.where((entry) => entry.isImage && !entry.isRaw).toSet();
  if (images.isEmpty) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(initialTarget.isShareCopy ? l10n.batchShareNoImageFeedback : l10n.batchNoImageFeedback)));
    return;
  }

  await batchSettings.ensureLoaded();
  final selection = await showBatchRunSheet(context, images.length, initialTarget: initialTarget, presetActions: presetActions);
  if (selection == null || selection.actions.isEmpty || !context.mounted) return;
  await runBatchSelection(context, images, target: selection.target, actions: selection.actions);
}

Future<BatchRunSelection?> showBatchRunSheet(
  BuildContext context,
  int entryCount, {
  BatchRunTarget initialTarget = BatchRunTarget.batchResults,
  List<BatchAction>? presetActions,
}) {
  return showModalBottomSheet<BatchRunSelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => BatchRunSheet(entryCount: entryCount, initialTarget: initialTarget, presetActions: presetActions),
  );
}

class BatchRunSheet extends StatefulWidget {
  final int entryCount;
  final BatchRunTarget initialTarget;
  final List<BatchAction>? presetActions;

  const new({
    super.key,
    required this.entryCount,
    this.initialTarget = BatchRunTarget.batchResults,
    this.presetActions,
  });

  @override
  State<BatchRunSheet> createState() => _BatchRunSheetState();
}

class _BatchRunSheetState extends State<BatchRunSheet> {
  final List<BatchAction> _actions = _defaultActions();
  late BatchRunTarget _target = widget.initialTarget;
  List<BatchProfile>? _profiles;
  String? _selectedProfileId;
  BatchPreset? _selectedPreset;
  bool _initialPresetConsumed = false;

  BatchProfileKind get _profileKind => _target.profileKind;

  List<BatchAction> get _enabledActions => _actions.where((action) => action.enabled).toList();

  static List<BatchAction> _defaultActions() => batchRunnableCatalog.map((info) => info.createDefault().copyWith(enabled: false)).toList();

  @override
  void initState() {
    super.initState();
    unawaited(_loadProfiles());
  }

  Future<void> _loadProfiles() async {
    try {
      final store = BatchProfileStore(await getIt<AppDatabaseProvider>().open());
      final kind = _profileKind;
      await store.ensureSeeded(kind);
      final profiles = await store.getProfiles(kind);
      if (!mounted) return;
      setState(() => _profiles = profiles);
      final preset = widget.presetActions;
      if (preset != null && !_initialPresetConsumed && _target == widget.initialTarget) {
        _initialPresetConsumed = true;
        setState(() => _applyActions(preset));
        return;
      }
      // "Used by default" means exactly that: the sheet starts from the active
      // profile, and the user can still change every row before running.
      final active = profiles.where((profile) => profile.isActive).firstOrNull;
      if (active != null && _selectedProfileId == null) _applyProfile(active);
      _ensureShareBaseline();
    } catch (_) {
      if (mounted) setState(() => _profiles = const []);
    }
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

  Future<void> _changeTarget(BatchRunTarget target) async {
    if (_target == target) return;
    _initialPresetConsumed = true;
    setState(() {
      _target = target;
      _actions..clear()..addAll(_defaultActions());
      _profiles = null;
      _selectedProfileId = null;
      _selectedPreset = null;
    });
    await _loadProfiles();
  }

  Future<void> _edit(int index) async {
    final edited = await showBatchActionEditor(context, _actions[index]);
    if (edited == null || !mounted) return;
    setState(() {
      _actions[index] = edited.copyWith(enabled: true);
      _selectedPreset = null;
    });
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
      for (var index = 0; index < _actions.length; index++) {
        final kind = _actions[index].kind;
        final presetAction = saved[kind];
        _actions[index] = presetAction != null ? presetAction.copyWith(enabled: true) : defaults[kind]!.copyWith(enabled: false);
      }
    });
  }

  /// Applies a chain to the sheet's fixed catalog.
  ///
  /// The sheet owns one row per runnable tool, so a preset only decides which
  /// rows are enabled and with which settings; an action this build no longer
  /// offers is ignored instead of inventing a row for it.
  void _applyActions(List<BatchAction> actions) {
    final saved = {for (final action in actions) action.kind: action};
    for (var index = 0; index < _actions.length; index++) {
      final action = saved[_actions[index].kind];
      if (action == null) continue;
      _actions[index] = action;
    }
  }

  /// Applies a saved chain to the sheet's fixed catalog.
  void _applyProfile(BatchProfile profile) {
    setState(() {
      _selectedProfileId = profile.id;
      _selectedPreset = null;
      _actions..clear()..addAll(_defaultActions());
      _applyActions(profile.actions);
    });
  }

  Future<void> _saveProfile() async {
    final l10n = context.l10n;
    final name = await showDialog<String>(
      context: context,
      // Always a new profile: re-using the current name would silently create a
      // duplicate, and editing an existing profile is a separate action.
      builder: (context) => const _ProfileNameDialog(initialName: ''),
    );
    if (name == null || name.isEmpty || !mounted) return;

    final kind = _profileKind;
    final store = BatchProfileStore(await getIt<AppDatabaseProvider>().open());
    final now = DateTime.now();
    final profile = BatchProfile(
      id: '${kind.name}-${now.microsecondsSinceEpoch}',
      name: name,
      actionsJson: encodeBatchActions(_actions),
      kind: kind,
      sortOrder: (_profiles?.length ?? 0) + 1,
      isActive: false,
      createdAt: now,
      updatedAt: now,
    );
    await store.saveProfile(profile);
    if (!mounted) return;
    setState(() => _selectedProfileId = profile.id);
    await _loadProfiles();
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l10n.batchProfileSaved(name))));
  }

  String _profileName(BatchProfile? profile) {
    if (profile == null) return '';
    return profile.name.isEmpty ? context.l10n.batchProfileDefaultName : profile.name;
  }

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
                  if (target != null) unawaited(_changeTarget(target));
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
                    value: profiles.any((profile) => profile.id == _selectedProfileId) ? _selectedProfileId : null,
                    hint: Text(l10n.batchProfilePickerHint),
                    items: [
                      for (final profile in profiles)
                        DropdownMenuItem(value: profile.id, child: Text(_profileName(profile), overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (id) {
                      final profile = profiles.firstWhereOrNull((profile) => profile.id == id);
                      if (profile != null) _applyProfile(profile);
                    },
                  ),
                ),
                TextButton.icon(
                  onPressed: _saveProfile,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: Text(l10n.batchProfileSave),
                ),
              ],
            ),
          ),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: _actions.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final action = _actions[index];
              final info = batchToolInfo(action.kind);
              return ListTile(
                leading: Icon(info.icon),
                title: Text(info.title(context)),
                subtitle: Text(info.description(context)),
                trailing: Switch(
                  value: action.enabled,
                  onChanged: (value) => setState(() {
                    _actions[index] = action.copyWith(enabled: value);
                    _selectedPreset = null;
                  }),
                ),
                onTap: () => _edit(index),
              );
            },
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
                onPressed: _enabledActions.isEmpty ? null : () => Navigator.pop(context, BatchRunSelection(actions: _enabledActions, target: _target)),
                child: Text(l10n.batchRunButton),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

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
