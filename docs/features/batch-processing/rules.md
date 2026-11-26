# Batch processing — rule register

One row per case the feature has to get right. A behaviour that is not listed
here is a side effect nobody has named yet.

Columns:

- **Case** — the situation, in one line.
- **Evidence** — what the row has to show for the behaviour to be allowed.
- **Behaviour** — what the feature must do. Normative; `design.md` holds the
  invariants behind it.
- **Why** — the commit that made this a rule, then the sentence. No real path,
  title or account name.
- **Coverage** — `;`-separated tokens in one cell:
  - `F:<test file stem>#<test name>` — the test exists and fails when the rule
    breaks. `scripts/check-batch-rules.ps1` resolves every token.
  - `M` — needs a human on a device; the step is in `testing.md`.
  - `-:<reason>` — deliberately unfalsified.

A rule that stops being true is **superseded**, not deleted: keep the row, mark
it `superseded by <ID>` and leave the coverage that used to hold it.

## Run

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| RUN-1 | Output location | The job's output spec names the results folder | WHEN a run starts, THE SYSTEM SHALL write every output below `Pictures/aves_batch_results` | `0bd4476aa`: a run is non-destructive by construction | `F:batch_action_test#sends the default output folder` |
| RUN-2 | Selection filter | Only standard images reach the job | WHEN the selection holds videos or RAW files, THE SYSTEM SHALL drop them before building the job | `0bd4476aa`: batch uses the standard image decode path; RAW development is not ported | `F:batch_run_controller_test#runs only on standard images, skipping videos and RAW` |
| RUN-3 | Chain order | The job's tool list follows the sheet | WHEN several tools are enabled, THE SYSTEM SHALL send them in the sheet's order and SHALL drop disabled ones | `0bd4476aa`: tools describe pipeline work, so order is the user's | `F:batch_action_test#drops disabled actions from the native job` |
| RUN-4 | Cancellation | Finished results survive | WHEN a run is cancelled, THE SYSTEM SHALL keep every result already written and SHALL report the rest as failed or cancelled | `0bd4476aa`: cancellation is checked before each item, never mid-write | `M` |
| RUN-5 | Item failure | One bad item does not stop the job | WHEN an item fails, THE SYSTEM SHALL report it and SHALL continue with the next item | `0bd4476aa` | `M` |
| RUN-6 | Unknown tool | An older build ignores a newer tool | WHEN the job names a tool this build does not know, THE SYSTEM SHALL skip that tool and run the rest | `0bd4476aa`: a profile outlives a build | `-:native registry, no host fixture` |
| RUN-7 | Tool id contract | The spec carries the native id | WHEN a job is built, THE SYSTEM SHALL send each tool's native id rather than its Dart enum name | `0bd4476aa`: the id is the only contract with `BatchToolRegistry` | `F:batch_action_test#tool spec uses the native tool id` |
| RUN-8 | Footer default | Empty footer text means the file name | WHEN the footer has no text, THE SYSTEM SHALL draw the final file name | `0bd4476aa` | `F:batch_action_test#footer defaults to the automatic file name` |
| RUN-9 | Result metadata | A result keeps the source's capture metadata | WHEN a result is written, THE SYSTEM SHALL copy the source's capture time, camera and location onto it | `3c827fe54`: a re-encode has no EXIF of its own | `-:native bake runner, no host fixture` |
| RUN-10 | Decoder fallback orientation | The platform decoder returns an unrotated bitmap | WHEN the bitmap comes from the platform decoder fallback, THE SYSTEM SHALL apply the source's EXIF orientation before the result's EXIF is rewritten to `NORMAL` | `d60af1332`: skipping it bakes the rotation into the wrong pixels for good | `-:native RefraBakeRunner, no host fixture` |
| RUN-11 | Stream close cancels | The progress subscription closes while the job writes | WHEN the progress stream closes, THE SYSTEM SHALL mark the running job cancelled, and SHALL clear the id only when the job ends | `d60af1332`: closing used to revoke a cancellation that had just been requested | `-:native BatchStreamHandler, no host fixture` |
| RUN-12 | Unknown tool setting | A known tool receives an unknown setting | WHEN a tool receives a setting this build does not recognise, THE SYSTEM SHALL fail the item instead of producing an unadjusted image | `d60af1332`: a silent default hides a broken profile | `-:native BatchTools, no host fixture` |
| RUN-13 | Footer extension | The automatic label shows the name without its extension | WHEN the footer has no explicit text, THE SYSTEM SHALL draw the file name without a known image extension unless the extension is asked for | the band is a label, not a file listing; `2024.05.vacation` stays intact | `F:batch_action_test#footer drops the extension unless it is asked for` |
| RUN-14 | Footer removal is the inverse | A manual band height takes back the band the footer added | WHEN the removal uses a fixed height, THE SYSTEM SHALL crop that percentage of the body left behind, the same meaning the footer tool uses | adding 8% and removing 8% must return the original size | `-:native FooterBandDetectorTest#an eight percent band is the inverse of the footer tool` |
| RUN-15 | Footer detection is per image | A plain edge is not cropped | WHEN removal detects automatically, THE SYSTEM SHALL measure each image and SHALL crop only a band with a centred text signature | a white border or a white wall is not a filename footer | `-:native FooterBandDetectorTest, run by Gradle` |
| RUN-16 | No-op run copies bytes | A chain that needs no pixels stays lossless | WHEN the only enabled tool is refresh time and the output format is kept, THE SYSTEM SHALL copy the source bytes into the result instead of re-encoding, and SHALL apply the timestamp tool afterwards | a "copy with fresh dates" must not lose quality | `-:native RefraBakeRunner byte copy, no host fixture` |
| RUN-17 | No band means skipped | A photo without a footer is not rewritten | WHEN automatic removal finds no band, THE SYSTEM SHALL report the item as skipped and SHALL NOT record a result | a mixed batch must not look like a wall of failures | `F:batch_run_controller_test#a skipped item is counted but never recorded` |
| RUN-18 | Completion dialog closes itself | The progress dialog is not a decision | WHEN the controller reaches a terminal state, THE SYSTEM SHALL close the progress dialog without waiting for a tap, while keeping Cancel available until then | `0022`: the result feedback was stuck behind a dialog nobody needed to dismiss | `F:batch_progress_dialog_test#the dialog closes by itself when the job is done` |
| RUN-19 | Drag reorders the chain | The saved order is the native order | WHEN the user long-presses an action and moves it, THE SYSTEM SHALL send the tools in the new order and SHALL remember it for the next sheet | `0022`: the default is a product choice, not a fixed catalog | `F:batch_action_test#a downward drag inserts after the removed item`; `F:batch_settings_test#round-trips the global action order` |

