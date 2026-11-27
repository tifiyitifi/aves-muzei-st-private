# Sorting mode

Sorts the current viewer collection one file at a time with a floating wheel.
The hub is draggable; tapping it fans out preset buttons on a half arc toward
the screen centre. Every button runs a batch preset, so a move bucket, a tag, a
processed export or a combined chain is configured once in Batch and reused
here. Every applied step can be taken back, newest first, within the session's
undo window (100 steps by default).

Status: **in progress**. The manual wheel is implemented on `avest-dev`.
The AI suggestion layer is deliberately not part of it yet.

## Scope

In scope:

- start from the viewer menu on the current collection;
- a draggable hub with 1–3 rings of 2–5 preset slots each;
- each slot binds a batch preset; the preset editor is the single place a chain
  is composed;
- batch actions: move to album, copy to album, move to bin, add/remove tag,
  rating, favourite, plus the existing pixel tools;
- auto-advance on by default, with a setting to stay on the entry and use Next;
- a strict LIFO undo window, a history sheet with non-undoable warnings and
  per-preset counters;
- pad management (create, edit, resize, bind, delete, choose the default), the
  wheel position and a configurable undo limit;
- read-only, browse-only and visible-range guards through the existing viewer
  action visibility.

Out of scope for this version:

- AI suggestions or any model download;
- persisting the undo journal across app restarts;
- permanent delete: the bin action is the only destructive one;
- redo, and undoing a non-newest step;
- queue reordering/snooze semantics beyond Next;
- keyboard/remote digit shortcuts (the layout is ready for them).

## Version facts

| Fact | Value |
| --- | --- |
| Entry point | Viewer menu, `EntryAction.sortMode` |
| Wheel store | `appMeta`, keys `triage.pads.v1`, `triage.defaultPadId`, `triage.undoLimit`, `triage.autoAdvance` |
| Database schema | unchanged (22) |
| Undo window | 20 / 50 / 100 / 200, default 100, in memory |
| Wheel size | 1–3 rings, 2–5 slots per ring, 60–120° arc |
| Default pad | 1 ring of 3 move presets: `1`, `2`, `3` |
| Default buckets | `Pictures/aves_batch_results/1`, `/2`, `/3` |
| Destructive action | Move to bin only, and only when the bin is enabled |
| Settings page | `/settings/triage` |
| Log channel | `log.triage` |

## Reading order

1. `spec.md` — what the feature must do, as acceptance criteria.
2. `rules.md` — the case register; every row names the test that holds it.
3. `design.md` — the split between the wheel, presets and the batch runner.
4. `decisions/` — why the manual-first, preset-bound and LIFO choices were made.
5. `testing.md` — the gates a change has to pass.
6. `tasks.md` — what is still open.

## Code map

| Layer | Path |
| --- | --- |
| Models | `lib/features/triage/model/` (`triage_pad.dart`, `triage_layout.dart`, `triage_session.dart`, `triage_step.dart`) |
| Wheel store | `lib/features/triage/db/triage_pad_store.dart` |
| Wheel service | `lib/features/triage/services/triage_pad_service.dart` |
| Preset runner | `lib/features/triage/services/triage_preset_runner.dart` |
| Undo | `lib/features/triage/services/triage_undo_service.dart` |
| Viewer wheel | `lib/features/triage/view/triage_wheel.dart` |
| History sheet | `lib/features/triage/view/triage_history_sheet.dart` |
| Settings | `lib/features/triage/view/triage_settings_page.dart`, `triage_pad_editor_page.dart` |
| Batch actions | `lib/features/batch_ops/model/batch_action.dart`, `services/batch_entry_actions.dart` |
| Upstream seam | `EntryAction.sortMode` in `plugins/aves_model`, viewer action delegate, `entry_viewer_stack.dart` |
| Quiet media ops | `doQuickMove(quiet: ...)` and `edit(quiet: ...)` in the existing action mixins |
| Tests | `test/features/triage/` |
