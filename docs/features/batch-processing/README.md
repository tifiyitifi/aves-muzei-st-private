# Batch processing

Runs an ordered chain of image tools on a copy of each selected photo, records
every result, and offers to replace the original or move the result back.
Copy & share runs the same chain into a separate, temporary folder; both output
roots are recorded and either can be applied back.

Status: **in progress**. The engine (`0bd4476aa`), the results workflow
(`3c827fe54`) and copy & share are on `avest-dev`; nothing is released yet.

## Scope

In scope:

- one run over a collection or viewer selection, with a configurable tool chain;
- batch processing as a browsing entry too: with no selection it opens the
  editor to prepare a chain, and only a selection makes it run;
- one records page over every sink (batch results, share copies, wallpaper
  copies and custom sinks), filtered by sink and reachable from the editor, the
  share settings, the grouped wallpaper settings and the wallpaper copy bar;
- per-item isolation, partial completion and cancellation;
- a durable result record, and three decisions on a result: replace the
  original, move it back to the source folder, or leave it pending;
- one global preset pool reusable by any entry point, with per-entry bindings;
  built-in starter presets still fill the sheet without being stored;
- a long-press reorder of the action chain with a remembered default order;
- a filename band at any edge: added with a horizontal label at the top/bottom or
  a rotated label on the left/right, and removed per image on any selected edge;
- a copy-name action that puts the finished source names on the clipboard once
  per run, with an optional extension and a blank line between names by default,
  without writing a file (a copy-name-only run produces no result), and built-in
  presets that combine it with fresh dates or the filename band;
- a completion page that stays after a successful run until the user opts into
  auto-closing it, and that always stays when the run has a failed or skipped
  photo, listing each file with its reason;
- the same switch on the settings page for reversing auto-close;
- an ad-hoc normal-run history, labelled by time and file count, kept to a
  configurable limit (default 100); saved presets and share runs stay out of it;
- suggested preset names (`serial`) and a separate description (default: the
  creation time), while editing a seed keeps its localized label;
- one preset editor over the whole pool: switch rows, add a row, save in place,
  save as new, delete, and bind the selected row explicitly;
- saved presets are edited in place: the editor, the batch sheet and the share
  panel overwrite the same row instead of forcing a copy;
- a per-entry save policy (`never` / `new only` / `always`) so a save can also
  select the row for the entry point that opened the editor;
- a results folder that behaves like an app album, reachable from the results
  page and the settings page, with a "show in album" action in the viewer;
- copy & share: the same chain into a temporary share folder, with retention;
  its copies are recorded and the same results page can apply them back;
- named output sinks: a folder, a name pattern, a retention window, a capacity
  and an output time, with `share` / `wallpaper` as separate 7-day / 500-file
  identities over one album;
- cleanup by age OR capacity, oldest first, only the sink's direct children, and
  only files whose recorded size/time still match: a moved or replaced file
  keeps its row as history instead of being deleted;
- a cleanup-tag condition in the search assist, snapshotting a sink's entries;
- an empty chain with a non-`none` sink as the copy, and the source-time action
  for a run that must not copy;
- the three tool-owned albums (batch results, copy & share output and the
  copy-first edit staging tree) pinned by default on a fresh install, through
  the album page's existing pin list.

Out of scope for v1:

