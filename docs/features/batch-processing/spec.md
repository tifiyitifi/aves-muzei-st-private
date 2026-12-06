# Batch processing — specification

What the feature must do. Implementation detail lives in `design.md`; the case
register in `rules.md` maps every requirement to the test that holds it.

## Glossary

| Term | Meaning |
| --- | --- |
| **Source** | The user's original photo. A run never writes it. |
| **Result** | A file the run produced, always below the results folder. |
| **Run** | One job: an ordered tool chain over a selection. |
| **Result record** | The database row that says which source a result came from. |
| **Profile** | A saved, named action chain with a description and a user-preset serial. |
| **Preset** | A built-in action chain offered by the run sheet; it becomes a profile only when saved. The UI calls both presets. |
| **Preset serial** | The incrementing number of a user-created profile; seeded rows keep no serial. |
| **Results folder** | `Pictures/aves_batch_results`, an app-owned album. |
| **Share copy** | A file a copy & share run produced, always below the share folder. |
| **Share folder** | `Pictures/aves_copied_to_share`, an app-owned temporary folder. |

## Requirements

Each requirement is one observable behaviour. The acceptance criterion is written
as `WHEN <trigger>, THE SYSTEM SHALL <response>`; the `Rules:` line names the
register rows that hold it.

### FR-1 — A run writes only to an app-owned or explicitly chosen folder

WHEN a user starts a normal batch run, THE SYSTEM SHALL write every pixel output
below the results folder and SHALL NOT overwrite any source file. A `file.move`
or `file.copy` action MAY then move or copy that output to the album the user
chose in the action.

Rules: `RUN-1`, `ACT-1`, `ACT-2`.

### FR-2 — Only standard images are processed

WHEN the selection contains videos or RAW files, THE SYSTEM SHALL drop them
before the job is built and SHALL run only on standard images.

Rules: `RUN-2`.

### FR-3 — Pixel tools run in the order the user arranged

WHEN several pixel tools are enabled, THE SYSTEM SHALL apply them in the sheet's
order in one decode and one encode per image. File placement and metadata SHALL
run after the pixel stage, in the fixed stage order process → placement →
metadata → trash.

Rules: `RUN-3`, `RUN-7`, `RUN-8`, `ACT-1`.

### FR-4 — A failure is isolated to its item

WHEN one item fails, THE SYSTEM SHALL report it and SHALL continue with the next
item.

WHEN a tool receives a setting this build does not recognise, THE SYSTEM SHALL
fail that item instead of producing an image without the requested adjustment.

Rules: `RUN-5`, `RUN-12`.

### FR-5 — Cancellation keeps what is already written

WHEN a run is cancelled, THE SYSTEM SHALL keep every result already written and
SHALL report the remaining items as failed or cancelled.

WHEN the progress stream closes, THE SYSTEM SHALL mark the running job cancelled
and SHALL clear its id only when the job really ends.

Rules: `RUN-4`, `RUN-11`.

### FR-6 — Every finished item becomes a record

WHEN the native side reports a finished item, THE SYSTEM SHALL record its
source, the name, path, size and MIME type the MediaStore assigned, and the
action chain that produced it.

WHEN the assigned row has not filled `SIZE` and `DATA` yet, THE SYSTEM SHALL
retry the read-back before recording a zero-byte or pathless result.

WHEN a result name already ends with a known image extension, THE SYSTEM SHALL
not append a second one; a dot elsewhere in the name is not an extension.

Rules: `REC-1`, `REC-3`, `REC-5`, `REC-10`, `REC-11`.

### FR-7 — Both output folders are recorded

WHEN a run finishes an item below the results folder or the share folder, THE
SYSTEM SHALL record it as a batch result, so either output stays actionable.
WHEN a run writes anywhere else, THE SYSTEM SHALL NOT record it.

Rules: `REC-12`, `REC-14`, `CLS-4`.

### FR-8 — A result carries the source's metadata

