import 'package:aves/features/collection_paging/engine/collection_paging_keys.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_store.dart';
import 'package:aves/features/media_ops/engine/media_op_keys.dart';
import 'package:aves/features/wallpaper_lock/db/wallpaper_lock_store.dart';
import 'package:aves/features/meta_settings/data/def_visibility.dart';
import 'package:aves/features/meta_settings/model/editor_keys.dart';
import 'package:aves/features/meta_settings/model/enum/setting_widget_kind.dart';
import 'package:aves/features/meta_settings/model/enum/settings_category.dart';
import 'package:aves/features/meta_settings/model/page_keys.dart';
import 'package:aves/features/meta_settings/model/setting_def.dart';
import 'package:aves/features/meta_settings/model/setting_ids.dart';
import 'package:aves/features/meta_settings/store/settings_engine_gate.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_delete_settings.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_prefetch_setting.dart';
import 'package:aves/features/muzei_wallpaper/model/wallpaper_source_reset_setting.dart';
import 'package:aves/features/session_restore/session_restore_prefs.dart';
import 'package:aves/locale/aves_locale.dart';
import 'package:aves/model/settings/enums/coordinate_format.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/ref/poi.dart';
import 'package:aves/view/view.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves_model/aves_model.dart';

/// The declarative catalog driving the metadata settings surface (v2).
///
/// Sections migrate whole, one category at a time: a category's defs are added
/// here when its legacy section is ported. Categories absent from the catalog
/// fall back to a fork-owned copy of the legacy section.
final List<SettingDef> metaSettingsCatalog = [
  ..._displayDefs,
  ..._languageDefs,
  ..._accessibilityDefs,
  ..._privacyDefs,
  ..._viewerDefs,
  ..._videoDefs,
  ..._thumbnailsDefs,
  ..._navigationDefs,
  ..._wallpaperDefs,
  ..._triageDefs,
  ..._batchDefs,
  ..._advancedDefs,
];

/// Defs of [category], ordered by `sortOrder`.
List<SettingDef> metaSettingsDefsFor(SettingsCategory category) => metaSettingsCatalog.where((def) => def.category == category).toList()..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

// Display

final List<SettingDef> _displayDefs = [
  SettingDef(
    key: SettingKeys.themeBrightnessKey,
    category: SettingsCategory.display,
    widgetKind: SettingWidgetKind.enumPick,
    title: (context) => context.l10n.settingsThemeBrightnessTile,
    reader: (settings) => settings.themeBrightness,
    enumValues: AvesThemeBrightness.values,
    enumName: (context, value) => (value as AvesThemeBrightness).getName(context),
    dialogTitle: (context) => context.l10n.settingsThemeBrightnessDialogTitle,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 10,
  ),
  SettingDef(
    key: SettingKeys.themeColorModeKey,
    category: SettingsCategory.display,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsThemeColorHighlights,
    editorKey: MetaEditorKeys.themeColorMode,
    sortOrder: 20,
  ),
  SettingDef(
    key: SettingKeys.enableDynamicColorKey,
    category: SettingsCategory.display,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsThemeEnableDynamicColor,
    reader: (settings) => settings.enableDynamicColor,
    availabilityKey: DefVisibility.dynamicColor,
    sortOrder: 30,
  ),
  SettingDef(
    key: SettingKeys.enableBlurEffectKey,
    category: SettingsCategory.display,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsViewerEnableOverlayBlurEffect,
    reader: (settings) => settings.enableBlurEffect,
    sortOrder: 40,
  ),
  SettingDef(
    key: SettingKeys.maxBrightnessKey,
    category: SettingsCategory.display,
    widgetKind: SettingWidgetKind.enumPick,
    title: (context) => context.l10n.settingsViewerMaximumBrightness,
    reader: (settings) => settings.maxBrightness,
    enumValues: MaxBrightness.values,
    enumName: (context, value) => (value as MaxBrightness).getName(context),
    availabilityKey: DefVisibility.notTv,
    sortOrder: 50,
  ),
  SettingDef(
    key: SettingKeys.displayRefreshRateModeKey,
    category: SettingsCategory.display,
    widgetKind: SettingWidgetKind.enumPick,
    title: (context) => context.l10n.settingsDisplayRefreshRateModeTile,
    reader: (settings) => settings.displayRefreshRateMode,
    enumValues: DisplayRefreshRateMode.values,
    enumName: (context, value) => (value as DisplayRefreshRateMode).getName(context),
    dialogTitle: (context) => context.l10n.settingsDisplayRefreshRateModeDialogTitle,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 60,
  ),
  SettingDef(
    key: SettingKeys.forceTvLayoutKey,
    category: SettingsCategory.display,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsDisplayUseTvInterface,
    editorKey: MetaEditorKeys.forceTvLayout,
    availabilityKey: DefVisibility.notTelevision,
    sortOrder: 70,
  ),
];

