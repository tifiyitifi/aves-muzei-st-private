import 'package:aves/features/triage/model/triage_action.dart';
import 'package:aves/features/triage/model/triage_pad.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// User-facing name of one action, used when a button has no custom label.
String triageActionLabel(BuildContext context, TriageAction action) {
  final l10n = context.l10n;
  return switch (action.kind) {
    .moveTo => _lastSegment(action.target) ?? l10n.triageActionMove,
    .addTag || .removeTag => action.target?.isNotEmpty == true ? action.target! : l10n.triageActionAddTag,
    .setRating => action.rating == null || action.rating == 0 ? l10n.triageRatingNone : l10n.triageRatingValue(action.rating!),
    .favourite => action.favourite == false ? l10n.triageActionUnfavourite : l10n.triageActionFavourite,
    .deleteToBin => l10n.triageActionDeleteToBin,
    .keep => l10n.triageActionKeep,
    .skip => l10n.triageActionSkip,
    .restoreTags || .restoreRating || .restoreFavourite || .restoreFromBin => l10n.triageActionRestore,
  };
}

/// The button's custom label when it has one, otherwise the action's own name.
String triageButtonLabel(BuildContext context, TriageButton button) {
  final custom = button.label.trim();
  return custom.isNotEmpty ? custom : triageActionLabel(context, button.action);
}

/// A one-line explanation of what the action does and where it points.
String triageActionDescription(BuildContext context, TriageAction action) {
  final l10n = context.l10n;
  return switch (action.kind) {
    .moveTo => action.target ?? l10n.triageActionMove,
    .addTag => '${l10n.triageActionAddTag}: ${action.target ?? ''}',
    .removeTag => '${l10n.triageActionRemoveTag}: ${action.target ?? ''}',
    .setRating => l10n.triageActionRating,
    .favourite => action.favourite == false ? l10n.triageActionUnfavourite : l10n.triageActionFavourite,
    .deleteToBin => l10n.triageActionDeleteToBin,
    .keep => l10n.triageActionKeepDescription,
    .skip => l10n.triageActionSkipDescription,
    .restoreTags || .restoreRating || .restoreFavourite || .restoreFromBin => l10n.triageActionRestore,
  };
}

IconData triageActionIcon(TriageAction action) => switch (action.kind) {
  .moveTo => AIcons.move,
  .addTag || .removeTag => AIcons.tag,
  .setRating => AIcons.rating,
  .favourite => AIcons.favourite,
  .deleteToBin => AIcons.delete,
  .keep => AIcons.checked,
  .skip => Icons.skip_next,
  .restoreTags || .restoreRating || .restoreFavourite || .restoreFromBin => AIcons.discard,
};

/// The pad name, or the localized default when the user left it empty.
String triagePadName(BuildContext context, TriagePad pad) {
  final name = pad.name.trim();
  return name.isNotEmpty ? name : context.l10n.triageDefaultPadName;
}

String? _lastSegment(String? path) {
  if (path == null || path.trim().isEmpty) return null;
  final segments = path.split('/').where((segment) => segment.isNotEmpty).toList(growable: false);
  return segments.isEmpty ? path : segments.last;
}
