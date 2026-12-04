import 'dart:async';

import 'package:aves/features/meta_settings/model/setting_def.dart';
import 'package:aves/features/session_restore/log.dart';
import 'package:aves/features/session_restore/session_restore_prefs.dart';
import 'package:material_ui/material_ui.dart';

/// Settings row for the session-restore switch.
///
/// Restoring is opt-in, so the row reads as a plain switch. Turning it off also
/// drops the stored snapshot through `SessionRestorePrefs`.
class SessionRestoreEnabledEditor extends StatefulWidget {
  final SettingDef def;

  const new({super.key, required this.def});

  @override
  State<SessionRestoreEnabledEditor> createState() => _SessionRestoreEnabledEditorState();
}

class _SessionRestoreEnabledEditorState extends State<SessionRestoreEnabledEditor> {
  bool? _enabled;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await sessionRestorePrefs.init();
    } catch (error, stack) {
      sessionRestoreLog.w('failed to initialize the session restore switch editor', error, stack);
    }
    if (!mounted) return;
    setState(() => _enabled = sessionRestorePrefs.enabled);
  }

  Future<void> _set(bool value) async {
    try {
      await sessionRestorePrefs.setEnabled(value);
    } catch (error, stack) {
      sessionRestoreLog.w('failed to write the session restore switch', error, stack);
    }
    if (!mounted) return;
    setState(() => _enabled = sessionRestorePrefs.enabled);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = _enabled;
    return SwitchListTile(
      value: enabled ?? false,
      // Greyed until the stored value is known, so a tap can never write a value
      // the user did not see.
      onChanged: enabled == null ? null : (value) => unawaited(_set(value)),
      title: Text(widget.def.title(context)),
      subtitle: widget.def.subtitle == null ? null : Text(widget.def.subtitle!(context)),
    );
  }
}
