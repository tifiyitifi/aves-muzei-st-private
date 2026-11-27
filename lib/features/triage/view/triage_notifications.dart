import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/features/triage/model/triage_step.dart';
import 'package:aves/widgets/viewer/controls/notifications.dart';

/// Asks the viewer to show the triage wheel for the current collection.
///
/// The pad and the journal are already loaded by the entry action, so the viewer
/// never has to await a database read while the overlay is animating.
class const TriageStartNotification({
  required final TriagePad pad,
  required final int undoLimit,
  required final bool autoAdvance,
  required final List<TriageStep> steps,
}) extends EquatableNotification {
  @override
  List<Object?> get props => [pad, undoLimit, autoAdvance, steps];
}

/// Asks the viewer to drop the triage wheel. The journal stays on disk.
class TriageStopNotification extends EquatableNotification {
  const new();
}