// Language

final List<SettingDef> _languageDefs = [
  SettingDef(
    key: SettingKeys.localeKey,
    category: SettingsCategory.language,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsLanguageTile,
    editorKey: MetaEditorKeys.locale,
    sortOrder: 10,
  ),
  SettingDef(
    key: SettingKeys.calendarKey,
    category: SettingsCategory.language,
    widgetKind: SettingWidgetKind.enumPick,
    title: (context) => context.l10n.settingsCalendarTile,
    reader: (settings) => settings.calendar,
    mutator: (settings, value) => settings.calendar = value as ACalendar,
    enumValues: const [ACalendar.gregorian, ACalendar.hijriTbla, ACalendar.hijriUmalqura, ACalendar.persian],
    enumName: (context, value) => (value as ACalendar).getName(context),
    optionSubtitle: (context, value) {
      final locale = settings.avesLocale.copyWith(calendar: value as ACalendar);
      return locale.yMMMMd(DateTime.now());
    },
    sortOrder: 20,
  ),
  SettingDef(
    key: SettingKeys.coordinateFormatKey,
    category: SettingsCategory.language,
    widgetKind: SettingWidgetKind.enumPick,
    title: (context) => context.l10n.settingsCoordinateFormatTile,
    reader: (settings) => settings.coordinateFormat,
    enumValues: CoordinateFormat.values,
    enumName: (context, value) => (value as CoordinateFormat).getName(context),
    dialogTitle: (context) => context.l10n.settingsCoordinateFormatDialogTitle,
    optionSubtitle: (context, value) => (value as CoordinateFormat).format(context, PointsOfInterest.pointNemo),
    sortOrder: 30,
  ),
  SettingDef(
    key: SettingKeys.unitSystemKey,
    category: SettingsCategory.language,
    widgetKind: SettingWidgetKind.enumPick,
    title: (context) => context.l10n.settingsUnitSystemTile,
    reader: (settings) => settings.unitSystem,
    enumValues: UnitSystem.values,
    enumName: (context, value) => (value as UnitSystem).getName(context),
    dialogTitle: (context) => context.l10n.settingsUnitSystemDialogTitle,
    sortOrder: 40,
  ),
  SettingDef(
    key: SettingKeys.forceWesternArabicNumeralsKey,
    category: SettingsCategory.language,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsForceWesternArabicNumeralsTile,
    reader: (settings) => settings.forceWesternArabicNumerals,
    mutator: (settings, value) => settings.forceWesternArabicNumerals = value as bool,
    sortOrder: 50,
  ),
];

// Accessibility

final List<SettingDef> _accessibilityDefs = [
  SettingDef(
    key: SettingKeys.showPinchGestureAlternativesKey,
    category: SettingsCategory.accessibility,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsAccessibilityShowPinchGestureAlternatives,
    reader: (settings) => settings.showPinchGestureAlternatives,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 10,
  ),
  SettingDef(
    key: SettingKeys.accessibilityAnimationsKey,
    category: SettingsCategory.accessibility,
    widgetKind: SettingWidgetKind.enumPick,
    title: (context) => context.l10n.settingsRemoveAnimationsTile,
    reader: (settings) => settings.accessibilityAnimations,
    enumValues: AccessibilityAnimations.values,
    enumName: (context, value) => (value as AccessibilityAnimations).getName(context),
    dialogTitle: (context) => context.l10n.settingsRemoveAnimationsDialogTitle,
    sortOrder: 20,
  ),
  SettingDef(
    key: SettingKeys.timeToTakeActionKey,
    category: SettingsCategory.accessibility,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsTimeToTakeActionTile,
    editorKey: MetaEditorKeys.timeToTakeAction,
    sortOrder: 30,
  ),
];

// Privacy

