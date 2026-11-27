import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/widgets/viewer/controls/notifications.dart';

/// Asks the viewer to show the sorting pad for the current collection.
///
/// The pad is already loaded by the entry action, so the viewer never has to
/// await a database read while the overlay is animating.
class const TriageStartNotification({
  required final TriagePad pad,
  required final int undoLimit,
}) extends EquatableNotification {
  @override
  List<Object?> get props => [pad, undoLimit];
}

/// Asks the viewer to drop the sorting pad and its in-memory undo window.
class TriageStopNotification extends EquatableNotification {
  const new();
}
