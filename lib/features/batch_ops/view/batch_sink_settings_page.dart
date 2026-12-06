import 'dart:async';

import 'package:aves/features/batch_ops/db/batch_sink_store.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_cleanup_service.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/batch_ops/view/batch_sink_name.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/model/filters/covered/stored_album.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/common/basic/divider.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/dialogs/pick_dialogs/album_pick_page.dart';
import 'package:aves/widgets/filter_grids/common/enums.dart';
import 'package:aves_model/aves_model.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Lists the output containers and edits their retention and time policy.
///
/// A sink that keeps nothing is a record folder; a sink with a rule is a
/// temporary folder. The page never deletes a result itself: "clean now" runs the
/// same service the run start uses, so the row/file rule has one owner.
class BatchSinkSettingsPage extends StatefulWidget {
  static const routeName = '/settings/batch/sinks';

  const new({super.key});

  @override
  State<BatchSinkSettingsPage> createState() => _BatchSinkSettingsPageState();
}

class _BatchSinkSettingsPageState extends State<BatchSinkSettingsPage> {
  List<BatchSink>? _sinks;
  final Map<String, ({int count, int size, int invalid})> _stats = {};

  @override
  void initState() {
    super.initState();
    unawaited(_load(prune: true));
  }

  Future<void> _load({bool prune = false}) async {
    final sinks = await batchSinkService.sinks();
    if (prune) {
      for (final sink in sinks) {
        if (sink.hasRetention) await batchCleanupService.pruneSink(sink);
      }
    }
    final stats = <String, ({int count, int size, int invalid})>{};
    for (final sink in sinks) {
      stats[sink.id] = (
        count: await batchCleanupService.countForSink(sink),
        size: await batchCleanupService.sizeForSink(sink),
        invalid: await batchCleanupService.countInvalidForSink(sink),
      );
    }
    if (!mounted) return;
    setState(() {
      _sinks = sinks;
      _stats
        ..clear()
        ..addAll(stats);
    });
  }

  Future<void> _clearInvalid() async {
    final removed = await batchCleanupService.clearInvalid();
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(context.l10n.batchSinkInvalidCleared(removed))));
    await _load();
  }

  Future<void> _editPolicy(BatchSink sink) async {
    final updated = await showBatchSinkPolicyDialog(context, sink);
    if (updated == null || !mounted) return;
    final store = BatchSinkStore(await getIt<AppDatabaseProvider>().open());
    await store.updatePolicy(sink.id, retentionDays: updated.retentionDays, capacity: updated.capacity, outputTime: updated.outputTime);
    if (updated.hasRetention) await batchCleanupService.pruneSink(updated);
    if (mounted) await _load();
  }

  Future<void> _openAlbum(BatchSink sink) async {
    final directory = batchSinkService.directoryOf(sink);
    if (directory.isEmpty) return;
    final source = context.read<CollectionSource>();
    await Navigator.of(context).push(
      MaterialPageRoute(
        settings: const RouteSettings(name: CollectionPage.routeName),
        builder: (_) => CollectionPage(source: source, filters: {StoredAlbumFilter(directory, null)}),
      ),
    );
  }

  Future<void> _create() async {
    final filter = await pickAlbum(
      context: context,
      moveType: MoveType.copy,
      chipTypes: {AlbumChipType.stored},
      initialGroup: null,
    );
    if (filter is! StoredAlbumFilter || !mounted) return;
    final relative = androidFileUtils.relativeDirectoryFromPath(filter.album);
    if (relative == null || relative.relativeDir.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(context.l10n.batchSinkCreateUnsupported)));
      return;
    }
    final now = DateTime.now();
    final segments = relative.relativeDir.split('/');
    final sink = BatchSink(
      id: 'sink-${now.microsecondsSinceEpoch}',
      name: segments.isEmpty ? relative.relativeDir : segments.last,
      relativePath: relative.relativeDir,
      namePattern: '{name}',
      createdAt: now,
      updatedAt: now,
    );
    final store = BatchSinkStore(await getIt<AppDatabaseProvider>().open());
    await store.save(sink);
    if (mounted) await _load();
  }

  Future<void> _delete(BatchSink sink) async {
    final l10n = context.l10n;
    final count = _stats[sink.id]?.count ?? 0;
    if (count > 0) {
      // A row would outlive its container: the results page and the assist would
      // keep pointing at a sink nobody can resolve, so the user clears it first.
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l10n.batchSinkDeleteNotEmpty)));
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(l10n.batchSinkDeleteBody(batchSinkDisplayName(context, sink))),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.deleteButtonLabel)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final store = BatchSinkStore(await getIt<AppDatabaseProvider>().open());
    await store.deleteSink(sink.id);
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final sinks = _sinks;
    return AvesScaffold(
      appBar: AppBar(title: Text(l10n.batchSinkSettingsTitle)),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.batchSinkSettingsExplanation),
            ),
            if (sinks == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))),
              )
            else
              for (final sink in sinks) ...[
                ListTile(
                  leading: Icon(sink.isNone ? AIcons.copy : AIcons.folder),
                  title: Text(batchSinkDisplayName(context, sink)),
                  subtitle: Text(_subtitle(context, sink)),
                  isThreeLine: true,
                  onTap: () => unawaited(_editPolicy(sink)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (sink.relativePath.isNotEmpty)
                        IconButton(
                          icon: const Icon(Icons.photo_library_outlined),
                          tooltip: l10n.batchSinkOpenAlbum,
                          onPressed: () => unawaited(_openAlbum(sink)),
                        ),
                      if (!sink.builtIn)
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          tooltip: l10n.deleteButtonLabel,
                          onPressed: () => unawaited(_delete(sink)),
                        ),
                    ],
                  ),
                ),
                const ThinDivider(),
              ],
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => unawaited(_create()),
                  icon: const Icon(Icons.add),
                  label: Text(l10n.batchSinkCreate),
                ),
              ),
            ),
            if (_stats.values.any((stat) => stat.invalid > 0))
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => unawaited(_clearInvalid()),
                    icon: const Icon(Icons.cleaning_services_outlined),
                    label: Text(l10n.batchSinkClearInvalid(_stats.values.fold<int>(0, (total, stat) => total + stat.invalid))),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Text(l10n.batchSinkSettingsHint, style: theme.textTheme.bodySmall),
            ),
          ],
        ),
      ),
    );
  }

  String _subtitle(BuildContext context, BatchSink sink) {
    final l10n = context.l10n;
    if (sink.isNone) return l10n.batchSinkNoOutput;
    final stats = _stats[sink.id];
    final lines = <String>[
      l10n.batchSinkFolder(batchSinkService.directoryOf(sink)),
      sink.hasRetention ? batchSinkPolicyLabel(context, sink) : l10n.batchSinkRetentionOff,
    ];
    if (stats != null) {
      lines.add(l10n.batchSinkResultCount(stats.count, _formatBytes(stats.size)));
      if (stats.invalid > 0) lines.add(l10n.batchSinkInvalidCount(stats.invalid));
    }
    return lines.join('\n');
  }

  static String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    return '${value.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
  }
}

