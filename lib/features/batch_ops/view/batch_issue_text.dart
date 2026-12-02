import 'package:aves/features/batch_ops/model/batch_issue.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Localized text for one batch issue reason code.
///
/// The native engine and the Dart stage send stable codes, never display text.
/// An unknown code (a newer native build, a platform error string) falls back to
/// one generic line, so a report can always render without leaking an English
/// sentence or a path.
String batchIssueReasonText(BuildContext context, String? reason) {
  final l10n = context.l10n;
  return switch (reason) {
    'no-footer-band' => l10n.batchIssueNoBand,
    'decode-failed' => l10n.batchIssueDecodeFailed,
    'process-failed' => l10n.batchIssueProcessFailed,
    'write-failed' => l10n.batchIssueWriteFailed,
    'no-destination' => l10n.batchIssueNoDestination,
    'move' => l10n.batchIssueMoveFailed,
    'metadata' => l10n.batchIssueMetadataFailed,
    'trash' => l10n.batchIssueTrashFailed,
    'bin-disabled' => l10n.batchIssueBinDisabled,
    'result-unavailable' => l10n.batchIssueResultUnavailable,
    _ => l10n.batchIssueUnknown,
  };
}

/// Short label for the issue kind, used as the trailing text of a report row.
String batchIssueKindText(BuildContext context, BatchIssueKind kind) {
  final l10n = context.l10n;
  return switch (kind) {
    BatchIssueKind.failed => l10n.batchIssueFailed,
    BatchIssueKind.skipped => l10n.batchIssueSkipped,
  };
}