## Recording

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| REC-1 | Record on finish | One row per finished item | WHEN the native side reports `itemDone`, THE SYSTEM SHALL record the result | `3c827fe54`: the row is what makes a result actionable | `F:batch_run_controller_test#records only items the native side finished` |
| REC-2 | No row for unfinished items | A failed or cancelled item has no row | WHEN an item fails or a run is cancelled, THE SYSTEM SHALL NOT record that item | `3c827fe54`: a row for a missing file would offer actions on nothing | `F:batch_run_controller_test#records only items the native side finished` |
| REC-3 | Recorded facts | The row carries the assigned name, path, size and MIME | WHEN a result is recorded, THE SYSTEM SHALL store the facts the MediaStore assigned | `3c827fe54`: a guessed name diverges from the `(1)` suffix the store may add | `F:batch_results_service_test#records a result with its source and the actions that produced it` |
| REC-4 | Batch boundary — superseded by REC-12 | A run to another folder leaves the table empty | WHEN a run writes outside the results folder, THE SYSTEM SHALL NOT record its output | `3c827fe54`: the output path is the batch/share boundary | `F:batch_results_service_test#ignores a run that writes outside the results folder` |
| REC-5 | Action chain | The row keeps the chain that produced it | WHEN a result is recorded, THE SYSTEM SHALL store the action chain as profile JSON | `3c827fe54`: a result must be explainable after the sheet is gone | `F:batch_results_service_test#records a result with its source and the actions that produced it` |
| REC-6 | Record failure | The file exists even if the row does not | WHEN recording fails, THE SYSTEM SHALL log it and SHALL NOT fail the run | `3c827fe54`: a database error must not hide a finished file | `F:batch_run_controller_test#a failing recorder does not fail the run` |
| REC-7 | Listing order | The page lists newest first | WHEN results are listed, THE SYSTEM SHALL order them newest first | `3c827fe54`: the most recent run is the one the user is looking for | `F:batch_result_store_test#lists results newest first` |
| REC-8 | Location follows the file | A rename rewrites the row | WHEN a result is renamed, THE SYSTEM SHALL rewrite its URI, path, name, MIME and size | `3c827fe54`: a rename gives the file a new MediaStore id | `F:batch_result_store_test#rewrites where a result lives` |
| REC-9 | Row deletion | Rows are removed by id | WHEN a result is applied or gone, THE SYSTEM SHALL delete its row | `3c827fe54`: a tombstone would still render and still count | `F:batch_result_store_test#deletes rows by id` |
| REC-10 | Name extension | A template produces a name with a dot in it | WHEN a result name already ends with a known image extension, THE SYSTEM SHALL not append another; a dot elsewhere is not an extension | `d60af1332`: `2024.05.vacation` used to be saved without one | `-:native RefraBakeRunner, no host fixture` |
| REC-11 | Read-back retry | The assigned row is fresh | WHEN `SIZE` or `DATA` is not filled yet, THE SYSTEM SHALL retry the read-back before recording the result | `d60af1332`: a fresh result used to be stored as 0 bytes and pathless | `-:native RefraBakeRunner, no host fixture` |
| REC-12 | Both output roots are recorded | A share copy has the same row as a batch result | WHEN a run finishes an item below either feature-owned root, THE SYSTEM SHALL record it in the same table | `0020`: a share copy is still a result the user may decide to keep | `F:batch_results_service_test#records a copy & share run in the same table`; `F:batch_run_controller_test#a share-target item reaches the recorder with the share output` |
| REC-13 | Thumbnail fallback | A just-written copy has no app row yet | WHEN a recorded result URI is not in the app's table, THE SYSTEM SHALL ask the platform for its entry before showing a placeholder | `0020`: the results page must show what the run just wrote | `F:batch_results_service_test#entriesForResults falls back to the platform for a copy the scanner has not indexed`; `F:batch_results_view_test#a share copy row shows a thumbnail` |
| REC-14 | Supersede stays in its root | A share run never parks a batch row | WHEN a result supersedes older pending results of its source, THE SYSTEM SHALL only consider rows under the same output root | `0020`: two lifecycles now share one table | `F:batch_results_service_test#a share run does not supersede a batch result of the same source` |

