import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Explains, before the system dialog, why the connected Wi-Fi information needs
/// precise location and what stops working without it.
///
/// Android redacts the name and the saved-network identity unless the app holds
/// precise location and location services are on, on every release (decision
/// 0009). A bare system prompt cannot say what the app does with the permission
/// or which rules it unlocks, so the request is introduced by this dialog.
Future<bool> showWallpaperWifiPermissionRationale(BuildContext context) async {
  final l10n = context.l10n;
  final accepted = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.wallpaperAutoSwitchWifiRationaleTitle),
      content: Text(l10n.wallpaperAutoSwitchWifiRationaleBody),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.wallpaperAutoSwitchWifiRationaleCancel)),
        TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.wallpaperAutoSwitchWifiRationaleContinue)),
      ],
    ),
  );
  return accepted ?? false;
}
