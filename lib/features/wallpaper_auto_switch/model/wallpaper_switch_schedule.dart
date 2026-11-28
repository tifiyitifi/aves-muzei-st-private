import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_condition.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';

/// The next instant at which a rule's match can change on its own, or null when
/// no rule depends on the clock.
///
/// Only start-of-window and end-of-window instants are interesting: inside a
/// window the match does not change, so re-evaluating every minute would bake
/// nothing new. A network condition never contributes a clock boundary; the
/// connectivity callback covers it.
///
/// The value drives a best-effort background wake-up. It is deliberately not a
/// promise: a dozing device may run it late, which is why every show, unlock and
/// foreground return also evaluates the rules.
DateTime? nextWallpaperSwitchBoundary({required List<WallpaperSwitchRule> rules, required DateTime now}) {
  DateTime? earliest;

  void consider(DateTime candidate) {
    if (!candidate.isAfter(now)) return;
    if (earliest == null || candidate.isBefore(earliest!)) earliest = candidate;
  }

  final today = dateOnly(now);
  for (final rule in rules) {
    if (!rule.enabled) continue;
    for (final condition in rule.conditions) {
      if (!condition.enabled) continue;
      switch (condition.kind) {
        case WallpaperSwitchConditionKind.network:
          break;
        case WallpaperSwitchConditionKind.timeOfDay:
          final start = condition.startMinute;
          final end = condition.endMinute;
          if (start == null || end == null || start < 0 || start >= minutesPerDay || end < 0 || end > minutesPerDay || start == end) break;
          // Yesterday's window can still be open (a window crossing midnight),
          // so its edges are candidates too.
          for (var offset = -1; offset <= 2; offset++) {
            final day = today.add(Duration(days: offset));
            consider(day.add(Duration(minutes: start)));
            consider(day.add(Duration(minutes: end)));
          }
        case WallpaperSwitchConditionKind.weekday:
          // The set of accepted weekdays changes at local midnight.
          for (var offset = 1; offset <= 7; offset++) {
            consider(today.add(Duration(days: offset)));
          }
        case WallpaperSwitchConditionKind.dateRange:
          final from = parseSwitchDate(condition.dateFrom);
          final to = parseSwitchDate(condition.dateTo);
          if (from == null || to == null) break;
          consider(dateOnly(from));
          // The window is inclusive, so it closes at the next midnight.
          consider(dateOnly(to).add(const Duration(days: 1)));
      }
    }
  }
  return earliest;
}

/// Whether any enabled rule can only be decided by looking at the network.
///
/// The native service reads this with the next boundary to know whether it must
/// keep a connectivity callback armed: without a network condition there is no
/// point waking up when a phone joins a Wi-Fi.
bool wallpaperSwitchWatchesNetwork(List<WallpaperSwitchRule> rules) {
  for (final rule in rules) {
    if (!rule.enabled) continue;
    for (final condition in rule.conditions) {
      if (condition.enabled && condition.kind == WallpaperSwitchConditionKind.network) return true;
    }
  }
  return false;
}

/// Whether any enabled rule can fire at all.
bool wallpaperSwitchHasEnabledRules(List<WallpaperSwitchRule> rules) => rules.any((rule) => rule.enabled && rule.hasRequiredConditions);