## Repeat runs

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| REP-1 | Replace previous | One pending result, plain name | WHEN a source is processed again in replace-previous mode, THE SYSTEM SHALL park the older file as `<name>-to-remove`, give the new one the plain name, then delete the parked file | `3c827fe54`: writing before parking makes the MediaStore add `(1)` | `F:batch_results_service_test#replace-previous parks and deletes the older result, then frees its name` |
| REP-2 | Supersede failure | No file is lost | WHEN parking or deleting the older result fails, THE SYSTEM SHALL leave both files in place | `3c827fe54`: a half-finished cleanup must not delete the only copy | `F:batch_results_service_test#leaves both files when the superseded result cannot be deleted` |
| REP-3 | Keep versions | Every version stays pending | WHEN keep-versions is selected, THE SYSTEM SHALL name results `{name}_{date}` and SHALL keep every version pending | `3c827fe54` | `F:batch_results_service_test#keep-versions leaves both results pending` |
| REP-4 | Supersede scope | Applied results are never touched | WHEN a source has an older result, THE SYSTEM SHALL supersede only the pending ones | `3c827fe54`: an applied result no longer has a row | `F:batch_result_store_test#finds older pending results of one source` |

## Applying

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| APP-1 | Replace | Source bytes change, result file is consumed | WHEN the user confirms replace, THE SYSTEM SHALL overwrite the source bytes in place and SHALL delete the result file | `3c827fe54` | `F:batch_results_service_test#replacing a source consumes its result and keeps the row count honest` |
| APP-2 | Replace failure | The row stays pending | WHEN a replacement fails, THE SYSTEM SHALL keep the row pending | `3c827fe54`: the user can retry or move it back | `F:batch_results_service_test#a failed replacement keeps the result pending` |
| APP-3 | Format change | The source row takes the result's name and MIME | WHEN the result uses another format, THE SYSTEM SHALL update the source row's name and MIME type and SHALL keep its date columns | `3c827fe54`; `239ea4a40`: a row update is cheaper and safer than a rescan | `-:native BatchResultFiles, no host fixture` |
| APP-4 | Write access | One request before the first write | WHEN a replacement needs scoped-storage access, THE SYSTEM SHALL request it once for the whole selection before writing | `3c827fe54`; `2afb33613`: lazy escalation, one prompt per batch | `F:batch_results_service_test#replacing a source consumes its result and keeps the row count honest` |
| APP-5 | Move back | Files land in the source folder | WHEN the user confirms move back, THE SYSTEM SHALL move each result into its source directory and SHALL rename on a name conflict | `3c827fe54`; `e6c76c8f1`: a transfer must never overwrite a same-named file | `F:batch_results_service_test#moving back uses the source folder and renames on conflict` |
| APP-6 | No move into the results tree | A result whose source is the results folder cannot move back | WHEN a result's source directory is inside the results tree, THE SYSTEM SHALL NOT offer move back | `3c827fe54`: moving a copy into the folder it already lives in only renames it | `-:model predicate, no fixture` |

