import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/theme/format.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:material_ui/material_ui.dart';

/// One-line description of a condition, in the user's language.
String wallpaperSwitchConditionLabel(BuildContext context, WallpaperSwitchCondition condition) {
  final l10n = context.l10n;
  switch (condition.kind) {
    case WallpaperSwitchConditionKind.network:
      final transport = condition.networkTransport;
      if (transport == null) return l10n.wallpaperAutoSwitchConditionIncomplete;
      if (transport == WallpaperNetworkTransport.mobile) return l10n.wallpaperAutoSwitchConditionNetworkMobile;
      final ssids = condition.networkSsids;
      final identities = condition.networkIdentities;
      if (ssids.isEmpty && identities.isEmpty) return l10n.wallpaperAutoSwitchConditionAnyWifi;
      return [
        ...ssids,
        for (final identity in identities) identity.label.isEmpty ? l10n.wallpaperAutoSwitchConditionIdentityFallback : identity.label,
      ].join(l10n.wallpaperAutoSwitchNameSeparator);
    case WallpaperSwitchConditionKind.timeOfDay:
      final start = condition.startMinute;
      final end = condition.endMinute;
      if (start == null || end == null) return l10n.wallpaperAutoSwitchConditionIncomplete;
      return l10n.wallpaperAutoSwitchConditionTimeRange(_clockLabel(context, start), _clockLabel(context, end));
    case WallpaperSwitchConditionKind.weekday:
      final days = condition.weekdays;
      if (days.isEmpty) return l10n.wallpaperAutoSwitchConditionIncomplete;
      if (days.length == workdayNumbers.length && days.containsAll(workdayNumbers)) return l10n.wallpaperAutoSwitchWorkdays;
      if (days.length == weekendNumbers.length && days.containsAll(weekendNumbers)) return l10n.wallpaperAutoSwitchWeekend;
      final narrow = MaterialLocalizations.of(context).narrowWeekdays;
      final ordered = days.toList()..sort();
      // `narrowWeekdays` starts on Sunday, `DateTime.weekday` on Monday.
      return ordered.map((day) => narrow[day % 7]).join(l10n.wallpaperAutoSwitchNameSeparator);
    case WallpaperSwitchConditionKind.dateRange:
      final from = parseSwitchDate(condition.dateFrom);
      final to = parseSwitchDate(condition.dateTo);
      if (from == null || to == null || to.isBefore(from)) return l10n.wallpaperAutoSwitchConditionIncomplete;
      final localizations = MaterialLocalizations.of(context);
      return l10n.wallpaperAutoSwitchConditionDateRange(localizations.formatMediumDate(from), localizations.formatMediumDate(to));
  }
}

/// The enabled conditions joined in evaluation order.
///
/// Conditions of the same kind are alternatives (OR), so they are joined with
/// the name separator inside their kind; different kinds must all hold (AND)
/// and are joined with the condition separator between groups.
String wallpaperSwitchConditionsLabel(BuildContext context, WallpaperSwitchRule rule) {
  final l10n = context.l10n;
  final enabled = [
    for (final condition in rule.conditions)
      if (condition.enabled) condition,
  ];
  if (enabled.isEmpty) return l10n.wallpaperAutoSwitchNoConditions;
  final groups = <WallpaperSwitchConditionKind, List<String>>{};
  for (final condition in enabled) {
    groups.putIfAbsent(condition.kind, () => []).add(wallpaperSwitchConditionLabel(context, condition));
  }
  return groups.values.map((labels) => labels.join(l10n.wallpaperAutoSwitchNameSeparator)).join(l10n.wallpaperAutoSwitchConditionSeparator);
}

/// The stored name, or the target group's name when the field is empty.
String wallpaperSwitchRuleLabel(BuildContext context, WallpaperSwitchRule rule, String targetName) {
  final name = rule.name.trim();
  return name.isEmpty ? targetName : name;
}

/// A switch rule as 「conditions → group」.
String wallpaperSwitchRuleSummary(BuildContext context, WallpaperSwitchRule rule, String targetName) =>
    context.l10n.wallpaperAutoSwitchSummary(wallpaperSwitchConditionsLabel(context, rule), targetName);

/// Localizes a stored group name, falling back to the missing/disabled labels the
/// caller already resolved.
String _clockLabel(BuildContext context, int minute) {
  final time = DateTime(2000, 1, 1).add(Duration(minutes: minute));
  return formatTime(time, settings.avesLocale, MediaQuery.alwaysUse24HourFormatOf(context));
}

/// Formats a boundary instant for the page's hint line.
String wallpaperSwitchInstantLabel(BuildContext context, DateTime instant) => formatDateTime(instant, settings.avesLocale, MediaQuery.alwaysUse24HourFormatOf(context));
