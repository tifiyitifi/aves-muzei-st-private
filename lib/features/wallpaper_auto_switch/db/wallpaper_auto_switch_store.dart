import 'dart:convert';

import 'package:aves/features/drift_db/app_database.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_store.dart';
import 'package:aves/features/wallpaper_auto_switch/model/wallpaper_switch_rule.dart';
import 'package:equatable/equatable.dart';

/// Everything the feature stores, read in one query.
class WallpaperAutoSwitchSettings extends Equatable {
  final bool masterEnabled;
  final List<WallpaperSwitchRule> rules;
  final WallpaperAutoSwitchState state;

  const new({this.masterEnabled = false, this.rules = const [], this.state = WallpaperAutoSwitchState.empty});

  @override
  List<Object?> get props => [masterEnabled, rules, state];
}

/// Persistence of the switch rules, the master switch and the edge-trigger memory.
///
/// Three AppMeta values, not a table: the rules are edited and read as one list,
/// exactly like the view pad's config, and the feature ships without a schema
/// migration. `AppMetaStore` is the fork's generic bookkeeping table, so this is
/// still the app's single database layer.
class WallpaperAutoSwitchStore {
  static const String keyRules = 'wallpaper.autoSwitch.rules';
  static const String keyMaster = 'wallpaper.autoSwitch.master';
  static const String keyState = 'wallpaper.autoSwitch.state';

  final AppDatabase db;

  new(this.db);

  Future<WallpaperAutoSwitchSettings> load() async {
    final values = await AppMetaStore(db).read({keyRules, keyMaster, keyState});
    return WallpaperAutoSwitchSettings(
      masterEnabled: values[keyMaster] == 'true',
      rules: decodeRules(values[keyRules]),
      state: _decodeState(values[keyState]),
    );
  }

  Future<void> saveRules(List<WallpaperSwitchRule> rules) => AppMetaStore(db).write({keyRules: encodeRules(rules)});

  Future<void> saveMaster({required bool enabled}) => AppMetaStore(db).write({keyMaster: enabled ? 'true' : 'false'});

  Future<void> saveState(WallpaperAutoSwitchState state) => AppMetaStore(db).write({keyState: jsonEncode(state.toJson())});

  /// Decodes the stored list, dropping rows that no longer make sense.
  ///
  /// A corrupt value reads as "no rules": the feature stays inert instead of
  /// switching the wallpaper from a half-parsed list.
  static List<WallpaperSwitchRule> decodeRules(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final rules = <WallpaperSwitchRule>[];
      final ids = <String>{};
      for (var index = 0; index < decoded.length; index++) {
        final rule = WallpaperSwitchRule.tryFromJson(decoded[index], fallbackPosition: index);
        if (rule == null || !ids.add(rule.id)) continue;
        rules.add(rule);
      }
      rules.sort((a, b) => a.position.compareTo(b.position));
      return rules;
    } catch (_) {
      return const [];
    }
  }

  static String encodeRules(List<WallpaperSwitchRule> rules) => jsonEncode([
    for (var index = 0; index < rules.length; index++) rules[index].copyWith(position: index).toJson(),
  ]);

  static WallpaperAutoSwitchState _decodeState(String? raw) {
    if (raw == null || raw.isEmpty) return WallpaperAutoSwitchState.empty;
    try {
      return WallpaperAutoSwitchState.fromJson(jsonDecode(raw));
    } catch (_) {
      return WallpaperAutoSwitchState.empty;
    }
  }
}
