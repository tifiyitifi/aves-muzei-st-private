import 'package:aves/features/batch_ops/model/batch_run_history.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/theme/format.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Label of one run history entry.
///
/// The image count and time are stored, the text is not: a later locale or
/// 12/24-hour change must relabel the same row.
String batchRunHistoryName(BuildContext context, BatchRunHistoryEntry entry) {
  final dateTime = formatDateTime(entry.createdAt, settings.avesLocale, MediaQuery.alwaysUse24HourFormatOf(context));
  return context.l10n.batchRunHistoryName(dateTime, entry.fileCount);
}