final List<SettingDef> _privacyDefs = [
  SettingDef(
    key: MetaPageKeys.permissions,
    category: SettingsCategory.privacy,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsPermissionsTile,
    editorKey: MetaEditorKeys.permissions,
    sortOrder: 10,
  ),
  SettingDef(
    key: MetaPageKeys.hiddenItems,
    category: SettingsCategory.privacy,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsHiddenItemsTile,
    routeName: MetaPageKeys.hiddenItems,
    sortOrder: 20,
  ),
  SettingDef(
    key: MetaPageKeys.storageAccess,
    category: SettingsCategory.privacy,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsStorageAccessTile,
    routeName: MetaPageKeys.storageAccess,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 30,
  ),
  SettingDef(
    key: SettingKeys.enableBinKey,
    category: SettingsCategory.privacy,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsEnableBin,
    editorKey: MetaEditorKeys.enableBin,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 40,
  ),
  SettingDef(
    key: SettingKeys.saveSearchHistoryKey,
    category: SettingsCategory.privacy,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsSaveSearchHistory,
    reader: (settings) => settings.saveSearchHistory,
    mutator: (settings, value) {
      settings.saveSearchHistory = value as bool;
      if (!value) settings.searchHistory = [];
    },
    sortOrder: 50,
  ),
  SettingDef(
    key: SettingKeys.autoExportPathKey,
    category: SettingsCategory.privacy,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsAutoExportSettings,
    editorKey: MetaEditorKeys.autoExportSettings,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 60,
  ),
];

// Viewer

final List<SettingDef> _viewerDefs = [
  SettingDef(
    key: MetaPageKeys.viewerActions,
    category: SettingsCategory.viewer,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsViewerQuickActionsTile,
    routeName: MetaPageKeys.viewerActions,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 10,
  ),
  SettingDef(
    key: MetaPageKeys.viewerOverlay,
    category: SettingsCategory.viewer,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsViewerOverlayTile,
    routeName: MetaPageKeys.viewerOverlay,
    sortOrder: 20,
  ),
  SettingDef(
    key: MetaPageKeys.viewerSlideshow,
    category: SettingsCategory.viewer,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsViewerSlideshowTile,
    routeName: MetaPageKeys.viewerSlideshow,
    sortOrder: 30,
  ),
  SettingDef(
    key: SettingKeys.viewerGestureSideTapNextKey,
    category: SettingsCategory.viewer,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsViewerGestureSideTapNext,
    reader: (settings) => settings.viewerGestureSideTapNext,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 40,
  ),
  SettingDef(
    key: SettingKeys.viewerUseCutoutKey,
    category: SettingsCategory.viewer,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsViewerUseCutout,
    editorKey: MetaEditorKeys.viewerUseCutout,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 50,
  ),
  SettingDef(
    key: SettingKeys.enableMotionPhotoAutoPlayKey,
    category: SettingsCategory.viewer,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsMotionPhotoAutoPlay,
    reader: (settings) => settings.enableMotionPhotoAutoPlay,
    sortOrder: 60,
  ),
  SettingDef(
    key: SettingKeys.imageBackgroundKey,
    category: SettingsCategory.viewer,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsImageBackground,
    editorKey: MetaEditorKeys.viewerImageBackground,
    sortOrder: 70,
  ),
];

// Video

final List<SettingDef> _videoDefs = [
  SettingDef(
    key: MetaSettingIds.videoShowVideos,
    category: SettingsCategory.video,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsVideoShowVideos,
    editorKey: MetaEditorKeys.videoShowVideos,
    sortOrder: 10,
  ),
  SettingDef(
    key: MetaPageKeys.videoPlayback,
    category: SettingsCategory.video,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsVideoPlaybackTile,
    routeName: MetaPageKeys.videoPlayback,
    sortOrder: 20,
  ),
  SettingDef(
    key: MetaPageKeys.videoControls,
    category: SettingsCategory.video,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsVideoControlsTile,
    routeName: MetaPageKeys.videoControls,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 30,
  ),
  SettingDef(
    key: MetaPageKeys.subtitleTheme,
    category: SettingsCategory.video,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsSubtitleThemeTile,
    routeName: MetaPageKeys.subtitleTheme,
    sortOrder: 40,
  ),
  SettingDef(
    key: SettingKeys.videoThumbnailMethodsKey,
    category: SettingsCategory.video,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsVideoThumbnailMethods,
    editorKey: MetaEditorKeys.videoThumbnailMethods,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 50,
  ),
];

