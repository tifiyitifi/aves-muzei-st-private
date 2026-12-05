import 'dart:async';

import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:aves/features/batch_ops/services/batch_preset_service.dart';
import 'package:aves/features/batch_ops/services/batch_settings.dart';
import 'package:aves/features/batch_ops/view/batch_preset_editor_page.dart';
import 'package:aves/features/batch_ops/view/batch_preset_name.dart';
import 'package:aves/features/batch_ops/view/batch_run_sheet.dart';
import 'package:aves/features/batch_ops/view/batch_share_confirm_sheet.dart';
import 'package:aves/features/batch_ops/view/batch_share_runner.dart';
import 'package:aves/features/batch_ops/view/batch_share_settings_page.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Entry point for the normal copy & share action.
///
/// The action is a batch run with a preset, not a second engine. By default it
/// opens a confirmation panel that shows the active `share` preset, the target
/// folder and the retention; the user can edit the chain or run it. Turning
/// "run silently" on in the batch settings skips the panel.
Future<void> startBatchShare(BuildContext context, Set<AvesEntry> entries) async {
  final l10n = context.l10n;
  if (!entries.any((entry) => entry.isImage && !entry.isRaw)) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(l10n.batchShareNoImageFeedback)));
    return;
  }

  await batchSettings.ensureLoaded();
  if (!await ensureBatchShareIntro(context) || !context.mounted) return;

  var actions = await batchPresetService.boundActions(BatchProfileKind.share);
  var profile = await batchPresetService.boundProfile(BatchProfileKind.share);
  var sink = await batchPresetService.boundSink(BatchProfileKind.share);
  if (!context.mounted) return;

  if (batchSettings.shareCopySilent) {
    await runBatchSelection(context, entries, sink: sink, actions: actions);
    return;
  }

  while (context.mounted) {
    final result = await showBatchShareConfirmSheet(
      context,
      title: l10n.batchShareSettingsTitle,
      presetName: batchPresetDisplayName(context, profile),
      presetDescription: batchPresetDisplayDescription(context, profile),
      actions: actions,
      groupedWallpaper: false,
      sink: sink,
    );
    if (result == null || !context.mounted) return;
    switch (result.action) {
      case BatchShareConfirmAction.run:
        if (result.remember) await batchSettings.setShareCopySilent(true);
        if (!context.mounted) return;
        await runBatchSelection(context, entries, sink: sink, actions: actions);
        return;
      case BatchShareConfirmAction.editPreset:
        await Navigator.of(context).push(
          MaterialPageRoute(
            settings: const RouteSettings(name: BatchPresetEditorPage.routeName),
            builder: (_) => BatchPresetEditorPage(kind: BatchProfileKind.share, profile: profile),
          ),
        );
      case BatchShareConfirmAction.editActions:
        await startBatch(context, entries, initialSinkId: sink.id, initialPresetId: profile?.id, presetActions: actions);
        return;
      case BatchShareConfirmAction.openTarget:
      case BatchShareConfirmAction.openCleanup:
        await Navigator.of(context).push(
          MaterialPageRoute(
            settings: const RouteSettings(name: BatchShareSettingsPage.routeName),
            builder: (_) => const BatchShareSettingsPage(),
          ),
        );
    }
    if (!context.mounted) return;
    // The editor or the settings page can change the binding, the chain or the
    // sink policy; re-read before showing the panel again.
    actions = await batchPresetService.boundActions(BatchProfileKind.share);
    profile = await batchPresetService.boundProfile(BatchProfileKind.share);
    sink = await batchPresetService.boundSink(BatchProfileKind.share);
  }
}
