import 'dart:async';

import 'package:aves/features/batch_ops/db/batch_profile_store.dart';
import 'package:aves/features/batch_ops/log.dart';
import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_share_service.dart';
import 'package:aves/features/batch_ops/view/batch_action_editor.dart';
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
  late final List<BatchAction> _actions = _initialActions();
  bool _saving = false;

  bool get _isNew => widget.profile == null;

  List<BatchAction> _initialActions() {
    final saved = widget.profile?.actions;
    if (saved != null && saved.isNotEmpty) {
      final byKind = {for (final action in saved) action.kind: action};
      return batchRunnableCatalog.map((info) {
        final action = byKind[info.kind];
        return action == null ? info.createDefault().copyWith(enabled: false) : action.copyWith(enabled: true);
      }).toList();
    }
    return batchRunnableCatalog.map((info) {
      final enabled = widget.kind != BatchProfileKind.batch && info.kind == BatchToolKind.refreshTime;
      return info.createDefault().copyWith(enabled: enabled);
    }).toList();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _edit(int index) async {
    final edited = await showBatchActionEditor(context, _actions[index]);
    if (edited == null || !mounted) return;
    setState(() => _actions[index] = edited.copyWith(enabled: true));
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.batchPresetNameRequired)));
      return;
    }
    setState(() => _saving = true);
    try {
      final store = BatchProfileStore(await getIt<AppDatabaseProvider>().open());
      final profiles = await store.getProfiles(widget.kind);
      final now = DateTime.now();
      final existing = widget.profile;
      final profile = BatchProfile(
        id: existing?.id ?? '${widget.kind.name}-${now.microsecondsSinceEpoch}',
        name: name,
        actionsJson: encodeBatchActions(_actions),
        kind: widget.kind,
        sortOrder: existing?.sortOrder ?? profiles.length + 1,
        isActive: existing?.isActive ?? profiles.isEmpty,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      await store.saveProfile(profile);
      // A new preset is what the user just asked to use: make it active so the
      // settings list and the shortcut agree without a second tap.
      if (_isNew) await store.setActive(widget.kind, profile.id);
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
        content: Text(l10n.batchProfileDeleteBody(profile.name.isEmpty ? l10n.batchProfileDefaultName : profile.name)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.deleteButtonLabel)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final store = BatchProfileStore(await getIt<AppDatabaseProvider>().open());
    await store.deleteProfile(profile.id);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final share = widget.kind != BatchProfileKind.batch;
    final days = batchSettings.shareRetentionDays;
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
              child: TextField(
                controller: _name,
                autofocus: _isNew,
                decoration: InputDecoration(labelText: l10n.batchProfileNameLabel, border: const OutlineInputBorder()),
              ),
            ),
            ListTile(
              leading: const Icon(AIcons.folder),
              title: Text(l10n.batchPresetTarget),
              subtitle: Text(share ? batchShareService.directory : batchResultsService.resultsDirectory),
            ),
            if (share)
              ListTile(
                leading: const Icon(AIcons.date),
                title: Text(l10n.batchShareConfirmRetention),
                subtitle: Text(days <= 0 ? l10n.batchShareRetentionOff : l10n.batchShareRetentionDays(days)),
              ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(l10n.batchPresetActionsSection, style: theme.textTheme.titleMedium),
            ),
            for (var index = 0; index < _actions.length; index++)
              ListTile(
                leading: Icon(batchToolInfo(_actions[index].kind).icon),
                title: Text(batchToolInfo(_actions[index].kind).title(context)),
                subtitle: Text(batchToolInfo(_actions[index].kind).description(context)),
                trailing: Switch(
                  value: _actions[index].enabled,
                  onChanged: (value) => setState(() => _actions[index] = _actions[index].copyWith(enabled: value)),
                ),
                onTap: () => unawaited(_edit(index)),
              ),
          ],
        ),
      ),
    );
  }
}
