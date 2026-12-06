# Batch processing — design

How the feature works, and the invariants a change must preserve. The behaviour
itself is specified in `spec.md`; the testable cases are in `rules.md`.

## 1. Shape of the slice

```
lib/features/batch_ops/
  model/     batch_action, batch_job, batch_paths, batch_presets, batch_result,
             batch_run_history
  db/        batch_result_store, batch_profile_store, batch_run_history_store,
             batch_result_tables, batch_run_history_table
  services/  batch_service (channel), batch_run_controller, batch_results_service,
             batch_result_recorder, batch_settings, batch_share_service
  view/      run sheet, action editor, progress dialog, results page,
             results banner, settings pages, share flow, share explainer,
             tool catalog, preset catalog, results navigation, run history
```

The Dart side owns selection, configuration, progress and every database write.
The native side owns decoding, adjustment replay, encoding and the MediaStore
writes. Neither side guesses what the other knows: the job carries the source
facts, and `itemDone` carries the facts of the file that was just written.

## 2. Pipeline

```
collection/viewer action
  -> startBatch()                      filters images, loads settings
  -> BatchRunSheet                     ordered, enabled tool chain
  -> BatchRunController.run()          builds BatchJob, subscribes to the stream
  -> batch_stream channel              arguments are the whole job
  -> BatchStreamHandler                parses, launches on the IO scope
  -> BatchExecutor                     one item at a time, cancellation between items
  -> BatchToolRegistry                 tools describe work, they never touch pixels
  -> BatchPipeline                     adjustments/resize/footer/footerTrim/format/refreshTime
  -> RefraBakeRunner                   no-pixel chain: byte copy
                                       otherwise: one decode, trim, replay, composite, one encode
  -> MediaStore insert                 relative path + name pattern + format
  -> copyExifToUri                     only when the pixels were re-encoded
  -> itemDone/itemSkipped event        uri, path, name, size, mimeType, or a skip reason
  -> BatchResultsService.record()      gate on either output root, insert the row
```

Why one decode and one encode: a chain of six tools would otherwise re-encode six
times, losing quality each round and making the run time depend on the chain
length. Tools therefore only fill `BatchPipeline`; the runner performs the work
once.

### File and metadata stage

`BatchActionStage` splits a chain into `process`, `placement`, `metadata`,
`trash` and `clipboard`. `BatchJob.toMap` sends only `process` tools to the native
registry; `process` is also the only stage that writes a file into the run's
output folder (`BatchAction.producesRunOutput`). The controller applies the other
stages through `BatchEntryActionsService`, after `itemDone` for a mixed chain, or
directly when no writing tool is enabled. A plain move therefore never copies the
file into the results folder first, and a copy-name-only run never starts the
native job at all.

`clipboard` is not a per-item stage: the copy-name tool only makes the run
collect source names, and the controller writes them once after the item stages
have settled. It has no file, no destination and no permission prompt.

The per-item order is fixed: process → placement → metadata → trash. Placement
and metadata act on the current file (the produced result when there was a
process tool), while trash always acts on the original source. An output is
undone by deleting it; a move of a source is undone by moving it back.
`BatchAppliedChange` is the shared inverse record.

### Item isolation

`BatchExecutor` checks cancellation before each item and never in the middle of
a write. An exception is caught per item and reported as `itemFailed`. This is
what makes "partial completion" true rather than aspirational.

A conditional tool can also decide an image needs nothing: removing a filename
band answers "no band" for a photo that has none. That is neither a success (it
would
write an unchanged copy) nor a failure (a mixed batch would look broken), so it
is `itemSkipped`, counted separately and never recorded.

### The clipboard is a run-level side effect

`copyName` does not touch pixels and does not write a file: it is a Dart
`clipboard` stage, never sent to the native tool registry. The controller formats
the source name of every item whose whole chain finished (`batch_names.dart`
shares the known-extension rule with the footer label) and writes one list
through the app service once the Dart stage of the whole run has settled, so a
multi-item run leaves one list instead of overwriting the clipboard per item and
an item whose placement or metadata failed contributes nothing. Names are
separated by one blank line by default (`blankLineBetween`); the setting can pack
them one per line. A mixed chain appends the write to the record queue, so it
runs after the failure set is final; a Dart-only run writes after its loop. The
completion page therefore reports the names that really reached the clipboard; a
clipboard failure is logged and never turns a written file into a failed item. A
cancelled run still copies the names of the items it finished.