## Housekeeping

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| HOU-1 | Vanished result | The row disappears with the file | WHEN the results page or banner opens, THE SYSTEM SHALL drop rows whose result file no longer exists | `25a3f5a19`: a deleted file leaves nothing for the change cursor, so the row outlives it | `F:batch_results_service_test#prunes rows whose result file disappeared` |
| HOU-2 | Parked leftovers | No `-to-remove` file survives a later run | WHEN a run finishes, THE SYSTEM SHALL delete the parked files it knows about | `3c827fe54`: an interrupted cleanup leaves a visible file | `F:batch_results_service_test#deletes parked files left by an interrupted cleanup` |
| HOU-3 | Fresh result | A just-written result is not pruned | WHEN a result is not in the app's table yet, THE SYSTEM SHALL ask the platform before dropping it | `3c827fe54`: the scanner lags behind the write | `F:batch_results_service_test#asks the platform before pruning a fresh result` |

## Classification

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| CLS-1 | Path recognition | The results root is recognised on any volume and case | WHEN a directory path names the results folder, THE SYSTEM SHALL recognise it as the results tree | `3c827fe54` | `F:batch_paths_test#recognizes the results folder on any volume and case` |
| CLS-2 | Subfolders | A subfolder belongs to the tree | WHEN a directory lies below the results root, THE SYSTEM SHALL treat it as part of the tree | `3c827fe54` | `F:batch_paths_test#recognizes a subfolder of the results tree` |
| CLS-3 | Sibling prefix | `..._old` is not the results folder | WHEN a path only shares the root's prefix, THE SYSTEM SHALL NOT treat it as the tree | `3c827fe54`: a prefix match would capture an unrelated album | `F:batch_paths_test#does not match a sibling folder with the same prefix` |
| CLS-4 | Relative spec | The batch/share boundary is exact | WHEN the output spec is exactly the results folder, THE SYSTEM SHALL accept the run as a batch run | `3c827fe54` | `F:batch_paths_test#recognizes the relative output spec exactly` |
| CLS-5 | Banner scope — superseded by UI-9 | No banner outside an output album | WHEN the visible filters are not exactly one output album, THE SYSTEM SHALL NOT show the banner | `3c827fe54`: the banner offers to overwrite originals; previously `F:batch_view_scope_test#shows the banner only in the results folder view` | `-:superseded by UI-9` |
| CLS-6 | One-time pin | Unpinning sticks | WHEN the results folder was pinned once, THE SYSTEM SHALL NOT pin it again | `3c827fe54`: a user who unpins must not be overruled | `-:needs a settings fixture` |
| CLS-7 | App classification | The folder groups under Apps | WHEN the results folder is listed, THE SYSTEM SHALL classify it as an app album | `3c827fe54`; `bc6f41611`: the staging tree set the precedent | `-:one-line branch in android_file_utils, no fixture` |

