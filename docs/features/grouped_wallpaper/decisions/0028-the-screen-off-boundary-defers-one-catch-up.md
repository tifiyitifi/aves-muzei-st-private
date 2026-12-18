# 0028 — The screen-off boundary defers one catch-up

Date: 2026-12-17

Superseded by [0029](0029-the-advance-grid-keeps-its-phase.md): a sleeping
screen now advances an already-seen photo once instead of deferring, and the
interval keeps its grid phase instead of restarting after a catch-up.

## Context

Decision [0014](0014-the-interval-waits-for-the-photo-to-be-seen.md) made the
interval a fixed wall-clock boundary and re-armed a full interval whenever a
boundary landed while the screen was off. On device, a 10-minute interval left
one photo on screen for 100 minutes: the phone slept across several boundaries,
the last skipped boundary ran 29 seconds before wake and was consumed anyway,
and the user then waited almost another full 10 minutes. The photo looked stuck
far longer than the configured interval.

The earlier catch-up experiment also caused a flash because it ran after the
launcher had already drawn the old frame. The fix must keep the seen gate (an
unseen photo is never replaced) and the battery rule (a sleeping screen bakes
nothing), while not throwing a due boundary away for a photo the user had
already looked at.

## Decision

A sleeping screen consumes no boundary. The worker records a persisted `due`
flag per surface for every surface whose current photo has already been seen
when a boundary lands while the screen is off; repeated sleeping boundaries keep
one due per surface. An unseen photo carries no due.

When that surface becomes visible again on screen-on, unlock or a visibility
change, the service computes a per-surface catch-up:

- a joined group catches up its shared home photo when either side is visible;
- a split group catches up home only on home visibility and lock only on lock
  visibility;
- only surfaces with both a surviving due and a seen photo advance, at most once;
- unseen photos are never replaced on show, they are only marked seen;
- the catch-up advances only the chosen surface(s), clears only their due, and
  the completion re-arms a full interval from the actual change.

The service enqueues the catch-up under the existing grouped automatic unique
work name with `REPLACE`, so the pending delayed boundary is replaced instead of
leaving two timers. While another grouped automatic run is in flight the service
retries instead of cancelling a bake. A manual step, group change, off switch or
interval change clears pending dues so an old boundary cannot fire on top of the
new cycle. A deferred photo nobody saw is not caught up.

## Consequences

- Picking the phone up after a sleep shows a new photo once on the first visible
  surface that had already seen the old one; it no longer waits for a skipped
  boundary to roll another full interval.
- The seen gate and the battery rule stay: an unseen photo survives wake, and a
  sleeping screen still performs no bakes.
- A long sleep produces one catch-up per surface, not one advance per missed
  cycle.
- The flash concern of decision 0014 is avoided because only photos that were
  already seen before sleep catch up; a newly baked unseen photo is left on
  screen.

## Verification

`GroupedAutoAdvancePolicyTest` covers per-surface deferral, visibility-gated
catch-up, unseen-photo refusal, due clearing and repeated sleeping boundaries.
The device step in `docs/features/wallpaper/testing.md` checks the visible
result across a short interval and a screen-off cycle. `AUT-16` — `AUT-18` hold
the rules.
