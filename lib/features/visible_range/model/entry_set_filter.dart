import 'package:aves/model/filters/filters.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

/// An explicit media set: the entries whose catalog ids are in [ids].
///
/// The set is self-contained (it serializes its ids) so every reader can test
/// it synchronously. The temporary-visible flow stores one of these as a group's
/// source; a user can keep the group afterwards as an ordinary collection.
class EntrySetFilter extends CollectionFilter {
  static const type = 'entry_set';

  /// Sorted, deduplicated ids. Kept as a `List` rather than a `Set` so
  /// [Equatable] compares the contents instead of the collection identity.
  final List<int> ids;

  late final Set<int> _lookup;
  late final EntryPredicate _test;

  @override
  List<Object?> get props => [ids, reversed];

  new(Iterable<int> ids, {super.reversed = false}) : ids = List.unmodifiable(ids.toSet().toList()..sort()) {
    _lookup = this.ids.toSet();
    _test = (entry) => _lookup.contains(entry.id);
  }

  factory fromMap(Map<String, Object?> json) {
    final raw = json['ids'];
    final ids = raw is List ? raw.whereType<num>().map((v) => v.toInt()).toList() : const <int>[];
    return EntrySetFilter(ids, reversed: json['reversed'] as bool? ?? false);
  }

  @override
  Map<String, Object?> toJsonMap() => {
    'type': type,
    'ids': ids,
    if (reversed) 'reversed': reversed,
  };

  @override
  EntryPredicate get positiveTest => _test;

  @override
  bool get exclusiveProp => false;

  @override
  String get universalLabel => type;

  @override
  String getLabel(BuildContext context) => context.l10n.visibleRangeEntrySetLabel(ids.length);

  @override
  Widget? iconBuilder(BuildContext context, double size, {bool allowGenericIcon = true}) => Icon(AIcons.visibleRange, size: size);

  @override
  String get category => type;

  // Exact content, not a digest: filter fingerprints dedupe pinned rules, so a
  // hash collision would merge two different media sets.
  @override
  String get key => '$type-$reversed-${ids.join(',')}';
}