## Profiles

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| PRF-1 | Seed | One default profile per role | WHEN any preset picker opens, THE SYSTEM SHALL ensure one default preset per role | `3c827fe54`: the sheet must have a starting point | `F:batch_result_store_test#seeds all three defaults once in one global list` |
| PRF-2 | Kinds — superseded by PRF-13 | Batch and share do not mix | WHEN profiles are listed, THE SYSTEM SHALL return only the requested kind | `3c827fe54`: copy & share will reuse the table; previously `F:batch_result_store_test#keeps kinds apart` | `-:superseded by PRF-13` |
| PRF-3 | Active — superseded by PRF-14 | Activation is exclusive | WHEN a profile is activated, THE SYSTEM SHALL deactivate the others of its kind | `3c827fe54`; previously `F:batch_result_store_test#activating one profile deactivates the others` | `-:superseded by PRF-14` |
| PRF-4 | Delete | Only the row is removed | WHEN a profile is deleted, THE SYSTEM SHALL remove only its row | `3c827fe54`: photos are not configuration | `F:batch_result_store_test#deletes a profile without touching the files` |
| PRF-5 | Join on kind | Unknown rows are ignored | WHEN a profile holds an action this build cannot show, THE SYSTEM SHALL ignore that action and apply the rest | `3c827fe54`: the sheet owns one row per runnable tool | `F:batch_run_sheet_test#ignores a profile action this build cannot show` |
| PRF-6 | Round-trip | Kind, settings and the disabled flag survive | WHEN a chain is saved and reloaded, THE SYSTEM SHALL keep its kind, settings and disabled flag | `3c827fe54`: a profile is configuration, not a run | `F:batch_action_test#round-trips a filter action through JSON`; `F:batch_action_test#keeps the disabled flag through JSON` |
| PRF-7 | Unknown action | A newer profile still opens | WHEN a stored action names a kind this build does not know, THE SYSTEM SHALL drop that action and keep the rest | `3c827fe54`: a profile outlives a build | `F:batch_action_test#ignores an unknown action kind` |
| PRF-8 | Starter presets | A preset fills the sheet but is not stored | WHEN the user picks a built-in preset, THE SYSTEM SHALL apply its chain, disable the other rows, and SHALL NOT write a profile until the user saves one | `0016`: a new install must not start from a hidden preset | `F:batch_presets_test#every preset follows the run sheet tool order` |
| PRF-9 | Footer preset scope | The footer preset leaves the dates alone | WHEN the footer preset is applied, THE SYSTEM SHALL NOT enable the timestamp tool | `0014`: a visual change is not a "newest photo" run | `F:batch_presets_test#the footer preset leaves the dates alone` |
| PRF-10 | Three independent kinds — superseded by PRF-14 | The normal and grouped wallpaper presets never share a row | WHEN one share kind is saved, THE SYSTEM SHALL leave the other kind's chain untouched | `0019`: the grouped wallpaper button owns its own preset | `F:batch_result_store_test#editing one seed leaves the other untouched` |
| PRF-11 | Share default chain | The share roles start from a fresh date | WHEN a share-role seed is created, THE SYSTEM SHALL enable refresh time | `0018`: the shortcut is a no-op copy with a new date | `F:batch_result_store_test#the share and grouped seeds start from refresh time` |
| PRF-12 | Seeded share upgrade | An untouched old default becomes useful | WHEN the seeded share profile still has an empty chain, THE SYSTEM SHALL upgrade it to refresh time without rewriting a user profile | `0018`: old installs must get the new default without losing custom chains | `F:batch_result_store_test#the untouched seeded share profile is upgraded to refresh time` |
| PRF-13 | One global pool | Every picker lists every preset | WHEN a preset picker opens, THE SYSTEM SHALL list the whole table, not one entry point's rows | `0021`: a preset is a parameter, not a per-shortcut store | `F:batch_preset_service_test#seeds the three defaults into one global list` |
| PRF-14 | Per-entry binding | The shortcuts start from different rows by default | WHEN a shortcut runs without an explicit preset, THE SYSTEM SHALL read the id bound to its entry point; the same row MAY serve several entry points | `0021`: independence comes from the binding, not from partitioning the table | `F:batch_preset_service_test#each entry point keeps its own bound preset`; `F:batch_preset_service_test#the same preset can serve two entry points without a copy` |
| PRF-15 | Seed names follow the role | The three seeds are not all "Default" | WHEN a seeded preset has no user name, THE SYSTEM SHALL label it Default, Share copy, or Wallpaper copy from its stable id | `0021`: the shortcut name is what the user recognizes | `F:batch_share_settings_page_test#lists every preset in the global pool` |
| PRF-16 | Adding is global | A new preset is offered everywhere | WHEN a preset is saved from any entry point, THE SYSTEM SHALL make it selectable from every picker | `0021`: the pool is shared even though the defaults are not | `F:batch_result_store_test#a preset added from one origin is in the global list` |
| PRF-17 | Deleting clears bindings | No shortcut points at a removed row | WHEN a bound preset is deleted, THE SYSTEM SHALL clear every binding that referenced it and SHALL NOT resurrect it on the next read | `0021`: a stale id must not silently run an empty chain | `F:batch_preset_service_test#deleting a bound preset clears the binding and does not resurrect it` |
| PRF-18 | Legacy active migration | An old install keeps its chosen chain | WHEN the pool is read before bindings exist, THE SYSTEM SHALL turn each role's old active row into its binding once | `0021`: upgrading must not reset a user's selection | `F:batch_preset_service_test#migrates the old active row into the binding once` |

