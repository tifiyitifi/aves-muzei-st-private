# Sorting mode

Sorts the current viewer collection one file at a time with a pad of
configurable one-tap actions: move to a folder, add/remove a tag, set a rating,
set favourite, move to the bin, or keep. Every applied step can be taken back,
newest first, within the session's undo window (100 steps by default).

Status: **in progress**. The manual version is implemented on `avest-dev`.
The AI suggestion layer is deliberately not part of it yet.

## Scope

In scope for the manual version:

- start from the viewer menu on the current collection;
- a pad of up to nine configurable buttons plus a fixed Skip;
- move, add/remove tag, rating, favourite, move-to-bin and keep actions;
- auto-advance after a successful action, without skipping the file behind a
  moved one;
- a strict LIFO undo window, a history sheet and per-button counters;
- pad management (create, edit, reorder, delete, choose the default) and a
  configurable undo limit;
- read-only, browse-only and visible-range guards through the existing viewer
  action visibility.

Out of scope for this version:

- AI suggestions or any model download;
- persisting the undo journal across app restarts;
- copy-to-folder (it duplicates content and its undo is a delete);
- permanent delete (the bin action is the only destructive one);
- redo, and undoing a non-newest step;
- queue reordering/snooze semantics beyond Skip;
- keyboard/remote digit shortcuts (the layout is ready for them).

## Version facts

| Fact | Value |
| --- | --- |
| Entry point | Viewer menu, `EntryAction.sortMode` |
| Pad storage | `appMeta`, keys `triage.pads.v1`, `triage.defaultPadId`, `triage.undoLimit` |
| Database schema | unchanged (21) |
| Undo window | 20 / 50 / 100 / 200, default 100, in memory |
| Max buttons per pad | 9 |
| Destructive action | Move to bin only, and only when the bin is enabled |
| Settings page | `/settings/triage` |
| Log channel | `log.triage` |

## Reading order

1. `spec.md` — what the feature must do, as acceptance criteria.
2. `rules.md` — the case register; every row names the test that holds it.
3. `design.md` — the pipeline, the data model and the invariants.
4. `decisions/` — why the manual-first and LIFO choices were made.
5. `testing.md` — the gates a change has to pass.
6. `tasks.md` — what is still open.

## Code map

| Layer | Path |
| --- | --- |
| Models | `lib/features/triage/model/` |
| Pad store | `lib/features/triage/db/triage_pad_store.dart` |
| Pad service | `lib/features/triage/services/triage_pad_service.dart` |
| Action executor | `lib/features/triage/services/triage_action_runner.dart` |
| Undo | `lib/features/triage/services/triage_undo_service.dart` |
| Viewer pad | `lib/features/triage/view/triage_pad.dart` |
| History sheet | `lib/features/triage/view/triage_history_sheet.dart` |
| Settings | `lib/features/triage/view/triage_settings_page.dart`, `triage_pad_editor_page.dart` |
| Upstream seam | `EntryAction.sortMode` in `plugins/aves_model`, viewer action delegate, `entry_viewer_stack.dart` |
| Quiet media ops | `doQuickMove(quiet: ...)` and `edit(quiet: ...)` in the existing action mixins |
| Tests | `test/features/triage/` |