WHEN a result is written, THE SYSTEM SHALL copy the source's capture time,
camera and location metadata onto it.

WHEN the decoded bitmap comes from the platform decoder fallback, THE SYSTEM
SHALL apply the source's EXIF orientation before the result's EXIF is rewritten
to `NORMAL`.

Rules: `RUN-9`, `RUN-10`, `APP-3` (a later replacement must preserve them).

### FR-9 — A repeat run keeps one pending result by default

WHEN the same source is processed again in replace-previous mode, THE SYSTEM
SHALL leave exactly one pending result and SHALL give it the source's plain
name.

Rules: `REP-1`, `REP-4`.

### FR-10 — Keep-versions keeps every result

WHEN keep-versions is selected, THE SYSTEM SHALL name each result
`{name}_{date}` and SHALL keep every version pending.

Rules: `REP-3`.

### FR-11 — Replace overwrites the original in place

WHEN the user confirms replace, THE SYSTEM SHALL overwrite the source bytes in
place, keep the source's date columns, update the source name and MIME type when
the format changed, and consume the result file. WHEN several pending results
share a source, THE SYSTEM SHALL overwrite it once, with the newest result.

Rules: `APP-1`, `APP-3`, `APP-7`.

### FR-12 — A failed replacement keeps the result actionable

WHEN a replacement fails, THE SYSTEM SHALL keep the result pending so it can be
retried or moved back.

Rules: `APP-2`.

### FR-13 — Move back never overwrites

WHEN the user confirms move back, THE SYSTEM SHALL move the result into the
directory its source came from and SHALL rename it on a name conflict.

Rules: `APP-5`, `APP-6`.

### FR-14 — Write access is requested once per batch

WHEN a replacement needs scoped-storage write access, THE SYSTEM SHALL request
it once for the whole selection before the first write. WHEN the user has
declined an earlier request, THE SYSTEM SHALL not raise it again until the
stored preference is reset.

Rules: `APP-4`, `APP-8`.

### FR-15 — The results UI offers no delete action

THE SYSTEM SHALL NOT offer a delete action in the batch results UI.

Rules: `UI-1`.

### FR-16 — A vanished result loses its row

WHEN the results page or the banner opens, THE SYSTEM SHALL drop every row whose
result file no longer exists. WHEN parked files are pruned, THE SYSTEM SHALL
delete only a name whose base belongs to a recorded result.

Rules: `HOU-1`, `HOU-3`, `REP-5`.

### FR-17 — The results folder is an app album, pinned by default or once

WHEN the results folder is listed, THE SYSTEM SHALL classify it as an app album.
WHEN no pin list is stored, THE SYSTEM SHALL pin the results, copy & share and
copy-first edit folders by default. WHEN a run records a result on an install
whose stored pin list predates the defaults, THE SYSTEM SHALL pin the results
folder once per install.

Rules: `CLS-1`, `CLS-7`, `CLS-6`, `CLS-8`, `CLS-9`.

### FR-18 — Profiles are reusable action chains

WHEN the user saves a profile, THE SYSTEM SHALL persist the chain with its
disabled rows. WHEN a later run starts from a profile, THE SYSTEM SHALL apply
that profile's saved rows to the matching tools.

Rules: `PRF-1` … `PRF-7`.

### FR-19 — The results page supports the app-wide range gesture

WHEN the user long-presses a result after tapping another, THE SYSTEM SHALL
apply the shared XOR-range rule to the results list.

Rules: `UI-3`.

### FR-20 — Copy & share reuses the engine and records its copies

WHEN the user starts copy & share, THE SYSTEM SHALL run the same tool chain as a
batch run, write every copy below the share folder, and SHALL record each
finished copy so it can be found or applied from the batch results.

Rules: `SHR-1` … `SHR-8`, `REC-12`.

### FR-21 — Share output has a retention policy

