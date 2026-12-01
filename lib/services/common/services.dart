import 'package:aves/model/availability.dart';
import 'package:aves/features/album_contents_transfer/services/album_directory_rename_service.dart';
import 'package:aves/features/drift_db/app_database_provider.dart';
import 'package:aves/features/drift_db/drift_local_media_db.dart';
import 'package:aves/features/meta_settings/store/settings_store_router.dart';
import 'package:aves/features/visible_range/services/range_shortcut_service.dart';
import 'package:aves/model/db/db.dart';
import 'package:aves/services/app_profile_service.dart';
import 'package:aves/services/app_service.dart';
import 'package:aves/services/device_service.dart';
import 'package:aves/services/geocoding_service.dart';
import 'package:aves/services/media/embedded_data_service.dart';
import 'package:aves/services/media/media_edit_service.dart';
import 'package:aves/services/media/media_fetch_service.dart';
import 'package:aves/services/media/media_session_service.dart';
import 'package:aves/services/media/media_store_service.dart';
import 'package:aves/services/metadata/metadata_edit_service.dart';
import 'package:aves/services/metadata/metadata_fetch_service.dart';
import 'package:aves/services/security_service.dart';
import 'package:aves/services/storage_permission_service.dart';
import 'package:aves/services/storage_service.dart';
import 'package:aves/services/window_service.dart';
import 'package:aves_model/aves_model.dart';
import 'package:aves_report/aves_report.dart';
import 'package:aves_report_platform/aves_report_platform.dart';
import 'package:aves_services/aves_services.dart';
import 'package:aves_services_platform/aves_services_platform.dart';
import 'package:aves_video/aves_video.dart';
import 'package:aves_video_mpv/aves_video_mpv.dart';
import 'package:get_it/get_it.dart';
import 'package:path/path.dart' as p;

final getIt = GetIt.instance;

// fixed implementation is easier for test driver setup
//
// The router delegates to the v1 (`SharedPreferences`) or v2 (metadata) store
// selected by the shared engine gate; callers keep reading `settings.*`.
final SettingsStoreRouter settingsStoreRouter = SettingsStoreRouter();
final SettingsStore settingsStore = settingsStoreRouter;

final p.Context pContext = getIt<p.Context>();
final AvesAvailability availability = getIt<AvesAvailability>();
final LocalMediaDb localMediaDb = getIt<LocalMediaDb>();
final AvesAudioControllerFactory audioControllerFactory = getIt<AvesAudioControllerFactory>();
final AvesVideoControllerFactory videoControllerFactory = getIt<AvesVideoControllerFactory>();
final AvesVideoMetadataFetcher videoMetadataFetcher = getIt<AvesVideoMetadataFetcher>();
final AvesVideoThumbnailFetcher videoThumbnailFetcher = getIt<AvesVideoThumbnailFetcher>();

final AppService appService = getIt<AppService>();
final AppProfileService appProfileService = getIt<AppProfileService>();
final DeviceService deviceService = getIt<DeviceService>();
final EmbeddedDataService embeddedDataService = getIt<EmbeddedDataService>();
final GeocodingService geocodingService = getIt<GeocodingService>();
final MediaEditService mediaEditService = getIt<MediaEditService>();
final MediaFetchService mediaFetchService = getIt<MediaFetchService>();
final MediaSessionService mediaSessionService = getIt<MediaSessionService>();
final MediaStoreService mediaStoreService = getIt<MediaStoreService>();
final MetadataEditService metadataEditService = getIt<MetadataEditService>();
final MetadataFetchService metadataFetchService = getIt<MetadataFetchService>();
final MobileServices mobileServices = getIt<MobileServices>();
final ReportService reportService = getIt<ReportService>();
final SecurityService securityService = getIt<SecurityService>();
final StorageService storageService = getIt<StorageService>();
final StoragePermissionService storagePermissionService = getIt<StoragePermissionService>();
final WindowService windowService = getIt<WindowService>();

void initPlatformServices() {
  getIt.registerLazySingleton<p.Context>(p.Context.new);
  getIt.registerLazySingleton<AvesAvailability>(LiveAvesAvailability.new);
  // Rollback path: register `SqfliteLocalMediaDb.new` here (and re-import
  // `package:aves/model/db/db_sqflite.dart`) to fall back to the legacy engine.
  //
  // The provider owns the single per-isolate Drift connection, shared with the
  // metadata-settings store (v2).
  getIt.registerLazySingleton<AppDatabaseProvider>(AppDatabaseProvider.new);
  getIt.registerLazySingleton<LocalMediaDb>(() => DriftLocalMediaDb(provider: getIt<AppDatabaseProvider>()));
  getIt.registerLazySingleton<AvesAudioControllerFactory>(MpvAudioControllerFactory.new);
  getIt.registerLazySingleton<AvesVideoControllerFactory>(MpvVideoControllerFactory.new);
  getIt.registerLazySingleton<AvesVideoMetadataFetcher>(MpvVideoMetadataFetcher.new);
  getIt.registerLazySingleton<AvesVideoThumbnailFetcher>(MpvVideoThumbnailFetcher.new);

  getIt.registerLazySingleton<AppService>(PlatformAppService.new);
  getIt.registerLazySingleton<AppProfileService>(PlatformAppProfileService.new);
  getIt.registerLazySingleton<DeviceService>(PlatformDeviceService.new);
  getIt.registerLazySingleton<EmbeddedDataService>(PlatformEmbeddedDataService.new);
  getIt.registerLazySingleton<GeocodingService>(PlatformGeocodingService.new);
  getIt.registerLazySingleton<MediaEditService>(PlatformMediaEditService.new);
  getIt.registerLazySingleton<MediaFetchService>(PlatformMediaFetchService.new);
  getIt.registerLazySingleton<MediaSessionService>(PlatformMediaSessionService.new);
  getIt.registerLazySingleton<MediaStoreService>(PlatformMediaStoreService.new);
  getIt.registerLazySingleton<MetadataEditService>(PlatformMetadataEditService.new);
  getIt.registerLazySingleton<MetadataFetchService>(PlatformMetadataFetchService.new);
  getIt.registerLazySingleton<MobileServices>(PlatformMobileServices.new);
  getIt.registerLazySingleton<ReportService>(PlatformReportService.new);
  getIt.registerLazySingleton<SecurityService>(PlatformSecurityService.new);
  getIt.registerLazySingleton<StorageService>(PlatformStorageService.new);
  getIt.registerLazySingleton<StoragePermissionService>(PlatformStoragePermissionService.new);
  getIt.registerLazySingleton<WindowService>(PlatformWindowService.new);
  // fork slice: whole-directory rename for albums the platform can move
  getIt.registerLazySingleton<AlbumDirectoryRenameService>(PlatformAlbumDirectoryRenameService.new);
  // fork slice: home-screen shortcuts that open a visible range
  getIt.registerLazySingleton<RangeShortcutService>(PlatformRangeShortcutService.new);
}
