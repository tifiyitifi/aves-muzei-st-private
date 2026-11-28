import 'dart:async';

import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_action_editor.dart';
import 'package:aves/features/batch_ops/view/batch_action_list.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Edits one saved batch profile's action chain and name.
///
/// The page is shared by the three independent preset kinds. It never touches a
/// different kind: the caller passes [kind], and the save writes only that row.
class BatchPresetEditorPage extends StatefulWidget {
  static const routeName = '/settings/batch/preset';

  final BatchProfileKind kind;

  /// The profile being edited; null starts a new one.
  final BatchProfile? profile;

  const new({super.key, required this.kind, this.profile});

  @override
  State<BatchPresetEditorPage> createState() => _BatchPresetEditorPageState();
}

class _BatchPresetEditorPageState extends State<BatchPresetEditorPage> {
  late final TextEditingController _name = TextEditingController(text: widget.profile?.name ?? '');
  late final TextEditingController _description = TextEditingController();
  late final List<BatchAction> _actions = _initialActions();
  late final DateTime _createdAt = widget.profile?.createdAt ?? DateTime.now();
  String _defaultDescriptionText = '';
  int? _suggestedSerial;
  bool _saving = false;
  bool _nameInitialized = false;
  bool _descriptionInitialized = false;
  bool _defaultsRequested = false;

  bool get _isNew => widget.profile == null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final profile = widget.profile;
    if (!_nameInitialized) {
      _nameInitialized = true;
      // A seeded row stores no name so the label can follow the locale; show
      // that label instead of an empty field when the user edits it.
      if (profile != null && _name.text.isEmpty) _name.text = batchPresetDisplayName(context, profile);
    }
    if (!_descriptionInitialized) {
      _descriptionInitialized = true;
      _defaultDescriptionText = batchPresetDefaultDescription(context, _createdAt);
      _description.text = profile != null && profile.description.isNotEmpty ? profile.description : _defaultDescriptionText;
    }
    if (_isNew && !_defaultsRequested) {
      _defaultsRequested = true;
      unawaited(_loadDefaults());
    }
  }

  /// Fills a new preset's name with the next serial, while leaving anything the
  /// user has already typed alone.
  Future<void> _loadDefaults() async {
    try {
      final serial = await batchPresetService.peekNextSerial();
      if (!mounted) return;
      _suggestedSerial = serial;
      if (_name.text.isEmpty) {
        _name.text = batchPresetDefaultName(context, serial);
      }
    } catch (error) {
      batchLog.w('failed to suggest a batch preset name', error);
    }
  }

  List<BatchAction> _initialActions() {
    final saved = widget.profile?.actions;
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

  /// One row per runnable tool, in the user's global order, with the share
  /// roles starting from refresh time.
  List<BatchAction> _orderedDefaults(List<BatchToolKind> order) {
    final byKind = {for (final info in batchRunnableCatalog) info.kind: info};
    // Only the share shortcuts need a meaningful default: a triage preset is
    // built from the buttons the user binds, not from a fresh copy.
    final startsWithRefresh = widget.kind == BatchProfileKind.share || widget.kind == BatchProfileKind.groupedWallpaper;
    final actions = <BatchAction>[];
    for (final kind in order) {
      final info = byKind.remove(kind);
      if (info != null) actions.add(info.createDefault().copyWith(enabled: startsWithRefresh && kind == BatchToolKind.refreshTime));
    }
    for (final info in batchRunnableCatalog) {
      final current = byKind.remove(info.kind);
      if (current != null) actions.add(current.createDefault().copyWith(enabled: startsWithRefresh && info.kind == BatchToolKind.refreshTime));
    }
    return actions;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _edit(int index) async {
    final edited = await showBatchActionEditor(context, _actions[index]);
    if (edited == null || !mounted) return;
    setState(() => _actions[index] = edited.copyWith(enabled: true));
  }

  void _reorder(int oldIndex, int newIndex) {
    setState(() => reorderBatchItems(_actions, oldIndex, newIndex));
    unawaited(batchSettings.setActionOrder(_actions.map((action) => action.kind).toList(growable: false)));
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final store = BatchProfileStore(await getIt<AppDatabaseProvider>().open());
      final profiles = await batchPresetService.profiles();
      if (!mounted) return;
      final now = DateTime.now();
      final existing = widget.profile;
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
        if (!mounted) return;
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
        sortOrder: existing?.sortOrder ?? profiles.length + 1,
        isActive: false,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      await store.saveProfile(profile);
      // A new preset is what the user just asked to use: bind it to the entry
      // point that opened the editor. The row itself stays in the global pool.
      if (_isNew) await batchPresetService.bind(widget.kind, profile.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.genericFailureFeedback)));
      batchLog.w('failed to save batch preset', error);
    }
  }

  Future<void> _delete() async {
    final profile = widget.profile;
    if (profile == null) return;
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
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AvesScaffold(
      appBar: AppBar(
        title: Text(_isNew ? l10n.batchPresetNewTitle : l10n.batchPresetEditTitle),
        actions: [
          if (!_isNew)
            IconButton(
              icon: const Icon(AIcons.delete),
              tooltip: l10n.deleteButtonLabel,
              onPressed: _saving ? null : () => unawaited(_delete()),
            ),
          TextButton(
            onPressed: _saving ? null : () => unawaited(_save()),
            child: Text(l10n.saveTooltip),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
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
              onEnabledChanged: (index, value) => setState(() => _actions[index] = _actions[index].copyWith(enabled: value)),
              onReorder: _reorder,
            ),
          ],
        ),
      ),
    );
  }
}
