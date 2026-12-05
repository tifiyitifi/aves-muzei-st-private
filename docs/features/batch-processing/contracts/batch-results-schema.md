# Batch results schema (v23)

Schema version 17 added the result and profile tables; version 22 adds the run
history; version 23 adds the preset description and serial. The migrations create
tables, indexes and additive columns and rewrite no existing content. A v16
database still upgrades through v17, a v21 database gains only the history table
(`SCH-1` … `SCH-3`), and a v22 database gains the two profile columns (`SCH-4`).

Owner: `lib/features/batch_ops/db/batch_result_tables.dart`,
`batch_run_history_table.dart`
Migration: `migration_v17.dart`, `migration_v22.dart`, `migration_v23.dart`

## `batch_results`

One row per file the feature wrote into either output root (results or share). The path, not a column, tells the two lifecycles apart.

| Column | Type | Null | Default | Meaning |
| --- | --- | --- | --- | --- |
| `id` | TEXT | no | — | `${jobId}-${index}`, primary key |
| `jobId` | TEXT | no | — | the run that produced it |
| `sourceEntryId` | INTEGER | yes | — | Aves entry id at run time; informational, ids churn |
| `sourceUri` | TEXT | no | — | source content URI |
| `sourcePath` | TEXT | no | `''` | source absolute path, empty when unknown |
| `sourceDirectory` | TEXT | no | `''` | where move back would put the file |
| `sourceName` | TEXT | no | — | source file name at run time |
| `resultUri` | TEXT | no | — | current content URI of the result |
| `resultPath` | TEXT | no | `''` | current absolute path |
| `resultFileName` | TEXT | no | — | current file name |
| `resultMimeType` | TEXT | no | `''` | current MIME type |
| `resultSizeBytes` | INTEGER | no | `0` | current size |
| `actionsJson` | TEXT | no | `''` | the action chain that produced it |
| `createdAt` | INTEGER | no | — | epoch milliseconds |
| `status` | TEXT | no | `'pending'` | `pending`, `applied` or `discarded` |
| `sinkId` | TEXT | no | `''` | the output container; empty only on a pre-sink row, which falls back to its path |

Indexes:

- `idx_batch_results_source_uri` — supersede lookup by source.
- `idx_batch_results_status` — pending queries.
- `idx_batch_results_created_at` — newest-first listing.

## `batch_profiles`

One global pool of saved action chains. Every picker lists the whole table; a shortcut binding, not the row, decides which preset it runs.

| Column | Type | Null | Default | Meaning |
| --- | --- | --- | --- | --- |
| `id` | TEXT | no | — | primary key |
| `name` | TEXT | no | — | user name; empty means the localized default |
| `description` | TEXT | no | `''` | free note; empty means "show the creation time" |
| `serial` | INTEGER | no | `0` | user-preset number; seeded rows keep `0` |
| `actionsJson` | TEXT | no | `'[]'` | the chain, including disabled rows |
| `kind` | TEXT | no | `'batch'` | origin: `batch`, `share`, `groupedWallpaper` or `triage` |
| `sinkId` | TEXT | no | `'results'` | the output container the preset runs into |
| `sortOrder` | INTEGER | no | `0` | display order |
| `isActive` | BOOLEAN | no | `0` | legacy: read once to seed a binding |
| `createdAt` | INTEGER | no | — | epoch milliseconds |
| `updatedAt` | INTEGER | no | — | epoch milliseconds |

Index:

- `idx_batch_profiles_kind` — seed/migration lookup by origin only; the global list does not filter on it.

## `batch_sinks`

One named output container. `share` and `wallpaper` deliberately share a folder
and differ only by id, so their cleanup and result scope stay separate.

| Column | Type | Null | Default | Meaning |
| --- | --- | --- | --- | --- |
| `id` | TEXT | no | — | primary key: `results`, `share`, `wallpaper`, `none`, `sink-<microseconds>` |
| `name` | TEXT | no | `''` | user name; empty means the localized seed label |
| `relativePath` | TEXT | no | `''` | MediaStore relative folder; empty for `none` |
| `namePattern` | TEXT | no | `'{name}'` | `{name}` / `{name}_{date}` |
| `retentionDays` | INTEGER | no | `0` | delete older results; `0` is off |
| `capacity` | INTEGER | no | `0` | keep the newest N results; `0` is unlimited |
| `outputTime` | TEXT | no | `'now'` | `now` or `sourceModified` |
| `builtIn` | BOOLEAN | no | `0` | a seed the feature installs itself |
| `createdAt` | INTEGER | no | — | epoch milliseconds |
| `updatedAt` | INTEGER | no | — | epoch milliseconds |

## `batch_run_history`

One ad-hoc normal-run configuration. The label is derived from the time and file
count, so no localized text or user name is stored.

| Column | Type | Null | Default | Meaning |
| --- | --- | --- | --- | --- |
| `id` | TEXT | no | — | primary key, `history-<microseconds>` |
| `actionsJson` | TEXT | no | — | the chain the run started with |
| `target` | TEXT | no | — | legacy target name kept for an older build |
| `sinkId` | TEXT | no | `'results'` | the output container the run used |
| `fileCount` | INTEGER | no | — | selected image count when the run started |
| `createdAt` | INTEGER | no | — | epoch milliseconds |

Index:

- `idx_batch_run_history_created_at` — newest-first listing and prune.

## Migration

`MigrationV17.run` calls `createTable` for the result and profile tables, then
`createNewIndexes`. `MigrationV22.run` adds `batch_run_history` and its index.
`MigrationV23.run` adds `description` and `serial`, then gives every non-seeded
profile a serial in `createdAt, id` order; seeded ids keep `0`. The same
`createNewIndexes` methods run on a fresh database, so an upgrade and a fresh
install cannot drift.

All migrations are forward-only. V23 has a data step only for the new `serial`
column; it rewrites no name, chain or result.

## Semantics

- **The row, not the folder, is the source of truth.** A file in the folder
  without a row is never replaced, moved or deleted by the feature (`I2`).
- `status` is written as `pending` at record time. v1 deletes the row when a
  result is applied or gone; `applied` and `discarded` are rendered but not
  written. See `design.md` §11.
- `resultUri`, `resultPath`, `resultFileName`, `resultMimeType` and
  `resultSizeBytes` describe the file's **current** location. A rename or move
  rewrites them (`REC-8`).
- `sourceUri` and `sourceDirectory` are a snapshot of the run. A later move of
  the source does not update them.
- `actionsJson` is the same JSON a profile stores, so a result is explainable
  after the sheet is gone.
- `kind` is the seed origin, not a partition. The normal copy & share shortcut,
  the grouped wallpaper pad and the batch sheet all read one list; each owns an
  id in `appMeta` (`batch.boundPreset.<role>`). The same row can serve several
  roles; the three seeds are distinct rows (`PRF-13`, `PRF-14`, `C9`).
- A result is recorded for both roots. `isShareCopyResult` derives the lifecycle
  from `resultPath`; supersede only considers rows under the same root (`REC-12`,
  `REC-14`).
- A run-history row is written when an ad-hoc normal batch starts; a saved preset
  and a share run are skipped (`HIS-1`). `fileCount` is the selected count, not
  the finished count. The store prunes beyond the configured limit (`HIS-2`).
- `serial` is the user-preset sequence, not a row id. Seeded rows keep `0`; a
  later user preset takes the next monotonic number or the lowest gap, according
  to `batch.presetSerialReuseGaps` (`PRF-23`). Renaming a preset does not change
  its serial.
- `description` is a free note. Empty means the view formats `createdAt`; the
  default is never stored, so it follows the locale (`PRF-22`).
