# Triage

Applies a batch preset to the current viewer collection one file at a time, from
a floating wheel. The hub is draggable; tapping it fans out the preset buttons on
an arc toward the screen centre. Every button runs a batch preset, so a move
bucket, a tag, a processed export or a combined chain is configured once in Batch
and reused here. Undo and keep sit on the hub's sides; settings, history and exit
(plus Next when a button stays) run in a row under it. A preset button can
be long-pressed and dragged to a manual position that never overlaps another
button. Every applied step is journalled, so it can be taken back one step or
several at a time, even after leaving the viewer or restarting the app.

Status: **in progress**. The manual wheel is implemented on `avest-dev`. The AI
suggestion layer is deliberately not part of it yet.

## Scope

In scope:

- start from the viewer menu on the current collection;
- a draggable hub in the lower half with 1–3 rings, each holding 1–6 preset
  slots, with no overlapping buttons on any screen;
- each slot binds a batch preset; the preset editor is the single place a chain
  is composed;
- batch actions: move to album, copy to album, move to bin, add/remove tag,
  rating, favourite, plus the existing pixel tools;
- undo and keep on the hub's sides, and a controls row under it: settings (the
  pad page), history and exit, plus Next when a button stays;
- long-press dragging a preset button to a manual position, stored in the pad,
  never overlapping another button, with a reset on the pad page;
- a per-button advance/stay setting, defaulting to advance, with Next when a
  button stays and a stay marker on the wheel;
- a persistent LIFO undo journal with a history sheet, undo-to-here, undo-all,
  non-undoable warnings, forgetting a stuck step, and per-preset counters;
- pad management (create, edit, per-ring counts, bind, delete, choose the
  default), the wheel position and a configurable undo limit;
- read-only, browse-only and visible-range guards through the existing viewer
  action visibility.

Out of scope for this version:

- AI suggestions or any model download;
- permanent delete: the bin action is the only destructive one;
- redo, and undoing a non-newest step without unwinding the newer ones first;
- queue reordering/snooze semantics beyond Next;
- keyboard/remote digit shortcuts (the layout is ready for them).

## Version facts

| Fact | Value |
| --- | --- |
| Entry point | Viewer menu, `EntryAction.sortMode` (label `Triage`) |
| Wheel store | `appMeta`, keys `triage.pads.v1`, `triage.defaultPadId`, `triage.undoLimit` |
| Per-button advance | `advance` list in the pad JSON; the old `triage.autoAdvance` key is read-only for migration |
| Journal store | `appMeta`, key `triage.history.v1` |
| Database schema | unchanged (23) |
| Undo window | 20 / 50 / 100 / 200, default 100, persisted |
| Wheel size | 1–3 rings, 1–6 buttons per ring, 60–90° arc |
| Manual placement | optional `(angleDeg, radius)` per slot in the pad layout JSON; no schema change |
| Advance flags | one boolean per slot in the pad JSON; default `true`; no schema change |
| Default pad | 1 ring of 3 move presets: `sample move 1`, `sample move 2`, `sample move 3` |
| Default buckets | `Pictures/aves_batch_results/sample move 1`, `.../sample move 2`, `.../sample move 3` |
| Destructive action | Move to bin only, and only when the bin is enabled |
| Settings page | `/settings/triage` (pad page); app settings lists the pads |
| Log channel | `log.triage` |

## Reading order

1. `spec.md` — what the feature must do, as acceptance criteria.
2. `rules.md` — the case register; every row names the test that holds it.
3. `design.md` — the split between the wheel, presets, the batch runner and the
   journal.
4. `decisions/` — why the manual-first, preset-bound, LIFO, persistent-journal,
   no-overlap, manual-placement and hub-side control choices were made.
5. `testing.md` — the gates a change has to pass.
6. `tasks.md` — what is still open.

## Code map

| Layer | Path |
| --- | --- |
| Models | `lib/features/triage/model/` (`triage_pad.dart`, `triage_layout.dart`, `triage_fan.dart`, `triage_session.dart`, `triage_step.dart`, `triage_journal.dart`) |
| Wheel store | `lib/features/triage/db/triage_pad_store.dart` |
| Journal store | `lib/features/triage/db/triage_history_store.dart` |
| Wheel service | `lib/features/triage/services/triage_pad_service.dart` |
| Journal service | `lib/features/triage/services/triage_history_service.dart` |
| Preset runner | `lib/features/triage/services/triage_preset_runner.dart` |
| Undo | `lib/features/triage/services/triage_undo_service.dart` |
| Viewer wheel | `lib/features/triage/view/triage_wheel.dart` |
| History sheet | `lib/features/triage/view/triage_history_sheet.dart` |
| Settings | `lib/features/triage/view/triage_settings_page.dart` (pad list), `triage_pad_editor_page.dart` (wheel settings) |
| Batch actions | `lib/features/batch_ops/model/batch_action.dart`, `services/batch_entry_actions.dart` |
| Upstream seam | `EntryAction.sortMode` in `plugins/aves_model`, viewer action delegate, `entry_viewer_stack.dart` |
| Quiet media ops | `doQuickMove(quiet: ...)` and `edit(quiet: ...)` in the existing action mixins |
| Tests | `test/features/triage/` |