A chain that writes no result — copy-name, a move, trash or metadata — records
nothing and does not offer the results page: the completion page and the snackbar
report the names or the plain processed count instead.

### The completion page is the run's report

`itemFailed` and `itemSkipped` carry a stable reason code, not display text:
`no-footer-band`, `decode-failed`, `process-failed`, `write-failed`, `error`
from native, and `no-destination`, `move`, `metadata`, `trash`, `bin-disabled`,
`result-unavailable` from the Dart stage. The controller keeps one `BatchIssue`
per affected item, in run order, with the file name and the code. A skipped item
still writes no result row; the report is in memory because the row does not
exist.

The completion page lists each issue with its localized reason. It shows the
failed count even when the item scan ended normally. Auto-close applies only to a
clean run: a run with a failure or a skip keeps the page open. The controller
exposes `chainSettled` after the record queue and the clipboard write are done,
so a late placement or metadata failure is part of the report rather than hidden
by a dialog that closed at `jobDone`.


## 3. Data model

Three tables, schema 23 (see `contracts/batch-results-schema.md`):

- `batch_results` — one row per result file, keyed by `${jobId}-${index}`, from
  either feature-owned output root. `isShareCopyResult` is derived from the path.
- `batch_profiles` — one global preset pool, keyed by id. The `kind` column only
  records which entry point seeded the row; the shortcut bindings live in
  `BatchSettings` (`batch.boundPreset.<role>`), not in the table. `serial` is the
  user-preset number (`0` for seeds) and `description` is a free note. The save
  policy is also a `BatchSettings` value (`batch.presetSaveBinding.<role>`), not a
  column: it belongs to the entry point, not to the reusable row.
- `batch_run_history` — one ad-hoc normal-run configuration, keyed by a
  microsecond id. It stores the chain, target and selected count; the label is
  derived, never stored.

**The table is the source of truth, not the folder.** The folder cannot say
which source a copy came from, so "replace the original" and "move it back"
would be guesses. A file dropped into the folder by another app has no row and
is therefore never touched.

### Output sink and presets

A run writes into a `BatchSink`: `results` records, `share`/`wallpaper` keep 7
days and 500 files in one album, and `none` writes nothing. A preset stores its
`sinkId`; the sheet may switch it for one run. The sink is the container, not a
tool: an empty chain with a writing sink is a copy.

Presets are one global pool; each entry point owns a binding:

| Role | Owner | Bound default | Shortcut |
| --- | --- | --- | --- |
| `batch` | normal batch | `default` ("Default") | Batch process, sink results |
| `share` | normal copy & share | `default-share` ("Share copy") | Share copy action, sink share |
| `groupedWallpaper` | grouped wallpaper settings | `default-groupedWallpaper` ("Wallpaper copy") | view page pad, sink wallpaper |

A new preset saved from any page joins the pool and is selectable everywhere.
The same row may be bound to several roles; the defaults are distinct rows, so
the two shortcuts still do not change each other out of the box. The normal Share
copy action confirms its bound preset unless the silent switch is on; the grouped
pad runs its bound preset silently by default. Both write to the same share
folder and use the same global retention.

