import 'package:flutter/foundation.dart';

/// Whether an item was not written because it failed or because the chain
/// decided it needed no output.
enum BatchIssueKind { failed, skipped }

/// One item the run did not finish, kept for the completion report.
///
/// The reason is a stable code shared with the native side (`no-footer-band`,
/// `decode-failed`, ...) rather than display text: the view localizes it, and a
/// profile or a log never carries an English sentence. A null reason is an
/// unexpected failure the code does not know.
@immutable
class BatchIssue {
  final int index;
  final int entryId;
  final String name;
  final BatchIssueKind kind;
  final String? reason;

  const new({
    required this.index,
    required this.entryId,
    required this.name,
    required this.kind,
    this.reason,
  });
}
