import 'package:aves/features/collection_paging/engine/collection_paging_keys.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/meta_settings/data/catalog.dart';
import 'package:aves/features/meta_settings/model/enum/setting_widget_kind.dart';
import 'package:aves/features/meta_settings/model/enum/settings_category.dart';
import 'package:aves/features/meta_settings/model/page_keys.dart';
import 'package:aves/features/meta_settings/model/setting_ids.dart';
import 'package:aves/features/meta_settings/view/catalog_check.dart';
import 'package:aves/features/meta_settings/view/category_meta.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_delete_settings.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_prefetch_setting.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_source_reset_setting.dart';
import 'package:aves/features/session_restore/session_restore_prefs.dart';
import 'package:aves/features/wallpaper_lock/db/wallpaper_lock_store.dart';
import 'package:aves_model/aves_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('meta settings catalog', () {
    test('passes its structural checks', () {
      expect(metaCatalogProblems(), isEmpty);
    });

    test('keys are unique', () {
      final keys = metaSettingsCatalog.map((def) => def.key).toList();
      expect(keys.toSet().length, keys.length);
    });

    test('every populated category has a header', () {
      final populated = SettingsCategory.values.where((category) => metaSettingsDefsFor(category).isNotEmpty).toList();
      expect(populated, isNotEmpty);
      for (final category in populated) {
        expect(metaCategoryMeta.containsKey(category), isTrue, reason: 'missing header for ${category.name}');
      }
    });

    // Release gate: the v2 surface must render every category, otherwise the
    // settings page is incomplete for the default engine.
    test('every category is populated', () {
      for (final category in SettingsCategory.values) {
        expect(metaSettingsDefsFor(category), isNotEmpty, reason: '${category.name} is not migrated');
      }
    });

    test('Sorting and batch sit between Visible & wallpaper and Advanced', () {
      const values = SettingsCategory.values;
      final wallpaper = values.indexOf(SettingsCategory.wallpaper);
      final triage = values.indexOf(SettingsCategory.triage);
      final batch = values.indexOf(SettingsCategory.batch);
      final advanced = values.indexOf(SettingsCategory.advanced);
      expect(triage, wallpaper + 1);
      expect(batch, triage + 1);
      expect(advanced, batch + 1);
      expect(values.indexOf(SettingsCategory.language), wallpaper - 1);
    });

    test('Display is fully migrated', () {
      final keys = metaSettingsDefsFor(SettingsCategory.display).map((def) => def.key).toSet();
      expect(keys, {
        SettingKeys.themeBrightnessKey,
        SettingKeys.themeColorModeKey,
        SettingKeys.enableDynamicColorKey,
        SettingKeys.enableBlurEffectKey,
        SettingKeys.maxBrightnessKey,
        SettingKeys.displayRefreshRateModeKey,
        SettingKeys.forceTvLayoutKey,
      });
    });

    test('Language is fully migrated', () {
      final keys = metaSettingsDefsFor(SettingsCategory.language).map((def) => def.key).toSet();
      expect(keys, {
        SettingKeys.localeKey,
        SettingKeys.calendarKey,
        SettingKeys.coordinateFormatKey,
        SettingKeys.unitSystemKey,
        SettingKeys.forceWesternArabicNumeralsKey,
      });
    });

    test('Accessibility is fully migrated', () {
      final keys = metaSettingsDefsFor(SettingsCategory.accessibility).map((def) => def.key).toSet();
      expect(keys, {
        SettingKeys.showPinchGestureAlternativesKey,
        SettingKeys.accessibilityAnimationsKey,
        SettingKeys.timeToTakeActionKey,
      });
    });

    test('Privacy is fully migrated', () {
      final keys = metaSettingsDefsFor(SettingsCategory.privacy).map((def) => def.key).toSet();
      expect(keys, {
        MetaPageKeys.permissions,
        MetaPageKeys.hiddenItems,
        MetaPageKeys.storageAccess,
        SettingKeys.enableBinKey,
        SettingKeys.saveSearchHistoryKey,
        SettingKeys.autoExportPathKey,
      });
    });

    test('Viewer is fully migrated', () {
      final keys = metaSettingsDefsFor(SettingsCategory.viewer).map((def) => def.key).toSet();
      expect(keys, {
        MetaPageKeys.viewerActions,
        MetaPageKeys.viewerOverlay,
        MetaPageKeys.viewerSlideshow,
        SettingKeys.viewerGestureSideTapNextKey,
        SettingKeys.viewerUseCutoutKey,
        SettingKeys.enableMotionPhotoAutoPlayKey,
        SettingKeys.imageBackgroundKey,
      });
    });

    test('Video is fully migrated', () {
      final keys = metaSettingsDefsFor(SettingsCategory.video).map((def) => def.key).toSet();
      expect(keys, {
        MetaSettingIds.videoShowVideos,
        MetaPageKeys.videoPlayback,
        MetaPageKeys.videoControls,
        MetaPageKeys.subtitleTheme,
        SettingKeys.videoThumbnailMethodsKey,
      });
    });

    test('Thumbnails is fully migrated', () {
      final keys = metaSettingsDefsFor(SettingsCategory.thumbnails).map((def) => def.key).toSet();
      expect(keys, {
        MetaPageKeys.collectionActions,
        MetaPageKeys.thumbnailOverlay,
        CollectionPagingKeys.placeholderMode,
        SettingKeys.collectionBurstPatternsKey,
      });
    });

    test('Navigation is fully migrated', () {
      final keys = metaSettingsDefsFor(SettingsCategory.navigation).map((def) => def.key).toSet();
      expect(keys, {
        SettingKeys.homePageKey,
        SettingKeys.keepScreenOnKey,
        SettingKeys.mustBackTwiceToExitKey,
        MetaPageKeys.navigationDrawer,
        MetaPageKeys.bottomNavActions,
        MetaPageKeys.confirmationDialog,
      });
    });

    test('Visible & wallpaper is fully migrated', () {
      final keys = metaSettingsDefsFor(SettingsCategory.wallpaper).map((def) => def.key).toList();
      expect(keys, hasLength(20));
      expect(
        keys,
        containsAll([
          // Restoring is opt-in, and the window only matters once it is on. The
          // wallpaper page is the surface the user asked to keep from lingering.
          SessionRestorePrefs.enabledKey,
          SessionRestorePrefs.maxAgeMinutesKey,
          // The wallpaper page's entry policy: shared, or temporary on either
          // side of the visible range.
          WallpaperGroupStore.keyNavMode,
          WallpaperLockStore.keyVisibleRangeLockId,
          WallpaperLockStore.keyGroupSwitchLocked,
          WallpaperGroupStore.keyNotificationSurfaces,
          WallpaperGroupStore.keyNotificationActions,
          WallpaperGroupStore.keyTransition,
          WallpaperGroupStore.keyFrameRetention,
          WallpaperGroupStore.keyHistoryLimit,
          MetaPageKeys.visibleRangeGroups,
          MetaPageKeys.wallpaperHistory,
          MetaPageKeys.wallpaperGestures,
          MetaPageKeys.wallpaperViewPad,
          MetaPageKeys.wallpaperAutoSwitch,
          WallpaperPrefetchSetting.key,
          WallpaperSourceResetSetting.key,
          WallpaperSourceDeleteSetting.key,
          WallpaperViewerDeleteSetting.key,
          MetaPageKeys.refraEdit,
        ]),
      );
    });

    test('Batch processing is fully migrated', () {
      final keys = metaSettingsDefsFor(SettingsCategory.batch).map((def) => def.key).toList();
      expect(keys, [MetaPageKeys.batch, MetaPageKeys.batchShare]);
    });

    test('Known issues is reachable from Advanced', () {
      final keys = metaSettingsDefsFor(SettingsCategory.advanced).map((def) => def.key).toSet();
      expect(keys, contains(MetaPageKeys.knownIssues));
    });

    test('the Muzei wallpaper options left Advanced', () {
      final keys = metaSettingsDefsFor(SettingsCategory.advanced).map((def) => def.key).toSet();
      expect(keys, isNot(contains(WallpaperPrefetchSetting.key)));
      expect(keys, isNot(contains(WallpaperSourceResetSetting.key)));
      expect(keys, isNot(contains(WallpaperSourceDeleteSetting.key)));
      expect(keys, isNot(contains(WallpaperViewerDeleteSetting.key)));
    });

    test('defs are returned in sort order', () {
      final orders = metaSettingsDefsFor(SettingsCategory.display).map((def) => def.sortOrder).toList();
      final sorted = [...orders]..sort();
      expect(orders, orderedEquals(sorted));
    });

    // The deeper pre-bake is a trade-off (disk and effect rebakes), so it must
    // stay a plain default-on toggle whose subtitle states the cost.
    test('the wallpaper prefetch option is a default-on toggle', () {
      final def = metaSettingsCatalog.singleWhere((def) => def.key == WallpaperPrefetchSetting.key);
      expect(def.category, SettingsCategory.wallpaper);
      expect(def.widgetKind, SettingWidgetKind.toggle);
      expect(def.mutator, isNull);
      expect(def.reader, isNotNull);
      expect(def.subtitle, isNotNull, reason: 'the subtitle must state the resource cost');
      expect(WallpaperPrefetchSetting.defaultValue, isTrue);
    });
  });
}
