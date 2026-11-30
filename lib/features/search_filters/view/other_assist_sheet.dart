import 'dart:async';

import 'package:aves/features/search_filters/model/range_assist_filter.dart';
import 'package:aves/features/search_filters/model/search_assist.dart';
import 'package:aves/features/search_filters/model/size_assist_unit.dart';
import 'package:aves/features/search_filters/model/time_to_now.dart';
import 'package:aves/features/search_filters/services/assist_counter.dart';
import 'package:aves/features/search_filters/services/count_debouncer.dart';
import 'package:aves/locale/aves_locale.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/theme/icons.dart';
import 'package:aves/utils/file_utils.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the sheet holding every condition except the path.
///
/// Returns the updated assist, or null when the sheet was dismissed.
Future<SearchAssist?> showOtherAssistSheet(
  BuildContext context, {
  required SearchAssist initial,
  required List<String> extensions,
  required ACalendar calendar,
}) {
  return showModalBottomSheet<SearchAssist>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => _OtherAssistSheet(initial: initial, extensions: extensions, calendar: calendar),
  );
}

/// The unit symbol is localized like any other user-facing string.
extension _AssistSizeUnitLabel on AssistSizeUnit {
  String label(BuildContext context) => switch (this) {
    AssistSizeUnit.kb => context.l10n.searchAssistSizeUnitKb,
    AssistSizeUnit.mb => context.l10n.searchAssistSizeUnitMb,
    AssistSizeUnit.gb => context.l10n.searchAssistSizeUnitGb,
  };
}

class _OtherAssistSheet extends StatefulWidget {
  final SearchAssist initial;
  final List<String> extensions;
  final ACalendar calendar;

  const new({required this.initial, required this.extensions, required this.calendar});

  @override
  State<_OtherAssistSheet> createState() => _OtherAssistSheetState();
}

class _OtherAssistSheetState extends State<_OtherAssistSheet> {
  late AssistIntRange? _date = widget.initial.takenDate;
  late AssistRecent? _recent = widget.initial.recent;
  late final Set<String> _extensions = {...widget.initial.extensions};

  AssistSizeUnit _sizeUnit = AssistSizeUnit.mb;

  // A bound is inclusive unless the user switches it to a strict comparison.
  bool _sizeMinExclusive = false;
  bool _sizeMaxExclusive = false;
  bool _widthMinExclusive = false;
  bool _widthMaxExclusive = false;
  bool _heightMinExclusive = false;
  bool _heightMaxExclusive = false;
  bool _idMinExclusive = false;
  bool _idMaxExclusive = false;

  final _sizeMin = TextEditingController();
  final _sizeMax = TextEditingController();
  final _widthMin = TextEditingController();
  final _widthMax = TextEditingController();
  final _heightMin = TextEditingController();
  final _heightMax = TextEditingController();
  final _idMin = TextEditingController();
  final _idMax = TextEditingController();

  late final CountDebouncer _counter = CountDebouncer(
    delay: const Duration(milliseconds: 300),
    count: () => AssistCounter.count(_draft.toFilters(calendar: widget.calendar)),
    onResult: (count) => setState(() => _count = count),
    isAlive: () => mounted,
  );
  int? _count;

  @override
  void initState() {
    super.initState();
    _fillFromInitial();
    _scheduleCount();
  }

