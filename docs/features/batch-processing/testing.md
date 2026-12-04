# Batch processing — testing

A behaviour change is not finished until the gates agree. They answer different
questions and none replaces another.

| Gate | Question | Cost |
| --- | --- | --- |
| `analyze` | does the code type-check under the repo's lints | seconds |
| `test` | does every named rule still hold | minutes |
| `compileCustomDebugKotlin` | does the Android side still build | minutes |
| `testCustomDebugUnitTest` | do the native band/tool decisions still hold | minutes |
| Rule register check | does every `F:` token still resolve | seconds |
| Device checklist | does it work where the files really are | one run |
| Privacy gate | does the change leak a local path | seconds |

## 1. Analysis

```sh
./flutterw analyze
```

On Windows the wrapper is `./flutterw` from a bash-like shell; the pinned SDK can
also be called directly as `.flutter/bin/flutter.bat analyze`.

## 2. Host tests

```sh
./flutterw test
```

The batch feature and its schema migration:

```sh
./flutterw test test/features/batch_ops
./flutterw test test/features/drift_db/migration_v17_test.dart
./flutterw test test/features/drift_db/migration_v22_test.dart
./flutterw test test/features/drift_db/migration_v23_test.dart
```

Which file holds which rule family:

| File | Rule families |
| --- | --- |
| `test/features/batch_ops/batch_action_test.dart` | `RUN-1`, `RUN-3`, `RUN-7`, `RUN-8`, `RUN-13`, `RUN-20`, `RUN-24`, `RUN-25`, `RUN-27`, `PRF-6`, `PRF-7` |
| `test/features/batch_ops/batch_names_test.dart` | `RUN-20`, `RUN-27` |
| `test/features/batch_ops/batch_presets_test.dart` | `PRF-8`, `PRF-9`, `PRF-19` |
| `test/features/batch_ops/batch_paths_test.dart` | `CLS-1` … `CLS-4`, `SHR-1` … `SHR-5` |
| `test/features/batch_ops/batch_view_scope_test.dart` | `CLS-5` |
| `test/features/batch_ops/batch_run_controller_test.dart` | `RUN-2`, `RUN-17`, `RUN-20`, `RUN-22`, `RUN-27`, `REC-1`, `REC-2`, `REC-6` |
| `test/features/batch_ops/batch_result_store_test.dart` | `REC-7` … `REC-9`, `REP-4`, `PRF-1` … `PRF-4`, `PRF-21` … `PRF-23`, `ACT-6`, `SHR-17` |
| `test/features/batch_ops/batch_results_service_test.dart` | `REC-3` … `REC-5`, `REP-1`, `REP-2`, `REP-3`, `APP-1`, `APP-2`, `APP-4`, `APP-5`, `HOU-1` … `HOU-3`, `SHR-6` |
| `test/features/batch_ops/batch_settings_test.dart` | `SHR-15`, `SHR-16`, `SHR-18`, `UI-10`, `HIS-2`, `PRF-23`, `PRF-30`, `PRF-31` |
| `test/features/batch_ops/batch_run_history_store_test.dart` | `HIS-1`, `HIS-2`, `HIS-5` |
| `test/features/batch_ops/view/batch_preset_editor_test.dart` | `PRF-20` … `PRF-22`, `PRF-24` … `PRF-29`, `PRF-32` … `PRF-35` |
| `test/features/batch_ops/view/batch_settings_page_test.dart` | `PRF-31` |
| `test/features/batch_ops/batch_share_service_test.dart` | `SHR-9` … `SHR-14` |
| `test/features/batch_ops/view/batch_results_view_test.dart` | `UI-1`, `UI-2`, `UI-5`, `UI-7` |
| `test/features/batch_ops/view/batch_run_sheet_test.dart` | `PRF-5`, `PRF-8`, `PRF-21`, `HIS-3`, `HIS-4` |
| `test/features/batch_ops/view/batch_progress_dialog_test.dart` | `RUN-18`, `RUN-22`, `RUN-23`, `UI-10` |
| `test/features/batch_ops/view/batch_action_editor_test.dart` | `RUN-24`, `RUN-26` |
| `test/features/batch_ops/view/batch_share_intro_dialog_test.dart` | `SHR-20` |
| `test/features/batch_ops/view/batch_share_done_snack_bar_test.dart` | `SHR-19`, `SHR-27` |
| `test/features/batch_ops/view/batch_share_settings_page_test.dart` | `SHR-15`, `SHR-16`, `SHR-17`, `PRF-22` |
| `test/features/batch_ops/view/batch_share_confirm_sheet_test.dart` | `SHR-25`, `SHR-26` |
| `test/widgets/common/grid/selector_test.dart` | `UI-13` |
| `test/features/drift_db/migration_v17_test.dart` | `SCH-1`, `SCH-2` |
| `test/features/drift_db/migration_v22_test.dart` | `SCH-3` |
| `test/features/drift_db/migration_v23_test.dart` | `SCH-4` |
| `test/utils/android_file_utils_test.dart` | `SHR-7` |
| `android/app/src/test/kotlin/.../features/batch/FooterBandDetectorTest.kt` | `RUN-14`, `RUN-15`, `RUN-21`, `RUN-26` |
| `android/app/src/test/kotlin/.../features/batch/BatchNamesTest.kt` | `RUN-13`, `REC-10` |

