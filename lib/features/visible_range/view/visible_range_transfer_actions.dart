import 'dart:convert';

import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/features/visible_range/services/visible_range_transfer.dart';
import 'package:aves/ref/mime_types.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/common/action_mixins/feedback.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

/// File-level transfer used by the visibility page's own menu.
///
/// It writes the same JSON the app-wide export writes, so a file made from this
/// menu can also be imported from Settings and vice versa.
Future<void> exportVisibleRanges(BuildContext context) async {
  final l10n = context.l10n;
  final db = await getIt<AppDatabaseProvider>().open();
  final json = await VisibleRangeTransfer(VisibleRangeStore(db)).export();
  final success = await storageService.createFile(
    basename: 'aves-visible-ranges-${DateTime.now().millisecondsSinceEpoch}',
    mimeType: MimeTypes.json,
    bytes: utf8.encode(const JsonEncoder.withIndent('  ').convert(json)),
  );
  if (!context.mounted) return;
  if (success == null) return;
  _feedback.showFeedback(
    context,
    success ? FeedbackType.info : FeedbackType.warn,
    success ? l10n.genericSuccessFeedback : l10n.genericFailureFeedback,
  );
}

Future<void> importVisibleRanges(BuildContext context) async {
  final l10n = context.l10n;
  final bytes = await storageService.openFile();
  if (bytes.isEmpty || !context.mounted) return;
  try {
    final json = jsonDecode(utf8.decode(bytes));
    final db = await getIt<AppDatabaseProvider>().open();
    final count = await VisibleRangeTransfer(VisibleRangeStore(db)).import(json);
    await visibleRangeController.reload();
    if (!context.mounted) return;
    _feedback.showFeedback(context, FeedbackType.info, l10n.visibleRangeTransferImported(count));
  } catch (_) {
    if (!context.mounted) return;
    _feedback.showFeedback(context, FeedbackType.warn, l10n.genericFailureFeedback);
  }
}

class _Feedback with FeedbackMixin;

final _feedback = _Feedback();
