# Batch processing — what comes back

`rules.md` says what the feature must do. This file says **how the rule set
fails**: the complaints that return, and the couplings that make fixing one of
them break another.

Two readings:

- **R** — a symptom a user can report. Each one has a mechanism, a rule that now
  holds it, and a condition under which it returns.
- **C** — a coupling: one input read by several subsystems, so a change aimed at
  one of them lands in all of them.

A change is not finished until it says which R it is about and which C it
touches. `decisions/` records the ones that needed a judgement, not a fix.

## R — the complaints that return

| ID | Symptom | Mechanism | Held by | Comes back if | Source |
| --- | --- | --- | --- | --- | --- |
| R1 | A rerun leaves `name (1).jpg` beside the result | The new result was inserted while the old one still held the plain name | `REP-1`: park, delete, then rename | A writer inserts a result before superseding the old one | `3c827fe54` |
| R2 | A result deleted from the album still offers "replace original" | A deleted file leaves nothing for the change cursor, so the result row outlives its file | `HOU-1`: reconcile on page and banner open | A new surface reads rows without reconciling first | `25a3f5a19`, `3c827fe54` |
| R3 | A replaced original loses capture time and location | Re-encoding drops EXIF | `RUN-9`, `FR-8`: the bake runner copies the source's tags onto the result | A new output path writes bytes without the EXIF copy | `3c827fe54` |
| R4 | A PNG result is still named `.jpg` | The bytes were replaced but the source row kept its name and MIME | `APP-3`: update name and MIME when the format changed | A writer replaces bytes only | `3c827fe54` |
| R5 | A cancelled run "loses" the photos it finished | Rows were written only when the whole job ended | `REC-1`: record on `itemDone` | Recording moves back to `jobDone`, or a caller does not await `recordsSettled` | `0bd4476aa`, `3c827fe54` |
| R6 | Replace fails silently on Android 11+ | Scoped storage refuses the write until the user grants access | `APP-4`: one write request before the batch | A new caller writes without requesting access | `3c827fe54`, `2afb33613` |
| R7 | A share copy has no record or thumbnail | The recorder accepted only the results root | `REC-12`, `REC-13`: both feature roots record; the page asks the platform for a fresh URI | The gate is tightened back to the results root, or the page trusts only the app table | `0020` |
| R8 | The results album is not in the album list after the first run | The folder was never pinned, so the collection source never listed it | `CLS-6`: claim the pin once, before pinning | The pin is moved after an await that can fail, or the claim is not written | `3c827fe54` |
| R9 | A `-to-remove` file stays visible | The cleanup was interrupted between the rename and the delete | `HOU-2`: prune parked files after a run | The rename/delete sequence changes, or the prune is removed | `3c827fe54` |
| R10 | A profile's action has no row in the run sheet | The sheet owns one row per runnable tool; a kind the sheet does not offer is ignored | `PRF-5`, `PRF-7`: join on kind, drop what is unknown | A tool is added natively without a catalog entry, or the catalog shrinks | `3c827fe54` |
| R11 | A moved result keeps a URI that no longer resolves | A move can give the file a new MediaStore id | `REC-8`: rewrite the row after the transfer | A move path skips `_syncAfterTransfer` | `239ea4a40`, `3c827fe54` |
| R12 | The share folder grows without limit | Retention never runs, or it runs against capture time so a fresh copy of an old photo counts as old | `SHR-9` … `SHR-13`: prune before a run and when the settings page opens, by modified time | A new share entry point skips the prune, or the cutoff moves to `bestDate` | copy & share |
| R13 | The explainer returns after it was dismissed | The marker went to preferences (cleared by a reset) or was never written | `SHR-18`: an `appMeta` marker, written after the dialog | The marker moves to `SharedPreferences`, or the dialog is shown again before the marker is written | copy & share |
| R14 | Retention deletes a batch result or a source | The prune read a broader scope or walked storage | `SHR-12`: only the share folder's direct children, from the app table | The prune is pointed at the results folder, or a storage walk replaces the table read | copy & share |
| R15 | Two share runs collide as `name (1).jpg` | Share has no supersede pass, so the plain name was reused | `SHR-8`: share always names copies `{name}_{date}` | The share output copies the batch name pattern | copy & share |
| R16 | The batch sheet ignores the app theme and the post-run snackbar never appears | A batch view imported `package:flutter/material.dart`, and the fork's Material is a separate copy: `Theme.of` and `ScaffoldMessenger.of` resolve by exact type, so the app's theme and messenger are invisible | `UI-4`: every batch view imports `material_ui`, and the rule check refuses the other import (`C13`) | A new batch view copies an upstream `flutter/material` import | copy & share |
| R17 | Removing a footer leaves a seam or eats the picture | The footer's band percentage is relative to the body, while a removal percentage measured on the whole result is smaller by the band | `RUN-14`: both percentages mean "band relative to the body left behind" | The trim formula is changed to a share of the total height, or only one side is updated | footer tools |
| R18 | A mixed batch reports a wall of failures | A photo without a footer is not a failure, but the executor had only done/failed outcomes | `RUN-17`: `itemSkipped` is counted separately and writes no row | A new conditional tool reports "nothing to do" as `itemFailed`, or the Dart reader drops `itemSkipped` | footer removal |
| R19 | A timestamp-only run loses quality | The chain went through decode and encode although no tool needed pixels | `RUN-16`: copy the bytes when the format is kept and no pixel tool is enabled | The byte-copy path is removed, or a new pixel tool is not added to `needsPixels` | `0017` |
| R20 | The share banner offers to overwrite the original with a temporary copy | Both output roots share one banner and one pending list, so the share folder inherited the batch folder's decisions | `UI-12`: the banner hides replace when its directory is the share tree | A new banner surface scopes by rows alone and forgets which output folder it belongs to | `0031` |
| R21 | A long press in the results album highlights the row below the finger, or nothing near a section boundary | The waiting card is a sliver above the grid, but the press was mapped from the app bar plus a page-measured header, so the card's extent shifted every press | `UI-13`: the origin comes from the sectioned sliver's `precedingScrollExtent` | A page-supplied height replaces the render-derived origin, or a sectioned sliver stops publishing its origin | `0034` |
| R22 | A banded photo is skipped even though the text is still visible | An earlier crop consumed the outer padding and left the text flush with the edge; the detector required a blank row outside the label | `RUN-15`: a text block with glyph gaps is accepted at row zero, while a solid block is not | The outer-margin guard returns, or the glyph-run check is replaced by a margin check | `0037` |
| R23 | The failure window disappears before the user can read which file failed | Auto-close ran at `jobDone`, before the Dart stage and the reasons were known, and the done summary hid the failed count | `RUN-22`, `RUN-23`: a report with issues stays, the failed count shows, and `chainSettled` gates auto-close | Auto-close returns to the raw terminal state, or the issue list is reduced to a count | `0036` |
| R24 | Copied names paste as one dense block | The list was joined with a single newline and the setting lived only in code | `RUN-20`: `blankLineBetween` defaults on and is stored on the tool | The separator is hardcoded again, or an old profile without the key is read as off | `0035` |
| R25 | A default tool album returns after the user unpinned it | The results auto-pin fired on the first run although the pin list had started from the defaults | `CLS-6`, `CLS-9`: the provenance flag stops the auto-pin | A default pin is written on top of a stored list without recording its provenance | defaults |