Database tests need a full native sqlite3 on a Windows host; see `AGENTS.md`
(`AVES_SQLITE3_DLL`). The Microsoft `winsqlite3.dll` is not a substitute.

Database-backed **widget** tests keep every database call inside the test body:
the in-memory connection is constructed in `setUp` but first opened in the body.
A write issued from the widget tester's fake-async zone after the connection was
opened in `setUp` never completes, so the page would spin forever. That is also
why those files do not close the connection.

## 3. Android build

```sh
cd android
./gradlew :app:compileCustomDebugKotlin "-Ptarget=lib/main_custom.dart"
```

JDK 21 is required. The target property matters: without it Gradle looks for
`lib/main.dart`, which this app does not have.

The native decisions (footer detection, band geometry) have JVM unit tests:

```sh
cd android
./gradlew :app:testCustomDebugUnitTest --tests "deckers.thibault.aves.features.batch.*" "-Ptarget=lib/main_custom.dart"
```

## 4. Rule register check

```sh
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check-batch-rules.ps1
```

It parses `rules.md`, resolves every `F:` token against `test/**` (a `test('name'`
or `testWidgets('name'` declaration both count), checks that every `decisions/`
link exists, and fails when a file under `lib/features/batch_ops/view/` imports
`package:flutter/material.dart` instead of the app's `package:material_ui`
(`recurrences.md` C13). Exit code 1 means a row claims coverage it does not
have, a link points nowhere, or a view left the app's Material library. It is not
part of `flutter test` because a doc edit should not need the test runner.

A row with only `-:<reason>` or `M` is allowed; it is unfalsified, and the reason
says why. Prefer adding the fixture to widening the reason.

## 5. Device checklist

Run these on a device with real storage. Describe what you did by kind, never by
file name.

1. Select a few photos in the collection, choose Batch process, enable a filter
   and a resize, run. Expect per-item progress and a snackbar offering VIEW.
   (`RUN-1`, `RUN-3`)
2. Open the results album. It is grouped under Apps, and the banner shows the
   pending count. (`CLS-1`, `CLS-6`)
3. Replace one result. Expect one write-access prompt for the selection, then
   the original updated and the row gone. (`APP-1`, `APP-4`)
4. Run again on the same photo in replace-previous mode. Expect one result with
   the plain name, no ` (1)` copy. (`REP-1`)
5. Switch to keep versions and run twice. Expect two dated results. (`REP-3`)
6. Move one result back. Expect it in the source album; a same-named file is
   renamed, not overwritten. (`APP-5`)
7. Delete a result from the album, then reopen the results page. Expect the row
   gone. (`HOU-1`)
8. Cancel a run after a few items. Expect the finished results kept and the rest
   reported as cancelled. (`RUN-4`)
9. Force one item to fail (for example a corrupt source) and run a selection
   with good items around it. Expect the good ones to finish. (`RUN-5`)
10. Select photos and choose Copy & share. On the first run the explainer names
    the temporary folder and offers Settings; Continue opens the sheet. (`SHR-20`)