A saved row is edited in place. The preset editor, the batch sheet's `Update
preset` action and the share panel's `Edit preset` all write the same id and keep
the row's name, description, serial, kind and creation time; only the chain and
`updatedAt` change in the sheet path. The editor may also change the name and
description, but it preserves the row's `kind` even when opened from a page for a
different entry point. The run sheet tracks the starting preset in
`_baseProfileId` separately from `_selectedProfileId`, so editing a row does not
forget which preset `Update` should overwrite.

The preset editor is a view of the whole pool, not a form for the row it was
opened with. A dropdown lists every saved row, a plus button starts a new one,
and Save writes the selected row and stays on the page. Switching only loads the
target row: it does not change a binding. The explicit `Use this preset` action
binds the selected row to the entry point regardless of the save policy, which is
the escape hatch for a role configured to never bind on save.

Saving can bind the row, controlled per role by
`batch.presetSaveBinding.<role>`:

| Value | Effect | Default |
| --- | --- | --- |
| `never` | Saving never changes the binding | — |
| `newOnly` | A newly created row is bound; editing an existing one is not | `batch`, `share`, `triage` |
| `always` | Any save binds the row | `groupedWallpaper` |

The grouped wallpaper settings row opens the editor directly and has no separate
picker, which is why its default is `always`. Batch and share keep their radio
lists, so their default preserves the previous "new binds, edit does not"
behaviour. Triage is excluded: its pad assigns rows to slots, not to a
`BatchProfileKind` binding.

The one-time migration reads the legacy per-kind `isActive` row into each role's
binding and writes `batch.presetBindingsMigrated`. A null binding after that is
deliberate (the user deleted it), so it is never re-migrated.

The action list order is the native chain order. A long press reorders a row and
the new order is written to `batch.actionOrder`; a saved preset keeps its own
order in `actionsJson`. The default catalog starts with refresh time and the two
filename-band tools.

### Run history

A normal batch started from a temporary chain records one row before the job
starts; an untouched saved preset and every share target are skipped. The run
sheet clears `_selectedProfileId` whenever an action is edited, toggled or
reordered, so the same chain becomes ad-hoc again; `_baseProfileId` stays so the
user can still update the saved row. Recording at start, not at completion, keeps
a cancelled run recoverable.

`BatchRunHistoryStore` writes and prunes in one operation. The limit is
`batch.runHistoryLimit` (default 100, `0` off); lowering it prunes immediately
from the settings page. The row stores no title: the view formats
`createdAt + fileCount` with the current locale and 12/24-hour preference, so a
history entry does not freeze a language.

`BatchResult` exposes the two predicates every action uses:

- `canReplaceSource` — the row knows a source URI.
- `canMoveBack` — the row knows a source directory, and that directory is not
  inside the results tree.

## 4. Result lifecycle

```
record()
   |
   v
[pending] -- replace succeeds ----> (row deleted)
   |
   +------- move succeeds --------> (row deleted)
   |
   +------- file no longer exists -> (row deleted)