## C — the couplings

| ID | Shared input | Readers | Safe change | Source |
| --- | --- | --- | --- | --- |
| C1 | `sourceUri` | record, supersede, replace, move back, write-access request | Change what a reader does with it, never what it means. A move can invalidate it; the row's source is a snapshot, not a live identity | `3c827fe54` |
| C2 | `resultUri` | thumbnail lookup, replace, move back, rename, prune | Always rewrite it through `updateResultLocation` after a rename or move; never cache it across a file operation | `3c827fe54` |
| C3 | `BatchOutput.relativePath` | run sheet, native output spec, recorder gate, share flow, retention scope | Accept exactly the two feature roots; reject anything else, and scope supersede to the same root | `3c827fe54`, copy & share, `0020` |
| C4 | The results path | Dart constant, Kotlin default, ARB label, album classification, pin filter | Change `batchResultsRelativeRoot` and the native default together; the ARB label is display text and must match | `3c827fe54` |
| C5 | `itemDone` | progress counters, last-output display, recorder queue | Add fields, never move recording to another event; the queue is what keeps rows in item order | `3c827fe54` |
| C6 | `_syncAfterTransfer` | rename (supersede) and move (move back) | Treat both as a transfer: update the row when the id survives, insert and drop otherwise | `3c827fe54`, `e6c76c8f1` |
| C7 | `status` | `getPending`, `getPendingBySource`, prune, banner count | Only `pending` is written in v1; a new value needs a query audit, not just a column write | `3c827fe54` |
| C8 | `batchSettings` | recorder, run sheet, settings page, share retention, explainer marker | Keep the injectable override for tests; the process-wide instance is for the app | `3c827fe54`, copy & share |
| C9 | Profile `kind` | profile store (seed origin only), the three binding keys, every picker | The pool is global; a new entry point adds a binding in `appMeta`, not a partition or a table | `3c827fe54`, copy & share, `0021` |
| C10 | The output root | run sheet, native output spec, recorder gate, album classification, retention scope | Change a constant and its predicate together; the two roots must stay disjoint | copy & share |
| C11 | A copy's modified time | retention cutoff, media scan, album sorting | Expiry uses `dateModifiedMillis`; `bestDate` is the photo's capture time, which a copy inherits | copy & share |
| C12 | `appMeta` markers | results pin claim, share explainer | Write the marker before the effect it guards, and keep it out of the preference reset | `3c827fe54`, copy & share |
| C13 | The Material library | every batch view, the app theme, the scaffold messenger, dialogs and sheets | Import `package:material_ui/material_ui.dart` in a batch view; `Theme.of` and `ScaffoldMessenger.of` match by exact type, so `package:flutter/material.dart` paints the fallback theme and never reaches the app's messenger | copy & share |
| C14 | Footer band geometry | footer tool, trim tool, detector, `FooterSpec`/`FooterTrimSpec` | The add and remove percentages are the same measurement of the body; a new band tool must use it too | footer tools |
| C15 | The section layout origin | selection hit test, item tracker pivot, every sliver a page puts above the sections | Derive it from the sectioned sliver's `precedingScrollExtent`; never reintroduce a page-measured header height, and keep the sliver as a direct child of the scroll view | `0034` |
| C16 | The reason-code vocabulary | native `BatchItemOutcome`, the channel `message`, `BatchIssue`, the report rows | Add a code to both sides and its ARB key; never display a raw message, and keep an unknown code on the generic fallback | `0036` |
| C17 | The pin list provenance | `pinnedFilters` getter fallback, the setter's first-write marker, the results auto-pin guard | The default fallback applies only while the key is absent; the first write records its provenance, and the auto-pin reads it | A new reader writes defaults into the key without going through the setter, or the flag is cleared while the list remains | default pins |

## C14 — One share folder, two output identities

`share` and `wallpaper` write to `Pictures/aves_copied_to_share`. The folder is
shared; the identity is not. Cleanup, supersede, the result banner and the
cleanup tag scope by `sinkId`, never by path. A path comparison would let the
wallpaper shortcut delete a share copy that is still about to be sent. Regression:
`batch_cleanup_service_test#two sinks sharing a folder do not clean each other`.

## C18 — One destination, one record identity

The destination is the Output action, and a result row is only valid while its
file matches. Three places must agree: `BatchOutput` (folder, time, mode),
`BatchResult.matchesFile` (size and modification time) and the cleanup/recording
gate (`countsForCleanup`). Adding a writer that records a result without its
size/time, or a cleanup path that deletes by URI alone, breaks the guarantee
that the feature never deletes a file it did not write. Regression:
`batch_cleanup_service_test#a same-named replacement is marked invalid instead of deleted`.
