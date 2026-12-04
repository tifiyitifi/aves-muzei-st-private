import 'dart:async';

import 'package:aves/features/meta_settings/model/setting_def.dart';
import 'package:aves/features/session_restore/log.dart';
import 'package:aves/features/session_restore/session_restore_prefs.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Settings row for the session-restore staleness window.
///
/// The value is a plain minute count with a floor of five minutes, or "never",
/// which restores the feature's original life-cycle-only behaviour. The row is
/// placed in the Visible & wallpaper category even though the policy applies to
/// the whole app: that is where the user asked to find the wallpaper page's
/// persistence rule.
class SessionRestoreWindowEditor extends StatefulWidget {
  final SettingDef def;

  const new({super.key, required this.def});

  @override
  State<SessionRestoreWindowEditor> createState() => _SessionRestoreWindowEditorState();
}

class _SessionRestoreWindowEditorState extends State<SessionRestoreWindowEditor> {
  int? _minutes;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      await sessionRestorePrefs.init();
    } catch (error, stack) {
      sessionRestoreLog.w('failed to initialize the session restore window editor', error, stack);
    }
    if (!mounted) return;
    setState(() => _minutes = sessionRestorePrefs.maxAgeMinutes);
  }

  Future<void> _edit() async {
    final minutes = _minutes;
    if (minutes == null) return;
    final value = await showDialog<int>(
      context: context,
      builder: (_) => _SessionRestoreWindowDialog(minutes: minutes),
    );
    if (value == null || !mounted) return;
    await sessionRestorePrefs.setMaxAgeMinutes(value);
    if (!mounted) return;
    setState(() => _minutes = sessionRestorePrefs.maxAgeMinutes);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: sessionRestorePrefs,
      builder: (context, _) {
        final minutes = _minutes;
        final enabled = sessionRestorePrefs.enabled;
        return ListTile(
          title: Text(widget.def.title(context)),
          subtitle: minutes == null ? null : Text(enabled ? _summary(context, minutes) : context.l10n.settingsSessionRestoreWindowDisabledSubtitle),
          enabled: minutes != null && enabled,
          onTap: minutes == null || !enabled ? null : () => unawaited(_edit()),
        );
      },
    );
  }
}

String _summary(BuildContext context, int minutes) {
  final l10n = context.l10n;
  if (minutes == SessionRestorePrefs.never) return l10n.settingsSessionRestoreWindowNever;
  const day = 24 * 60;
  if (minutes % day == 0) return l10n.settingsSessionRestoreWindowDaysValue(minutes ~/ day);
  if (minutes % 60 == 0) return l10n.settingsSessionRestoreWindowHoursValue(minutes ~/ 60);
  return l10n.settingsSessionRestoreWindowMinutesValue(minutes);
}

class _SessionRestoreWindowDialog extends StatefulWidget {
  final int minutes;

  const new({required this.minutes});

  @override
  State<_SessionRestoreWindowDialog> createState() => _SessionRestoreWindowDialogState();
}

class _SessionRestoreWindowDialogState extends State<_SessionRestoreWindowDialog> {
  late final TextEditingController _controller;
  late bool _never;

  @override
  void initState() {
    super.initState();
    _never = widget.minutes == SessionRestorePrefs.never;
    _controller = TextEditingController(
      text: '${widget.minutes == SessionRestorePrefs.never ? SessionRestorePrefs.defaultMaxAgeMinutes : widget.minutes}',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (_never) {
      Navigator.pop(context, SessionRestorePrefs.never);
      return;
    }
    final minutes = int.tryParse(_controller.text) ?? SessionRestorePrefs.defaultMaxAgeMinutes;
    Navigator.pop(context, SessionRestorePrefs.normalize(minutes));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(l10n.settingsSessionRestoreWindowDialogTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            enabled: !_never,
            autofocus: !_never,
            keyboardType: TextInputType.number,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: l10n.settingsSessionRestoreWindowMinutes,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.settingsSessionRestoreWindowMinimum,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          CheckboxListTile(
            value: _never,
            onChanged: (value) => setState(() => _never = value ?? false),
            title: Text(l10n.settingsSessionRestoreWindowNever),
            subtitle: Text(l10n.settingsSessionRestoreWindowNeverHint),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: EdgeInsets.zero,
            dense: true,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(MaterialLocalizations.of(context).cancelButtonLabel)),
        TextButton(onPressed: _submit, child: Text(MaterialLocalizations.of(context).okButtonLabel)),
      ],
    );
  }
}
