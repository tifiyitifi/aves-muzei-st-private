import 'dart:convert';

import 'package:aves/features/batch_ops/model/batch_action.dart';
import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/batch_ops/model/batch_sink.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// Lifecycle of one recorded result.
enum BatchResultStatus {
  /// Written to the results folder and still waiting for a decision.
  pending,

  /// The result was applied to its source (replaced it or moved back).
  applied,

  /// The result row outlived its file, e.g. the user deleted it from the album.
  discarded;

  static BatchResultStatus parse(String? value) => values.firstWhere((status) => status.name == value, orElse: () => pending);
}

/// What a second run on the same source does with the first result.
enum BatchResultMode {
  /// Keep only the newest pending result of a source.
  replacePrevious,

  /// Keep every result, naming them `{name}_{date}`.
  keepVersions;

  static BatchResultMode parse(String? value) => values.firstWhere((mode) => mode.name == value, orElse: () => replacePrevious);
}

/// An entry point that owns a preset binding.
///
/// Presets themselves live in one global list: every picker shows all of them and
/// adding one makes it available everywhere. This enum names the shortcut whose
/// bound preset id is stored, so the normal share action and the grouped
/// wallpaper pad can start from different chains without partitioning the store.
enum BatchProfileKind {
  /// Normal batch processing, output to the results folder.
  batch,

  /// The normal copy & share shortcut, output to the share folder.
  share,

  /// The grouped wallpaper view page's pad, output to the share folder.
  groupedWallpaper,

  /// The sorting pad's preset pool. The presets are still global; the kind only
  /// records that the 1/2/3 move seeds were created for the pad.
  triage;

  static BatchProfileKind parse(String? value) => values.firstWhere((kind) => kind.name == value, orElse: () => batch);
}

/// Where a run writes.
///
/// The output container is a property of the run — normally carried by the
/// preset — so the same action chain can be run into the results folder, the
/// share folder or a user sink. Every finished item is recorded with the sink it
/// came from, which is what scopes cleanup and the search assist.
///
/// The legacy `BatchRunTarget` values (`batchResults`, `shareCopy`) are only read
/// by `MigrationV26` to backfill `sinkId`; nothing at run time names them.

/// One file batch processing produced, with enough of its source to act on it.
@immutable
class BatchResult extends Equatable {
  final String id;
  final String jobId;

  final int? sourceEntryId;
  final String sourceUri;
  final String sourcePath;
  final String sourceDirectory;
  final String sourceName;

  final String resultUri;
  final String resultPath;
  final String resultFileName;
  final String resultMimeType;
  final int resultSizeBytes;

  /// The result's modification time at record time; `0` for a legacy row.
  final int resultModifiedAt;

  /// Whether the row is a sink result or an album placement.
  final BatchOutputMode outputKind;

  /// Whether the recorded file still matches this row.
  final bool valid;

  final String actionsJson;
  final DateTime createdAt;
  final BatchResultStatus status;

  /// The output container the run wrote into. Empty on rows recorded before
  /// sinks existed, which fall back to their path.
  final String sinkId;

  const new({
    required this.id,
    required this.jobId,
    required this.sourceEntryId,
    required this.sourceUri,
    required this.sourcePath,
    required this.sourceDirectory,
    required this.sourceName,
    required this.resultUri,
    required this.resultPath,
    required this.resultFileName,
    required this.resultMimeType,
    required this.resultSizeBytes,
    required this.actionsJson,
    required this.createdAt,
    required this.status,
    this.sinkId = '',
    this.resultModifiedAt = 0,
    this.outputKind = BatchOutputMode.sink,
    this.valid = true,
  });

  factory fromRow(BatchResultRow row) => BatchResult(
    id: row.id,
    jobId: row.jobId,
    sourceEntryId: row.sourceEntryId,
    sourceUri: row.sourceUri,
    sourcePath: row.sourcePath,
    sourceDirectory: row.sourceDirectory,
    sourceName: row.sourceName,
    resultUri: row.resultUri,
    resultPath: row.resultPath,
    resultFileName: row.resultFileName,
    resultMimeType: row.resultMimeType,
    resultSizeBytes: row.resultSizeBytes,
    resultModifiedAt: row.resultModifiedAt,
    outputKind: BatchOutputMode.parse(row.outputKind),
    valid: row.valid,
    actionsJson: row.actionsJson,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
    status: BatchResultStatus.parse(row.status),
    sinkId: row.sinkId,
  );

  /// Whether the row is an album placement rather than a sink result.
  bool get isAlbumResult => outputKind.isAlbum;

  /// Whether the row still counts toward its sink's retention.
  ///
  /// An applied, invalid or album row is history: the file may still exist,
  /// but it is not a cleanup candidate and must not push a valid result out.
  bool get countsForCleanup => status == BatchResultStatus.pending && valid && !isAlbumResult;

  /// Whether a source is known well enough to be overwritten by this result.
  bool get canReplaceSource => valid && !isAlbumResult && sourceUri.isNotEmpty;