/// Edits one sink's retention window, capacity and output time.
///
/// Returns a copy the caller persists: the dialog never writes, so the same
/// editor can be opened from a run preview or a settings page.
Future<BatchSink?> showBatchSinkPolicyDialog(BuildContext context, BatchSink sink) {
  return showDialog<BatchSink>(
    context: context,
    builder: (context) => _BatchSinkPolicyDialog(sink: sink),
  );
}

class _BatchSinkPolicyDialog extends StatefulWidget {
  final BatchSink sink;

  const new({required this.sink});

  @override
  State<_BatchSinkPolicyDialog> createState() => _BatchSinkPolicyDialogState();
}

class _BatchSinkPolicyDialogState extends State<_BatchSinkPolicyDialog> {
  late int _days = widget.sink.retentionDays;
  late int _capacity = widget.sink.capacity;
  late BatchOutputTime _outputTime = widget.sink.outputTime;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (widget.sink.isNone) {
      return AlertDialog(
        title: Text(l10n.batchSinkNoneName),
        content: Text(l10n.batchSinkNoneDescription),
        actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(MaterialLocalizations.of(context).closeButtonLabel))],
      );
    }
    return AlertDialog(
      title: Text(batchSinkDisplayName(context, widget.sink)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<int>(
              initialValue: _days,
              decoration: InputDecoration(labelText: l10n.batchSinkRetentionLabel),
              items: [
                for (final days in BatchSink.retentionDayOptions)
                  DropdownMenuItem(value: days, child: Text(days <= 0 ? l10n.batchSinkRetentionOff : l10n.batchSinkRetentionDays(days))),
              ],
              onChanged: (value) => setState(() => _days = value ?? 0),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _capacity,
              decoration: InputDecoration(labelText: l10n.batchSinkCapacityLabel),
              items: [
                for (final capacity in BatchSink.capacityOptions)
                  DropdownMenuItem(value: capacity, child: Text(capacity <= 0 ? l10n.batchSinkCapacityOff : l10n.batchSinkCapacity(capacity))),
              ],
              onChanged: (value) => setState(() => _capacity = value ?? 0),
            ),
            const SizedBox(height: 16),
            Text(l10n.batchSinkOutputTimeLabel, style: Theme.of(context).textTheme.labelLarge),
            RadioGroup<BatchOutputTime>(
              groupValue: _outputTime,
              onChanged: (value) => setState(() => _outputTime = value ?? BatchOutputTime.now),
              child: Column(
                children: [
                  RadioListTile<BatchOutputTime>(
                    contentPadding: EdgeInsets.zero,
                    value: BatchOutputTime.now,
                    title: Text(l10n.batchSinkOutputTimeNow),
                  ),
                  RadioListTile<BatchOutputTime>(
                    contentPadding: EdgeInsets.zero,
                    value: BatchOutputTime.sourceModified,
                    title: Text(l10n.batchSinkOutputTimeSource),
                    subtitle: Text(l10n.batchSinkOutputTimeSourceHint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(
            widget.sink.copyWith(retentionDays: _days, capacity: _capacity, outputTime: _outputTime, updatedAt: DateTime.now()),
          ),
          child: Text(l10n.saveTooltip),
        ),
      ],
    );
  }
}
