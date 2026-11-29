# 0018 — A kept frame is the photo on screen, not a slot id

Date: 2026-11-29

## Context

The renderer can promote a queued slot before the app writes the state that
catches up with it. The reload that follows must not rewind the wallpaper to
`current`, so `keepDisplayedSlot` keeps the frame on screen when the newer state
still queues the same slot id as its `next`, then rewrites the runtime so Dart
adopts the move.

Slot ids are recycled from the smallest free id ([0001](0001-a-slot-id-is-only-valid-in-its-generation.md)).
A group change and a restarted walk rebuild the queue from scratch: the first
photo takes id `0` and its neighbour id `1`. A wallpaper that was drawing slot
`1` when the user stepped to the next group therefore matched on the id alone,
and the renderer kept drawing what it had while loading the new state's slot `1`
— the new group's *queued* photo. `state.json` named the new group's first photo,
the view page described it, the engine had already recorded it, and the later
runtime adoption recorded the queued one too. The user saw the page and the
desktop disagree, and the usage history held a photo that was never on screen
(`recurrences.md` R1d).

## Decision

The keep predicate matches the **photo**, not the id:

- the new state must be a newer generation, not navigated, not a fallback, and
  must queue the drawn slot id as `next`;
- the drawn state must still call that slot its `current`;
- the drawn slot's `entryId` must equal the new state's `next` slot's `entryId`;
- both states must name the same group.

The engine also marks every deliberate state (`navigated: true`) — a history
step, a group change, a restarted walk — so the renderer honors its `current`
before the photo comparison is even reached.

The predicate lives in `GroupedDisplay.keepDisplayed` (`GroupedDisplay.kt`), pure
Kotlin with no surface, so the whole table is host-tested. Gaps are held by
`DISP-10` (deliberate states) and `DISP-11` (the keep predicate).

## Alternatives rejected

- **Keep comparing slot ids.** The bug itself: ids are only valid inside their
  generation, and a fresh queue reuses the ones on screen.
- **Compare the group id only.** A group change is covered, but a same-group
  restart (the current photo left the range, or a hidden filter removed it)
  rebuilds the queue the same way and would still keep another photo.
- **Poll `reload()` until the generations match.** Adds latency to every group
  switch and still guesses once the file moves again.
- **Record only what the renderer ends up drawing.** The engine would have to
  round-trip to the renderer on every bake, and the history write would become a
  second source of truth for what the wallpaper shows.

## Consequences

- The promotion heuristic survives; only genuine promotions are kept.
- A deliberate state carries `navigated`, including a restart, and the state
  field's doc says so.
- The renderer logs `reload kept displayed=… over current=…` only when the
  predicate passes, so a device capture can tell the two cases apart.
- Covered by `-:native GroupedDisplayTest` and the engine's group-switch and
  restart tests; the row is `DISP-10` / `DISP-11` in `rules.md`.
