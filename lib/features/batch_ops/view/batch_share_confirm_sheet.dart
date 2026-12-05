import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/batch_ops/view/batch_sink_name.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// What the share confirmation panel hands back.
enum BatchShareConfirmAction {
  /// Run the preset as shown.
  run,

  /// Open the bound preset in the editor, where saving overwrites it.
  editPreset,

  /// Open the full action editor (the batch run sheet for a normal share).
  editActions,

  /// Open the share settings page, which shows the folder and its album.
  openTarget,

  /// Open the share settings page, which owns the retention radios.
  openCleanup,
}

/// The chosen action plus the "do not ask again" checkbox.
class BatchShareConfirmResult {
  final BatchShareConfirmAction action;
  final bool remember;

  const new({required this.action, required this.remember});
}

/// Confirms a copy & share run without opening the full batch sheet.
///
/// The panel is a menu of the run's four facts, not a second editor: each row
/// opens the surface that owns it, and the bottom action runs the chain. The
/// user can turn the panel off for later runs with the checkbox; the Batch
/// settings switch turns it back on.
Future<BatchShareConfirmResult?> showBatchShareConfirmSheet(
  BuildContext context, {
  required String title,
  required String presetName,
  required String presetDescription,
  required List<BatchAction> actions,
  required bool groupedWallpaper,
  required BatchSink sink,
}) {
  return showModalBottomSheet<BatchShareConfirmResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _BatchShareConfirmSheet(
      title: title,
      presetName: presetName,
      presetDescription: presetDescription,
      actions: actions,
      groupedWallpaper: groupedWallpaper,
      sink: sink,
    ),
  );
}

class _BatchShareConfirmSheet extends StatefulWidget {
  final String title;
  final String presetName;
  final String presetDescription;
  final List<BatchAction> actions;
  final bool groupedWallpaper;
  final BatchSink sink;

  const new({
    required this.title,
    required this.presetName,
    required this.presetDescription,
    required this.actions,
    required this.groupedWallpaper,
    required this.sink,
  });

  @override
  State<_BatchShareConfirmSheet> createState() => _BatchShareConfirmSheetState();
}

class _BatchShareConfirmSheetState extends State<_BatchShareConfirmSheet> {
  bool _remember = false;

  void _pop(BuildContext context, BatchShareConfirmAction action) {
    Navigator.of(context).pop(BatchShareConfirmResult(action: action, remember: _remember));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final actionSummary = widget.actions.isEmpty
        ? l10n.batchShareConfirmNoActions
        : widget.actions.map((action) => batchToolInfo(action.kind).title(context)).join(' · ');
    final sink = widget.sink;
    final directory = batchSinkService.directoryOf(sink);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(widget.groupedWallpaper ? l10n.batchShareConfirmGroupedExplanation : l10n.batchShareConfirmExplanation),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(AIcons.copy),
            title: Text(l10n.batchShareConfirmPreset),
            subtitle: widget.presetDescription.isEmpty
                ? Text(widget.presetName)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(widget.presetName),
                      Text(widget.presetDescription, style: theme.textTheme.bodySmall),
                    ],
                  ),
            isThreeLine: widget.presetDescription.isNotEmpty,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pop(context, BatchShareConfirmAction.editPreset),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(AIcons.convert),
            title: Text(l10n.batchShareConfirmActions),
            subtitle: Text(actionSummary),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pop(context, BatchShareConfirmAction.editActions),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(AIcons.folder),
            title: Text(l10n.batchShareConfirmTarget),
            subtitle: Text(sink.isNone ? l10n.batchSinkNoOutput : directory),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pop(context, BatchShareConfirmAction.openTarget),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(AIcons.date),
            title: Text(l10n.batchShareConfirmRetention),
            subtitle: Text(
              sink.hasRetention
                  ? '${batchSinkPolicyLabel(context, sink)}\n'
                      '${sink.outputTime == BatchOutputTime.now ? l10n.batchSinkOutputTimeNow : l10n.batchSinkOutputTimeSource}'
                  : l10n.batchSinkRetentionOff,
            ),
            isThreeLine: sink.hasRetention,
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _pop(context, BatchShareConfirmAction.openCleanup),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _remember,
            onChanged: (value) => setState(() => _remember = value ?? false),
            title: Text(l10n.batchShareConfirmRemember),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => _pop(context, BatchShareConfirmAction.editPreset),
                child: Text(l10n.batchShareConfirmEdit),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => _pop(context, BatchShareConfirmAction.run),
                child: Text(l10n.batchShareConfirmRun),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
