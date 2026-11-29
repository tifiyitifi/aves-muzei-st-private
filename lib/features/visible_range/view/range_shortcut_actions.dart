import 'dart:typed_data';
import 'dart:ui' show ImageByteFormat;

import 'package:aves/features/logging/log.dart';
import 'package:aves/features/visible_range/model/range_shortcut.dart';
import 'package:aves/features/visible_range/model/visible_range.dart';
import 'package:aves/features/visible_range/services/range_shortcut_service.dart';
import 'package:aves/features/visible_range/log.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/features/visible_range/view/range_shortcut_dialog.dart';
import 'package:aves/features/visible_range/view/visible_range_labels.dart';
import 'package:aves/features/wallpaper_lock/model/wallpaper_lock_kind.dart';
import 'package:aves/features/wallpaper_lock/view/wallpaper_lock_prompt.dart';
import 'package:aves/image_providers/thumbnail_provider.dart';
import 'package:aves/model/device.dart';
import 'package:aves/model/entry/entry.dart';
import 'package:aves/model/entry/extensions/props.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/dialogs/aves_dialog.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const AreaKeyLog _log = AreaKeyLog(visibleRangeLogKey);

/// Creates or edits the home-screen shortcut bound to [group].
///
/// The pinned shortcut carries its own configuration, so editing re-reads it
/// from the platform and updates it in place. A policy that can move or remove
/// an existing lock asks for the visible-range PIN once, when it is configured;
/// later launches are already authorized and never prompt.
Future<void> createOrEditRangeShortcut(BuildContext context, VisibleRange group, {AvesEntry? defaultCover}) async {
  final capability = await rangeShortcutService.capability();
  if (!context.mounted) return;
  if (!capability.available) {
    await showWarningDialog(context: context, message: context.l10n.visibleRangeShortcutUnsupported);
    return;
  }

  final existing = (await rangeShortcutService.list()).where((entry) => entry.id == RangeShortcutSpec.shortcutIdFor(group.id)).firstOrNull;
  if (!context.mounted) return;

  final controller = visibleRangeController;
  final resolved = group.resolve(outside: controller.outside);
  final pickFilters = resolved == null ? CollectionSource.fullScope : <CollectionFilter>{resolved};

  final result = await showAvesDialog<RangeShortcutDialogResult>(
    context: context,
    builder: (_) => RangeShortcutDialog(
      defaultLabel: visibleRangeGroupName(context, group, controller: controller),
      initialLabel: existing?.label,
      initialSpec: existing?.spec,
      initialCover: defaultCover,
      source: context.read<CollectionSource>(),
      pickFilters: pickFilters,
      editing: existing != null,
    ),
    routeSettings: const RouteSettings(name: RangeShortcutDialog.routeName),
  );
  if (result == null || !context.mounted) return;

  final spec = RangeShortcutSpec(
    groupId: group.id,
    behavior: result.behavior,
    preset: result.preset,
    whenLocked: result.whenLocked,
  );
  final wasAuthorized = existing?.spec.canSwitchExistingLock ?? false;
  if (rangeShortcutNeedsPin(spec) && !wasAuthorized) {
    if (!await confirmWallpaperPin(context, WallpaperLockKind.visibleRange)) return;
    if (!context.mounted) return;
  }

  // A creation always renders an icon; an update only replaces the pinned one
  // when the user actually picked a different cover.
  final needsIcon = existing == null || result.coverChanged;
  final iconBytes = needsIcon ? await _iconBytes(result.coverEntry) : null;
  if (!context.mounted) return;

  final pinned = await rangeShortcutService.pin(spec: spec, label: result.label, iconBytes: iconBytes);
  if (!context.mounted) return;
  if (!pinned) {
    await showWarningDialog(context: context, message: context.l10n.visibleRangeShortcutFailed);
    return;
  }
  if (!device.showPinShortcutFeedback || existing != null) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(context.l10n.genericSuccessFeedback)));
  }
}

/// Renders the chosen cover as a square PNG, like the other home-screen pins.
Future<Uint8List?> _iconBytes(AvesEntry? entry) async {
  if (entry == null) return null;
  try {
    final codec = await mediaFetchService.getThumbnail(
      decoded: false,
      request: ThumbnailProviderKey(
        uri: entry.uri,
        mimeType: entry.mimeType,
        pageId: entry.pageId,
        rotationDegrees: entry.rotationDegrees,
        isFlipped: entry.isFlipped,
        dateModifiedMillis: entry.dateModifiedMillis ?? -1,
        extent: entry.isVideo ? 0.0 : 256.0,
        videoThumbnailMethods: entry.isVideo ? settings.videoThumbnailMethods : null,
      ),
      decode: PaintingBinding.instance.instantiateImageCodecWithSize,
    );
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ImageByteFormat.png);
    return data?.buffer.asUint8List();
  } catch (error, stack) {
    _log.w('failed to render the range shortcut icon', error, stack);
    return null;
  }
}