## Run target

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| TGT-1 | Two targets | The sheet offers the results and share folders | WHEN the run sheet opens, THE SYSTEM SHALL offer Batch results and Share copy and SHALL show the target folder | `0018`: one engine, two destinations | `F:batch_run_sheet_test#the target selector offers the results and share folders` |
| TGT-2 | Share retention shown | The share target shows its cleanup | WHEN the share target is selected, THE SYSTEM SHALL show the folder and the retention; WHEN the results target is selected, THE SYSTEM SHALL show no expiry | `0018`: only the share folder is temporary | `F:batch_run_sheet_test#the target selector offers the results and share folders` |
| TGT-3 | Share preset kind — superseded by PRF-13 | The share target lists only share presets | WHEN the share target is selected, THE SYSTEM SHALL load the `share` kind, never the grouped wallpaper kind | `0019`: the preset lists stay independent; previously `F:batch_result_store_test#editing one share kind leaves the other untouched` | `-:superseded by PRF-13` |

## Schema

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SCH-1 | Upgrade | A v16 database gains the tables | WHEN a v16 database opens, THE SYSTEM SHALL create the batch tables and indexes | `3c827fe54`: the feature needs durable bookkeeping | `F:migration_v17_test#a v16 database upgrades to v17 with the batch tables and indexes` |
| SCH-2 | Fresh install | A fresh v17 database matches | WHEN a fresh database is created, THE SYSTEM SHALL create the same tables and indexes | `3c827fe54`: a fresh install must not differ from an upgrade | `F:migration_v17_test#a fresh v17 database has the same tables and indexes` |

