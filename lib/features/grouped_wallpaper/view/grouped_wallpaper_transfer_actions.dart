import 'dart:convert';

import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_transfer.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/ref/mime_types.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/common/action_mixins/feedback.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

/// File-level transfer used by the grouped wallpaper settings page.
///
/// It writes the same JSON the app-wide export writes, so the two entry points
/// are interchangeable.
Future<void> exportGroupedWallpaper(BuildContext context) async {
  final l10n = context.l10n;
  final db = await getIt<AppDatabaseProvider>().open();
  final json = await GroupedWallpaperTransfer(WallpaperGroupStore(db)).export();
  final success = await storageService.createFile(
    basename: 'aves-wallpaper-groups-${DateTime.now().millisecondsSinceEpoch}',
    mimeType: MimeTypes.json,
    bytes: utf8.encode(const JsonEncoder.withIndent('  ').convert(json)),
  );
  if (!context.mounted) return;
  if (success == null) return;
  _feedback.showFeedback(
    context,
    success ? FeedbackType.info : FeedbackType.warn,
    success ? l10n.genericSuccessFeedback : l10n.genericFailureFeedback,
  );
}

Future<void> importGroupedWallpaper(BuildContext context) async {
  final l10n = context.l10n;
  final bytes = await storageService.openFile();
  if (bytes.isEmpty || !context.mounted) return;
  try {
    final json = jsonDecode(utf8.decode(bytes));
    final db = await getIt<AppDatabaseProvider>().open();
    final count = await GroupedWallpaperTransfer(WallpaperGroupStore(db)).import(json);
    await wallpaperGroupController.init();
    if (!context.mounted) return;
    _feedback.showFeedback(context, FeedbackType.info, l10n.groupedWallpaperTransferImported(count));
  } catch (_) {
    if (!context.mounted) return;
    _feedback.showFeedback(context, FeedbackType.warn, l10n.genericFailureFeedback);
  }
}

class _Feedback with FeedbackMixin;

final _feedback = _Feedback();
