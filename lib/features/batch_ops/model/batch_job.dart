import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/batch_ops/model/batch_result.dart';
import 'package:flutter/foundation.dart';

/// One source image in a job.
@immutable
class BatchItem {
  final int entryId;
  final String uri;
  final String displayName;
  final String? mimeType;

  const new({
    required this.entryId,
    required this.uri,
    required this.displayName,
    this.mimeType,
  });

  Map<String, Object?> toMap() => {
    'entryId': entryId,
    'uri': uri,
    'displayName': displayName,
    'mimeType': mimeType,
  };
}

/// Whether a run belongs in the ad-hoc history.
///
/// Share output and an untouched saved preset are already recoverable from their
/// own lists, so only a normal batch started from a temporary chain is recorded.
bool shouldRecordBatchRunHistory({required BatchRunTarget target, required bool fromSavedPreset}) =>
    target == BatchRunTarget.batchResults && !fromSavedPreset;

/// What the run sheet hands back: the action chain and where it writes.
@immutable
class BatchRunSelection {
  final List<BatchAction> actions;
  final BatchRunTarget target;

  /// Whether this chain is an ad-hoc normal batch run worth remembering.
  ///
  /// Share targets and untouched saved presets are already recoverable, so the
  /// sheet leaves this false for them.
  final bool recordHistory;

  const new({required this.actions, required this.target, this.recordHistory = false});
}

/// Where the processed images go and how they are named.
///
/// The default is the fork's batch results folder. Copy-share will later pass its
/// own folder without changing the engine.
@immutable
class BatchOutput {
  static const String defaultRelativePath = batchResultsRelativeRoot;

  final String relativePath;
  final String namePattern;
  final String format;
  final int quality;

  const new({
    this.relativePath = defaultRelativePath,
    this.namePattern = '{name}',
    this.format = 'keep',
    this.quality = 100,
  });

  Map<String, Object?> toMap() => {
    'relativePath': relativePath,
    'namePattern': namePattern,
    'format': format,
    'quality': quality,
  };
}

@immutable
class BatchJob {
  final String jobId;
  final List<BatchItem> items;
  final List<BatchAction> actions;
  final BatchOutput output;

  const new({
    required this.jobId,
    required this.items,
    required this.actions,
    this.output = const BatchOutput(),
  });

  Map<String, Object?> toMap() => {
    'jobId': jobId,
    'items': items.map((item) => item.toMap()).toList(),
    // File placement and metadata run in Dart after the native job; sending
    // their ids to the native registry would fail the item as an unknown tool.
    'tools': actions.where((action) => action.enabled && !action.runsInDart).map((action) => action.toToolSpec()).toList(),
    'output': output.toMap(),
  };
}

enum BatchEventType {
  jobStarted,
  itemStarted,
  itemProgress,
  itemDone,
  itemFailed,
  itemSkipped,
  jobDone;

  static BatchEventType? tryParse(String? value) {
    for (final type in values) {
      if (type.name == value) return type;
    }
    return null;
  }
}

/// One event of the native job stream.
@immutable
class BatchEvent {
  final BatchEventType type;
  final String? jobId;
  final int? index;
  final int? entryId;
  final String? uri;
  final String? message;
  final int? itemCount;
  final int? done;
  final int? failed;
  final int? skipped;

  /// The source name this finished item contributes to the run's clipboard
  /// list, already formatted for the copy-name tool. Absent when the item did
  /// not finish or the chain does not copy names.
  ///
  /// The controller collects these and writes the clipboard once the Dart stage
  /// of every item has finished, so a metadata or placement failure can keep its
  /// name out of the list.
  final String? clipboardName;
  final bool cancelled;

  /// Result file facts carried by `itemDone`, read back from the MediaStore row
  /// the job just wrote, so a result is recorded without a second lookup.
  final String? path;
  final String? name;
  final int? size;
  final String? mimeType;

  const new({
    required this.type,
    this.jobId,
    this.index,
    this.entryId,
    this.uri,
    this.message,
    this.itemCount,
    this.done,
    this.failed,
    this.skipped,
    this.clipboardName,
    this.cancelled = false,
    this.path,
    this.name,
    this.size,
    this.mimeType,
  });

  static BatchEvent? tryFromMap(Map<Object?, Object?> map) {
    final type = BatchEventType.tryParse(map['type'] as String?);
    if (type == null) return null;
    int? asInt(Object? value) => value is num ? value.toInt() : null;
    return BatchEvent(
      type: type,
      jobId: map['jobId'] as String?,
      index: asInt(map['index']),
      entryId: asInt(map['entryId']),
      uri: map['uri'] as String?,
      message: map['message'] as String?,
      itemCount: asInt(map['itemCount']),
      done: asInt(map['done']),
      failed: asInt(map['failed']),
      skipped: asInt(map['skipped']),
      clipboardName: map['clipboardName'] as String?,
      cancelled: map['cancelled'] == true,
      path: map['path'] as String?,
      name: map['name'] as String?,
      size: asInt(map['size']),
      mimeType: map['mimeType'] as String?,
    );
  }
}
