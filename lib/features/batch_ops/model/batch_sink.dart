import 'package:aves/features/batch_ops/model/batch_paths.dart';
import 'package:aves/features/drift_db/app_database.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

/// What a copied file's modification time should read after the run.
///
/// The engine already refreshes every written file, so this is a policy, not an
/// action: a share copy should look new to other pickers, while an export can
/// stay on the source's timeline.
enum BatchOutputTime {
  /// Stamp the output with the run time (the default).
  now,

  /// Keep the source's modification time; an unknown source time falls back to
  /// the run time.
  sourceModified;

  static BatchOutputTime parse(String? value) => values.firstWhere((time) => time.name == value, orElse: () => now);
}

/// A named output container: where a run writes, how it names the file, how long
/// it keeps the result and what modification time the copy gets.
///
/// A sink is the identity of a cleanup tag too: two sinks can share one folder
/// (`share` and `wallpaper` both live in the copy & share album) and still keep
/// separate policies, result scopes and search labels.
@immutable
class BatchSink extends Equatable {
  /// Normal batch results, written to the results folder, kept forever.
  static const String resultsId = 'results';

  /// The normal copy & share shortcut.
  static const String shareId = 'share';

  /// The grouped wallpaper pad's copy & share shortcut.
  static const String wallpaperId = 'wallpaper';

  /// No output: actions run on the source and nothing is recorded.
  static const String noneId = 'none';

  /// Default retention of a temporary sink, in days.
  static const int defaultRetentionDays = 7;

  /// Default number of results a temporary sink keeps.
  static const int defaultCapacity = 500;

  /// Choices offered for the retention window; `0` keeps results forever.
  static const List<int> retentionDayOptions = [0, 1, 7, 30, 90];

  /// Choices offered for the item capacity; `0` means unlimited.
  static const List<int> capacityOptions = [0, 50, 100, 500, 1000];

  final String id;

  /// A user-written name. The built-in seeds keep this empty: the view resolves
  /// their localized label from [id], so the database never stores a translation.
  final String name;

  /// MediaStore relative path below the primary storage root; empty for [none].
  final String relativePath;

  /// `{name}` / `{name}_{date}` / any pattern the native writer understands.
  final String namePattern;

  /// Delete a result older than this many days; `0` turns the age rule off.
  final int retentionDays;

  /// Keep at most this many results, oldest first; `0` means unlimited.
  final int capacity;

  final BatchOutputTime outputTime;

  /// Whether the row is one of the seeds the feature installs itself.
  final bool builtIn;

  final DateTime createdAt;
  final DateTime updatedAt;

  const new({
    required this.id,
    required this.relativePath,
    required this.namePattern,
    required this.createdAt,
    required this.updatedAt,
    this.name = '',
    this.retentionDays = 0,
    this.capacity = 0,
    this.outputTime = BatchOutputTime.now,
    this.builtIn = false,
  });

  factory fromRow(BatchSinkRow row) => BatchSink(
        id: row.id,
        name: row.name,
        relativePath: row.relativePath,
        namePattern: row.namePattern,
        retentionDays: row.retentionDays,
        capacity: row.capacity,
        outputTime: BatchOutputTime.parse(row.outputTime),
        builtIn: row.builtIn,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(row.updatedAt),
      );

  /// Whether this sink writes no file at all.
  bool get isNone => id == noneId;

  /// Whether the sink has at least one retention rule.
  bool get hasRetention => retentionDays > 0 || capacity > 0;

  /// Whether the sink only lives for a while (a share folder, not a record).
  bool get isTemporary => !isNone && hasRetention;

  /// Whether a result of this sink can be replaced or moved back.
  ///
  /// A temporary sink is browse-only: its row exists for cleanup and search, not
  /// for the results page's decisions.
  bool get isActionable => !isNone && !isTemporary;

  /// Whether the run dates the file name (`{name}_{date}`).
  bool get datesNames => namePattern.contains('{date}');

  BatchSink copyWith({
    String? name,
    String? relativePath,
    String? namePattern,
    int? retentionDays,
    int? capacity,
    BatchOutputTime? outputTime,
    DateTime? updatedAt,
  }) => BatchSink(
        id: id,
        name: name ?? this.name,
        relativePath: relativePath ?? this.relativePath,
        namePattern: namePattern ?? this.namePattern,
        retentionDays: retentionDays ?? this.retentionDays,
        capacity: capacity ?? this.capacity,
        outputTime: outputTime ?? this.outputTime,
        builtIn: builtIn,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  /// The unnamed skip sink every preset can point at.
  static BatchSink none() => BatchSink(
        id: noneId,
        relativePath: '',
        namePattern: '{name}',
        builtIn: true,
        createdAt: DateTime.fromMillisecondsSinceEpoch(0),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
      );

  /// The seeds a fresh install owns, in list order.
  ///
  /// `share` and `wallpaper` deliberately share one folder: they are separate
  /// identities so their cleanup, their search labels and their result scopes
  /// never mix, while the user still sees one copy & share album.
  static List<BatchSink> seeds() {
    final epoch = DateTime.fromMillisecondsSinceEpoch(0);
    return [
      BatchSink(
        id: resultsId,
        relativePath: batchResultsRelativeRoot,
        namePattern: '{name}',
        builtIn: true,
        createdAt: epoch,
        updatedAt: epoch,
      ),
      BatchSink(
        id: shareId,
        relativePath: batchShareRelativeRoot,
        namePattern: '{name}_{date}',
        retentionDays: defaultRetentionDays,
        capacity: defaultCapacity,
        builtIn: true,
        createdAt: epoch,
        updatedAt: epoch,
      ),
      BatchSink(
        id: wallpaperId,
        relativePath: batchShareRelativeRoot,
        namePattern: '{name}_{date}',
        retentionDays: defaultRetentionDays,
        capacity: defaultCapacity,
        builtIn: true,
        createdAt: epoch,
        updatedAt: epoch,
      ),
      BatchSink.none(),
    ];
  }

  /// The seed a shortcut of [kind] should run by default.
  static String defaultIdForKind(String kind) => switch (kind) {
        'share' => shareId,
        'groupedWallpaper' => wallpaperId,
        'triage' => noneId,
        _ => resultsId,
      };

  @override
  List<Object?> get props => [id, name, relativePath, namePattern, retentionDays, capacity, outputTime, builtIn, createdAt, updatedAt];
}
