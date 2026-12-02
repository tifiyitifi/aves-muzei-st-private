# 0019 — Next is a new photo; history is the usage-history page

Date: 2026-12-02

## Context

The queue walked the usage records in both directions: `previous` moved to the
older record, and `next` moved to the newer one until the newest record was on
screen. Only then did a forward step create a new photo. A device report showed
the consequence: a random group of more than eight thousand photos was parked at
usage record 50 of 128, so every tap, interval and notification "next" replayed
the photos shown since that record. The random cycle itself was healthy (seed and
cursor persisted, 82 of 8815 positions used), but the user saw familiar photos
because the forward step was a history walk.

## Decision

- A forward step is always a new photo chosen by the group's ordering. It never
  replays a usage record, even when the walk is rewound.
- `previous` keeps its meaning: the older usage record.
- Browsing older photos belongs to the usage-history page. The default pad puts
  its entry at row 3, column 2, directly after delete.
- A photo can be forced as the current wallpaper from the viewer or a history
  row. The forced photo goes through the same forward-step bookkeeping (newest
  record, `previous` keeps the old frame, next pre-baked); when it is outside the
  group it is first added as a one-entry source.
- When the playing group has a separate lock range, the history row's action
  asks whether to set the home or the lock wallpaper. Without one there is no
  second surface to choose, so it sets home directly.

## Consequences

- A forward step no longer returns to a photo the user just stepped back from.
  The usage history is the way back, and the Known Issues list says so.
- Pressing `previous` re-bakes the next new photo instead of keeping the photo
  left behind as `next`; the extra bake is a background prefetch.
- A forced photo consumes no ordering position: it is recorded as a new photo,
  then the ordinary settle picks the next one.
- Adding the one-entry source changes the pool and restarts the random cycle,
  which may repeat a photo seen before the source edit (decision 0016).
