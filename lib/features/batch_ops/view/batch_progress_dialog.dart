import 'package:aves/features/batch_ops/services/batch_run_controller.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Live progress for one batch job.
///
/// The dialog owns no controller: the caller creates and disposes it, so closing
/// the dialog can never cancel a job that the native side is still writing. The
/// caller waits for [BatchRunController.settled] and the pending records after
/// the dialog closes, which is what keeps a dismissed dialog from orphaning the
/// results it could no longer record.
///
/// The dialog closes itself on the terminal state: a run that finished while the
/// user was not looking must not leave a modal blocking the app. Cancel stays
/// reachable only while the job runs, because a terminal job has nothing left to
/// cancel.
class BatchProgressDialog extends StatefulWidget {
  final BatchRunController controller;

  const new({super.key, required this.controller});

  @override
  State<BatchProgressDialog> createState() => _BatchProgressDialogState();
}

class _BatchProgressDialogState extends State<BatchProgressDialog> {
  /// Set once the terminal state is seen, so the listener, the idle check and a
  /// late rebuild cannot schedule a second pop.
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
    if (_closing || widget.controller.isRunning || !mounted) return;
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
      builder: (context, child) => AlertDialog(
        title: Text(l10n.batchProgressTitle),
        content: Column(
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
          ],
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
      ),
    );
  }
}
