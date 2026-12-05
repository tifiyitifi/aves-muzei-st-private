import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

/// Localized label of a sink.
///
/// A built-in row stores no name: its label follows the app's language. A user
/// sink stores the text the user typed, so it stays exactly as written.
String batchSinkDisplayName(BuildContext context, BatchSink? sink) {
  if (sink == null) return '';
  if (sink.name.isNotEmpty) return sink.name;
  final l10n = context.l10n;
  return switch (sink.id) {
    BatchSink.resultsId => l10n.batchSinkResultsName,
    BatchSink.shareId => l10n.batchSinkShareName,
    BatchSink.wallpaperId => l10n.batchSinkWallpaperName,
    BatchSink.noneId => l10n.batchSinkNoneName,
    _ => sink.id,
  };
}

/// Human-readable retention policy, or the "no cleanup" sentence.
String batchSinkPolicyLabel(BuildContext context, BatchSink sink) {
  final l10n = context.l10n;
  final parts = <String>[
    if (sink.retentionDays > 0) l10n.batchSinkRetentionDays(sink.retentionDays) else l10n.batchSinkRetentionOff,
    if (sink.capacity > 0) l10n.batchSinkCapacity(sink.capacity),
  ];
  return parts.join(' · ');
}
