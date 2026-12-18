# 0014 — The interval waits for the photo to be seen

Date: 2026-11-25

Superseded by [0028](0028-the-screen-off-boundary-defers-one-catch-up.md) for
the sleeping-screen and deferred-boundary rules: a boundary that lands while the
screen is off is now deferred per seen surface and caught up once when that
surface becomes visible.

Further superseded by [0029](0029-the-advance-grid-keeps-its-phase.md) for the
sleeping-screen rule: a boundary now advances an already-seen photo even while
the screen is off, and the interval keeps its grid phase.

## Context

The previous scheduler deferred a due advance until the surface became visible,
then consumed the flag and enqueued a catch-up bake. Because the catch-up ran
after the launcher had already drawn the baked frame, returning to the home
screen showed one photo and immediately replaced it with another. It also made
the countdown restart from the catch-up instead of from the boundary, so an
interval was never a fixed wall-clock cycle, and several missed cycles could
leave more than one advance queued.

## Decision

A boundary stays a boundary. Each surface carries a persisted "seen" flag, set
when the user actually looks at that surface, cleared when its photo changes:

- a boundary moves only a surface whose current photo has been seen;
- a joined group has one photo and one flag, so either surface counts;
- a split group has two independent decoys and two flags — seeing the lock
  screen never marks the home photo as seen, and vice versa;
- a screen that is off bakes nothing; a covered but interactive device may move
  a seen surface once, after which it stays until looked at;
- showing a surface only marks it seen. No catch-up bake is enqueued on show.

`AUT-9` (defer and consume on show) is superseded by `AUT-13`, `AUT-14` and
`AUT-15`. Muzei keeps its own policy.

## Consequences

- The double change on return to the home screen is gone: the first frame is the
  one already baked at the boundary.
- Two hours of video cost one bake per surface, not a dozen; a photo nobody saw
  is not replaced.
- The interval is always the user's setting, applied at the next boundary. With
  `I = 10 min`, seeing the photo at minute 3 means the next change at minute 10.
- The worker re-arms the chain once; Dart no longer restarts it for a scheduled
  run, so two advances cannot land on the same boundary.
- A group/range/effect change still rebakes immediately: the gate only controls
  time-based advances, not correctness.

## Verification

`GroupedAutoAdvancePolicyTest` covers the gate and the per-surface flags; the
device step in `docs/features/wallpaper/testing.md` checks the visible result.
