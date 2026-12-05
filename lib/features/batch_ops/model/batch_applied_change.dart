import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';

/// One reversible change a Dart-side action made to a file.
///
/// The list is stored in application order; an undo walks it backwards. Pixel
/// work has no entry here: a processed output is removable as a whole, so the
/// caller adds a single [deleteFile] change for it.
enum BatchAppliedChangeKind {
  /// Put a moved file back into the directory it came from.
  moveBack,

  /// Restore the tag set a file had before the action.
  restoreTags,

  /// Restore the rating a file had before the action.
  restoreRating,

  /// Restore the favourite state a file had before the action.
  restoreFavourite,

  /// Bring a file back from the recycle bin.
  restoreFromBin,

  /// Restore the modification time a file had before the action.
  restoreModifiedTime,

  /// Remove a file this action produced (a copy, a processed result).
  deleteFile,
}

class BatchAppliedChange extends Equatable {
  final BatchAppliedChangeKind kind;

  /// The file the change applies to, as it is right after the action.
  final String? entryUri;

  /// Destination for [moveBack] and [restoreFromBin].
  final String? directory;

  /// Previous tag set for [restoreTags].
  final Set<String>? tags;

  /// Previous rating for [restoreRating]; null means unrated.
  final int? rating;

  /// Previous favourite state for [restoreFavourite].
  final bool? favourite;

  /// File to remove for [deleteFile].
  final String? uri;

  /// Previous modification time for [restoreModifiedTime].
  final int? modifiedMillis;

  const new({
    required this.kind,
    this.entryUri,
    this.directory,
    this.tags,
    this.rating,
    this.favourite,
    this.uri,
    this.modifiedMillis,
  });

  static BatchAppliedChange moveBack(String entryUri, String directory) =>
      BatchAppliedChange(kind: BatchAppliedChangeKind.moveBack, entryUri: entryUri, directory: directory);

  static BatchAppliedChange restoreTags(String entryUri, Set<String> tags) =>
      BatchAppliedChange(kind: BatchAppliedChangeKind.restoreTags, entryUri: entryUri, tags: Set.unmodifiable(tags));

  static BatchAppliedChange restoreRating(String entryUri, int? rating) =>
      BatchAppliedChange(kind: BatchAppliedChangeKind.restoreRating, entryUri: entryUri, rating: rating);

  static BatchAppliedChange restoreFavourite(String entryUri, bool favourite) =>
      BatchAppliedChange(kind: BatchAppliedChangeKind.restoreFavourite, entryUri: entryUri, favourite: favourite);

  static BatchAppliedChange restoreFromBin(String entryUri, String directory) =>
      BatchAppliedChange(kind: BatchAppliedChangeKind.restoreFromBin, entryUri: entryUri, directory: directory);

  static BatchAppliedChange deleteFile(String uri) => BatchAppliedChange(kind: BatchAppliedChangeKind.deleteFile, uri: uri);

  static BatchAppliedChange restoreModifiedTime(String entryUri, int modifiedMillis) =>
      BatchAppliedChange(kind: BatchAppliedChangeKind.restoreModifiedTime, entryUri: entryUri, modifiedMillis: modifiedMillis);

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    if (entryUri != null) 'entryUri': entryUri,
    if (directory != null) 'directory': directory,
    if (tags != null) 'tags': tags!.toList()..sort(),
    if (rating != null) 'rating': rating,
    if (favourite != null) 'favourite': favourite,
    if (uri != null) 'uri': uri,
    if (modifiedMillis != null) 'modifiedMillis': modifiedMillis,
  };

  static BatchAppliedChange? tryFromJson(Map<Object?, Object?> json) {
    final rawKind = json['kind'] as String?;
    final kind = BatchAppliedChangeKind.values.where((value) => value.name == rawKind).firstOrNull;
    if (kind == null) return null;
    final rawTags = json['tags'];
    return BatchAppliedChange(
      kind: kind,
      entryUri: json['entryUri'] as String?,
      directory: json['directory'] as String?,
      tags: rawTags is Iterable ? rawTags.whereType<String>().toSet() : null,
      rating: (json['rating'] as num?)?.toInt(),
      favourite: json['favourite'] as bool?,
      uri: json['uri'] as String?,
      modifiedMillis: (json['modifiedMillis'] as num?)?.toInt(),
    );
  }

  @override
  List<Object?> get props => [kind, entryUri, directory, tags == null ? null : (tags!.toList()..sort()), rating, favourite, uri, modifiedMillis];
}