11. Run it. Expect the copies in the share album under Apps, the batch results
    table empty, and a snackbar whose VIEW opens the share album. (`SHR-6`,
    `SHR-7`, `SHR-19`)
12. Save a share profile in the share sheet. It is not listed in the batch
    settings page, and a batch profile is not listed in the share page.
    (`SHR-17`)
13. Set retention to one day. A copy older than a day is removed when the share
    settings page opens or the next share run starts; a fresh copy and a batch
    result stay. (`SHR-9` … `SHR-13`)
14. Dismiss the explainer, then start copy & share again (also after resetting
    the preferences): it does not return. (`SHR-18`)
15. Cancel a share run after a few items. Expect the finished copies kept.
    (`RUN-4`)
16. With a dark theme, open the run sheet, an action editor and the progress
    dialog: they follow the app theme, and the snackbar after a run shows.
    (`UI-4`)
17. Pick each built-in preset: the sheet shows exactly its rows, and picking a
    second preset clears the first. (`PRF-8`, `PRF-9`)
18. Add the filename band at top, bottom, left and right: the band appears on the
    chosen edge; a side band rotates the label, counterclockwise on the left and
    clockwise on the right by default; the label shrinks to fit the edge. Check a
    custom text and an automatic name, with and without the extension. (`RUN-13`,
    `RUN-24`)
19. Run the removal tool on a mixed album (some photos with a band, some
    without, any edge). Expect the bands cropped, and the untouched photos
    reported as skipped rather than as failures. Include a photo whose outer
    padding was already cropped: its text flush with the edge is still removed.
    (`RUN-14` … `RUN-17`, `RUN-26`)
20. Run "Copy with fresh dates" on an old photo, then open a wallpaper or chat
    picker: the copy is on its first page, and its capture date is unchanged.
    (`RUN-16`)
21. From the results page, use Open results album; from a photo opened by tapping
    a result, use Show in album. Both land on the folder with the photo
    highlighted. (`UI-5`, `UI-6`)
22. Choose Not now on the waiting card, then Review: the decisions come back and
    the rows are still pending. (`UI-7`)
23. Open the run sheet: the target selector shows Batch results and Share copy
    with their folders; the share target shows the retention, the results target
    does not. (`TGT-1`, `TGT-2`)
24. Normal Share copy: the confirmation panel shows the bound share preset
    (name and description), the chain, folder and cleanup. Tap each row: Preset
    opens the preset editor, Actions opens the run sheet, Target/Cleanup open the
    share settings page. Tick "Don't show this again" and Run: the next action
    runs silently; turn the Batch settings switch off and the panel returns.
    (`SHR-21`, `SHR-25`, `SHR-26`, `UI-8`)
25. Open the run sheet's preset list: it shows the whole pool, with the seeded
    rows named Default, Share copy, Wallpaper copy and `sample move 1..3`, each
    with its description. Save a new preset from the share settings page, then
    reopen the run sheet and the grouped settings: the new preset is offered in
    both. (`PRF-13`, `PRF-15`, `PRF-16`, `PRF-22`)
26. Bind the share shortcut to one preset and the grouped pad to another; edit
    one and confirm the other still runs its own chain. Bind the same row to
    both and edit it: both follow. (`PRF-14`, `PRF-17`)
27. Run Share copy on a photo, then open Batch results: the copy has a thumbnail
    and offers Replace / Move back. From the share album's banner it offers only
    Move back, never Replace. (`REC-12`, `REC-13`, `UI-9`, `UI-12`)
28. Long-press an action row in the run sheet and move it; run and confirm the
    native chain follows the new order. Reopen the sheet: the order is kept.
    Repeat in the preset editor. (`RUN-19`)
29. Let a clean run finish: the completion page stays with its summary. Check
    "Auto-close the progress dialog when done", close it, run a clean chain
    again: the dialog closes itself this time. Run a mixed batch with a skipped
    or failed photo: the page stays open and lists each file with its reason,
    even with auto-close on. Cancel mid-run still closes it. (`RUN-22`,
    `RUN-23`, `UI-10`)
