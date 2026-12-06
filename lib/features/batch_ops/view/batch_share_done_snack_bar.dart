import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// The bar shown when a copy & share run finishes.
///
/// The run never opens the system share sheet: the user may want to review the
/// copies first, or share only some of them, so the bar links to the folder and
/// the sharing stays an explicit second step. The wallpaper pad links to its
/// records instead, because its copies are scoped to their own sink.
SnackBar batchShareDoneSnackBar(BuildContext context, int count, {required VoidCallback onView, String? actionLabel}) {
  final l10n = context.l10n;
  return SnackBar(
    content: Text(l10n.batchShareReady(count)),
    action: SnackBarAction(
      label: actionLabel ?? l10n.batchViewResults,
      onPressed: onView,
    ),
    // The app's Material fork keeps an action snack bar up until the action is
    // used unless `persist` is explicit. This bar only points at the result, so
    // it follows the app's feedback convention and auto-dismisses.
    persist: false,
  );
}

/// The bar shown when a normal batch run finishes.
///
/// The count is what the run did, not what a results list contains: a copy-only
/// run has no "ready" state to report, so the text stays generic.
SnackBar batchRunDoneSnackBar(BuildContext context, int count, {required VoidCallback onView}) {
  final l10n = context.l10n;
  return SnackBar(
    content: Text(l10n.batchRunDone(count)),
    action: SnackBarAction(
      label: l10n.batchViewResults,
      onPressed: onView,
    ),
    persist: false,
  );
}
