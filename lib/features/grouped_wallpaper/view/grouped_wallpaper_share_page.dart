import 'dart:async';

import 'package:aves/features/batch_ops/view/batch_share_runner.dart';
import 'package:aves/features/grouped_wallpaper/model/wallpaper_surface.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_engine_link.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';

/// Entry point for the grouped wallpaper notification's copy button.
///
/// The notification bar has no Activity and the share pipeline lives in Dart,
/// so the button opens this route. It resolves the photo the home surface is
/// showing, runs the grouped wallpaper's own share preset, and leaves the user
/// on the page below (the route is registered as an overlay route).
class GroupedWallpaperSharePage extends StatefulWidget {
  static const routeName = '/grouped_wallpaper/share';

  const new({super.key});

  @override
  State<GroupedWallpaperSharePage> createState() => _GroupedWallpaperSharePageState();
}

class _GroupedWallpaperSharePageState extends State<GroupedWallpaperSharePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_run()));
  }

  Future<void> _run() async {
    try {
      final frame = await wallpaperEngineLink.readDisplayedFrame(surface: WallpaperSurface.home);
      final uri = frame?.state.currentSlot?.uri;
      AvesEntry? entry;
      if (uri != null && uri.isNotEmpty) {
        entry = (await localMediaDb.loadEntriesByUris({uri})).firstOrNull;
      }
      if (!mounted) return;
      if (entry == null) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(context.l10n.batchShareNoImageFeedback)));
        return;
      }
      await runGroupedWallpaperShare(context, {entry});
    } finally {
      if (mounted) Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(child: CircularProgressIndicator()),
  );
}
