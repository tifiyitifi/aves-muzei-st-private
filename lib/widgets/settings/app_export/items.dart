import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/grouped_wallpaper/services/grouped_wallpaper_transfer.dart';
import 'package:aves/features/grouped_wallpaper/services/wallpaper_group_controller.dart';
import 'package:aves/features/visible_range/db/visible_range_store.dart';
import 'package:aves/features/visible_range/services/visible_range_controller.dart';
import 'package:aves/features/visible_range/services/visible_range_transfer.dart';
import 'package:aves/model/covers.dart';
import 'package:aves/model/dynamic_albums.dart';
import 'package:aves/model/favourites.dart';
import 'package:aves/model/grouping/common.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/services/common/services.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:flutter/widgets.dart';

enum AppExportItem { covers, dynamicAlbums, favourites, settings, visibleRanges, groupedWallpaper }

extension ExtraAppExportItem on AppExportItem {
  String getText(BuildContext context) {
    final l10n = context.l10n;
    return switch (this) {
      AppExportItem.covers => l10n.appExportCovers,
      AppExportItem.dynamicAlbums => l10n.appExportDynamicAlbums,
      AppExportItem.favourites => l10n.appExportFavourites,
      AppExportItem.settings => l10n.appExportSettings,
      AppExportItem.visibleRanges => l10n.appExportVisibleRanges,
      AppExportItem.groupedWallpaper => l10n.appExportGroupedWallpaper,
    };
  }

  Future<Object?> export(CollectionSource source) async {
    return switch (this) {
      AppExportItem.covers => covers.export(source),
      AppExportItem.dynamicAlbums => dynamicAlbums.export(),
      AppExportItem.favourites => favourites.export(source),
      AppExportItem.settings => settings.export(),
      AppExportItem.visibleRanges => VisibleRangeTransfer(VisibleRangeStore(await getIt<AppDatabaseProvider>().open())).export(),
      AppExportItem.groupedWallpaper => GroupedWallpaperTransfer(WallpaperGroupStore(await getIt<AppDatabaseProvider>().open())).export(),
    };
  }

  Future<void> import(Object jsonObject, CollectionSource source) async {
    switch (this) {
      case .covers:
        covers.import(jsonObject, source);
      case .dynamicAlbums:
        dynamicAlbums.import(jsonObject);
      case .favourites:
        favourites.import(jsonObject, source);
      case .settings:
        await settings.import(jsonObject);
        albumGrouping.setGroups(settings.albumGroups);
        tagGrouping.setGroups(settings.tagGroups);
      case .visibleRanges:
        await VisibleRangeTransfer(VisibleRangeStore(await getIt<AppDatabaseProvider>().open())).import(jsonObject);
        await visibleRangeController.reload();
      case .groupedWallpaper:
        await GroupedWallpaperTransfer(WallpaperGroupStore(await getIt<AppDatabaseProvider>().open())).import(jsonObject);
        await wallpaperGroupController.init();
    }
  }
}
