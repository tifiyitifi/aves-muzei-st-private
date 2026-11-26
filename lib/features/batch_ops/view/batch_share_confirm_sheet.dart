import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/services/batch_share_service.dart';
import 'package:aves/features/batch_ops/view/batch_tool_catalog.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// What the share confirmation panel hands back.
enum BatchShareConfirmAction {
  /// Run the preset as shown.
  run,

  /// Open the full editor (the run sheet or the preset editor) instead.
  edit,
}

/// Confirms a copy & share run without opening the full batch sheet.
///
/// The panel is deliberately a summary, not an editor: detailed action changes
/// belong to the batch sheet, which [BatchShareConfirmAction.edit] opens. The
/// user can turn this panel off in the batch settings.
Future<BatchShareConfirmAction?> showBatchShareConfirmSheet(
  BuildContext context, {
  required String title,
  required String presetName,
  required List<BatchAction> actions,
  required bool groupedWallpaper,
}) {
  return showModalBottomSheet<BatchShareConfirmAction>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _BatchShareConfirmSheet(
      title: title,
      presetName: presetName,
      actions: actions,
      groupedWallpaper: groupedWallpaper,
    ),
  );
}

class _BatchShareConfirmSheet extends StatelessWidget {
  final String title;
  final String presetName;
  final List<BatchAction> actions;
  final bool groupedWallpaper;

  const new({
    required this.title,
    required this.presetName,
    required this.actions,
    required this.groupedWallpaper,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final actionSummary = actions.isEmpty
        ? l10n.batchShareConfirmNoActions
        : actions.map((action) => batchToolInfo(action.kind).title(context)).join(' · ');
    final days = batchSettings.shareRetentionDays;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(groupedWallpaper ? l10n.batchShareConfirmGroupedExplanation : l10n.batchShareConfirmExplanation),
          const SizedBox(height: 16),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(AIcons.copy),
            title: Text(l10n.batchShareConfirmPreset),
            subtitle: Text(presetName),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(AIcons.convert),
            title: Text(l10n.batchShareConfirmActions),
            subtitle: Text(actionSummary),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(AIcons.folder),
            title: Text(l10n.batchShareConfirmTarget),
            subtitle: Text(batchShareService.directory),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(AIcons.date),
            title: Text(l10n.batchShareConfirmRetention),
            subtitle: Text(days <= 0 ? l10n.batchShareRetentionOff : l10n.batchShareRetentionDays(days)),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(BatchShareConfirmAction.edit),
                child: Text(l10n.batchShareConfirmEdit),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(BatchShareConfirmAction.run),
                child: Text(l10n.batchShareConfirmRun),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