// Thumbnails

final List<SettingDef> _thumbnailsDefs = [
  SettingDef(
    key: MetaPageKeys.collectionActions,
    category: SettingsCategory.thumbnails,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsCollectionQuickActionsTile,
    routeName: MetaPageKeys.collectionActions,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 10,
  ),
  SettingDef(
    key: MetaPageKeys.thumbnailOverlay,
    category: SettingsCategory.thumbnails,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsThumbnailOverlayTile,
    routeName: MetaPageKeys.thumbnailOverlay,
    sortOrder: 20,
  ),
  SettingDef(
    key: CollectionPagingKeys.placeholderMode,
    category: SettingsCategory.thumbnails,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsCollectionPlaceholderModeTile,
    editorKey: MetaEditorKeys.collectionPlaceholderMode,
    sortOrder: 25,
  ),
  SettingDef(
    key: SettingKeys.collectionBurstPatternsKey,
    category: SettingsCategory.thumbnails,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsCollectionBurstPatternsTile,
    editorKey: MetaEditorKeys.burstPatterns,
    sortOrder: 30,
  ),
];

// Navigation

final List<SettingDef> _navigationDefs = [
  SettingDef(
    key: SettingKeys.homePageKey,
    category: SettingsCategory.navigation,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsHomeTile,
    editorKey: MetaEditorKeys.homePage,
    sortOrder: 10,
  ),
  SettingDef(
    key: SettingKeys.keepScreenOnKey,
    category: SettingsCategory.navigation,
    widgetKind: SettingWidgetKind.enumPick,
    title: (context) => context.l10n.settingsKeepScreenOnTile,
    reader: (settings) => settings.keepScreenOn,
    enumValues: KeepScreenOn.values,
    enumName: (context, value) => (value as KeepScreenOn).getName(context),
    dialogTitle: (context) => context.l10n.settingsKeepScreenOnDialogTitle,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 20,
  ),
  SettingDef(
    key: SettingKeys.mustBackTwiceToExitKey,
    category: SettingsCategory.navigation,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsDoubleBackExit,
    reader: (settings) => settings.mustBackTwiceToExit,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 30,
  ),
  SettingDef(
    key: MetaPageKeys.navigationDrawer,
    category: SettingsCategory.navigation,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsNavigationDrawerTile,
    routeName: MetaPageKeys.navigationDrawer,
    sortOrder: 40,
  ),
  SettingDef(
    key: MetaPageKeys.bottomNavActions,
    category: SettingsCategory.navigation,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsNavigationBottomActionsTile,
    routeName: MetaPageKeys.bottomNavActions,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 50,
  ),
  SettingDef(
    key: MetaPageKeys.confirmationDialog,
    category: SettingsCategory.navigation,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsConfirmationTile,
    routeName: MetaPageKeys.confirmationDialog,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 60,
  ),
];

// Wallpaper