WHEN a share copy is older than the configured retention, THE SYSTEM SHALL
delete it without touching a batch result, a source, or a copy exactly at the
cutoff.

Rules: `SHR-9` … `SHR-16`.

### FR-22 — The share explainer is shown once and offers settings

WHEN the user starts copy & share for the first time on an install, THE SYSTEM
SHALL explain the temporary folder and SHALL offer its settings before the run.

Rules: `SHR-18`, `SHR-20`.

### FR-23 — Presets are one global pool with per-entry bindings

WHEN a preset picker opens, THE SYSTEM SHALL list every saved preset and SHALL
seed the three defaults. WHEN a preset is saved from any entry point, THE SYSTEM
SHALL make it available everywhere. Each shortcut SHALL start from the preset
bound to its entry point.

Rules: `PRF-1`, `PRF-13`, `PRF-14`, `PRF-16`, `PRF-17`, `PRF-18`.

### FR-24 — A share run ends at the share album

WHEN a share run finishes, THE SYSTEM SHALL offer to open the share album and
SHALL NOT open a system share sheet automatically.

Rules: `SHR-19`.

### FR-25 — Refresh time targets other apps' pickers

WHEN the refresh-time tool is enabled, THE SYSTEM SHALL write the current
modified time on the result and SHALL NOT change its capture time or EXIF, so a
picker in another app lists the copy as its newest item.

Rules: `RUN-16`, `PRF-9`.

### FR-26 — A chain with no pixel work copies the bytes

WHEN the only enabled tool is refresh time and the output format is kept, THE
SYSTEM SHALL copy the source bytes unchanged into a new result and SHALL apply
the refresh-time tool afterwards.

Rules: `RUN-16`.

### FR-27 — A filename band can be removed from any edge

WHEN the band-removal tool is enabled, THE SYSTEM SHALL detect the solid band
photo by photo on every selected edge and crop it. A band reads a centred text
label (one or more lines with glyph gaps), then blank before the picture; the
outer padding MAY be absent when the label carries glyph gaps. THE SYSTEM SHALL
NOT crop a solid block that has no glyph gaps, and SHALL NOT crop a band the scan
cannot close behind its label. WHEN a photo has no detected band on its selected
edges, THE SYSTEM SHALL skip it instead of writing an unchanged result.

Rules: `RUN-14`, `RUN-15`, `RUN-17`, `RUN-21`, `RUN-26`.

### FR-28 — The band label can include the extension

WHEN the automatic band label is used, THE SYSTEM SHALL show the file name
without its extension by default and SHALL include it only when the setting asks
for it.

Rules: `RUN-13`.

### FR-29 — Results are reachable from the album and from the viewer

WHEN the user asks to open the results folder, THE SYSTEM SHALL open it as a
collection. WHEN the user asks to show a photo in its album from the viewer, THE
SYSTEM SHALL open that photo's stored album and highlight the photo.

Rules: `UI-5`, `UI-6`.

### FR-30 — The waiting card can be reopened

WHEN the user hides the waiting card, THE SYSTEM SHALL collapse it and keep a
one-tap way back to its decisions; the rows stay pending.

Rules: `UI-7`.

### FR-31 — Built-in presets fill the sheet

WHEN the user picks a built-in preset, THE SYSTEM SHALL fill the run sheet with
that chain and disable the other rows. A preset becomes persistent only when the
user saves it as a profile.

Rules: `PRF-8`.

### FR-32 — A run chooses its target

WHEN the run sheet opens, THE SYSTEM SHALL offer Batch results and Share copy,
SHALL show the selected target's folder, and SHALL show the retention only for
Share copy.

Rules: `TGT-1`, `TGT-2`.

### FR-33 — Each entry point binds its own preset

WHEN a shortcut runs without an explicit preset, THE SYSTEM SHALL read the id
bound to its entry point. The normal Share copy shortcut and the grouped
wallpaper pad SHALL bind different rows by default, but the same row MAY be bound
to both when the user asks for it.

