import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:flutter/foundation.dart';

/// One source image in a job.
@immutable
class BatchItem {
  final int entryId;
  final String uri;
  final String displayName;
  final String? mimeType;

  /// The source's modification time, when known.
  ///
  /// A sink that keeps the source time needs it at write time; passing it with
  /// the item avoids a second MediaStore lookup on the native side.
  final int? dateModifiedMillis;

  const new({
    required this.entryId,
    required this.uri,
    required this.displayName,
    this.mimeType,
    this.dateModifiedMillis,
  });

  Map<String, Object?> toMap() => {
    'entryId': entryId,
    'uri': uri,
    'displayName': displayName,
    'mimeType': mimeType,
    'dateModifiedMillis': dateModifiedMillis,
  };
}

/// Whether a run belongs in the ad-hoc history.
///
/// The history is the run's recall list, separate from the saved presets: a
/// normal batch run is always recorded, whether it used a preset or a
/// hand-picked chain. Share and wallpaper runs are recoverable from their own
/// preset and sinks, so they are not.
bool shouldRecordBatchRunHistory({required String sinkId, required bool fromSavedPreset}) =>
    (sinkId == BatchSink.resultsId || sinkId.startsWith('album:')) && !fromSavedPreset;

/// What the run sheet hands back: the action chain and where it writes.
@immutable
class BatchRunSelection {
  final List<BatchAction> actions;

  /// The output container the run writes into.
  final String sinkId;

  /// Whether this chain is an ad-hoc normal batch run worth remembering.
  ///
  /// Share targets and untouched saved presets are already recoverable, so the
  /// sheet leaves this false for them.
  final bool recordHistory;

  const new({required this.actions, required this.sinkId, this.recordHistory = false});
}

/// Where the processed images go and how they are named.
@immutable
class BatchOutput {
  static const String defaultRelativePath = batchResultsRelativeRoot;

  final String relativePath;
  final String namePattern;
  final String format;
  final int quality;

  /// The output container that owns the file, recorded with the result so
  /// cleanup and the search assist can scope it.
  final String sinkId;

  /// Whether the writer stamps the result with the run time or the source time.
  final BatchOutputTime outputTime;

  /// What the output action does. An album destination records under
  /// [recordSinkId] but is never cleaned.
  final BatchOutputMode mode;

  const new({
    this.relativePath = defaultRelativePath,
    this.namePattern = '{name}',
    this.format = 'keep',
    this.quality = 100,
    this.sinkId = BatchSink.resultsId,
    this.outputTime = BatchOutputTime.now,
    this.mode = BatchOutputMode.sink,
  });

  factory fromSink(BatchSink sink) => BatchOutput(
        relativePath: sink.relativePath,
        namePattern: sink.namePattern,
        sinkId: sink.id,
        outputTime: sink.outputTime,
        mode: sink.isNone ? BatchOutputMode.none : BatchOutputMode.sink,
      );

  /// Resolves the output action into the native spec.
  ///
  /// A sink keeps its folder, name pattern and policy. An album writes the
  /// plain name into the chosen folder; its record is grouped under
  /// `album:<path>` so no sink cleanup ever matches it.
  factory fromOutputAction(BatchAction action, {required BatchSink sink}) {
    switch (action.outputMode) {
      case BatchOutputMode.sink:
        return BatchOutput(
          relativePath: sink.relativePath,
          namePattern: sink.namePattern,
          sinkId: sink.id,
          outputTime: sink.outputTime,
          mode: sink.isNone ? BatchOutputMode.none : BatchOutputMode.sink,
        );
      case BatchOutputMode.albumCopy:
      case BatchOutputMode.albumMove:
        return BatchOutput(
          relativePath: action.outputRelativePath,
          namePattern: '{name}',
          sinkId: 'album:${action.outputRelativePath}',
          outputTime: action.outputUsesRunTime ? BatchOutputTime.now : BatchOutputTime.sourceModified,
          mode: action.outputMode,
        );
      case BatchOutputMode.none:
        return const BatchOutput(relativePath: '', namePattern: '{name}', sinkId: BatchSink.noneId, outputTime: BatchOutputTime.now, mode: BatchOutputMode.none);
    }
  }

  /// The id recorded on a result row. An album destination is not a sink, so
  /// its record keeps the path under a reserved prefix and no cleanup sees it.
  String get recordSinkId => mode.isAlbum ? 'album:$relativePath' : sinkId;

  /// Whether the run writes a file at all.
  bool get writesFile => mode != BatchOutputMode.none && relativePath.isNotEmpty;

  Map<String, Object?> toMap() => {
    'relativePath': relativePath,
    'namePattern': namePattern,
    'format': format,
    'quality': quality,
    'outputTime': outputTime.name,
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
      cancelled: map['cancelled'] == true,
      path: map['path'] as String?,
      name: map['name'] as String?,
      size: asInt(map['size']),
      mimeType: map['mimeType'] as String?,
    );
  }
}