/// The grouped wallpaper and the visible range it is built on.
///
/// These switches live in the wallpaper's AppMeta rather than in the v1 settings
/// store, so they are `custom` editors; the group page keeps its own copies of
/// the same actions as contextual shortcuts, and both read one store.
final List<SettingDef> _wallpaperDefs = [
  SettingDef(
    key: SessionRestorePrefs.enabledKey,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsSessionRestoreEnabled,
    subtitle: (context) => context.l10n.settingsSessionRestoreEnabledSubtitle,
    editorKey: MetaEditorKeys.sessionRestoreEnabled,
    sortOrder: 6,
  ),
  SettingDef(
    key: SessionRestorePrefs.maxAgeMinutesKey,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsSessionRestoreWindow,
    subtitle: (context) => context.l10n.settingsSessionRestoreWindowSubtitle,
    editorKey: MetaEditorKeys.sessionRestoreWindow,
    sortOrder: 7,
  ),
  SettingDef(
    key: MetaPageKeys.visibleRangeGroups,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.visibleRangeGroupsManage,
    subtitle: (context) => context.l10n.visibleRangeGroupsManageHint,
    routeName: MetaPageKeys.visibleRangeGroups,
    sortOrder: 5,
  ),
  SettingDef(
    key: WallpaperGroupStore.keyNavMode,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsWallpaperNavMode,
    subtitle: (context) => context.l10n.settingsWallpaperNavModeSubtitle,
    editorKey: MetaEditorKeys.wallpaperNavMode,
    availabilityKey: DefVisibility.notTv,
    sortOrder: 10,
  ),
  SettingDef(
    key: WallpaperLockStore.keyVisibleRangeLockId,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsWallpaperLockVisibleRange,
    editorKey: MetaEditorKeys.wallpaperLockVisibleRange,
    sortOrder: 15,
  ),
  SettingDef(
    key: WallpaperLockStore.keyGroupSwitchLocked,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsWallpaperLockGroupSwitch,
    editorKey: MetaEditorKeys.wallpaperLockGroupSwitch,
    sortOrder: 16,
  ),
  SettingDef(
    key: WallpaperGroupStore.keyNotificationSurfaces,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.wallpaperNotificationSurfaces,
    subtitle: (context) => context.l10n.wallpaperNotificationSurfacesHint,
    editorKey: MetaEditorKeys.wallpaperNotificationSurfaces,
    sortOrder: 20,
  ),
  SettingDef(
    key: WallpaperGroupStore.keyNotificationActions,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsWallpaperNotificationActions,
    editorKey: MetaEditorKeys.wallpaperNotificationActions,
    sortOrder: 21,
  ),
  SettingDef(
    key: WallpaperGroupStore.keyTransition,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsWallpaperTransition,
    editorKey: MetaEditorKeys.wallpaperTransition,
    sortOrder: 25,
  ),
  SettingDef(
    key: WallpaperGroupStore.keyFrameRetention,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsWallpaperFrameRetention,
    editorKey: MetaEditorKeys.wallpaperFrameRetention,
    sortOrder: 26,
  ),
  SettingDef(
    key: WallpaperGroupStore.keyHistoryLimit,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.wallpaperGroupHistoryLimit,
    editorKey: MetaEditorKeys.wallpaperHistoryLimit,
    sortOrder: 30,
  ),
  SettingDef(
    key: MetaPageKeys.wallpaperHistory,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.wallpaperGroupHistoryTitle,
    routeName: MetaPageKeys.wallpaperHistory,
    sortOrder: 40,
  ),
  SettingDef(
    key: MetaPageKeys.wallpaperViewPad,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsWallpaperViewPad,
    subtitle: (context) => context.l10n.settingsWallpaperViewPadSubtitle,
    routeName: MetaPageKeys.wallpaperViewPad,
    sortOrder: 55,
  ),
  SettingDef(
    key: MetaPageKeys.wallpaperGestures,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.wallpaperGroupGestures,
    routeName: MetaPageKeys.wallpaperGestures,
    sortOrder: 60,
  ),
  SettingDef(
    key: MetaPageKeys.wallpaperAutoSwitch,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsWallpaperAutoSwitch,
    subtitle: (context) => context.l10n.settingsWallpaperAutoSwitchSubtitle,
    routeName: MetaPageKeys.wallpaperAutoSwitch,
    sortOrder: 65,
  ),
  // The Muzei confirmations and the prefetch depth belong to the wallpaper too:
  // they were parked under "Advanced" before this category existed.
  SettingDef(
    key: WallpaperPrefetchSetting.key,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsMuzeiWallpaperPrefetchAhead,
    subtitle: (context) => context.l10n.settingsMuzeiWallpaperPrefetchAheadSubtitle,
    reader: WallpaperPrefetchSetting.read,
    sortOrder: 70,
  ),
  SettingDef(
    key: WallpaperSourceResetSetting.key,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsMuzeiWallpaperSourceResetConfirm,
    subtitle: (context) => context.l10n.settingsMuzeiWallpaperSourceResetConfirmSubtitle,
    reader: WallpaperSourceResetSetting.read,
    sortOrder: 80,
  ),
  SettingDef(
    key: WallpaperSourceDeleteSetting.key,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsMuzeiWallpaperSourceDeleteConfirm,
    subtitle: (context) => context.l10n.settingsMuzeiWallpaperSourceDeleteConfirmSubtitle,
    reader: WallpaperSourceDeleteSetting.read,
    sortOrder: 90,
  ),
  SettingDef(
    key: WallpaperViewerDeleteSetting.key,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.toggle,
    title: (context) => context.l10n.settingsMuzeiWallpaperViewerDeleteConfirm,
    subtitle: (context) => context.l10n.settingsMuzeiWallpaperViewerDeleteConfirmSubtitle,
    reader: WallpaperViewerDeleteSetting.read,
    sortOrder: 100,
  ),
  // The fork's copy-first editor: staging overview, session list and the move-back entry.
  SettingDef(
    key: MetaPageKeys.refraEdit,
    category: SettingsCategory.wallpaper,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.refraEditSettingsTitle,
    subtitle: (context) => context.l10n.refraEditSettingsSubtitle,
    routeName: MetaPageKeys.refraEdit,
    sortOrder: 110,
  ),
];

