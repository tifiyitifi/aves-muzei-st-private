# 0010 — An automatic switch bypasses a clean page draft

Date: 2026-12-08

## Context

Opening the wallpaper group page starts an in-memory draft
(`WallpaperGroupController.beginDraft`) that owns the group list until the
process ends; `saveDraft` and `discardDraft` never clear the draft flag. While it
is active, `_writeGroups` updates the draft's memory and never the database.

The automatic switch applied its target through `selectCurrent`, which goes
through `_writeGroups`. With the page open and no unsaved edits, the switch was
written into the draft only: the database's `current` flag and the engine's plan
store kept the previous group, so `prepare()` re-baked the same frame. The
applier still returned true unconditionally, so the service recorded the rule as
applied and consumed the edge. A device report showed exactly that: the rule
matched at 01:05:11 and `lastApplied` was written, while `wallpaper_groups.current`
and `state.json` stayed on the previous group and no frame of the target group was
ever recorded in the history.

## Decision

The current group is global wallpaper state, not a page edit:

- a new controller step writes **only the `current` column** through the store,
  even while a draft is active, and mirrors the flag into the draft's memory so a
  later `saveDraft` cannot put the previous group back;
- the draft stays clean (no dirty flag, no discard prompt);
- a draft with **unsaved edits** still postpones the switch (`DRAFT-1`): the
  automatic writer must not fight the editor;
- the applier returns false when the engine did not accept the group
  (`failed`, `disabled`, `notActive`), and the service then records no edge, so
  the next event retries. `baked`, `unchanged` and `empty` count as applied: the
  group is current even when it has no photo to show.

## Alternatives rejected

- **Saving the whole draft list (`saveGroups`).** It would persist edits the user
  has not saved, which is exactly what the draft exists to prevent.
- **The engine's `switchGroupTo` command.** It refuses a switch while the
  group-switch lock protects another group, and the engine does not know the
  rule's PIN authorization, so it would break the authorized override (LOCK-3).
- **Treating any active draft as a skip.** The draft outlives the page for the
  whole process, so the automatic switch would stop working after the page was
  opened once.
- **Keeping the unconditional true.** A failed bake looked applied and was never
  retried; the rule silently stopped working until the network changed.

## Consequences

- The page's current mark follows a background switch, and discarding or saving
  the draft keeps it.
- A failed bake leaves the edge available and is retried on the next network or
  clock event.
- The headless worker has no draft, so both writers persist the same flag; the
  last writer wins and a clean draft reloads it.
