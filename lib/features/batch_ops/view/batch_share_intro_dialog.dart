import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/batch_ops/services/batch_sink_service.dart';
import 'package:aves/features/batch_ops/view/batch_share_settings_page.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Why copy & share writes its own folder, shown once per install.
///
/// The explanation is deliberately concrete: share output is a temporary copy,
/// not a backup, and it is cleaned automatically. Dismissing the dialog does not
/// start a run; the user has to choose to continue.
Future<bool> showBatchShareIntroDialog(BuildContext context, {String? confirmLabel}) async {
  final proceed = await showDialog<bool>(
    context: context,
    builder: (context) => _BatchShareIntroDialog(confirmLabel: confirmLabel),
  );
  return proceed == true;
}

class _BatchShareIntroDialog extends StatefulWidget {
  final String? confirmLabel;

  const new({this.confirmLabel});

  @override
  State<_BatchShareIntroDialog> createState() => _BatchShareIntroDialogState();
}

class _BatchShareIntroDialogState extends State<_BatchShareIntroDialog> {
  int? _days;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final sink = await batchSinkService.resolve(BatchSink.shareId);
    if (mounted) setState(() => _days = sink.retentionDays);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final days = _days;
    return AlertDialog(
      title: Text(l10n.batchShareIntroTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.batchShareIntroBody),
            const SizedBox(height: 12),
            // The dialog can open the settings page, so the retention sentence
            // must follow a change made there. Until the sink is read, the
            // default sentence is the same one a fresh install shows.
            Text(days == null || days > 0 ? l10n.batchShareIntroRetention(days ?? BatchSink.defaultRetentionDays) : l10n.batchShareIntroKeep),
            const SizedBox(height: 12),
            Text(l10n.batchShareIntroNotBackup),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              settings: const RouteSettings(name: BatchShareSettingsPage.routeName),
              builder: (_) => const BatchShareSettingsPage(),
            ),
          ),
          child: Text(l10n.batchShareIntroSettings),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(widget.confirmLabel ?? l10n.batchShareIntroContinue),
        ),
      ],
    );
  }
}