## Results UI

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| UI-1 | No delete | The menu has no delete entry | THE SYSTEM SHALL NOT offer a delete action in the batch results UI | `3c827fe54`: album multi-select already deletes | `F:batch_results_view_test#the menu offers no delete action` |
| UI-2 | Not now | Hiding is not a decision | WHEN the user chooses "not now", THE SYSTEM SHALL collapse the banner and SHALL keep every row pending | `3c827fe54`: hiding is not a decision | `F:batch_results_view_test#not now collapses the banner and keeps the rows pending` |
| UI-3 | Range gesture | A long press flips the interval | WHEN the user long-presses a result after tapping another, THE SYSTEM SHALL apply the shared XOR-range rule | `3c827fe54`; the gesture itself is owned by `features/selection_xor` | `-:shared selection_xor suite` |
| UI-4 | App theme and messenger | The sheet, dialogs and snackbars follow the app theme and show up | THE SYSTEM SHALL build every batch view with the app's Material library | copy & share: two Material copies resolve `Theme.of` and `ScaffoldMessenger.of` by exact type, so the rule check refuses the other import (`C13`) | `M` |
| UI-5 | Results album entry | The results page can jump to the folder it owns | WHEN the user asks to open the results album, THE SYSTEM SHALL open the results folder as a collection | the page is a bookkeeping list; browsing, sharing and selecting happen in the album | `F:batch_results_view_test#the menu opens the results album` |
| UI-6 | Show in album | A photo can be located in its stored album | WHEN the viewer's "show in album" action is used, THE SYSTEM SHALL open the photo's stored album and highlight it | the same locate behaviour the gallery already uses for search hits and moved entries | `M` |
| UI-7 | Waiting card reopens | Hiding is reversible | WHEN the user chooses "not now", THE SYSTEM SHALL collapse the waiting card and keep a one-tap way back to its decisions | hiding a reminder is not a decision | `F:batch_results_view_test#not now collapses the banner and keeps the rows pending` |
| UI-8 | Share copy switches | The button, the normal shortcut and the grouped silence are separate choices | WHEN a share-copy switch is changed, THE SYSTEM SHALL persist it and read it back | `0018`: the normal action and the grouped pad have different defaults | `F:batch_settings_test#round-trips the share copy switches independently` |
| UI-9 | Banner scopes its rows | Each output album only acts on its own files | WHEN the banner is built for an output folder, THE SYSTEM SHALL list only rows whose result path is directly in that folder | `0020`: a global pending list would offer actions on files the user cannot see | `F:batch_view_scope_test#names either output folder as the banner scope`; `F:batch_results_view_test#each output album banner only counts its own rows` |

