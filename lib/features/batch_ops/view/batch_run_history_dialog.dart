import 'package:aves/features/batch_ops/model/batch_run_history.dart';
import 'package:aves/features/batch_ops/view/batch_run_history_name.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Picks one configuration from the run history.
///
/// The caller applies the returned chain; the dialog never runs anything itself.
Future<BatchRunHistoryEntry?> showBatchRunHistoryDialog(BuildContext context, {required List<BatchRunHistoryEntry> entries}) {
  final l10n = context.l10n;
  return showDialog<BatchRunHistoryEntry>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.batchRunHistoryTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: entries.isEmpty
            ? Text(l10n.batchRunHistoryEmpty)
            : ListView(
                shrinkWrap: true,
                children: [
                  for (final entry in entries)
                    ListTile(
                      leading: const Icon(Icons.history),
                      title: Text(batchRunHistoryName(context, entry)),
                      onTap: () => Navigator.of(context).pop(entry),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
      ],
    ),
  );
}
