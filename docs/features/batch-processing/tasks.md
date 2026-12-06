# Batch processing — tasks

Open work, linked to the requirement and rule it serves. A task that changes
behaviour also updates `rules.md`; a task that changes a judgement adds a
`decisions/` record.

## Open

- [ ] **Native executor fixtures** (`RUN-4`, `RUN-5`). The cancellation and
      per-item failure rules are native; a host test would need an Android
      instrumentation harness. Accepted gap until one exists.
- [ ] **Device checklist.** The manual steps in `testing.md` (share explainer,
      share album, profile isolation, retention, cancellation) still need a run
      on a device; they are `M` in the register where no fixture can reach them.

## Done

- [x] Engine: tool registry, pipeline, executor, bake runner, channels
      (`0bd4476aa`).
- [x] Results: schema v17, recording, supersede, replace, move back, banner,
      results page, profiles, settings (`3c827fe54`).
- [x] Controller fixtures for the selection filter and the record trigger
      (`RUN-2`, `REC-1`, `REC-2`).
- [x] Rule register check script and the docs set.
- [x] Copy & share: share paths, run kind, share profiles, retention, entry
      points, one-time explainer and settings page (`FR-20` … `FR-24`).
- [x] Failure-path fixtures: supersede failure (`REP-2`), parked cleanup
      (`HOU-2`), fresh result (`HOU-3`), recorder failure (`REC-6`) in
      `batch_results_service_test.dart` and `batch_run_controller_test.dart`.
- [x] View fixtures: banner scope (`CLS-5`), no delete (`UI-1`), not now
      (`UI-2`), profile join (`PRF-5`), share explainer (`SHR-20`), share
      snackbar (`SHR-19`), retention group (`SHR-15`, `SHR-16`) and the share
      profile list (`SHR-17`) under `test/features/batch_ops/view/`.
- [x] Batch views import the app's Material library, so their dialogs, sheet and
      snackbars use the app theme and messenger (`C13`).
- [x] Footer controls: optional extension in the automatic label (`RUN-13`) and
      per-image band removal with a tolerance (`RUN-14`, `RUN-15`, `RUN-17`).
- [x] No-pixel runs copy the bytes and refresh the modified time for other apps'
      pickers (`RUN-16`, `PRF-9`, `0014`, `0017`).
- [x] Built-in presets fill the run sheet without becoming rows (`PRF-8`, `0016`).
- [x] Results navigation: open the results album, show a photo in its album from
      the viewer, and reopen the collapsed waiting card (`UI-5` … `UI-7`).
- [x] Native detector fixtures under
      `android/app/src/test/kotlin/.../features/batch/`.
- [x] Run history: ad-hoc normal-run recording (`HIS-1`), limit and prune
      (`HIS-2`), derived label and restore (`HIS-3`, `HIS-4`), clear (`HIS-5`),
      schema v22 (`SCH-3`) and the suggested preset name (`PRF-20`).
- [x] Preset identity: schema v23 description/serial (`SCH-4`), in-place update
      (`PRF-21`, `PRF-22`), serial mode (`PRF-23`), share panel rows and remember
      (`SHR-25`, `SHR-26`) and the `sample move` triage seeds (`ACT-6`).
- [x] Copy-name is a run-level Dart action: a chain that only copies names writes
      no result and reports the clipboard, and a no-output run no longer opens an
      empty results page (`RUN-27`, `0039`).

## Accepted gaps

- The native executor has no host test; `RUN-4`, `RUN-5` and `APP-3` are `M` or
  `-:` in the register. The clipboard write is Dart now: the name formatting is
  covered by `batch_names_test.dart`, the write itself stays `-:`/`M` until an
  instrumentation harness exists.
- The byte-copy path and the skip event are native and were verified on a device;
  their register rows stay `-:`/`M` until a harness exists.
- `status` keeps `applied` and `discarded` for a future tombstone, but v1 never
  writes them (`design.md` §11).
- The banner's "not now" collapse is not persisted; the rows stay pending and the
  reminder can always be reopened, which is the part that matters.
- Retention only sees share copies the scanner already imported. A copy written
  seconds ago has no row yet and is picked up by the next prune.
- Copy & share copies now share the results page and are recorded; the share
  album remains the surface linked by the snackbar (`0013`, `0020`).
- Presets are one global pool with per-entry bindings; the old per-kind active
  flag is migrated once and then ignored (`0021`).

## Output sinks and cleanup (v26)

- [x] `batch_sinks` table, seeds, store and migration.
- [x] `sinkId` on results, profiles and run history.
- [x] Sink-driven copy: empty chain + sink, clipboard-only + sink.
- [x] Cleanup by age OR capacity, direct-child gate, failed delete keeps the row.
- [x] Output time `now` / `sourceModified` and the source-time action.
- [x] Cleanup tag in the search assist.
- [ ] Device pass: MediaStore time writes and cleanup deletes (`M`).
- [ ] A daily housekeeping pass on app start (accepted gap; cleanup runs before
      and after a run and when the settings page opens).

## Destination and result identity (v27)

- [x] One Output action: sink / album copy / album move / none; legacy
      `fileCopy`/`fileMove` folded on read (`0047`).
- [x] Move with a process action refused in the editor and the controller.
- [x] Album outputs record under `album:<path>` and are never cleaned.
- [x] `resultModifiedAt`, `outputKind` and `valid` on results; migration v27.
- [x] Cleanup only deletes a matching file; invalid rows stay as history and do
      not count toward capacity (`0048`).
- [x] Shared editor for every entry point; new rows start empty; the empty
      default is locked; new binds, update does not, Use is explicit (`0049`).
- [x] Share panel lists each action's values; wallpaper reads its own sink
      (`0050`).
- [x] Batch process while browsing prepares presets; the records page filters
      by sink and is reachable from the editor, share and wallpaper settings;
      the completion bar reports the item count (`0051`).
- [ ] Device pass: MediaStore time writes, album copy/move, cleanup deletes.
