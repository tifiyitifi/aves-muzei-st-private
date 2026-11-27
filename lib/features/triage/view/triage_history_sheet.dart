import 'dart:async';

import 'package:aves/features/triage/model/triage_session.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

Future<void> showTriageHistory({
  required BuildContext context,
  required TriageSession session,
  required ValueChanged<TriageStep> onUndo,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => TriageHistorySheet(session: session, onUndo: onUndo),
  );
}

class TriageHistorySheet extends StatelessWidget {
  final TriageSession session;
  final ValueChanged<TriageStep> onUndo;

  const new({super.key, required this.session, required this.onUndo});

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
                        final undoable = step.id == lastApplied?.id && step.isUndoable && !session.busy;
                        final nonUndoable = step.id == lastApplied?.id && !step.isUndoable && step.status == TriageStepStatus.applied;
                        return ListTile(
                          leading: Icon(nonUndoable ? Icons.warning_amber_rounded : AIcons.sort),
                          title: Text(step.presetName, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            [
                              step.entryName,
                              MaterialLocalizations.of(context).formatTimeOfDay(
                                TimeOfDay.fromDateTime(step.createdAt),
                                alwaysUse24HourFormat: true,
                              ),
                              if (step.status == TriageStepStatus.undone) l10n.triageHistoryUndone,
                              if (nonUndoable) l10n.triageHistoryNonUndoable,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: undoable
                              ? TextButton(
                                  onPressed: () {
                                    Navigator.of(context).maybePop();
                                    onUndo(step);
                                  },
                                  child: Text(l10n.triageUndo),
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