## Copy & share

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SHR-1 | Share root | The share folder is recognised on any volume and case | WHEN a directory path names the share folder, THE SYSTEM SHALL recognise it as the share tree | copy & share: the folder is app-owned and temporary | `F:batch_paths_test#recognizes the share folder on any volume and case` |
| SHR-2 | Share subfolders | A subfolder belongs to the share tree | WHEN a directory lies below the share root, THE SYSTEM SHALL treat it as part of the tree | copy & share: the tree, not one exact folder | `F:batch_paths_test#recognizes a subfolder of the share tree` |
| SHR-3 | Share sibling prefix | `..._old` is not the share folder | WHEN a path only shares the root's prefix, THE SYSTEM SHALL NOT treat it as the tree | copy & share: a prefix match would capture an unrelated album | `F:batch_paths_test#does not match a sibling folder with the same prefix` |
| SHR-4 | Share is not batch | The two roots stay disjoint | WHEN a path is inside the share tree, THE SYSTEM SHALL NOT treat it as the results tree, and the reverse | copy & share: the recorder gate depends on the two roots never overlapping | `F:batch_paths_test#does not treat the share folder as batch results` |
| SHR-5 | Share relative spec — superseded by REC-12 | The share output spec is exact | WHEN an output spec is exactly the share folder, THE SYSTEM SHALL treat it as share output and SHALL NOT record it as a batch result | copy & share: the relative path is the boundary before an absolute path exists | `F:batch_paths_test#recognizes the share relative output spec exactly` |
| SHR-6 | No batch row — superseded by REC-12 | A share run leaves the batch table empty | WHEN a share run finishes an item, THE SYSTEM SHALL NOT insert a batch result row | copy & share: share output has no replace or move-back decision; previously `F:batch_results_service_test#ignores a copy & share run` | `-:superseded by REC-12` |
| SHR-7 | App classification | The share folder groups under Apps | WHEN the share folder is listed, THE SYSTEM SHALL classify it as an app album | copy & share: it is temporary output, not a user album | `F:android_file_utils_test#app album classification` |
| SHR-8 | Share run wiring | Share output uses the share root and a dated name | WHEN a share run is built, THE SYSTEM SHALL write to the share root and name each copy `{name}_{date}` | copy & share: there is no supersede pass, so a plain name would collide | `-:run wiring, no host fixture` |
| SHR-9 | Retention removes old copies | Only files older than the cutoff are removed | WHEN a share copy is older than the configured retention, THE SYSTEM SHALL delete it permanently and remove its row | copy & share: the folder is temporary | `F:batch_share_service_test#removes only files older than the cutoff` |
| SHR-10 | Retention boundary | A file exactly at the cutoff survives | WHEN a share copy is exactly at the cutoff, THE SYSTEM SHALL keep it | copy & share: the boundary must be explicit, not incidental | `F:batch_share_service_test#keeps a file exactly at the cutoff` |
| SHR-11 | Unknown age | An unreadable modified time is not old age | WHEN a share copy's modified time is unknown, THE SYSTEM SHALL keep it | copy & share: deleting a fresh copy is worse than keeping an old one | `F:batch_share_service_test#keeps a file whose modified time is unknown` |
| SHR-12 | Retention scope | Batch results and sources are never candidates | WHEN retention runs, THE SYSTEM SHALL read only the share folder and SHALL NOT delete a batch result or a source | copy & share: the results lifecycle is separate | `F:batch_share_service_test#never removes a batch result or a source` |
| SHR-13 | Retention off | Off deletes nothing | WHEN retention is off, THE SYSTEM SHALL NOT read or delete any share copy | copy & share: "keep until I delete" is a real choice | `F:batch_share_service_test#does nothing when retention is off` |
| SHR-14 | Failed delete | A failed delete keeps the row | WHEN deleting a share copy fails, THE SYSTEM SHALL keep its row and report nothing removed | copy & share: the row is the only way to find the file again | `F:batch_share_service_test#a failed delete keeps the row and reports nothing removed` |
| SHR-15 | Retention setting | Only an offered value is honoured | WHEN the stored retention is not one of the offered values, THE SYSTEM SHALL fall back to the default | copy & share: a hand-edited row must not disable cleanup silently | `F:batch_settings_test#parses only an offered retention value`; `F:batch_share_settings_page_test#the retention radio group writes the chosen value` |
| SHR-16 | Retention round-trip | The choice survives a reload | WHEN the retention is changed, THE SYSTEM SHALL persist it and read it back | copy & share: the setting outlives the page | `F:batch_settings_test#round-trips the retention choice`; `F:batch_share_settings_page_test#the retention radio group writes the chosen value` |
| SHR-17 | Share profiles — superseded by PRF-13 | Only share profiles are offered | WHEN the share sheet or share settings page opens, THE SYSTEM SHALL seed and list only `share` profiles | copy & share: profiles are joined by kind; previously `F:batch_result_store_test#seeds one active default per kind`, `F:batch_result_store_test#keeps kinds apart`, `F:batch_share_settings_page_test#lists only share profiles` | `-:superseded by PRF-13` |
| SHR-18 | Explainer marker | The explainer is shown once per install | WHEN the explainer has been shown, THE SYSTEM SHALL NOT show it again after a preference reset | copy & share: the marker lives in `appMeta`, like the results pin | `F:batch_settings_test#remembers the share explainer once shown` |
| SHR-19 | No automatic share sheet | The run ends at the album | WHEN a share run finishes, THE SYSTEM SHALL offer to open the share album and SHALL NOT open a system share sheet | copy & share: the user may review or pick a subset first | `F:batch_share_done_snack_bar_test#offers to open the share album when a share run finishes` |
| SHR-20 | Explainer and settings entry | The first run explains the folder and offers settings | WHEN the user starts copy & share for the first time, THE SYSTEM SHALL show the explainer with a settings entry before the sheet | copy & share: the folder is temporary and not a backup | `F:batch_share_intro_dialog_test#explains the folder and offers settings before the sheet` |
| SHR-21 | Normal share confirmation | The shortcut confirms by default | WHEN the normal Share copy action runs, THE SYSTEM SHALL show its preset, target and cleanup first, unless the silent switch is on | `0018`: the shortcut is a batch run with a preset, not an invisible edit | `M` |
| SHR-22 | Grouped share preset — superseded by PRF-14 | The grouped pad reads its own binding | WHEN the grouped wallpaper pad runs Share copy, THE SYSTEM SHALL use the `groupedWallpaper` binding and SHALL NOT read the normal `share` binding | `0019`: the two shortcuts must not change each other; previously `F:batch_result_store_test#editing one share kind leaves the other untouched` | `-:superseded by PRF-14` |
| SHR-23 | Retention drops the record | An expired copy is not left actionable | WHEN retention removes a share copy, THE SYSTEM SHALL drop its result row on the next prune | `0020`: a row must not outlive its file | `F:batch_results_service_test#prunes a share row whose copy disappeared` |
