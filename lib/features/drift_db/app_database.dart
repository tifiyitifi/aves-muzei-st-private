import 'package:aves/features/batch_ops/db/batch_result_tables.dart';
import 'package:aves/features/batch_ops/db/batch_run_history_table.dart';
import 'package:aves/features/batch_ops/db/batch_sink_table.dart';
import 'package:aves/features/drift_db/addresses/address_table.dart';
import 'package:aves/features/drift_db/app_meta/app_meta_table.dart';
import 'package:aves/features/drift_db/catalog/catalog_tables.dart';
import 'package:aves/features/drift_db/covers/cover_table.dart';
import 'package:aves/features/drift_db/debug/debug_table.dart';
import 'package:aves/features/drift_db/dynamic_albums/dynamic_album_table.dart';
import 'package:aves/features/drift_db/entries/entry_table.dart';
import 'package:aves/features/drift_db/favourites/favourite_table.dart';
import 'package:aves/features/drift_db/migration/migration_v2.dart';
import 'package:aves/features/drift_db/migration/migration_v3.dart';
import 'package:aves/features/drift_db/migration/migration_v4.dart';
import 'package:aves/features/drift_db/migration/migration_v5.dart';
import 'package:aves/features/drift_db/migration/migration_v6.dart';
import 'package:aves/features/drift_db/migration/migration_v7.dart';
import 'package:aves/features/drift_db/migration/migration_v8.dart';
import 'package:aves/features/drift_db/migration/migration_v10.dart';
import 'package:aves/features/drift_db/migration/migration_v11.dart';
import 'package:aves/features/drift_db/migration/migration_v12.dart';
import 'package:aves/features/drift_db/migration/migration_v13.dart';
import 'package:aves/features/drift_db/migration/migration_v14.dart';
import 'package:aves/features/drift_db/migration/migration_v15.dart';
import 'package:aves/features/drift_db/migration/migration_v16.dart';
import 'package:aves/features/drift_db/migration/migration_v17.dart';
import 'package:aves/features/drift_db/migration/migration_v18.dart';
import 'package:aves/features/drift_db/migration/migration_v19.dart';
import 'package:aves/features/drift_db/migration/migration_v20.dart';
import 'package:aves/features/drift_db/migration/migration_v21.dart';
import 'package:aves/features/drift_db/migration/migration_v22.dart';
import 'package:aves/features/drift_db/migration/migration_v23.dart';
import 'package:aves/features/drift_db/migration/migration_v24.dart';
import 'package:aves/features/drift_db/migration/migration_v25.dart';
import 'package:aves/features/drift_db/migration/migration_v26.dart';
import 'package:aves/features/drift_db/migration/migration_v27.dart';
import 'package:aves/features/drift_db/migration/migration_v9.dart';
import 'package:aves/features/drift_db/trash/trash_table.dart';
import 'package:aves/features/drift_db/vaults/vault_table.dart';
import 'package:aves/features/drift_db/video_playback/video_playback_table.dart';
import 'package:aves/features/grouped_wallpaper/db/grouped_wallpaper_history_table.dart';
import 'package:aves/features/grouped_wallpaper/db/wallpaper_group_table.dart';
import 'package:aves/features/meta_settings/db/settings_values_table.dart';
import 'package:aves/features/refra_edit/db/refra_edit_tables.dart';
import 'package:aves/features/visible_range/db/visible_range_tables.dart';
import 'package:drift/drift.dart';

part 'app_database.g.dart';

