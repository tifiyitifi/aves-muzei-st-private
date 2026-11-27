# 0016 — Random is a whole-group cycle, not a recent-window filter

Date: 2026-11-27

## Context

The random ordering rejected the photo on screen and `state.recent`, a fixed
list of 32 entries. A group larger than that window could repeat a photo that the
usage history already showed, and the code comment claiming "a group larger than
this walks its whole library before repeating" was false.

## Decision

A random ordering walks a deterministic permutation of the whole range. The
engine persists the seed and the cursor, and the entry source rebuilds the same
permutation after a restart. The cycle starts over when the group, range,
ordering or pool size changes.

The seed uses a local xorshift32 instead of `Random(seed)`: the latter is not a
cross-version contract, so a Flutter upgrade could reshuffle a cycle that
`state.json` is already halfway through.

Home and lock keep separate seeds. The lock range can differ, and a shared cycle
would leak how far the home queue has walked.

## Consequences

- An 8000-photo group shows all 8000 before repeating, not 32.
- `state.json` grows by three small fields; no schema version bump is needed.
- A pool edit restarts the cycle, which may repeat a photo seen before the edit.
  That is preferable to an offset that now addresses another photo.
- The cycle is per surface, so home and lock each walk their own range.
