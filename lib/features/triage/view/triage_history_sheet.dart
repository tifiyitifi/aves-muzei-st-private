import 'package:aves/features/triage/model/triage_session.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/features/triage/view/triage_action_labels.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/theme/icons.dart';
import 'package:material_ui/material_ui.dart';

/// The session's decisions, newest first, with one undo action.
///
/// Undo is strict LIFO: only the newest applied step can be taken back, because
/// reverting an older step while a newer one still points at the same file would
/// leave the two states disagreeing. The sheet says so instead of offering a
/// button that would fail.
class TriageHistorySheet extends StatelessWidget {
  final TriageSession session;
  final ValueChanged<TriageStep> onUndo;

  const new({
    super.key,
    required this.session,
    required this.onUndo,
  });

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
                  padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 8),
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
                        return ListTile(
                          leading: Icon(triageActionIcon(step.action)),
                          title: Text(triageActionLabel(context, step.action), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            [
                              step.entryName,
                              MaterialLocalizations.of(context).formatTimeOfDay(
                                TimeOfDay.fromDateTime(step.createdAt),
                                alwaysUse24HourFormat: true,
                              ),
                              if (step.status == TriageStepStatus.undone) l10n.triageHistoryUndone,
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

/// A small badge used by the pad header for the undo count.
class TriageUndoBadge extends StatelessWidget {
  final int count;
  final Widget child;

  const new({
    super.key,
    required this.count,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return child;
    return Badge(
      label: Text('$count'),
      child: child,
    );
  }
}

/// The history entry point used by the pad.
Future<void> showTriageHistory({
  required BuildContext context,
  required TriageSession session,
  required ValueChanged<TriageStep> onUndo,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => TriageHistorySheet(session: session, onUndo: onUndo),
  );
}

/// The undo icon and its count, kept here so the pad and the sheet agree.
Widget triageUndoIcon(int count) => TriageUndoBadge(count: count, child: const Icon(AIcons.discard));
