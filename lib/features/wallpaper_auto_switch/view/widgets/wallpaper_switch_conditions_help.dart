import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Explains how conditions combine, when a rule is evaluated and why a named
/// Wi-Fi rule needs location access.
///
/// The editor hint is one line; this dialog is the place for the details the
/// user otherwise has to infer, including that the app cannot turn location
/// services off on its own.
Future<void> showWallpaperSwitchConditionsHelp(BuildContext context) {
  final l10n = context.l10n;
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.wallpaperAutoSwitchConditionsHelpTitle),
      content: SingleChildScrollView(child: Text(l10n.wallpaperAutoSwitchConditionsHelpBody)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    ),
  );
}
