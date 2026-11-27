import 'package:aves/features/triage/model/triage_session.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the journal and returns the step the user asked to undo through.
///
/// The caller walks the plan; the sheet only decides which row is the target.
Future<TriageStep?> showTriageHistory({
  required BuildContext context,
  required TriageSession session,
}) {
  return showModalBottomSheet<TriageStep>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => TriageHistorySheet(session: session),
  );
}

class TriageHistorySheet extends StatelessWidget {
  final TriageSession session;

  const new({super.key, required this.session});

  Future<void> _forget(BuildContext context, TriageStep step) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.triageHistoryForgetTitle),
        content: Text(l10n.triageHistoryForgetBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancelTooltip)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.triageHistoryForget)),
        ],
      ),
    );
    if (confirmed == true && context.mounted) session.forget(step);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .7),
        child: ListenableBuilder(
          listenable: session,
          builder: (context, child) {
            final steps = session.history;
            final plan = session.undoPlan;
            final lastApplied = session.lastApplied;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 8, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(l10n.triageHistoryTitle, style: Theme.of(context).textTheme.titleLarge),
                            const SizedBox(height: 4),
                            Text(l10n.triageHistoryLifoHint, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      if (plan.isNotEmpty)
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(plan.last),
                          child: Text(l10n.triageHistoryUndoAll(plan.length)),
                        ),
                      IconButton(
                        tooltip: l10n.triageClose,
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                ),
                if (lastApplied != null && !lastApplied.isUndoable)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 8),
                    child: Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, size: 18, color: Theme.of(context).colorScheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.triageHistoryNonUndoableHint,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.error),
                          ),
                        ),
                      ],
                    ),
                  ),
                const Divider(height: 1),
                if (steps.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(l10n.triageHistoryEmpty),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: steps.length,
                      itemBuilder: (context, index) {
                        final step = steps[index];
                        final undoable = step.isUndoable && !session.busy;
                        final blocked = step.isUndoable && !session.canUndoThrough(step);
                        final stuck = step.status == TriageStepStatus.applied && !step.isUndoable;
                        final localizations = MaterialLocalizations.of(context);
                        // The journal spans sessions, so a time alone would not
                        // say whether a step happened today or last week.
                        final when =
                            '${localizations.formatShortDate(step.createdAt)} '
                            '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(step.createdAt), alwaysUse24HourFormat: true)}';
                        return ListTile(
                          leading: Icon(stuck ? Icons.warning_amber_rounded : AIcons.sort),
                          title: Text(step.presetName, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            [
                              step.entryName,
                              when,
                              if (step.status == TriageStepStatus.undone) l10n.triageHistoryUndone,
                              if (step.status == TriageStepStatus.discarded) l10n.triageHistoryForgotten,
                              if (stuck) l10n.triageHistoryNonUndoable,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: undoable
                              ? TextButton(
                                  onPressed: blocked ? null : () => Navigator.of(context).pop(step),
                                  child: Text(blocked ? l10n.triageUndoBlocked : l10n.triageHistoryUndoToHere),
                                )
                              : stuck
                              ? TextButton(
                                  onPressed: session.busy ? null : () => _forget(context, step),
                                  child: Text(l10n.triageHistoryForget),
                                )
                              : null,
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