  @override
  void dispose() {
    _counter.dispose();
    for (final controller in [_sizeMin, _sizeMax, _widthMin, _widthMax, _heightMin, _heightMax, _idMin, _idMax]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _fillFromInitial() {
    final initial = widget.initial;
    _sizeUnit = bestSizeUnit(initial.size);
    _sizeMin.text = _formatSize(initial.size?.min);
    _sizeMax.text = _formatSize(initial.size?.max);
    _sizeMinExclusive = !(initial.size?.minInclusive ?? true);
    _sizeMaxExclusive = !(initial.size?.maxInclusive ?? true);

    final dimension = initial.dimension ?? const AssistDimension();
    _widthMin.text = _formatInt(dimension.width.min);
    _widthMax.text = _formatInt(dimension.width.max);
    _heightMin.text = _formatInt(dimension.height.min);
    _heightMax.text = _formatInt(dimension.height.max);
    _widthMinExclusive = !dimension.width.minInclusive;
    _widthMaxExclusive = !dimension.width.maxInclusive;
    _heightMinExclusive = !dimension.height.minInclusive;
    _heightMaxExclusive = !dimension.height.maxInclusive;

    _idMin.text = _formatInt(initial.contentId?.min);
    _idMax.text = _formatInt(initial.contentId?.max);
    _idMinExclusive = !(initial.contentId?.minInclusive ?? true);
    _idMaxExclusive = !(initial.contentId?.maxInclusive ?? true);
  }

  // draft

  AssistIntRange? get _sizeRange {
    final min = sizeBytesOf(_sizeMin.text, _sizeUnit);
    final max = sizeBytesOf(_sizeMax.text, _sizeUnit);
    return min == null && max == null
        ? null
        : AssistIntRange(
            min: min,
            max: max,
            minInclusive: !_sizeMinExclusive,
            maxInclusive: !_sizeMaxExclusive,
          );
  }

  AssistDimension get _dimension => AssistDimension(
        width: AssistIntRange(
          min: _intOf(_widthMin),
          max: _intOf(_widthMax),
          minInclusive: !_widthMinExclusive,
          maxInclusive: !_widthMaxExclusive,
        ),
        height: AssistIntRange(
          min: _intOf(_heightMin),
          max: _intOf(_heightMax),
          minInclusive: !_heightMinExclusive,
          maxInclusive: !_heightMaxExclusive,
        ),
      );

  AssistIntRange? get _idRange {
    final min = _intOf(_idMin);
    final max = _intOf(_idMax);
    return min == null && max == null
        ? null
        : AssistIntRange(
            min: min,
            max: max,
            minInclusive: !_idMinExclusive,
            maxInclusive: !_idMaxExclusive,
          );
  }

  SearchAssist get _draft => SearchAssist(
        path: widget.initial.path,
        takenDate: _date,
        size: _sizeRange,
        dimension: _dimension.isEmpty ? null : _dimension,
        contentId: _idRange,
        recent: _recent,
        extensions: _extensions,
      );

  /// Reversed bounds, or equal bounds with a strict side, select nothing and
  /// are never applied silently.
  bool get _hasInvalidRange {
    final ranges = [_sizeRange, _idRange, _dimension.width, _dimension.height];
    return ranges.any((range) => range?.isContradictory ?? false);
  }

  void _changeExclusive(void Function(bool) assign, bool value) {
    setState(() => assign(value));
    _scheduleCount();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final height = MediaQuery.sizeOf(context).height * .8;
    return SizedBox(
      height: height,
      child: DefaultTabController(
        length: 6,
        child: Column(
          children: [
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: l10n.searchAssistFieldTakenDate),
                Tab(text: l10n.searchAssistFieldSize),
                Tab(text: l10n.searchAssistFieldDimension),
                Tab(text: l10n.searchAssistFieldExtension),
                Tab(text: l10n.searchAssistFieldId),
                Tab(text: l10n.searchAssistFieldRecent),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _tab(_buildDateTab(context)),
                  _tab(_buildSizeTab(context)),
                  _tab(_buildDimensionTab(context)),
                  _tab(_buildExtensionTab(context)),
                  _tab(_buildIdTab(context)),
                  _tab(_buildRecentTab(context)),
                ],
              ),
            ),
            _buildActions(context),
          ],
        ),
      ),
    );
  }

  Widget _tab(Widget child) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: child,
      );

  // date

  Widget _buildDateTab(BuildContext context) {
    final l10n = context.l10n;
    final presets = _datePresets();
    final date = _date;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in presets)
              FilterChip(
                label: Text(preset.label),
                selected: date == preset.range,
                onSelected: (_) => _setDate(date == preset.range ? null : preset.range),
              ),
            ActionChip(
              avatar: const Icon(AIcons.date, size: 18),
              label: Text(l10n.searchAssistCustomRange),
              onPressed: _pickDateRange,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          date == null ? l10n.searchAssistDateNone : _formatDateRange(context, date),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }

  List<({String label, AssistIntRange range})> _datePresets() {
    final l10n = context.l10n;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    return [
      (label: l10n.searchAssistDateToday, range: AssistIntRange(min: todayStart.millisecondsSinceEpoch, max: todayEnd.millisecondsSinceEpoch)),
      (
        label: l10n.searchAssistDateLast7Days,
        range: AssistIntRange(
          min: DateTime(now.year, now.month, now.day).subtract(const Duration(days: 6)).millisecondsSinceEpoch,
          max: todayEnd.millisecondsSinceEpoch,
        ),
      ),
      (
        label: l10n.searchAssistDateThisMonth,
        range: AssistIntRange(min: DateTime(now.year, now.month, 1).millisecondsSinceEpoch, max: todayEnd.millisecondsSinceEpoch),
      ),
      (
        label: l10n.searchAssistDateThisYear,
        range: AssistIntRange(min: DateTime(now.year, 1, 1).millisecondsSinceEpoch, max: todayEnd.millisecondsSinceEpoch),
      ),
    ];
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final current = _date;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1970),
      lastDate: now,
      initialDateRange: current != null
          ? DateTimeRange(
              start: DateTime.fromMillisecondsSinceEpoch(current.min ?? 0),
              end: DateTime.fromMillisecondsSinceEpoch(current.max ?? now.millisecondsSinceEpoch),
            )
          : null,
    );
    if (picked == null) return;
    _setDate(
      AssistIntRange(
        min: DateTime(picked.start.year, picked.start.month, picked.start.day).millisecondsSinceEpoch,
        max: DateTime(picked.end.year, picked.end.month, picked.end.day, 23, 59, 59, 999).millisecondsSinceEpoch,
      ),
    );
  }

  void _setDate(AssistIntRange? range) {
    setState(() => _date = range);
    _scheduleCount();
  }

  // size

  Widget _buildSizeTab(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(label: Text(l10n.searchAssistSizeSmall), onPressed: () => _setSize(max: 1 << 20)),
            ActionChip(label: Text(l10n.searchAssistSizeMedium), onPressed: () => _setSize(max: 5 << 20)),
            ActionChip(label: Text(l10n.searchAssistSizeOver5AtMost20mb), onPressed: () => _setSize(min: 5 << 20, max: 20 << 20, minExclusive: true)),
            ActionChip(label: Text(l10n.searchAssistSizeLarge), onPressed: () => _setSize(max: 20 << 20)),
            ActionChip(label: Text(l10n.searchAssistSizeOver20mb), onPressed: () => _setSize(min: 20 << 20, minExclusive: true)),
          ],
        ),
        const SizedBox(height: 20),
        _boundRow(
          controller: _sizeMin,
          label: l10n.searchAssistMin,
          exclusive: _sizeMinExclusive,
          onExclusiveChanged: (value) => _changeExclusive((v) => _sizeMinExclusive = v, value),
          upper: false,
          decimal: true,
        ),
        const SizedBox(height: 12),
        _boundRow(
          controller: _sizeMax,
          label: l10n.searchAssistMax,
          exclusive: _sizeMaxExclusive,
          onExclusiveChanged: (value) => _changeExclusive((v) => _sizeMaxExclusive = v, value),
          upper: true,
          decimal: true,
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: DropdownButton<AssistSizeUnit>(
            value: _sizeUnit,
            onChanged: _changeSizeUnit,
            items: [
              for (final unit in AssistSizeUnit.values) DropdownMenuItem(value: unit, child: Text(unit.label(context))),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildRangeHint(
          context,
          _sizeRange,
          format: (value) => formatFileSize(settings.avesLocale, value),
          emptyLabel: l10n.searchAssistSizeNone,
        ),
      ],
    );
  }

  void _setSize({int? min, int? max, bool minExclusive = false, bool maxExclusive = false}) {
    setState(() {
      _sizeUnit = AssistSizeUnit.mb;
      _sizeMin.text = _formatSize(min);
      _sizeMax.text = _formatSize(max);
      // Most presets are inclusive bounds; the size buckets make the shared
      // boundary exclusive so the three ranges do not overlap.
      if (min != null) _sizeMinExclusive = minExclusive;
      if (max != null) _sizeMaxExclusive = maxExclusive;
    });
    _scheduleCount();
  }

  void _changeSizeUnit(AssistSizeUnit? unit) {
    if (unit == null || unit == _sizeUnit) return;
    final previous = _sizeUnit;
    double? convert(TextEditingController controller) {
      final value = double.tryParse(controller.text.trim());
      return convertSizeValue(value, from: previous, to: unit);
    }

    setState(() {
      _sizeMin.text = formatSizeValue(convert(_sizeMin));
      _sizeMax.text = formatSizeValue(convert(_sizeMax));
      _sizeUnit = unit;
    });
    _scheduleCount();
  }

  // dimensions

  Widget _buildDimensionTab(BuildContext context) {
    final l10n = context.l10n;
    final dimension = _dimension;
    final empty = dimension.width.isEmpty && dimension.height.isEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.searchAssistFieldWidth),
        const SizedBox(height: 8),
        _boundRow(
          controller: _widthMin,
          label: l10n.searchAssistMin,
          exclusive: _widthMinExclusive,
          onExclusiveChanged: (value) => _changeExclusive((v) => _widthMinExclusive = v, value),
          upper: false,
        ),
        const SizedBox(height: 12),
        _boundRow(
          controller: _widthMax,
          label: l10n.searchAssistMax,
          exclusive: _widthMaxExclusive,
          onExclusiveChanged: (value) => _changeExclusive((v) => _widthMaxExclusive = v, value),
          upper: true,
        ),
        const SizedBox(height: 20),
        Text(l10n.searchAssistFieldHeight),
        const SizedBox(height: 8),
        _boundRow(
          controller: _heightMin,
          label: l10n.searchAssistMin,
          exclusive: _heightMinExclusive,
          onExclusiveChanged: (value) => _changeExclusive((v) => _heightMinExclusive = v, value),
          upper: false,
        ),
        const SizedBox(height: 12),
        _boundRow(
          controller: _heightMax,
          label: l10n.searchAssistMax,
          exclusive: _heightMaxExclusive,
          onExclusiveChanged: (value) => _changeExclusive((v) => _heightMaxExclusive = v, value),
          upper: true,
        ),
        const SizedBox(height: 16),
        Text(
          empty ? l10n.searchAssistDimensionNone : l10n.searchAssistDimensionHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  // extensions

  Widget _buildExtensionTab(BuildContext context) {
    final l10n = context.l10n;
    if (widget.extensions.isEmpty) {
      return Text(l10n.searchAssistExtensionNone);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final extension in widget.extensions)
              FilterChip(
                label: Text(extension.toUpperCase()),
                selected: _extensions.contains(extension.toLowerCase()),
                onSelected: (selected) => _toggleExtension(extension.toLowerCase(), selected),
              ),
          ],
        ),
      ],
    );
  }

  void _toggleExtension(String extension, bool selected) {
    setState(() {
      if (selected) {
        _extensions.add(extension);
      } else {
        _extensions.remove(extension);
      }
    });
    _scheduleCount();
  }

  // id

  Widget _buildIdTab(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _boundRow(
          controller: _idMin,
          label: l10n.searchAssistMin,
          exclusive: _idMinExclusive,
          onExclusiveChanged: (value) => _changeExclusive((v) => _idMinExclusive = v, value),
          upper: false,
        ),
        const SizedBox(height: 12),
        _boundRow(
          controller: _idMax,
          label: l10n.searchAssistMax,
          exclusive: _idMaxExclusive,
          onExclusiveChanged: (value) => _changeExclusive((v) => _idMaxExclusive = v, value),
          upper: true,
        ),
        const SizedBox(height: 16),
        Text(
          _idRange == null ? l10n.searchAssistIdNone : l10n.searchAssistIdHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  // recent

  Widget _buildRecentTab(BuildContext context) {
    final presets = <TimeToNow>[
      const TimeToNow(amount: 1, unit: RelativeTimeUnit.hour),
      const TimeToNow(amount: 3, unit: RelativeTimeUnit.hour),
      const TimeToNow(amount: 12, unit: RelativeTimeUnit.hour),
      const TimeToNow(amount: 1, unit: RelativeTimeUnit.day),
      const TimeToNow(amount: 3, unit: RelativeTimeUnit.day),
      const TimeToNow(amount: 7, unit: RelativeTimeUnit.day),
      const TimeToNow(amount: 30, unit: RelativeTimeUnit.day),
    ];
    final recent = _recent;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final preset in presets)
          ChoiceChip(
            label: Text(_timeToNowLabel(context, preset)),
            selected: recent != null && recent.amount == preset.amount && recent.unit == preset.unit,
            onSelected: (selected) => _setRecent(selected ? AssistRecent(amount: preset.amount, unit: preset.unit) : null),
          ),
      ],
    );
  }

  String _timeToNowLabel(BuildContext context, TimeToNow span) {
    final l10n = context.l10n;
    return switch (span.unit) {
      RelativeTimeUnit.hour => l10n.searchAssistRecentHours(span.amount),
      RelativeTimeUnit.day => l10n.searchAssistRecentDays(span.amount),
    };
  }

  void _setRecent(AssistRecent? value) {
    setState(() => _recent = value);
    _scheduleCount();
  }

  // shared

  /// One bound: the operator on the left, the value on the right. The lower
  /// bound offers `≥`/`>` and the upper one `≤`/`<`.
  Widget _boundRow({
    required TextEditingController controller,
    required String label,
    required bool exclusive,
    required ValueChanged<bool> onExclusiveChanged,
    required bool upper,
    bool decimal = false,
  }) {
    final l10n = context.l10n;
    return Row(
      children: [
        SizedBox(
          width: 52,
          child: DropdownButton<bool>(
            value: exclusive,
            isDense: true,
            isExpanded: true,
            items: [
              DropdownMenuItem(
                value: false,
                child: Text(upper ? l10n.searchAssistOperatorAtMost : l10n.searchAssistOperatorAtLeast),
              ),
              DropdownMenuItem(
                value: true,
                child: Text(upper ? l10n.searchAssistOperatorLessThan : l10n.searchAssistOperatorGreaterThan),
              ),
            ],
            onChanged: (value) => onExclusiveChanged(value ?? false),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: _numberField(controller, label, decimal: decimal)),
      ],
    );
  }

  Widget _numberField(TextEditingController controller, String label, {bool decimal = false}) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      decoration: InputDecoration(labelText: label, isDense: true, border: const OutlineInputBorder()),
      onChanged: (_) => _scheduleCount(),
    );
  }

  Widget _buildRangeHint(
    BuildContext context,
    AssistIntRange? range, {
    required String Function(int) format,
    required String emptyLabel,
  }) {
    final theme = Theme.of(context);
    if (range == null) {
      return Text(emptyLabel, style: theme.textTheme.bodySmall);
    }
    return Text(
      formatAssistRange(context, range, formatValue: format),
      style: theme.textTheme.bodyMedium,
    );
  }

  String _formatDateRange(BuildContext context, AssistIntRange range) {
    final localization = MaterialLocalizations.of(context);
    return formatAssistRange(
      context,
      range,
      formatValue: (value) => localization.formatShortDate(DateTime.fromMillisecondsSinceEpoch(value)),
    );
  }

  Widget _buildActions(BuildContext context) {
    final l10n = context.l10n;
    final count = _count;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
        child: Row(
          children: [
            TextButton(
              onPressed: () => Navigator.pop(context, widget.initial.clearOther()),
              child: Text(l10n.searchAssistClear),
            ),
            const Spacer(),
            if (_hasInvalidRange) ...[
              Text(
                l10n.searchAssistRangeInvalid,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              const SizedBox(width: 12),
            ],
            if (count != null) ...[
              Text(l10n.searchAssistMatchCount(count), style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(width: 12),
            ],
            FilledButton(
              onPressed: _hasInvalidRange ? null : () => Navigator.pop(context, _draft),
              child: Text(l10n.searchAssistConfirm),
            ),
          ],
        ),
      ),
    );
  }

  void _scheduleCount() => _counter.schedule();

  // parsing / formatting

  String _formatSize(int? bytes) => formatSizeValue(bytes == null ? null : bytes / _sizeUnit.bytes);

  String _formatInt(int? value) => value?.toString() ?? '';

  int? _intOf(TextEditingController controller) {
    final value = int.tryParse(controller.text.trim());
    return value == null || value < 0 ? null : value;
  }
}
