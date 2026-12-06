import 'dart:async';

import 'package:aves/features/batch_ops/db/batch_sink_store.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_cleanup_service.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/batch_ops/view/batch_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/batch_ops/view/batch_records_tile.dart';
import 'package:aves/features/batch_ops/view/batch_share_intro_dialog.dart';
import 'package:aves/features/batch_ops/view/batch_sink_name.dart';
import 'package:aves/features/batch_ops/view/batch_sink_settings_page.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/common/basic/divider.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Explains where copy & share writes, how long it keeps the copies, and which
/// share profiles exist.
///
/// Kept separate from the batch settings page: batch results need replace/move
/// decisions, share output has none. The page is reachable from the settings
/// catalog, the share explainer and the share sheet.
class BatchShareSettingsPage extends StatefulWidget {
  static const routeName = '/settings/batch/share';

  /// The sink whose folder, policy and presets this page shows.
  final String sinkId;

  /// The entry point whose bound preset the radio list selects.
  final BatchProfileKind kind;

  const new({super.key, this.sinkId = BatchSink.shareId, this.kind = BatchProfileKind.share});

  @override
  State<BatchShareSettingsPage> createState() => _BatchShareSettingsPageState();
}

class _BatchShareSettingsPageState extends State<BatchShareSettingsPage> {
  List<BatchProfile>? _profiles;
  BatchSink? _sink;

  @override
  void initState() {
    super.initState();
    unawaited(_load(prune: true));
  }

  Future<void> _load({bool prune = false}) async {
    await batchSettings.ensureLoaded();
    final sink = await batchSinkService.resolve(widget.sinkId);
    // Opening the page is a natural moment to honour the sink's retention policy.
    if (prune) await batchCleanupService.pruneSink(sink);
    final profiles = await batchPresetService.profiles();
    if (!mounted) return;
    setState(() {
      _profiles = profiles;
      _sink = sink;
    });
  }

  Future<void> _editPolicy() async {
    final sink = _sink;
    if (sink == null) return;
    final updated = await showBatchSinkPolicyDialog(context, sink);
    if (updated == null || !mounted) return;
    final store = BatchSinkStore(await getIt<AppDatabaseProvider>().open());
    await store.updatePolicy(updated.id, retentionDays: updated.retentionDays, capacity: updated.capacity, outputTime: updated.outputTime);
    await batchCleanupService.pruneSink(updated);
    if (mounted) await _load();
  }

  Future<void> _openAllSinks() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: BatchSinkSettingsPage.routeName),
        builder: (_) => const BatchSinkSettingsPage(),
      ),
    );
    if (mounted) await _load();
  }

  Future<void> _activate(BatchProfile profile) async {
    await batchPresetService.bind(widget.kind, profile.id);
    await _load();
  }

  Future<void> _openPreset([BatchProfile? profile]) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: BatchEditorPage.routeName),
        builder: (_) => BatchEditorPage(kind: widget.kind, profile: profile),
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

  void _openAlbum() {
    final source = context.read<CollectionSource>();
    final directory = _sink == null ? '' : batchSinkService.directoryOf(_sink!);
    if (directory.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: CollectionPage.routeName),
        builder: (_) => CollectionPage(
          source: source,
          filters: {StoredAlbumFilter(directory, null)},
        ),
      ),
    );
  }

  String _nameOf(BatchProfile profile) => batchPresetDisplayName(context, profile);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final profiles = _profiles;
    final sink = _sink;
    final directory = sink == null ? '' : batchSinkService.directoryOf(sink);

    return AvesScaffold(
      appBar: AppBar(title: Text(widget.kind == BatchProfileKind.groupedWallpaper ? l10n.groupedWallpaperShareTitle : l10n.batchShareSettingsTitle)),
      body: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.batchShareSettingsExplanation),
            ),
            ListTile(
              leading: const Icon(AIcons.folder),
              title: Text(l10n.batchShareSettingsOutputFolder),
              subtitle: Text(directory),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(l10n.batchShareSettingsOpenAlbum),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openAlbum,
            ),
            BatchRecordsTile(sinkId: widget.sinkId),
            const ThinDivider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(l10n.batchShareSettingsRetentionSection, style: theme.textTheme.titleMedium),
            ),
            ListTile(
              leading: const Icon(AIcons.date),
              title: Text(sink == null ? '' : batchSinkDisplayName(context, sink)),
              subtitle: Text(
                sink == null
                    ? ''
                    : '${sink.hasRetention ? batchSinkPolicyLabel(context, sink) : l10n.batchSinkRetentionOff}\n'
                        '${sink.outputTime == BatchOutputTime.now ? l10n.batchSinkOutputTimeNow : l10n.batchSinkOutputTimeSource}',
              ),
              isThreeLine: true,
              trailing: const Icon(Icons.chevron_right),
              onTap: () => unawaited(_editPolicy()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(l10n.batchShareSettingsRetentionHint, style: theme.textTheme.bodySmall),
            ),
            ListTile(
              leading: const Icon(AIcons.settings),
              title: Text(l10n.batchSinkSettingsTitle),
              subtitle: Text(l10n.batchSinkSettingsExplanation, maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => unawaited(_openAllSinks()),
            ),
            const ThinDivider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Text(l10n.batchShareSettingsProfilesSection, style: theme.textTheme.titleMedium),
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
                    final active = batchSettings.boundPresetId(widget.kind) == profile.id;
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
              child: Text(l10n.batchShareSettingsProfilesHint, style: theme.textTheme.bodySmall),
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
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: Text(l10n.batchShareSettingsIntro),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showBatchShareIntroDialog(context, confirmLabel: MaterialLocalizations.of(context).closeButtonLabel),
            ),
          ],
        ),
      ),
    );
  }
}
