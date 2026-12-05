import 'dart:async';

import 'package:aves/features/batch_ops/db/batch_result_store.dart';
import 'package:aves/features/batch_ops/db/batch_run_history_store.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_run_history.dart';
import 'package:aves/features/batch_ops/model/preset_save_binding.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_results_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_preset_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/batch_ops/view/batch_results_navigation.dart';
import 'package:aves/features/batch_ops/view/batch_run_history_limit_dialog.dart';
import 'package:aves/features/batch_ops/view/batch_results_page.dart';
import 'package:aves/features/batch_ops/view/batch_share_settings_page.dart';
import 'package:aves/features/batch_ops/view/batch_sink_settings_page.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/basic/divider.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Explains what the batch engine can do, where it writes, and what happens to
/// the results.
///
/// It is also the home of the two settings the results depend on (what a second
/// run does with the first result, and which profile is active) and the entry to
/// the results page.
class BatchSettingsPage extends StatefulWidget {
  static const routeName = '/settings/batch';

  const new({super.key});

  @override
  State<BatchSettingsPage> createState() => _BatchSettingsPageState();
}

class _BatchSettingsPageState extends State<BatchSettingsPage> {
  List<BatchProfile>? _profiles;
  BatchProfile? _shareProfile;
  int _pendingCount = 0;
  int _historyLimit = BatchRunHistoryLimit.defaultLimit;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    await batchSettings.ensureLoaded();
    // A result deleted from the album must not be counted or offered anymore.
    await batchResultsService.pruneMissingResults();
    final db = await getIt<AppDatabaseProvider>().open();
    final profiles = await batchPresetService.profiles();
    final pending = await BatchResultStore(db).getPending();
    final shareProfile = await batchPresetService.boundProfile(BatchProfileKind.share);
    if (!mounted) return;
    setState(() {
      _profiles = profiles;
      _shareProfile = shareProfile;
      _pendingCount = pending.length;
      _historyLimit = batchSettings.runHistoryLimit;
    });
  }

  Future<void> _setMode(BatchResultMode mode) async {
    await batchSettings.setResultMode(mode);
    if (mounted) setState(() {});
  }

  Future<void> _activate(BatchProfile profile) async {
    await batchPresetService.bind(BatchProfileKind.batch, profile.id);
    await _load();
  }

  Future<void> _openPreset([BatchProfile? profile]) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: BatchPresetEditorPage.routeName),
        builder: (_) => BatchPresetEditorPage(kind: BatchProfileKind.batch, profile: profile),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _setPresetSerialReuseGaps(bool value) async {
    await batchSettings.setPresetSerialReuseGaps(value);
    if (mounted) setState(() {});
  }

  Future<void> _pickPresetSaveBinding(BatchProfileKind kind) async {
    final l10n = context.l10n;
    final current = batchSettings.presetSaveBinding(kind);
    final selected = await showDialog<PresetSaveBinding>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_presetSaveBindingTitle(context, kind)),
        content: SingleChildScrollView(
          child: RadioGroup<PresetSaveBinding>(
            groupValue: current,
            onChanged: (value) => Navigator.of(context).pop(value),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(l10n.batchPresetSaveBindingHint, style: Theme.of(context).textTheme.bodySmall),
                ),
                for (final mode in PresetSaveBinding.values)
                  RadioListTile<PresetSaveBinding>(
                    value: mode,
                    title: Text(_presetSaveBindingLabel(context, mode)),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(l10n.cancelTooltip)),
        ],
      ),
    );
    if (selected == null || !mounted) return;
    await batchSettings.setPresetSaveBinding(kind, selected);
    if (mounted) setState(() {});
  }

  String _presetSaveBindingTitle(BuildContext context, BatchProfileKind kind) {
    final l10n = context.l10n;
    return switch (kind) {
      BatchProfileKind.batch => l10n.settingsBatchPageTitle,
      BatchProfileKind.share => l10n.batchTargetShareCopy,
      BatchProfileKind.groupedWallpaper => l10n.batchPresetSaveBindingGrouped,
      BatchProfileKind.triage => l10n.settingsTriagePageTitle,
    };
  }

  String _presetSaveBindingLabel(BuildContext context, PresetSaveBinding mode) {
    final l10n = context.l10n;
    return switch (mode) {
      PresetSaveBinding.never => l10n.batchPresetSaveBindingNever,
      PresetSaveBinding.newOnly => l10n.batchPresetSaveBindingNewOnly,
      PresetSaveBinding.always => l10n.batchPresetSaveBindingAlways,
    };
  }

  IconData _presetSaveBindingIcon(BatchProfileKind kind) => switch (kind) {
    BatchProfileKind.batch => AIcons.convert,
    BatchProfileKind.share => AIcons.copy,
    BatchProfileKind.groupedWallpaper => AIcons.image,
    BatchProfileKind.triage => AIcons.sort,
  };

  Future<void> _setShareCopyButtonVisible(bool value) async {
    await batchSettings.setShareCopyButtonVisible(value);
    if (mounted) setState(() {});
  }

  Future<void> _setShareCopySilent(bool value) async {
    await batchSettings.setShareCopySilent(value);
    if (mounted) setState(() {});
  }

  Future<void> _setDoneAutoClose(bool value) async {
    await batchSettings.setDoneAutoClose(value);
    if (mounted) setState(() {});
  }

  Future<void> _editHistoryLimit() async {
    final value = await showBatchRunHistoryLimitDialog(context, limit: _historyLimit);
    if (value == null || !mounted) return;
    await batchSettings.setRunHistoryLimit(value);
    if (value > 0) {
      try {
        final db = await getIt<AppDatabaseProvider>().open();
        await BatchRunHistoryStore(db).prune(value);
      } catch (_) {
        // The next recorded run prunes again; a failed prune must not block the
        // preference.
      }
    }
    if (mounted) setState(() => _historyLimit = batchSettings.runHistoryLimit);
  }

  Future<void> _clearHistory() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.batchRunHistoryClear),
        content: Text(l10n.batchRunHistoryClearConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.deleteButtonLabel)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      final db = await getIt<AppDatabaseProvider>().open();
      await BatchRunHistoryStore(db).clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.batchRunHistoryCleared)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.genericFailureFeedback)));
    }
  }

  Future<void> _openShareSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: BatchShareSettingsPage.routeName),
        builder: (_) => const BatchShareSettingsPage(),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _openSinkSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: BatchSinkSettingsPage.routeName),
        builder: (_) => const BatchSinkSettingsPage(),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _delete(BatchProfile profile) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.batchProfileDeleteTitle),
        content: Text(l10n.batchProfileDeleteBody(_nameOf(profile))),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.deleteButtonLabel)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await batchPresetService.deleteProfile(profile.id);
    await _load();
  }

  String _nameOf(BatchProfile profile) => batchPresetDisplayName(context, profile);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final profiles = _profiles;
    final mode = batchSettings.resultMode;

    return AvesScaffold(
      appBar: AppBar(title: Text(l10n.settingsBatchPageTitle)),
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.settingsBatchExplanation),
            ),
            ListTile(
              leading: const Icon(AIcons.folder),
              title: Text(l10n.settingsBatchOutputFolder),
              subtitle: Text(batchResultsService.resultsDirectory),
            ),
            ListTile(
              leading: const Icon(Icons.photo_album_outlined),
              title: Text(l10n.batchResultsOpenAlbum),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => unawaited(openBatchResultsAlbum(context)),
            ),
            ListTile(
              leading: const Icon(AIcons.settings),
              title: Text(l10n.batchSinkSettingsTitle),
              subtitle: Text(l10n.batchSinkSettingsExplanation, maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => unawaited(_openSinkSettings()),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.batchResultsPageTitle),
              subtitle: Text(l10n.batchResultsWaitingCount(_pendingCount)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BatchResultsPage()));
                await _load();
              },
            ),
            const ThinDivider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(l10n.batchSettingsResultsSection, style: theme.textTheme.titleMedium),
            ),
            RadioGroup<BatchResultMode>(
              groupValue: mode,
              onChanged: (value) {
                if (value != null) unawaited(_setMode(value));
              },
              child: Column(
                children: [
                  RadioListTile<BatchResultMode>(
                    value: BatchResultMode.replacePrevious,
                    title: Text(l10n.batchSettingsResultsModeReplace),
                    subtitle: Text(l10n.batchSettingsResultsModeReplaceDescription),
                  ),
                  RadioListTile<BatchResultMode>(
                    value: BatchResultMode.keepVersions,
                    title: Text(l10n.batchSettingsResultsModeKeep),
                    subtitle: Text(l10n.batchSettingsResultsModeKeepDescription),
                  ),
                ],
              ),
            ),
            SwitchListTile(
              secondary: const Icon(AIcons.autoAdvance),
              title: Text(l10n.batchDoneAutoClose),
              subtitle: Text(l10n.batchDoneAutoCloseDescription),
              value: batchSettings.doneAutoClose,
              onChanged: (value) => unawaited(_setDoneAutoClose(value)),
            ),
            ListTile(
              leading: const Icon(AIcons.history),
              title: Text(l10n.batchRunHistoryLimit),
              subtitle: Text(l10n.batchRunHistoryLimitValue(_historyLimit)),
              onTap: () => unawaited(_editHistoryLimit()),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: Text(l10n.batchRunHistoryClear),
              onTap: () => unawaited(_clearHistory()),
            ),
            const ThinDivider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(l10n.batchSettingsProfilesSection, style: theme.textTheme.titleMedium),
            ),
            if (profiles == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))),
              )
            else
              for (final profile in profiles)
                Builder(
                  builder: (context) {
                    final active = batchSettings.boundPresetId(BatchProfileKind.batch) == profile.id;
                    return ListTile(
                      leading: Icon(active ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                      title: Text(_nameOf(profile)),
                      subtitle: Text(batchPresetDisplayDescription(context, profile), maxLines: 2, overflow: TextOverflow.ellipsis),
                      onTap: () => unawaited(_activate(profile)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            tooltip: l10n.batchPresetEdit,
                            onPressed: () => unawaited(_openPreset(profile)),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline),
                            tooltip: l10n.deleteButtonLabel,
                            onPressed: () => unawaited(_delete(profile)),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(l10n.batchSettingsProfilesHint, style: theme.textTheme.bodySmall),
            ),
            SwitchListTile(
              secondary: const Icon(Icons.format_list_numbered),
              title: Text(l10n.batchSettingsPresetSerialReuse),
              subtitle: Text(l10n.batchSettingsPresetSerialReuseDescription),
              value: batchSettings.presetSerialReuseGaps,
              onChanged: (value) => unawaited(_setPresetSerialReuseGaps(value)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => unawaited(_openPreset()),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.batchPresetAdd),
                ),
              ),
            ),
            const ThinDivider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(l10n.batchPresetSaveBindingSection, style: theme.textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(l10n.batchPresetSaveBindingHint, style: theme.textTheme.bodySmall),
            ),
            for (final kind in const [BatchProfileKind.batch, BatchProfileKind.share, BatchProfileKind.groupedWallpaper])
              ListTile(
                leading: Icon(_presetSaveBindingIcon(kind)),
                title: Text(_presetSaveBindingTitle(context, kind)),
                subtitle: Text(_presetSaveBindingLabel(context, batchSettings.presetSaveBinding(kind))),
                trailing: const Icon(AIcons.next),
                onTap: () => unawaited(_pickPresetSaveBinding(kind)),
              ),
            const ThinDivider(),
            ExpansionTile(
              leading: const Icon(AIcons.copy),
              title: Text(l10n.batchSettingsShareCopySection),
              subtitle: Text(l10n.batchSettingsSharePresetDescription, style: theme.textTheme.bodySmall),
              children: [
                SwitchListTile(
                  secondary: const Icon(AIcons.checked),
                  title: Text(l10n.batchSettingsShowShareCopyButton),
                  subtitle: Text(l10n.batchSettingsShowShareCopyButtonDescription),
                  value: batchSettings.shareCopyButtonVisible,
                  onChanged: (value) => unawaited(_setShareCopyButtonVisible(value)),
                ),
                SwitchListTile(
                  secondary: const Icon(AIcons.autoAdvance),
                  title: Text(l10n.batchSettingsSilentShareCopy),
                  subtitle: Text(l10n.batchSettingsSilentShareCopyDescription),
                  value: batchSettings.shareCopySilent,
                  onChanged: (value) => unawaited(_setShareCopySilent(value)),
                ),
                ListTile(
                  leading: const Icon(AIcons.folder),
                  title: Text(l10n.batchSettingsSharePreset),
                  subtitle: Text(batchPresetDisplayName(context, _shareProfile)),
                  trailing: const Icon(AIcons.next),
                  onTap: _openShareSettings,
                ),
              ],
            ),
            const ThinDivider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(l10n.settingsBatchSupportedTools, style: theme.textTheme.titleMedium),
            ),
            for (final info in batchToolCatalog)
              ListTile(
                leading: Icon(info.icon),
                title: Text(info.title(context)),
                subtitle: Text(info.description(context)),
              ),
          ],
        ),
      ),
    );
  }
}