- RAW development, markup, cut-out and video pixel work;
- undo/redo history for an applied result;
- automatic sharing, and any network step;
- a retention policy for batch results (only copy & share gets one);
- a separate results list for share output (the rows share the results page, and
  each output album's banner scopes to its own folder).

## Version facts

| Fact | Value |
| --- | --- |
| Database schema | 26 (`batch_results`, `batch_profiles`, `batch_run_history`, `batch_sinks`) |
| Stream channel | `deckers.thibault/aves/batch_stream` |
| Method channel | `deckers.thibault/aves/batch` |
| Results folder | `Pictures/aves_batch_results` |
| Share folder | `Pictures/aves_copied_to_share` |
| Edit staging folder | `Pictures/aves_refra_edit` |
| Default pinned albums | fresh install: results, share and edit staging; a stored pin list replaces them |
| Share retention | the `share` and `wallpaper` sinks each keep 7 days and 500 files; both live in `Pictures/aves_copied_to_share` |
| Output sinks | `results` (record only), `share`, `wallpaper`, `none`; a user sink points at an album |
| Output time | sink policy `now` (default) or `sourceModified`; `{date}` follows it |
| Source-time action | `refreshSourceTime` (`file.timeSource`), metadata stage, writes no result |
| Legacy refresh time | `refreshTime` (`file.time`) stays parseable but is not offered |
| Supersede suffix | `-to-remove` |
| Name pattern, replace previous | `{name}` |
| Name pattern, keep versions | `{name}_{date}` |
| Name pattern, copy & share | `{name}_{date}` |
| Clipboard tool | `copyName` Dart `clipboard` stage, one write per run after the whole chain, source names only, no file, one blank line between names by default |
| Completion page | kept after a successful run; `batch.doneAutoClose` default off; a run with issues always keeps its report |
| Run history | ad-hoc normal batch only; default 100, `batch.runHistoryLimit` 0–1000 |
| Preset name suggestion | `Preset {serial}`; the description defaults to the creation time |
| Preset serials | monotonic by default; `batch.presetSerialReuseGaps` can fill deleted numbers |
| Preset save binding | per entry; `batch`/`share` default to `newOnly`, `groupedWallpaper` to `always`, `never` is available |
| Name-copying presets | fresh dates + file names; filename band + file names |
| Entry points | collection action (selection, or browsing to prepare presets), viewer action, Settings › Batch, grouped wallpaper view pad |
| Settings page | `/settings/batch` |
| Results page | `/settings/batch/results`, one filter chip per sink |
| Share settings page | `/settings/batch/share` |
| Run targets | a preset stores its `sinkId`; the sheet can switch it for one run |
| Presets | one global pool; per-entry bindings (`batch`, `share`, `groupedWallpaper`) |
| Seeded presets | `default` (Default), `default-share` (Share copy), `default-groupedWallpaper` (Wallpaper copy), `triage-1..3` (`sample move 1..3`) |
| Action order | global default in `batch.actionOrder`; a preset keeps its own order |
| Normal share default | confirm panel with tappable rows; the panel's checkbox silences later runs |
| Grouped wallpaper default | silent, its bound preset |

## Reading order

1. `spec.md` — what the feature must do, as acceptance criteria.
2. `rules.md` — the case register; every row names the test that holds it.
3. `recurrences.md` — the complaints that return and the couplings behind them.
4. `design.md` — the pipeline, the data model and the invariants.
5. `decisions/` — why the judgement calls went the way they did.
6. `testing.md` — the gates a change has to pass.
7. `tasks.md` — what is still open.

Before changing behaviour, read `rules.md` and `recurrences.md` first: they say
which case the change is about and which coupling it can break. `design.md` then
says where the change belongs.

## Code map

| Layer | Path |
| --- | --- |
| Dart models | `lib/features/batch_ops/model/` (including `batch_issue.dart`) |
| Dart stores | `lib/features/batch_ops/db/` |
| Dart services | `lib/features/batch_ops/services/` |
| Dart views | `lib/features/batch_ops/view/` (including `batch_issue_text.dart`) |
| Native engine | `android/app/src/main/kotlin/deckers/thibault/aves/features/batch/` |
| Schema | `lib/features/drift_db/migration/migration_v17.dart`, `migration_v22.dart`, `migration_v26.dart` |
| Tests | `test/features/batch_ops/` (including `batch_names_test.dart`), `test/features/drift_db/migration_v17_test.dart`, `migration_v22_test.dart`, `test/utils/android_file_utils_test.dart`, `android/app/src/test/kotlin/deckers/thibault/aves/features/batch/` (including `BatchNamesTest` for the footer/output name rule) |
| L10n keys | `lib/l10n/app_en.arb` (`batch*`, `batchShare*`, `settingsBatch*`, `aboutKnownIssues5..7`) |

The feature is a self-contained slice: upstream trees only gain the action
entries (`lib/view/src/actions/`, `lib/widgets/collection/`, `lib/widgets/viewer/`),
the settings category and pages, one grid insertion and the album-type branches.

## Privacy note

Every path in this directory is a stand-in. A verification note describes the
kind of photo, never the file. See `docs/README.md`.

