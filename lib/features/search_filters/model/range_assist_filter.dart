import 'package:aves/features/search_filters/model/search_assist.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/utils/file_utils.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// The numeric dimensions a [RangeAssistFilter] can constrain.
///
/// They all reduce to "a value of the entry lies between two bounds", which is
/// what lets one filter cover dates, sizes, dimensions and content ids instead
/// of four nearly identical classes.
enum AssistRangeField {
  takenDate,
  size,
  width,
  height,
  contentId;

  static AssistRangeField? parse(String? value) {
    for (final field in AssistRangeField.values) {
      if (field.name == value) return field;
    }
    return null;
  }
}

/// A numeric range over one [AssistRangeField].
///
/// A null bound is open on that side, so `min` alone reads "at least" and `max`
/// alone reads "at most". Each bound can be inclusive (`≥`/`≤`) or exclusive
/// (`>`/`<`), which lets one filter express strict comparisons and an exact value
/// (equal inclusive bounds). The filter always carries at least one bound; an
/// unbounded range would match everything and is never built (the assist drops
/// the condition instead).
class RangeAssistFilter extends CollectionFilter {
  static const type = 'assist_range';

  final AssistRangeField field;
  final int? min;
  final int? max;
  final bool minInclusive;
  final bool maxInclusive;

  late final EntryPredicate _test;

  @override
  List<Object?> get props => [field, min, max, minInclusive, maxInclusive, reversed];

  new(this.field, {
    this.min,
    this.max,
    this.minInclusive = true,
    this.maxInclusive = true,
    super.reversed = false,
  }) {
    final min = this.min;
    final max = this.max;
    final minInclusive = this.minInclusive;
    final maxInclusive = this.maxInclusive;
    _test = (entry) {
      final value = _valueOf(entry);
      if (value == null) return false;
      if (min != null && (minInclusive ? value < min : value <= min)) return false;
      if (max != null && (maxInclusive ? value > max : value >= max)) return false;
      return true;
    };
  }

  factory fromMap(Map<String, Object?> json) {
    final field = AssistRangeField.parse(json['field'] as String?);
    if (field == null) throw const FormatException('invalid assist range field');
    return RangeAssistFilter(
      field,
      min: json['min'] as int?,
      max: json['max'] as int?,
      // Filters stored before strict bounds existed were inclusive.
      minInclusive: json['minInclusive'] as bool? ?? true,
      maxInclusive: json['maxInclusive'] as bool? ?? true,
      reversed: json['reversed'] as bool? ?? false,
    );
  }

  @override
  Map<String, Object?> toJsonMap() => {
        'type': type,
        'field': field.name,
        if (min != null) 'min': min,
        if (max != null) 'max': max,
        if (!minInclusive) 'minInclusive': minInclusive,
        if (!maxInclusive) 'maxInclusive': maxInclusive,
        if (reversed) 'reversed': reversed,
      };

  /// The entry's value for [field], or null when it has none.
  ///
  /// Missing values never match a range: an entry with no date is not "before
  /// 2020", it simply has no date to compare.
  int? _valueOf(AvesEntry entry) => switch (field) {
        AssistRangeField.takenDate => entry.bestDate?.millisecondsSinceEpoch,
        AssistRangeField.size => entry.sizeBytes ?? 0,
        AssistRangeField.width => entry.displaySize.width.round(),
        AssistRangeField.height => entry.displaySize.height.round(),
        AssistRangeField.contentId => entry.contentId,
      };

  @override
  EntryPredicate get positiveTest => _test;

  @override
  bool get exclusiveProp => false;

  @override
  String get universalLabel => '${field.name} ${minInclusive ? '≥' : '>'}${min ?? ''}-${maxInclusive ? '≤' : '<'}${max ?? ''}';

  @override
  String getLabel(BuildContext context) {
    final l10n = context.l10n;
    final fieldLabel = switch (field) {
      AssistRangeField.takenDate => l10n.searchAssistFieldTakenDate,
      AssistRangeField.size => l10n.searchAssistFieldSize,
      AssistRangeField.width => l10n.searchAssistFieldWidth,
      AssistRangeField.height => l10n.searchAssistFieldHeight,
      AssistRangeField.contentId => l10n.searchAssistFieldId,
    };
    return l10n.searchAssistRangeLabel(fieldLabel, _formatRange(context));
  }

  String _formatRange(BuildContext context) => formatAssistRange(
        context,
        AssistIntRange(
          min: min,
          max: max,
          minInclusive: minInclusive,
          maxInclusive: maxInclusive,
        ),
        formatValue: (value) => _formatValue(context, value),
      );

  String _formatValue(BuildContext context, int value) {
    switch (field) {
      case AssistRangeField.takenDate:
        return MaterialLocalizations.of(context).formatShortDate(DateTime.fromMillisecondsSinceEpoch(value));
      case AssistRangeField.size:
        return formatFileSize(settings.avesLocale, value);
      default:
        return '$value';
    }
  }

  @override
  Widget? iconBuilder(BuildContext context, double size, {bool allowGenericIcon = true}) => Icon(
        switch (field) {
          AssistRangeField.takenDate => AIcons.date,
          AssistRangeField.size => AIcons.size,
          AssistRangeField.width || AssistRangeField.height => AIcons.thumbnailLarge,
          AssistRangeField.contentId => AIcons.tag,
        },
        size: size,
      );

  @override
  String get category => type;

  @override
  String get key => '$type-$reversed-${field.name}-${min ?? ''}${minInclusive ? 'i' : 'e'}-${max ?? ''}${maxInclusive ? 'i' : 'e'}';
}

/// One label for a range, shared by the filter chip and the sheet hint so the
/// same bounds never read differently in the two places.
String formatAssistRange(
  BuildContext context,
  AssistIntRange range, {
  required String Function(int) formatValue,
}) {
  final l10n = context.l10n;
  final min = range.min;
  final max = range.max;
  if (min != null && max != null) {
    if (min == max && range.minInclusive && range.maxInclusive) {
      return l10n.searchAssistRangeExactly(formatValue(min));
    }
    final lower = range.minInclusive
        ? l10n.searchAssistRangeAtLeast(formatValue(min))
        : l10n.searchAssistRangeGreaterThan(formatValue(min));
    final upper = range.maxInclusive
        ? l10n.searchAssistRangeAtMost(formatValue(max))
        : l10n.searchAssistRangeLessThan(formatValue(max));
    return l10n.searchAssistRangePair(lower, upper);
  }
  if (min != null) {
    return range.minInclusive
        ? l10n.searchAssistRangeAtLeast(formatValue(min))
        : l10n.searchAssistRangeGreaterThan(formatValue(min));
  }
  if (max != null) {
    return range.maxInclusive
        ? l10n.searchAssistRangeAtMost(formatValue(max))
        : l10n.searchAssistRangeLessThan(formatValue(max));
  }
  return '';
}
