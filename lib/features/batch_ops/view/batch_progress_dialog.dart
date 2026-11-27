import 'package:aves/features/batch_ops/services/batch_run_controller.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Live progress for one batch job, and the completion page it ends on.
///
/// The dialog owns no controller: the caller creates and disposes it, so closing
/// the dialog can never cancel a job that the native side is still writing. The
/// caller waits for [BatchRunController.settled] and the pending records after
/// the dialog closes, which is what keeps a dismissed dialog from orphaning the
/// results it could no longer record.
///
/// A successful run keeps its completion page unless the user opted into
/// auto-closing it: the page is where the result summary, the "names copied"
/// line and the opt-out checkbox live. Cancelled and failed runs still close
/// themselves, and Cancel stays reachable only while the job runs.
class BatchProgressDialog extends StatefulWidget {
  final BatchRunController controller;

  /// Whether a successful run should close the dialog without a tap.
  final bool autoCloseOnDone;

  /// Persists the completion page's opt-out checkbox.
  final ValueChanged<bool> onAutoCloseChanged;

  const new({
    super.key,
    required this.controller,
    required this.autoCloseOnDone,
    required this.onAutoCloseChanged,
  });

  @override
  State<BatchProgressDialog> createState() => _BatchProgressDialogState();
}

class _BatchProgressDialogState extends State<BatchProgressDialog> {
  /// The value the dialog opened with. The checkbox may change it, but that
  /// choice applies to the next run, not to the page already on screen.
  late final bool _autoCloseAtStart = widget.autoCloseOnDone;
  late bool _autoClose = widget.autoCloseOnDone;

  /// Set once a terminal state is handled, so a late rebuild cannot pop a
  /// completion page the user is looking at.
  bool _terminalHandled = false;

  /// Set once the terminal state schedules a pop, so a second notification
  /// cannot schedule another one.
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_maybeClose);
    // A controller that reached its terminal state before the dialog was built
    // never notifies again, so the first check cannot wait for an event.
    _maybeClose();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_maybeClose);
    super.dispose();
  }

  void _maybeClose() {
    if (_terminalHandled || _closing || !mounted || widget.controller.isRunning) return;
    _terminalHandled = true;
    // A successful run keeps the completion page unless auto-close was already
    // chosen. The checkbox below can turn it on, but only for later runs.
    if (widget.controller.state == BatchRunState.done && !_autoCloseAtStart) return;

    _closing = true;
    // The listener can fire from inside a build or a notification, where a pop
    // would tear the navigator down under the frame that is still painting.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) navigator.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) {
        final done = controller.state == BatchRunState.done;
        return AlertDialog(
          title: Text(l10n.batchProgressTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(value: controller.total > 0 ? (controller.done + controller.failed + controller.skipped) / controller.total : null),
                const SizedBox(height: 12),
                Text(
                  switch (controller.state) {
                    BatchRunState.done => l10n.batchDoneSummary(controller.done, controller.total),
                    BatchRunState.cancelled => l10n.batchCancelledSummary(controller.done, controller.total),
                    _ => l10n.batchProgressSummary(controller.done, controller.total, controller.failed),
                  },
                ),
                if (controller.skipped > 0) ...[
                  const SizedBox(height: 4),
                  Text(l10n.batchSkippedSummary(controller.skipped)),
                ],
                if (done && controller.copiedNames > 0) ...[
                  const SizedBox(height: 4),
                  Text(l10n.batchNamesCopied(controller.copiedNames)),
                ],
                if (done)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(l10n.batchDoneAutoClose),
                    value: _autoClose,
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _autoClose = value);
                      widget.onAutoCloseChanged(value);
                    },
                  ),
              ],
            ),
          ),
          actions: [
            if (controller.isRunning)
              TextButton(
                onPressed: controller.cancel,
                child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
              )
            else
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(MaterialLocalizations.of(context).closeButtonLabel),
              ),
          ],
        );
      },
    );
  }
}