Rules: `PRF-14`, `PRF-17`.

### FR-34 — Share roles seed a no-op copy with a fresh date

WHEN a share-role seed is created or an untouched seeded share profile is empty,
THE SYSTEM SHALL use refresh time as its chain. The seeded presets SHALL be named
Default, Share copy and Wallpaper copy from their stable ids.

Rules: `PRF-11`, `PRF-12`, `PRF-15`.

### FR-35 — The normal Share copy shortcut confirms by default

WHEN the normal Share copy action runs, THE SYSTEM SHALL show its preset, target
and cleanup before the run, and SHALL skip that panel only when the silent switch
is on. Each row of the panel SHALL open the surface that owns it. The panel SHALL
offer a "don't show this again" checkbox; WHEN it is checked and Run is tapped,
THE SYSTEM SHALL turn the silent switch on. THE SYSTEM SHALL hide the independent
Share copy action when its visibility switch is off.

Rules: `SHR-21`, `SHR-25`, `SHR-26`, `UI-8`.

### FR-36 — The grouped wallpaper pad uses its bound silent preset

WHEN the grouped wallpaper pad's Share copy action runs, THE SYSTEM SHALL execute
the preset bound to `groupedWallpaper` silently by default. WHEN the grouped
silence switch is off, THE SYSTEM SHALL show the confirmation panel first. The
binding is global to the grouped wallpaper, not per wallpaper group.

Rules: `PRF-14`, `PAD-1` … `PAD-3`.

### FR-37 — The action order is draggable and remembered

WHEN the run sheet or the preset editor lists the actions, THE SYSTEM SHALL let a
long press move a row, SHALL send the tools in the resulting order, and SHALL
remember that order for the next sheet. A saved preset SHALL keep its own order.

Rules: `RUN-19`, `PRF-8`.

### FR-38 — A successful run keeps its completion page

WHEN a run finishes successfully, THE SYSTEM SHALL keep the progress dialog on
its completion page unless auto-close was chosen, and SHALL close it without a
tap when auto-close is on. WHEN a run is cancelled or fails, THE SYSTEM SHALL
close the dialog without a tap. Cancel SHALL stay available until the run reaches
a terminal state.

Rules: `RUN-18`, `UI-10`.

### FR-39 — The copy-name tool puts the source names on the clipboard

WHEN the copy-name tool is enabled, THE SYSTEM SHALL collect the source file name
of every item whose whole chain finishes, SHALL write them once after the last
item's placement and metadata stage has settled, and SHALL include a known image
extension only when the tool's switch asks for it. Consecutive names SHALL be
separated by one blank line unless the tool asks for one name per line. A failed,
skipped or cancelled item SHALL NOT add a name, including an item whose native
pixel stage succeeded but whose placement or metadata stage failed. The tool
itself SHALL NOT write a file.

Rules: `RUN-20`.

### FR-40 — Built-in presets offer name-copying chains

WHEN the user picks a built-in preset, THE SYSTEM SHALL offer the fresh-dates +
file-names chain and the filename-footer + file-names chain, with the same
ordering rule as every other preset.

Rules: `PRF-19`.

### FR-41 — The completion page and its opt-out are reversible

WHEN the completion page is shown, THE SYSTEM SHALL offer an auto-close checkbox
whose choice persists for later runs, and the batch settings page SHALL offer the
same switch so the choice can be reversed.

Rules: `UI-10`.

### FR-42 — A new or edited preset has a usable name and description

WHEN the user opens a new preset, THE SYSTEM SHALL suggest the name `Preset
{serial}` and prefill the description with the creation time, and THE SYSTEM SHALL
accept the empty name field by falling back to that suggestion. WHEN the user
edits an existing preset, THE SYSTEM SHALL prefill its name and description; a
seeded row's localized label SHALL NOT be persisted as a new name unless the user
changes it, and an unchanged default description SHALL NOT be stored.