30. Enable Copy file names: the clipboard holds one source name per line with a
    blank line between names after a multi-select run, without an extension; turn
    the separator switch off and run again: the names are packed one per line.
    Turn the extension switch on and run again: the extension is kept. Cancel
    after one item: the finished names are still copied. Select only Copy file
    names and run: the results/share folder gains no file, the results page stays
    empty, and the snackbar reports the copied names instead of ready results.
    (`RUN-20`, `RUN-27`)
31. Start a normal batch from a temporary chain and cancel it. Open the run
    sheet's history: the configuration is there, labelled with the time and the
    selected count; tap it and the same chain and target return. (`HIS-1`,
    `HIS-3`, `HIS-4`)
32. Run from an untouched saved preset and from Share copy: neither adds a
    history row. (`HIS-1`)
33. Set the history limit to 2 and record three runs: only the newest two remain.
    Set it to 0: new runs are no longer recorded, and the existing rows stay.
    Clear the list from the settings page: it is empty. (`HIS-2`, `HIS-5`,
    `UI-11`)
34. Open New preset: the name field already holds `Preset {serial}` and the
    description holds the creation time. Save without editing them: the row keeps
    a short name and shows the creation time as its subtitle. Edit a seeded
    default preset and save without touching the name: the list still shows
    Default, not a frozen translated label. (`PRF-20`, `PRF-22`)
35. Bind a share preset, open Share copy's confirmation panel and choose Actions:
    enable a tool, then use Update preset. Reopen the panel: the new chain is
    there, while the name, description, serial and kind are unchanged. (`PRF-21`)
36. Open the share settings page and tap the pencil of the bound share preset:
    change its chain and save. The share panel now shows the changed chain; no
    duplicate row appears. (`PRF-21`)
37. In Batch settings, turn "Reuse deleted preset numbers" off, create presets
    until one is numbered N, delete it, and create another: the new preset gets
    N+1. Turn the switch on, delete a middle preset and create another: the new
    preset fills the lowest free number. (`PRF-23`)
38. Open Batch settings › Presets. The three save rows read New preset only, New
    preset only and Always. Set Grouped wallpaper to Never, open the grouped
    wallpaper preset row, select another preset and save: the pad keeps its old
    preset. Use `Use this preset`: it switches. Set the row back to Always and
    repeat: saving switches. (`PRF-29` … `PRF-32`)
39. Open the grouped wallpaper preset row: the pool editor opens directly on the
    bound preset. Switch rows, add a preset, save, and delete one: the editor
    stays open and the pool updates. Edit the name without saving and switch:
    the Save / Discard / Cancel guard appears; Cancel keeps the edit. (`PRF-24`
    … `PRF-28`, `PRF-33`)
40. Open the sorting wheel, add a preset from a slot and save: the editor stays
    open until Back, then the new row fills that slot. (`PRF-26`)
38. Open the sorting wheel: the three seed buttons read `sample move 1/2/3`, and
    moving a photo puts it under `Pictures/aves_batch_results/sample move N`.
    Old `.../1` folders are untouched. (`ACT-6`)
39. Upgrade from an older build: existing user presets get a description (their
    creation time) and a serial in creation order; seeded rows stay unnumbered.
    (`SCH-4`)
40. Open the results album with at least two pending results so the waiting card
    is expanded. Long-press the first tile under the card: the tile under the
    finger is the one highlighted. Scroll to the end of a month section and
    long-press its last row: that row is highlighted. Collapse the card with Not
    now and repeat; then enter selection mode and tap a tile: the same tile
    toggles. (`UI-13`)

## 6. Privacy gate

```sh
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check-local-paths.ps1 -All
```

Run it after editing docs, and before any commit that touches them. It is also
wired into `.githooks/pre-commit`, `commit-msg` and `pre-push`, but a hook can be
skipped and does not audit the whole tree.

## 7. Commit discipline

- One intent per commit. A behaviour change and its rule row travel together.
- A change states the `FR` it serves and the `R`/`C` it touches in the commit
  message or the PR note.
- A changed judgement adds a `decisions/` record; a fixed defect adds or updates
  a `rules.md` row and, when the mechanism is new, an `R` row.
- A superseded rule keeps its text and gains `superseded by <ID>`.
- Never commit a real local path, photo title or album name.
