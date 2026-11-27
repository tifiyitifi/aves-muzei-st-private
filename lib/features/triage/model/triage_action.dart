import 'package:equatable/equatable.dart';

/// What a sorting button, or the inverse of a step, does to one entry.
///
/// The `restore*` kinds are internal: they are written by the executor when a
/// step needs an inverse and are never offered in the pad editor. Keeping them
/// in the same enum means a step serializes as one self-contained value.
enum TriageActionKind {
  moveTo,
  addTag,
  removeTag,
  setRating,
  favourite,
  deleteToBin,
  keep,
  skip,
  restoreTags,
  restoreRating,
  restoreFavourite,
  restoreFromBin;

  static TriageActionKind? tryParse(String? name) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}

/// One sorting action.
///
/// A single value type keeps the pad JSON, the history and the inverse action
/// in one codec instead of a per-kind class hierarchy. Only the fields the kind
/// uses are meaningful; the rest are null.
class TriageAction extends Equatable {
  final TriageActionKind kind;

  /// Destination directory (`moveTo`, `restoreFromBin`) or tag (`addTag`,
  /// `removeTag`).
  final String? target;

  /// Rating for `setRating`/`restoreRating`; null clears the rating.
  final int? rating;

  /// Desired state for `favourite`/`restoreFavourite`.
  final bool? favourite;

  /// Whole tag set for `restoreTags`; null for every other kind.
  final Set<String>? tags;

  const new({
    required this.kind,
    this.target,
    this.rating,
    this.favourite,
    this.tags,
  });

  static TriageAction moveTo(String directory) => TriageAction(kind: TriageActionKind.moveTo, target: directory);

  static TriageAction addTag(String tag) => TriageAction(kind: TriageActionKind.addTag, target: tag);

  static TriageAction removeTag(String tag) => TriageAction(kind: TriageActionKind.removeTag, target: tag);

  static TriageAction setRating(int? rating) => TriageAction(kind: TriageActionKind.setRating, rating: rating);

  static TriageAction setFavourite(bool value) => TriageAction(kind: TriageActionKind.favourite, favourite: value);

  static TriageAction deleteToBin() => const TriageAction(kind: TriageActionKind.deleteToBin);

  static TriageAction keep() => const TriageAction(kind: TriageActionKind.keep);

  static TriageAction skip() => const TriageAction(kind: TriageActionKind.skip);

  static TriageAction restoreTags(Set<String> tags) => TriageAction(kind: TriageActionKind.restoreTags, tags: Set.unmodifiable(tags));

  static TriageAction restoreRating(int? rating) => TriageAction(kind: TriageActionKind.restoreRating, rating: rating);

  static TriageAction restoreFavourite(bool value) => TriageAction(kind: TriageActionKind.restoreFavourite, favourite: value);

  static TriageAction restoreFromBin(String directory) => TriageAction(kind: TriageActionKind.restoreFromBin, target: directory);

  /// Whether the executor can apply this action to an entry.
  bool get isEntryAction => switch (kind) {
    .moveTo || .addTag || .removeTag || .setRating || .favourite || .deleteToBin => true,
    .keep || .skip || .restoreTags || .restoreRating || .restoreFavourite || .restoreFromBin => false,
  };

  /// Whether this action is only ever produced as an inverse.
  bool get isInverse => switch (kind) {
    .restoreTags || .restoreRating || .restoreFavourite || .restoreFromBin => true,
    .moveTo || .addTag || .removeTag || .setRating || .favourite || .deleteToBin || .keep || .skip => false,
  };

  /// A stable key for per-button counters.
  String get signature {
    final sortedTags = tags == null ? null : (tags!.toList()..sort()).join('\u0000');
    return [kind.name, target ?? '', rating ?? '', favourite ?? '', sortedTags ?? ''].join('\u0001');
  }

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    if (target != null) 'target': target,
    if (rating != null) 'rating': rating,
    if (favourite != null) 'favourite': favourite,
    if (tags != null) 'tags': tags!.toList()..sort(),
  };

  static TriageAction? tryFromJson(Map<Object?, Object?> json) {
    final kind = TriageActionKind.tryParse(json['kind'] as String?);
    if (kind == null) return null;
    final rawTags = json['tags'];
    final tags = rawTags is Iterable ? rawTags.whereType<String>().toSet() : null;
    final rawRating = json['rating'];
    final rawFavourite = json['favourite'];
    return TriageAction(
      kind: kind,
      target: json['target'] as String?,
      rating: rawRating is num ? rawRating.toInt() : null,
      favourite: rawFavourite is bool ? rawFavourite : null,
      tags: tags == null ? null : Set.unmodifiable(tags),
    );
  }

  @override
  List<Object?> get props => [kind, target, rating, favourite, tags == null ? null : (tags!.toList()..sort())];
}


