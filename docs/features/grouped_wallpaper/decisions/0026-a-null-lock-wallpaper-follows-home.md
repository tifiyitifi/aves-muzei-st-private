# 0026 — A null lock wallpaper follows the home one

Date: 2026-12-11

Extends `0024`.

## Context

`0024` made the restore read `FLAG_SYSTEM` and `FLAG_LOCK` separately and treat
ours on either surface as the binding. A device report showed the strip staying
forever after a successful apply: `dumpsys wallpaper` said `mWhich=3`,
`mSystemWasBoth=true`, and the component was ours, yet the app kept saying the
wallpaper was only on the lock screen.

`WallpaperManager.getWallpaperInfo(FLAG_LOCK)` returns null when the lock screen
follows the home wallpaper. The decision read that null as "the lock surface has
another wallpaper", so `oursOnLock` was false while `oursOnSystem` was true: a
one-surface loss that never clears. The capability probe (`host`) and the lock
surface probe had the same reading.

## Decision

- A null `FLAG_LOCK` answer means the lock draws the home wallpaper. The restore
  decision resolves it as ours exactly when home is ours; the capability probe
  resolves the host to `both`; the lock-surface probe describes the home
  wallpaper.
- An explicit lock wallpaper keeps its own answer, even when it differs from the
  home one.
- The rule is one pure function (`effectiveLockIsOurs`) shared by all three
  readers, with unit tests for the shared, explicit-ours and explicit-other
  cases.

## Alternatives rejected

- **A persisted "already told" flag.** It hides the strip but keeps the wrong
  state, so a real one-surface loss would never be reported again.
- **Treat every lock-only host as normal on MIUI.** The same device had both
  surfaces bound a moment earlier; that rule would hide a fixable state.
- **Read the lock surface only when home is not ours.** Inverts the question and
  loses the shared-wallpaper case entirely.

## Consequences

- The strip disappears after applying on a shared wallpaper, and stays gone.
- `host` is `both` when the lock follows a home binding, so the lock-only
  warnings and the menu subtitle stop firing wrongly.
- `RSTR-7` registers the behaviour; `R14` notes what comes back if the null is
  read as a missing surface again.