Rules: `PRF-20`, `PRF-22`.

### FR-43 — An ad-hoc normal batch run is remembered

WHEN a normal batch run starts from a chain that is not an untouched saved preset,
THE SYSTEM SHALL record the chain, the target and the selected file count before
the job starts. A run to the share folder, or one started from an untouched saved
preset, SHALL NOT be recorded. The record SHALL survive a cancelled or failed
run.

Rules: `HIS-1`.

### FR-44 — Run history has a limit and a local label

WHEN the user sets the run-history limit, THE SYSTEM SHALL keep at most that many
records, defaulting to 100 and accepting `0` as off without deleting existing
records. Each record's label SHALL be derived from its time and file count, not
stored as text, so a locale or 12/24-hour change renames the same row. The run
sheet SHALL offer the history, and the batch settings page SHALL offer the limit
and a way to clear the list.

Rules: `HIS-2`, `HIS-3`, `HIS-4`, `UI-11`, `SCH-3`.

### FR-45 �� File and metadata actions are first-class chain entries

WHEN a chain enables a move, copy, trash, tag, rating or favourite action, THE
SYSTEM SHALL treat it as a chain entry that the preset editor configures like a
pixel tool. THE SYSTEM SHALL NOT send its id to the native tool registry.

Rules: `ACT-1`, `ACT-2`.

### FR-46 — A chain without a writing tool is not copied first

WHEN a chain has no tool that writes an output (a pixel tool or refresh time),
THE SYSTEM SHALL apply its file, metadata and clipboard actions directly to the
sources and SHALL NOT write results into the results folder. A plain move is one
file operation, not a copy and a move.

Rules: `ACT-3`, `RUN-27`.

### FR-47 �� A move or copy names its destination album

WHEN a move or copy action is added or edited, THE SYSTEM SHALL require a stored
album and SHALL store its primary-volume relative path, so the native writer can
address it. Name conflicts SHALL be renamed, never overwritten.

Rules: `ACT-4`.

### FR-48 �� Trash is gated by the recycle bin

WHEN the recycle bin is disabled, THE SYSTEM SHALL not enable a trash row and
SHALL not run a preset containing one. Permanent delete SHALL NOT be offered as
a chain action.

Rules: `ACT-5`.

### FR-49 — The sorting seeds are normal presets

WHEN a fresh install opens the sorting wheel, THE SYSTEM SHALL seed three
`triage` presets labelled `sample move 1`, `sample move 2` and `sample move 3`
that move to `Pictures/aves_batch_results/sample move 1`, `.../sample move 2` and
`.../sample move 3`. They SHALL be normal rows in the global preset pool and SHALL
be editable from Batch settings. An untouched old `1/2/3` seed SHALL be upgraded;
a seed the user renamed or retargeted SHALL NOT be rewritten.

Rules: `ACT-6`.

### FR-50 — The share folder names its copies

WHEN the run sheet or the share explainer shows the share target, THE SYSTEM
SHALL name it `Pictures/aves_copied_to_share`. An older `Pictures/aves_share`
directory SHALL be left untouched and SHALL NOT be treated as the share tree.

Rules: `SHR-24`.

### FR-51 — A saved preset is updated in place

WHEN the user updates a saved preset from the editor, the batch sheet or the share
confirmation panel, THE SYSTEM SHALL overwrite its action chain and SHALL keep its
id, name, description, serial, kind and creation time.

Rules: `PRF-21`.

### FR-52 — A preset shows its name and description

WHEN a saved preset is listed or chosen, THE SYSTEM SHALL show its name and its
description; WHEN the stored description is empty, THE SYSTEM SHALL show the
creation time instead.

Rules: `PRF-22`.

### FR-53 — The serial mode is a Batch setting

WHEN gap filling is off, THE SYSTEM SHALL assign a new preset a serial greater
than every serial this install has used. WHEN gap filling is on, THE SYSTEM SHALL
assign the lowest free serial. The choice SHALL persist, and a new preset SHALL
never renumber an existing row.