/// Fork-owned Drift database for local media metadata.
///
/// Opened on `<getDatabasesPath()>/aves.drift.db`, a fresh file seeded once from
/// the legacy `metadata.db` (see `migration/legacy_import.dart`). The schema
/// starts at version 1; future changes add a `MigrationVN` and bump
/// [schemaVersion] following the same per-version layout used by the reference
/// project (`lib/models/db/migration`).
///
/// This is the only place that aggregates the domain tables: Drift requires a
/// single `@DriftDatabase` for code generation. Each table still lives in its
/// own domain directory.
@DriftDatabase(
  tables: [
    EntriesTable,
    DateTakenTable,
    MetadataTable,
    AddressesTable,
    FavouritesTable,
    CoversTable,
    DynamicAlbumsTable,
    VaultsTable,
    TrashTable,
    VideoPlaybackTable,
    DebugTable,
    AppMetaTable,
    SettingsValuesTable,
    VisibleRangePresetRows,
    VisibleRangeRows,
    VisibleRangeRuleRows,
    VisibleRangeRuleUsageRows,
    VisibleRangeKeyValues,
    WallpaperGroupRows,
    GroupedWallpaperHistoryRows,
    RefraEditSessionRows,
    RefraEditOutputRows,
    BatchResultRows,
    BatchProfileRows,
    BatchRunHistoryRows,
    BatchSinkRows,
  ],
)
class AppDatabase extends _$AppDatabase {
  // Classic constructor form (not the Dart 3.13 `new(...)` sugar): drift_dev's
  // bundled analyzer cannot parse `new` yet, and it must parse this file to
  // generate `app_database.g.dart`.
  // ignore: unnecessary_type_name_in_constructor
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 27;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
          await _createIndexes();
          // The seeds are part of the schema's meaning: a run always has a sink
          // to resolve, even before the settings page is ever opened.
          await MigrationV26.seedSinks(this);
        },
        onUpgrade: (m, from, to) async {
          // Forward-only, per-version migration chain (iris-style).
          if (from < 2) await MigrationV2(this).run(m);
          if (from < 3) await MigrationV3(this).run(m);
          if (from < 4) await MigrationV4(this).run(m);
          if (from < 5) await MigrationV5(this).run(m);
          if (from < 6) await MigrationV6(this).run(m);
          if (from < 7) await MigrationV7(this).run(m);
          if (from < 8) await MigrationV8(this).run(m);
          if (from < 9) await MigrationV9(this).run(m);
          if (from < 10) await MigrationV10(this).run(m);
          if (from < 11) await MigrationV11(this).run(m);
          if (from < 12) await MigrationV12(this).run(m);
          if (from < 13) await MigrationV13(this).run(m);
          if (from < 14) await MigrationV14(this).run(m);
          if (from < 15) await MigrationV15(this).run(m);
          if (from < 16) await MigrationV16(this).run(m);
          if (from < 17) await MigrationV17(this).run(m);
          if (from < 18) await MigrationV18(this).run(m);
          if (from < 19) await MigrationV19(this).run(m);
          if (from < 20) await MigrationV20(this).run(m);
          if (from < 21) await MigrationV21(this).run(m);
          if (from < 22) await MigrationV22(this).run(m);
          if (from < 23) await MigrationV23(this).run(m);
          if (from < 24) await MigrationV24(this).run(m);
          if (from < 25) await MigrationV25(this).run(m);
          if (from < 26) await MigrationV26(this).run(m);
          if (from < 27) await MigrationV27(this).run(m);
        },
        beforeOpen: (details) async {
          // The main isolate and the analysis background isolate each open
          // their own connection to the same file, so enable WAL and a busy
          // timeout to tolerate concurrent readers/writers.
          await customStatement('PRAGMA journal_mode = WAL');
          await customStatement('PRAGMA busy_timeout = 30000');
          await customStatement('PRAGMA foreign_keys = OFF');
        },
      );

  /// Fresh installs must converge on the same index set as upgraded databases.
  ///
  /// Each `MigrationVN` exposes `createNewIndexes()`; call them here as new
  /// versions introduce indexes.
  Future<void> _createIndexes() async {
    await MigrationV3.createNewIndexes(this);
    await MigrationV4.createNewIndexes(this);
    await MigrationV5.createNewIndexes(this);
    await MigrationV7.createNewIndexes(this);
    await MigrationV8.createNewIndexes(this);
    await MigrationV12.createNewIndexes(this);
    await MigrationV13.createNewIndexes(this);
    await MigrationV15.createNewIndexes(this);
    await MigrationV16.createNewIndexes(this);
    await MigrationV17.createNewIndexes(this);
    await MigrationV18.createNewIndexes(this);
    await MigrationV22.createNewIndexes(this);
    await MigrationV26.createNewIndexes(this);
  }
}