```

`status` is stored as `pending`. The `applied` and `discarded` values exist in
the model and are rendered by the results page, but v1 does not write them: an
applied result loses its row instead of keeping a tombstone. See §11.

## 5. Naming and the supersede sequence

`batchResultsRelativeRoot` is `Pictures/aves_batch_results`; `BatchOutput`
defaults to it. The name pattern comes from the result mode:

- replace previous: `{name}`;
- keep versions: `{name}_{date}`.

In replace-previous mode a new result may collide with the older one, and a
MediaStore insert on a taken name becomes `name (1).jpg`. The sequence avoids
that:

1. insert and record the new result;
2. rename the older pending file to `<base>-to-remove.<ext>`;
3. delete the parked file;
4. rename the new result to `<base>.<ext>`;
5. rewrite the new row's URI, path, name, MIME and size.

A failure at any step leaves both files on disk: the new result keeps its
`(1)` name and the old one keeps its parked name. `pruneSupersededFiles()` then
removes parked files a later run finds in the app's table.

`isBatchResultsPath` and `isBatchResultsRelativePath` normalise separators and
case. The relative variant is exact (the folder itself), because it decides
whether an item belongs to the batch table before an absolute path exists.

Copy & share always uses `{name}_{date}` and writes below
`batchShareRelativeRoot` (`Pictures/aves_copied_to_share`). It has no supersede pass, so
the dated name is what keeps two runs on the same source apart. The two roots
are siblings, and neither predicate matches the other's folder.

### Preset names, descriptions and serials

A seeded profile stores an empty name; `batchPresetDisplayName` resolves it from
the stable id, so the label follows the locale. The triage seeds resolve to
`sample move 1..3`; the other seeds resolve to Default, Share copy and Wallpaper
copy. The editor prefills that resolved label and writes the empty name back when
it is unchanged.

A new user preset is suggested as `Preset {serial}`. The editor previews the next
number with `peekNextSerial`; the save claims it with `claimNextSerial`, so
cancelling the editor does not burn a number. If the user keeps the suggested
name but the claimed number differs, the save regenerates the name with the
claimed serial.

`serial` is stored per user-created row; seeded rows keep `0`, so the first user
preset is `Preset 1` no matter how many seeds exist. The mode lives in
`BatchSettings.presetSerialReuseGaps`:

- off (default): the high-water mark is `batch.presetSerialNext` in `appMeta`; a
  new preset takes it and advances it. Deleting a preset never reuses its number.
- on: the store returns the lowest free positive number. The high-water still
  rises to at least `max + 1`, so switching back to monotonic never goes
  backwards.

`description` is a free note. An empty value means "show the creation time":
`batchPresetDisplayDescription` formats `createdAt` at display time, so the
default follows the locale instead of freezing one translation. The editor
prefills the default and stores an empty value when the text is unchanged; a
custom note is stored verbatim.

Lists show the name as the title and the description as the subtitle (two lines
with ellipsis). The run sheet's dropdown uses a two-line menu item for each
profile and a one-line selected value; the share panel's Preset row shows both.
The triage slot subtitle prefers the stored description and falls back to the
action summary.

### Filename bands and their removal

`decorate.footer` adds a solid band carrying the result file name (or a custom
label) at one of four edges. Top/bottom use a horizontal label; left/right rotate
the label 90 degrees, counterclockwise on the left and clockwise on the right by
default. The automatic label drops a known image extension unless
`includeExtension` is set, so `IMG_1234.jpg` reads as `IMG_1234` while
`2024.05.vacation` is left alone. The clipboard rule in `batch_names.dart` uses
the same known-extension list, so both surfaces show or copy the same stem.

The band thickness is relative to the body along the edge normal: height for
top/bottom, width for left/right. The label can use the full edge length (94% of
the width for top/bottom, of the height for left/right) and shrinks to fit.

`decorate.footer.trim` reverses the tool. A fixed thickness uses the same
percentage meaning, so 8% in both directions returns the original size on either
axis. Automatic mode measures every image and every selected edge on its own: it
reads the band colour from the outermost lines and walks inward in blank and ink
runs. Top/bottom scan rows; left/right scan columns, so a rotated side label is
the same signature transposed. Blank lines belong to the band and close a label
line; an ink run no thicker than `maxLabelLinePercent` of the inward dimension is
a line of the label, and several lines separated by blank rows are unioned into
one label. A thicker run, or a line over 60% ink, is the picture and ends the band
at its first line. The label must be centred, narrower than 96% of the line,
at least two lines thick, and be followed by a blank line inside the band: a scan
that was cut through its own label is reported as "no band" instead of cropping
half of it. A single contiguous ink run wider than 30% of the line is a solid
block, not text, and is skipped the same way.

The outer padding is optional. A label that starts at the image edge is still
accepted when it carries glyph gaps; a solid block flush with the edge is not.
This is what lets a band be removed after an earlier crop consumed its outer
margin. The rule is the text signature, not the margin.

`maxLabelLinePercent` is an action setting, defaults to 10% and is bounded to
5%..40%. A plain white border, a letterbox or a white wall has no such signature
and is skipped. The tolerance absorbs the softened edges of a band that was
uploaded and saved again. Detection is capped at 40% of the inward dimension.
Every selected edge is measured on the original bitmap and the result is cropped
once, so a corner is not measured twice; the crop happens right after decode
(orientation already normal) and before the adjustment replay.


### A chain that writes no result

A chain with no output-writing tool (`producesRunOutput`: pixel work, conversion
or refresh time) runs entirely in Dart. Move, copy, trash, metadata and the
clipboard act on the sources, so no result is recorded and the target folder stays
untouched. A copy-name-only run also skips the share explainer, retention and the
"results ready" bar.

When the only writing tool is refresh time and the output format is kept, the
runner copies the source bytes into a new MediaStore row instead of decoding and
encoding. EXIF is already in those bytes, so the copy step is skipped; only the
modified time is written. An explicit convert tool defeats this path even when it
says "keep", because the user may have chosen a quality. A provider or a name the
copy path cannot handle falls back to the stream/bitmap path, so the item still
finishes.

## 6. Applying a result

### Replace the original

`BatchResultsService.replaceWithSource`:

1. request write access once for the whole selection (chunks of 2000 URIs, the
   `MediaStore.createWriteRequest` limit);
2. per result, call native `replaceWithResult`;
3. on success, refresh the source row from the platform and delete the result
   row;
4. on failure, leave the row pending.

Native `BatchResultFiles.replace` writes through `overrideImageStreaming`, which
keeps the source row's date columns and restores the original bytes if the write
fails. When the result's display name differs, the source row takes the result's
name and MIME type, so a PNG never keeps a `.jpg` label. The result file is then
deleted permanently — a consumed result in the recycle bin would be noise.

### Move back

`moveBack` groups the result entries by their recorded source directory, runs one
`MediaEditService.move` with `copy: false` and `NameConflictStrategy.rename`,
then:

- syncs the app's rows through `_syncAfterTransfer` (the MediaStore already
  changed; the app's rows must follow);
- deletes the rows of the files that moved.

Rename-on-conflict is the point: move back is the non-destructive alternative to
replace, so it must never overwrite a same-named file.

### Row synchronisation

`_syncAfterTransfer` handles both a rename and a move. When the volume keeps the
id, the row is updated in place; otherwise the new file is inserted with a fresh
row id and the old row is removed. This is why a row's `resultUri` is never
treated as identity after a file operation.

## 7. Permissions

Scoped storage refuses a write to a file the app does not own. The batch feature
asks once, before the first write, for the whole selection — not per photo. A
denial is not fatal: files the app owns still write, and the per-item outcome
reports the rest. The same lazy-escalation idea already exists in
`features/media_ops` (`MediaOpPermissions`), which is why the batch handler
reuses it instead of inventing a second prompt policy.

## 8. UI surfaces

| Surface | Reads | Writes |
| --- | --- | --- |
| Run sheet | runnable catalog, profiles | a profile on save |
| Preset editor | the whole preset pool, the selected row, bindings, save policy | name/description/chain, add/delete, save-as-new, bind |
| Progress dialog | controller counts and state | cancel |
| Results album banner | pending rows, output folder | replace (batch folder only) / move back |
| Results page | all rows, filtered by sink, app entries for thumbnails | replace / move back, selection |
| Settings › Batch | settings, profiles, pending count | result mode, active profile, add/edit/delete profile, preset serial mode, per-entry save binding |
| Settings › Copy & share | retention, share profiles, share folder | retention, active share profile, add/edit/delete share profile |
| Share confirmation panel | bound preset, chain, folder, retention | edit preset, edit actions, open target/cleanup, run, remember silence |
| Share album | app entries in the share folder | ordinary multi-select share/delete |
| Share explainer | retention, folder path | shows once; links to share settings |

The banner appears only when the visible filters are exactly the results album
(`isBatchResultsView` in `model/batch_view_scope.dart`). A broader album that
merely contains the folder, or a multi-filter view, gets no banner: the banner
offers to overwrite originals, so it must only appear where the user is looking
at results.

The banner is a sliver above the grid, so it moves the layout space the selection
hit test resolves against. The hit test takes that space from the sectioned
sliver's `precedingScrollExtent` (`UI-13`), so the card's extent needs no
measurement and a long press lands on the tile under the finger.

The results page and the banner both call `pruneMissingResults()` before
reading, so a result deleted from the album cannot keep offering an action.

Every surface imports `package:material_ui/material_ui.dart`, like the rest of
the app. The fork runs a copied Material library, and `Theme.of` /
`ScaffoldMessenger.of` resolve by exact type: a view on `package:flutter/material.dart`
would paint with the fallback theme and could not reach the app's messenger, so
its snackbars would never show.

The banner and the results page take their `BatchResultsService` as a
constructor parameter (defaulting to the process-wide one), so a fixture can
drive them against an in-memory database instead of the app's singletons.

## 9. Invariants

- **I1** A run writes only below one of the two feature-owned roots: the results
  folder or the share folder.
- **I2** A file without a result row is never replaced, moved or deleted by this
  feature.
- **I3** A row is deleted only after its file operation succeeded, or after the
  platform confirmed the file is gone.
- **I4** A result is not a backup. Replacing an original is destructive and has
  no undo.
- **I5** Replace-previous leaves one pending result per source; keep-versions
  leaves many. The scope is the output root: a share run never supersedes a
  batch result, and the reverse.
- **I6** The output relative path names the destination; the absolute path names
  which lifecycle a row belongs to.
- **I7** A row's `resultUri` always names the file's current URI.
- **I8** A superseded result is parked before its plain name is reused.
- **I9** A replaced source keeps its date columns.
- **I10** Both output roots are recorded in `batch_results`; a share copy offers
  move back, but its banner never offers replace.
- **I11** Retention deletes only share copies older than the cutoff, judged by
  the file's modified time; the next prune drops their rows.
- **I12** The banner appears only in an output folder's own view and lists only
  the rows directly below that folder.

## 10. Anti-patterns

- **Scanning the results folder to decide what to act on.** The folder cannot
  attribute a file to a source; only a row can.
- **Writing the new result before parking the old one.** The insert takes
  `name (1).jpg`, and the "one result per source" promise becomes false.
- **Deleting the row before the file operation.** A failure then loses the only
  way to retry.
- **Using `sourceUri` as identity after a move.** A move can change the URI; the
  row must be rewritten, not assumed.
- **Recording an output outside the two feature-owned roots.** A source folder or
  another app's tree has no lifecycle this feature owns.
- **Scoping a global pending list to one album.** A banner that offers replace on
  a share copy the user cannot see is worse than no banner.
- **Marking a row `applied` and keeping it.** A tombstone still renders, still
  counts as waiting in some queries, and still points at a file that may be
  gone.
- **Re-pinning the results folder after the user unpinned it.** The one-time
  claim is written before the pin for exactly this reason.
- **Using capture time for share expiry.** A copy inherits the source's capture
  date, so a fresh copy of an old photo would expire at once.
- **Opening the share sheet at the end of a run.** It hides partial completion
  and cannot represent a folder that is still being scanned.

## 11. Where the code differs from the spec

- `BatchResultStatus.applied` and `.discarded` are rendered but never written;
  v1 deletes the row instead.
- The banner's "not now" now collapses the card instead of removing it; the
  collapse is per widget instance, not persisted. The rows stay pending, which is
  the part that matters, and the reminder is one tap away.
- A photo whose filename band is not detected is reported as skipped: the native
  side emits `itemSkipped`, the controller counts it, and no row is written.
- `pruneSupersededFiles` only finds parked files the app's table already knows.
  A parked file the scanner never imported survives until the scanner sees it.
- Applying a profile writes only the rows the profile holds; a row the user
  enabled before choosing a profile keeps its state. From a fresh sheet, where
  every row starts disabled, the profile is the whole chain.
- The native executor and the EXIF copy have no host tests; `rules.md` marks
  those rows `-:` rather than pretending otherwise.
- Copy & share rows appear in the shared results page; the share album is still
  the surface linked by the snackbar (`0012`, `0013`, `0020`).
- Share retention reads only the app's entry table, so a copy the scanner has not
  imported yet is not expired until the next prune. The next run or page open
  also prunes the rows of the copies it removed.

## 12. Copy & share

`startBatchShare` shows the one-time explainer, reads the preset bound to
`share`, and shows the confirmation panel unless `batch.shareCopySilent` is on.
The panel is a menu of the run's four facts:

- Preset and the bottom Edit button open the preset editor, where Save overwrites
  the bound row;
- Actions opens the batch run sheet for the share target (the grouped flow opens
  the preset editor instead);
- Target folder and Cleanup open the share settings page, which owns the folder,
  the album and the retention;
- the "don't show this again" checkbox is returned with the result, and tapping
  Run then turns `batch.shareCopySilent` on. The Batch settings switch turns it
  back off.

After the editor or the settings page returns, the flow re-reads the bound
profile, its actions and the retention before showing the panel again. The run
itself differs only in:

- output: `Pictures/aves_copied_to_share`, named `{name}_{date}`;
- recording: both roots record; a share row keeps its dated name and skips the
  supersede pass;
- housekeeping: `BatchCleanupService.pruneSink` runs before the run, followed by
  `pruneMissingResults` so expired copies lose their rows; the run does not prune
  superseded files (there are none);
- the end: a snackbar with VIEW opens the share album; it auto-dismisses after
  the display duration (`persist: false`) instead of staying until tapped.

Presets live in the global pool; the share shortcut only owns a binding
(`batch.boundPreset.share`), seeded to `default-share` ("Share copy"). The
explainer marker (`batch.shareIntroSeen`) lives in `appMeta` and is written after
the dialog, so resetting preferences does not bring it back. The grouped flow
uses the same panel and writes `batch.groupedShareCopySilent` when its checkbox
is used.

Retention is the only destructive operation here. It reads the share folder's
direct children from the app's entry table, keeps a file exactly at the cutoff,
keeps a file with an unknown modified time, and deletes through `deleteResult`.
A failure keeps the row, so the next prune can retry.

## Output sinks, cleanup and time

A run writes into a **sink**: a `batch_sinks` row with a relative folder, a name
pattern, `retentionDays`, `capacity` and `outputTime`. A preset stores `sinkId`;
the run sheet may switch the sink for one run and saving the preset keeps the
choice. The four seeds are `results`, `share`, `wallpaper` and `none`; `share`
and `wallpaper` point at one album while staying separate identities, so their
cleanup, their result scope and their assist labels never mix.

The native decision is the sink, not a tool. A non-`none` sink asks the writer for
a file when the chain writes pixels or has no per-file Dart work; an empty chain
is therefore a byte copy, and a clipboard-only chain copies while it writes the
names. A placement/metadata-only chain keeps acting on the source. With the `none`
sink a process action is refused and a metadata/placement chain runs in Dart with
no result row.

`batch_results.sinkId` is the scope of cleanup, supersede and the assist. Cleanup
(`BatchCleanupService.pruneSink`) deletes a row older than the window OR beyond
the newest `capacity` rows, oldest first; it only deletes a direct child of that
sink's folder and keeps the row when the native delete fails. The cutoff uses the
row's `createdAt`, never the file's modified time, so an output-time policy cannot
reset the countdown. `BatchShareService` and its path-based retention are retired.

`outputTime` is `now` (default) or `sourceModified`; the writer stamps
`DATE_MODIFIED` accordingly and uses the same instant for `{date}`. `BatchItem`
carries the source modification time so the writer does not query it again. The
source-time action `refreshSourceTime` is a metadata-stage Dart action: it writes
the source's `DATE_MODIFIED`, records an undo change, and produces no result. The
old `refreshTime` tool stays parseable so an old profile still runs, but the run
sheet no longer offers it.

`CleanupTagFilter` is a snapshot: the assist sheet resolves the sink's recorded
entry ids, the filter tests that set and the SQL compiler emits `e.id IN (...)`,
exactly like `WallpaperUsageFilter`.

### The Output action is the destination

The sink is one mode of the chain's last action, `BatchToolKind.output`
(`0047`). The editor shows it in its own section, never in the reorderable list,
and the runner reads it to build `BatchOutput`:

| Mode | `BatchOutput` | Recorded `sinkId` |
| --- | --- | --- |
| `sink` | the resolved sink's folder, pattern and time | the sink id |
| `albumCopy` | the album's relative path, `{name}` | `album:<path>` |
| `albumMove` | the album's relative path, `{name}` | `album:<path>` |
| `none` | no file | `none` |

Legacy `fileCopy`/`fileMove` are folded into this action by
`normalizeBatchActions` when a chain is read, so the editor and the runner only
ever see one destination. A move combined with a process action is refused
(`move-with-process`): the processed result would have to replace the source or
be moved beside it, and that choice belongs to the results page.

### A result row is only valid while its file matches

A row records the result's size and modification time (`0048`). `matchesFile`
compares them; a missing file, a same-named replacement, a move or a successful
cleanup marks the row `valid = false` instead of deleting it. `getPending`,
`getBySink`-based cleanup and the capacity count only see valid, pending,
non-album rows, so dead records never evict live results and the history still
explains where a file went. The sink settings show the invalid count and clear
them on request.

### One editor

`BatchEditorPage` is the only editor (`0049`). It lists the global pool, edits
one row, saves in place or as new, deletes, binds with Use, and runs when it was
opened with entries. Share and wallpaper reach it from their info panel; the
normal batch action opens it directly, with or without a selection. A new row
starts with every action off; the empty `default` seed is read-only (save as
new only).

### Records are one page, filtered by sink

Every recorded row carries its sink, so `BatchResultsPage` is the records page
for all of them (`0051`). One chip per sink scopes the list and carries its
count; the page can open already scoped to the sink that sent the user there.
The editor app bar, the copy & share settings, the grouped wallpaper settings
and the wallpaper copy bar each link to it. A row from before sinks existed
resolves its sink from its path, so it falls into the same chips instead of a
separate legacy list. The chips are a view: cleanup, replace and move back keep
their own rules.
