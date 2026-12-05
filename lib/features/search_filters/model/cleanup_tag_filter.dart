import 'package:aves/model/filters/filters.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

/// Entries a batch sink's recorded results still hold.
///
/// The set is a snapshot resolved when the assist condition is applied: the
/// search assist is synchronous, so it cannot query the results table at apply
/// time. The filter therefore tests an entry with a plain set lookup and compiles
/// to the same `e.id IN (...)` as an explicit media set. [sinkId] and [sinkName]
/// are kept for display; lowering the sink's retention never mutates a filter
/// that is already in the query.
class CleanupTagFilter extends CollectionFilter {
  static const type = 'cleanup_tag';

  /// Sorted, deduplicated catalog ids of the recorded result files.
  final List<int> entryIds;

  /// The sink the snapshot came from.
  final String sinkId;

  /// The sink's display name at capture time; a user sink keeps its own text.
  final String sinkName;

  late final Set<int> _lookup;
  late final EntryPredicate _test;

  @override
  List<Object?> get props => [entryIds, sinkId, sinkName, reversed];

  new(
    Iterable<int> entryIds, {
    required this.sinkId,
    required this.sinkName,
    super.reversed = false,
  }) : entryIds = List.unmodifiable(entryIds.toSet().toList()..sort()) {
    _lookup = this.entryIds.toSet();
    _test = (entry) => _lookup.contains(entry.id);
  }

  factory fromMap(Map<String, Object?> json) {
    final rawIds = json['entryIds'];
    final ids = rawIds is List ? rawIds.whereType<num>().map((value) => value.toInt()) : const <int>[];
    return CleanupTagFilter(
      ids,
      sinkId: json['sinkId'] as String? ?? '',
      sinkName: json['sinkName'] as String? ?? '',
      reversed: json['reversed'] as bool? ?? false,
    );
  }

  @override
  Map<String, Object?> toJsonMap() => {
    'type': type,
    'entryIds': entryIds,
    'sinkId': sinkId,
    'sinkName': sinkName,
    if (reversed) 'reversed': reversed,
  };

  @override
  EntryPredicate get positiveTest => _test;

  @override
  bool get exclusiveProp => false;

  @override
  String get universalLabel => type;

  @override
  String getLabel(BuildContext context) => context.l10n.cleanupTagFilterLabel(sinkName);

  @override
  Widget? iconBuilder(BuildContext context, double size, {bool allowGenericIcon = true}) => Icon(AIcons.history, size: size);

  @override
  String get category => type;

  // Exact content, not a digest: filter fingerprints dedupe pinned rules.
  @override
  String get key => '$type-$reversed-$sinkId-${entryIds.join(',')}';
}