Rules: `PRF-23`.

### FR-54 — The share album banner never replaces the original

WHEN the results banner is built for the copy & share output folder, THE SYSTEM
SHALL NOT offer to replace the original, and SHALL keep the move-back decision.

Rules: `UI-12`.

### FR-55 — A press in the output album lands on the photo under the finger

WHEN the results album shows the waiting card above the grid, THE SYSTEM SHALL
resolve a long press, a tap while selecting and a drag to the photo under the
finger, whatever slivers the page puts above the sections.

Rules: `UI-13`.

### FR-56 — A filename band can be added at any edge

WHEN the band tool is enabled, THE SYSTEM SHALL add a solid band with the file
name or a custom label at the chosen edge. A side band SHALL rotate the label 90
degrees, counterclockwise by default on the left and clockwise on the right. The
band thickness SHALL be relative to the body along the edge normal (height for
top/bottom, width for left/right), and the label SHALL shrink to fit the edge
length.

Rules: `RUN-24`, `RUN-25`.

### FR-57 — Adding and removing a band are inverse

WHEN a fixed removal percentage is used on an edge, THE SYSTEM SHALL crop the same
thickness the band tool added at that percentage, on either axis.

Rules: `RUN-14`.

### FR-58 — A run with unprocessed photos keeps its report

WHEN a run reaches a terminal state, THE SYSTEM SHALL list every failed or
skipped photo with its localized reason. WHEN the run has a failure or a skip,
THE SYSTEM SHALL keep the completion page open even when auto-close is on. WHEN
the run is clean, THE SYSTEM MAY auto-close it.

Rules: `RUN-22`, `RUN-23`.

### FR-59 — A copy-name-only run with no output writes no file

WHEN the only enabled tool is the copy-name tool and the output is `none`, THE
SYSTEM SHALL run no native job, SHALL NOT write a result below either output
folder, SHALL NOT record a result, and SHALL report the copied names instead of
ready results. With a writing sink the run SHALL also copy the source (`FR-63`).

Rules: `RUN-27`, `RUN-28`.

### FR-60 — The preset editor edits the whole pool

WHEN the preset editor opens, THE SYSTEM SHALL select the row it was opened with
and SHALL offer every saved preset in a pool switcher. WHEN the user selects
another row, THE SYSTEM SHALL load that row's name, description and chain without
changing any binding. WHEN the user starts a new preset, THE SYSTEM SHALL keep
the editor open and fill the form from the new-preset defaults. THE SYSTEM SHALL
offer saving in place, saving as a new row, deleting the selected row, and an
explicit Use action that binds it. WHEN the user switches, starts a new preset or
closes with unsaved edits, THE SYSTEM SHALL ask to save, discard or cancel, and
SHALL keep the editor open after a successful save.

Rules: `PRF-24`, `PRF-25`, `PRF-26`, `PRF-27`, `PRF-28`, `PRF-32`, `PRF-33`, `PRF-34`, `PRF-35`.

### FR-61 — Saving binds per entry point

WHEN a preset is saved, THE SYSTEM SHALL consult the entry point's save policy:
`never` SHALL leave the binding unchanged, `newOnly` SHALL bind only a newly
created row, and `always` SHALL bind every save. The batch and share entry points
SHALL default to `newOnly`; the grouped wallpaper SHALL default to `always`
because its settings row has no separate picker. THE SYSTEM SHALL expose the three
policies in Batch settings. Triage SHALL keep using its pad slots instead of a
preset binding.

Rules: `PRF-29`, `PRF-30`, `PRF-31`, `PRF-32`.

### FR-62 — Output sinks name where a run writes and how it is cleaned

WHEN a run starts, THE SYSTEM SHALL write into the preset's output sink. A sink
SHALL carry a MediaStore relative folder, a name pattern, a retention window, a
capacity and an output time policy. THE SYSTEM SHALL install four built-in sinks:

- `results` (record only, no retention),
- `share` and `wallpaper` (one folder, 7 days and 500 files each),
- `none` (no folder, nothing recorded).

A built-in sink's policy SHALL be editable. A user sink SHALL point at an album
the user chose.

Rules: `SINK-1`, `SINK-2`, `SINK-3`.

### FR-63 — A run copies when its sink writes

WHEN a run's sink is not `none` and the chain has no per-file Dart stage, THE
SYSTEM SHALL copy the source bytes into the sink without an explicit action.
WHEN a chain writes pixels, THE SYSTEM SHALL write the processed output into the
sink. WHEN a chain only places or edits metadata, THE SYSTEM SHALL act on the
source and SHALL NOT copy it. WHEN the sink is `none`, a pixel action SHALL be
refused, and a metadata/placement chain SHALL run in Dart without a result row.

Rules: `RUN-28`, `RUN-29`, `RUN-30`.

### FR-64 — Cleanup follows the sink policy

WHEN a sink has a retention window or a capacity, THE SYSTEM SHALL delete a
recorded result older than the window OR older than the newest `capacity` results,
oldest first. A result exactly at the cutoff SHALL be kept. A delete SHALL only
touch a direct child of that sink's folder, SHALL never touch a source, and a
failed delete SHALL keep the row for a later pass. Two sinks sharing one folder
SHALL NOT clean each other.

Rules: `CLN-1`, `CLN-2`, `CLN-3`, `CLN-4`, `CLN-5`, `CLN-6`, `CLN-7`.

### FR-65 — A cleanup tag lists what a sink still records

WHEN the user adds a cleanup-tag condition in the search assist, THE SYSTEM SHALL
snapshot the result entry ids of the chosen sink and SHALL filter by that
snapshot. The filter SHALL serialize with its sink, SHALL compile to
`e.id IN (...)`, and SHALL NOT change when the sink's retention later deletes a
row.

Rules: `FLT-1`, `FLT-2`, `FLT-3`.

### FR-66 — The output file's modification time is a sink policy

WHEN a sink's output time is `now`, THE SYSTEM SHALL stamp the result with the
run time. WHEN it is `sourceModified`, THE SYSTEM SHALL keep the source's
modification time and SHALL fall back to the run time when the source time is
unknown. The `{date}` name token SHALL use the same instant. THE SYSTEM SHALL NOT
change the pixels, the capture time or EXIF.

Rules: `TIME-1`, `TIME-2`, `TIME-3`.

### FR-67 — Refreshing the original time writes no copy

WHEN the "Refresh original time" action runs, THE SYSTEM SHALL update the
source's modification time and SHALL write no result. The capture time and EXIF
SHALL stay unchanged. Triage undo SHALL restore the previous time. The legacy
`refreshTime` action SHALL remain parseable for an old preset but SHALL NOT be
offered by the run sheet.

Rules: `TIME-4`, `TIME-5`, `SINK-4`.

### FR-68 — A preset carries its sink

WHEN a preset is saved, THE SYSTEM SHALL store the chosen sink with it. WHEN a
shortcut starts, THE SYSTEM SHALL run its bound preset's chain and sink. The
confirmation SHALL show the sink's folder, its retention/capacity and its output
time.

Rules: `PRF-36`, `PRF-37`, `SINK-5`.

### FR-69 — One Output action is the destination

WHEN a chain is read, THE SYSTEM SHALL fold any legacy `fileCopy`/`fileMove`
into a single Output action that SHALL be unique and last. Its modes SHALL be a
sink, an album copy, an album move or none. A sink destination SHALL write into
the sink folder and SHALL follow the sink's name, time and cleanup policy. An
album destination SHALL copy or move into the chosen album, SHALL record the
placement and SHALL NOT be cleaned by the batch feature. An album copy SHALL
keep the source's modification time unless the user asks for the run time.

