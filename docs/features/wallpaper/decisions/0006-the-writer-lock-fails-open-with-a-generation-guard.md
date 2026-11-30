# 0006 — The writer lock fails open with a generation guard

Status: accepted

## Context

The page and the headless refill are separate isolates writing the same
`state.json`. Both state stores (`muzei_wallpaper` and `grouped_wallpaper`)
serialize the read-modify-write with an OS file lock.

A lock held by a crashed writer must not wedge the wallpaper forever, so the
acquisition polls for 45 seconds and then proceeds without the lock. That
fail-open window is real: a live writer can commit a newer generation while the
unlocked section is still running, and the section would then write its older
snapshot over it.

## Decision

Keep the fail-open timeout, but mark the section when it did not acquire the
lock. In that section, `writeState` re-reads the on-disk state and refuses to
write when the file already holds a strictly newer generation. The timeout still
protects against a dead writer; the guard protects the live one.

The check compares generations at write time, not the snapshot taken when the
section started, because a single run legitimately writes more than once (the
home settle followed by the decoy, for example) and each write bumps the
generation. Only a state that is older than what is already on disk is dropped.

## Consequences

- A crashed writer no longer needs manual cleanup; the next run can still write.
- A timed-out section can lose its write when another writer advanced in the
  meantime. That is the safe outcome: the newer state stays authoritative.
- Equal generations are still allowed: the state has no monotonic sequence
  beyond the generation, and an unlocked section cannot tell two same-generation
  writes apart. The lock remains the normal path; this guard is the backstop.
- `runtime.json` stays native-owned and is not covered here.