  /// The output container this row belongs to.
  ///
  /// Rows recorded before sinks existed have no id, so they fall back to the
  /// path that used to be the only fact distinguishing the folders.
  String get effectiveSinkId {
    if (sinkId.isNotEmpty) return sinkId;
    if (resultPath.isNotEmpty && isBatchSharePath(resultPath)) return BatchSink.shareId;
    return BatchSink.resultsId;
  }

  /// Whether this row belongs to a temporary copy & share sink.
  bool get isShareCopyResult => effectiveSinkId == BatchSink.shareId || effectiveSinkId == BatchSink.wallpaperId;

  /// Whether the recorded source directory is a real destination.
  ///
  /// A source that lived in the results folder itself has no meaningful folder
  /// to move back to: moving it there would just rename a result in place.
  bool get canMoveBack {
    if (!valid || sourceDirectory.isEmpty || isBatchResultsPath(sourceDirectory)) return false;
    // A copy is intentionally read-only: its file is a second copy, and moving
    // it back would silently replace the source the user kept.
    return isAlbumResult ? outputKind.isMove : true;
  }

  /// Whether a file with [sizeBytes] and [modifiedAt] is still this row's file.
  ///
  /// A same-named replacement fails the check, so cleanup never deletes it.
  /// A legacy row has no recorded modification time and is checked by size
  /// alone; an unknown size (`0`) falls back to the path the caller already
  /// verified.
  bool matchesFile({required int sizeBytes, required int modifiedAt}) {
    if (resultSizeBytes > 0 && sizeBytes != resultSizeBytes) return false;
    if (resultModifiedAt > 0 && modifiedAt != resultModifiedAt) return false;
    return true;
  }

  /// Name without its extension, used to build the replacement name.
  String get sourceBaseName => sourceName.contains('.') ? sourceName.substring(0, sourceName.lastIndexOf('.')) : sourceName;

  @override
  List<Object?> get props => [
    id,
    jobId,
    sourceEntryId,
    sourceUri,
    sourcePath,
    sourceDirectory,
    sourceName,
    resultUri,
    resultPath,
    resultFileName,
    resultMimeType,
    resultSizeBytes,
    resultModifiedAt,
    outputKind,
    valid,
    actionsJson,
    createdAt,
    status,
    sinkId,
  ];
}

/// A saved chain of actions the run sheet can reuse.
///
/// [kind] records which entry point created the seed, not a partition: every
/// picker lists the whole table. The active binding lives in [BatchSettings].
@immutable
class BatchProfile extends Equatable {
  final String id;
  final String name;

  /// A user-written note. An empty value means "show the creation time", which
  /// the view formats from [createdAt] so the default follows the locale instead
  /// of freezing one translation into the row.
  final String description;

  /// The incrementing number of a user-created preset. Seeded rows keep `0`, so
  /// the first user preset is `1` regardless of how many seeds exist.
  final int serial;

  final String actionsJson;
  final BatchProfileKind kind;

  /// The output container a run of this preset writes into.
  final String sinkId;

  final int sortOrder;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  const new({
    required this.id,
    required this.name,
    required this.actionsJson,
    required this.kind,
    required this.sortOrder,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.description = '',
    this.serial = 0,
    this.sinkId = BatchSink.resultsId,
  });

  factory fromRow(BatchProfileRow row) => BatchProfile(
    id: row.id,
    name: row.name,
    description: row.description,
    serial: row.serial,
    actionsJson: row.actionsJson,
    kind: BatchProfileKind.parse(row.kind),
    sinkId: row.sinkId.isEmpty ? BatchSink.defaultIdForKind(row.kind) : row.sinkId,
    sortOrder: row.sortOrder,
    isActive: row.isActive,
    createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt),
  );

  /// The enabled actions this profile runs.
  List<BatchAction> get actions => decodeBatchActions(actionsJson);

  BatchProfile copyWith({
    String? name,
    String? description,
    String? actionsJson,
    String? sinkId,
    int? sortOrder,
    bool? isActive,
    DateTime? updatedAt,
  }) => BatchProfile(
    id: id,
    name: name ?? this.name,
    description: description ?? this.description,
    serial: serial,
    actionsJson: actionsJson ?? this.actionsJson,
    kind: kind,
    sinkId: sinkId ?? this.sinkId,
    sortOrder: sortOrder ?? this.sortOrder,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  @override
  List<Object?> get props => [id, name, description, serial, actionsJson, kind, sinkId, sortOrder, isActive, createdAt, updatedAt];
}

/// Encodes a profile's action chain.
///
/// Disabled actions are kept on purpose: they are configuration the user may
/// re-enable later, and the run filters on [BatchAction.enabled].
String encodeBatchActions(List<BatchAction> actions) => jsonEncode([for (final action in actions) action.toJson()]);

/// Decodes a profile's action chain, dropping entries this build no longer knows.
List<BatchAction> decodeBatchActions(String? json) {
  if (json == null || json.isEmpty) return const [];
  final decoded = jsonDecode(json);
  if (decoded is! List) return const [];
  return [
    for (final raw in decoded)
      if (raw is Map) BatchAction.tryFromJson(raw.map((key, value) => MapEntry(key.toString(), value))),
  ].nonNulls.toList(growable: false);
}
