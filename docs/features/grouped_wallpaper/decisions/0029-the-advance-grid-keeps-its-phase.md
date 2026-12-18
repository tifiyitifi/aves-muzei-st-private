# 0029 — The advance grid keeps its phase; a sleeping screen still advances once

Date: 2026-12-19

Supersedes [0028](0028-the-screen-off-boundary-defers-one-catch-up.md) and the
sleeping-screen rule of
[0014](0014-the-interval-waits-for-the-photo-to-be-seen.md).

## Context

0028 deferred a boundary that landed while the screen was off, caught it up once
when a surface became visible, and restarted a full interval from the catch-up.
On device this showed two problems:

- the catch-up runs after the wake-up, so the user looks at the old photo
  first (measured: unlock 04:21, change at 04:23:14), and the catch-up photo
  is then replaced almost immediately by the next boundary;
- restarting the interval after the catch-up (and after the first sighting of
  an unseen photo) destroys the cadence. The user wants "every n minutes" to
  mean a clock: if the current round is at 9:59 when the photo is finally
  looked at, the change is one second later, not another full interval.

The seen flags were also plain booleans with no tie to the photo they
described: a manual step or a group switch could inherit "seen" from the frame
it replaced, letting a photo nobody saw be replaced at the next boundary.

## Decision

The interval is a grid. The next boundary is `anchor + k * interval` from a
persisted anchor, not `now + interval` after every run: a bake that takes
seconds or a doze delay that takes minutes never pushes later boundaries back.
A late run skips the rounds it missed instead of bursting through them. Showing
a photo, catching nothing and re-arming all keep the grid; a manual step, a
group switch or an interval change starts a fresh one.

A boundary always runs. While the screen is off it still moves an already-seen
photo once, and the new photo is recorded unseen: the power state at the end of
the bake decides, not the cached surface visibility. Every later round then
skips that photo until somebody looks at it, so a long sleep costs one bake,
not one per missed round, and the wake-up already shows the new photo.

The seen record names the entry id it describes. A record written for another
photo is dropped instead of carried over, and a re-bake of the same photo keeps
its flag.

There is no catch-up work: 0028's due flags, immediate catch-up worker,
visibility triggers and in-flight retry are removed.

## Consequences

- A 3-hour sleep costs one bake, not eighteen, and the phone shows the new
  photo the moment the screen comes on.
- After looking at an unseen photo, the next change comes at the next grid
  point, possibly seconds later; the user's "9:59 → one second" example now
  holds.
- A manual step or an interval change still restarts the grid, so the next
  change after an explicit action is a full interval away.
- WorkManager may still defer the job in deep doze. The grid then lands on the
  first round after wake; that is the platform limit, not a skipped round.
- A bake that leaves the same photo on screen keeps its seen flag, so an
  effect or layout change does not freeze the cycle.

## Verification

`GroupedAutoAdvancePolicyTest` covers the seen gate, the sleeping-screen
marking, the entry binding and the split surfaces; `AutoAdvanceGridTest`
covers the phase, the late-run skip, the fresh grid and the backwards clock.
The device step in `docs/features/wallpaper/testing.md` checks the visible
result. `AUT-20` - `AUT-24` hold the rules.
