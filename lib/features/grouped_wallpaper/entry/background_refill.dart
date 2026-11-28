import 'package:aves/features/grouped_wallpaper/engine/grouped_wallpaper_engine.dart';
import 'package:aves/features/grouped_wallpaper/log.dart';
import 'package:aves/features/grouped_wallpaper/model/grouped_wallpaper_command.dart';
import 'package:aves/features/wallpaper_auto_switch/services/wallpaper_auto_switch_service.dart';

/// One headless run of the grouped wallpaper.
///
/// The native service asks the app for a frame when it starts and after a
/// promoted slot, so the same pipeline has to run with no page mounted.
/// [advance] and [advanceLock] are the two surfaces the worker has decided to
/// move: a split group gates them separately on whether each was seen, so both
/// flags arrive explicitly instead of being derived here. [command] is a
/// notification action (previous photo, group switch, freeze). With neither
/// advance flag the run only keeps the saved group's frame ready.
Future<void> groupedWallpaperRefill({required bool advance, bool advanceLock = false, String? command}) async {
  final engine = groupedWallpaperEngine;
  // This entrypoint only runs in the worker's isolate: a rule evaluation here
  // must leave the unique work alone and let the worker arm the next boundary
  // after the run, instead of cancelling itself mid-run.
  wallpaperAutoSwitchService.headlessSchedules = true;
  try {
    await engine.attach();
    final parsed = GroupedWallpaperCommand.tryParse(command);
    if (parsed != null) {
      await engine.handleCommand(parsed.name);
      groupedWallpaperLog.i('refill.grouped command=${parsed.name}');
      return;
    }
    final result = (advance || advanceLock)
        ? await engine.refill(advance: advance, advanceLock: advanceLock)
        : await engine.prepare();
    groupedWallpaperLog.i('refill.grouped done advance=$advance advanceLock=$advanceLock result=${result.name}');
  } catch (error, stack) {
    groupedWallpaperLog.e('refill.grouped failed advance=$advance command=$command', error, stack);
    rethrow;
  }
}