// Sorting

final List<SettingDef> _triageDefs = [
  SettingDef(
    key: MetaPageKeys.triage,
    category: SettingsCategory.triage,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsTriagePageTitle,
    subtitle: (context) => context.l10n.settingsTriageExplanation,
    routeName: MetaPageKeys.triage,
    sortOrder: 10,
  ),
];

// Batch

final List<SettingDef> _batchDefs = [  SettingDef(
    key: MetaPageKeys.batch,
    category: SettingsCategory.batch,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.settingsBatchPageTitle,
    subtitle: (context) => context.l10n.settingsBatchExplanation,
    routeName: MetaPageKeys.batch,
    sortOrder: 10,
  ),
  SettingDef(
    key: MetaPageKeys.batchShare,
    category: SettingsCategory.batch,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.batchShareSettingsTitle,
    subtitle: (context) => context.l10n.batchShareSettingsSubtitle,
    routeName: MetaPageKeys.batchShare,
    sortOrder: 20,
  ),
];

// Advanced

final List<SettingDef> _advancedDefs = [
  SettingDef(
    key: SettingsEngineGate.key,
    category: SettingsCategory.advanced,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsEngineTile,
    editorKey: MetaEditorKeys.settingsEngine,
    sortOrder: 10,
  ),
  SettingDef(
    key: CollectionPagingKeys.engine,
    category: SettingsCategory.advanced,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsCollectionEngineTile,
    editorKey: MetaEditorKeys.collectionEngine,
    sortOrder: 20,
  ),
  SettingDef(
    key: MediaOpKeys.engine,
    category: SettingsCategory.advanced,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsMediaOpEngineTile,
    editorKey: MetaEditorKeys.mediaOpEngine,
    sortOrder: 25,
  ),
  SettingDef(
    key: CollectionPagingKeys.windowSize,
    category: SettingsCategory.advanced,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsCollectionWindowTile,
    editorKey: MetaEditorKeys.collectionWindowSize,
    sortOrder: 30,
  ),
  SettingDef(
    key: CollectionPagingKeys.prefetchScreens,
    category: SettingsCategory.advanced,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsCollectionPrefetchTile,
    editorKey: MetaEditorKeys.collectionPrefetchScreens,
    sortOrder: 40,
  ),
  SettingDef(
    key: CollectionPagingKeys.largeThreshold,
    category: SettingsCategory.advanced,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsCollectionThresholdTile,
    editorKey: MetaEditorKeys.collectionThreshold,
    sortOrder: 50,
  ),
  SettingDef(
    key: CollectionPagingKeys.askBeforeCatalog,
    category: SettingsCategory.advanced,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsCollectionAskBeforeCatalogTile,
    editorKey: MetaEditorKeys.collectionAskBeforeCatalog,
    sortOrder: 60,
  ),
  SettingDef(
    key: CollectionPagingKeys.browseOnlyBar,
    category: SettingsCategory.advanced,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsCollectionBrowseOnlyBarTile,
    editorKey: MetaEditorKeys.collectionBrowseOnlyBar,
    sortOrder: 65,
  ),
  SettingDef(
    key: CollectionPagingKeys.importExplained,
    category: SettingsCategory.advanced,
    widgetKind: SettingWidgetKind.custom,
    title: (context) => context.l10n.settingsCollectionBackgroundWorkTile,
    editorKey: MetaEditorKeys.collectionBackgroundWork,
    sortOrder: 70,
  ),
  SettingDef(
    key: MetaPageKeys.knownIssues,
    category: SettingsCategory.advanced,
    widgetKind: SettingWidgetKind.subPage,
    title: (context) => context.l10n.aboutKnownIssuesSectionTitle,
    routeName: MetaPageKeys.knownIssues,
    sortOrder: 80,
  ),
];