Rules: `OUT-1`, `OUT-2`, `OUT-3`.

### FR-70 — Moving a processed result is refused

WHEN a process action and an album move are both enabled, THE SYSTEM SHALL
refuse the run before writing anything and SHALL point the user at copy or at
turning the image actions off. A chain that writes no file (clipboard only, or
metadata only) SHALL NOT require the Output action.

Rules: `OUT-4`, `RUN-28`.

### FR-71 — Cleanup only deletes the file a row still describes

WHEN cleanup considers a recorded result, THE SYSTEM SHALL compare the file's
size and modification time with the row and SHALL delete it only when they
match. A missing file, a same-named replacement, a move or a successful cleanup
SHALL mark the row invalid instead of deleting it. Only valid, pending,
non-album rows SHALL count toward the sink's age or capacity. Invalid rows
SHALL stay as history, SHALL be counted, and SHALL be clearable from the sink
settings.

Rules: `CLN-5`, `CLN-6`, `CLN-7`, `CLN-8`.

### FR-72 — One editor serves every entry point

WHEN any entry point edits a chain, THE SYSTEM SHALL open the same editor page.
A new preset SHALL start with every action disabled. The empty default preset of
the normal batch entry SHALL NOT be overwritten: saving it SHALL offer only
"save as new". Saving a new preset SHALL bind it to the entry point that created
it; updating an existing preset SHALL NOT change any binding; "Use this preset"
SHALL bind explicitly.

Rules: `ED-1`, `ED-2`, `ED-3`, `ED-4`, `ED-5`, `ED-6`.

### FR-73 — The share panel lists each action's value

WHEN the copy & share or wallpaper confirmation panel is shown, THE SYSTEM
SHALL list each enabled action with the values it will apply, not only its
name. The panel SHALL stay read-only and its edit action SHALL open the shared
editor. Its target and cleanup rows SHALL open the settings page of the sink
the entry runs into.

Rules: `UI-26`, `UI-27`.

### FR-74 — Batch processing is also a preset entry while browsing

WHEN the collection is browsed with no selection, THE SYSTEM SHALL offer Batch
processing in the More menu. Opening it SHALL show the shared editor without
entries, so the preset pool can be prepared without a run. WHEN a selection
exists, the same action SHALL run the selected entries.

Rules: `UI-28`.

### FR-75 — Records are reachable per sink

WHEN the results page opens, THE SYSTEM SHALL list the recorded rows of every
sink and SHALL offer one filter chip per sink carrying its row count. The page
SHALL open on the sink an entry point names. The batch editor, the copy & share
settings, the grouped wallpaper settings and the wallpaper copy bar SHALL each
offer an entry to it.

Rules: `UI-29`, `UI-30`.

### FR-76 — A finished run reports what it did

WHEN a normal batch run finishes, THE SYSTEM SHALL report the number of items it
completed, not a "results ready" state, and SHALL keep a way to open the results
page.

Rules: `UI-31`.

### FR-77 — The wallpaper copy bar points at its records

WHEN the grouped wallpaper pad's copy finishes, THE SYSTEM SHALL offer an action
that opens the records page scoped to the wallpaper sink.

Rules: `UI-30`.

## Non-goals

- Editing pixels of a source during a run.
- RAW development, markup, cut-out, or video processing in batch.
- Undo/redo of an applied result.
- Automatic sharing or any network step.
- Offsets, explicit dates, batch-relative order, `DATE_ADDED` or EXIF capture
  time; v1 has only `now` and `sourceModified`.
- A separate results list for share output: the share copies appear in the same
  results page, and each output album's banner only acts on its own rows.
- A second item ledger: cleanup reuses `batch_results` with the sink id.

## Regression requirements

- WHEN a chain combines a pixel tool with trash, THE SYSTEM SHALL trash the original source and record the native result.
- WHEN a move-back is reported as skipped, THE SYSTEM SHALL keep the result row instead of deleting it.
