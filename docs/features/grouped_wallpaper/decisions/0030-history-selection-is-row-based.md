# 0030 — History selection is row-based

Date: 2026-12-20

## Context

The usage-history page could only act on one record at a time. The app already
has one selection gesture (`Selection` plus XOR-range) and one set of entry
actions, but a history row is not a photo: the same photo can be recorded in
several groups and on both screens, and each row is a separate usage record.

## Decision

- A record's identity is `(entryId, groupId, surface)`; `usedAt` is excluded, so
  a reload or a repeated use keeps the same selected record.
- The page selects rows, following the app-wide XOR-range rule: a long press
  enters selection and anchors, a later long press flips the interval excluding
  the anchor and including the target, and the anchor moves to the target.
- The selection stores record keys, not row instances. After a reload it is
  re-resolved against the visible rows, stale keys are dropped, and an emptied
  selection leaves selection mode instead of falling back to every row.
- A media action (batch, share, share copy, move, copy, temporary collection)
  runs once per unique photo. A record action (delete records, copy info, set as
  wallpaper) keeps every selected row. Set as wallpaper and open in viewer need
  exactly one record.
- Media actions reuse the existing pipelines: `startBatch`, `shareEntries`,
  the grouped share preset, the album picker with a batch output action, and the
  temporary visible-range sheet. The page adds no second copy engine.
- Deleting records removes only history rows. The photos stay in the library.
- Select all covers the listed rows under the current content scope; invert and
  select none complete the set. The selection lives for the page only.

## Alternatives rejected

- **Select photos instead of records.** Deleting or copying one record would be
  impossible, and a photo recorded on both screens would collapse into one
  ambiguous row.
- **Keep the old `BatchResultsPage._targets` fallback** (an empty selection acts
  on every visible row). In a destructive bar that turns "uncheck everything"
  into "delete everything".
- **Keep row instances in the selection.** A reload rebuilds them, so an action
  could run on an entry that is no longer listed.
- **Add a dedicated media-copy engine to the page.** Permissions, progress,
  results and cleanup already live in the batch pipeline.

## Consequences

- `GroupedWallpaperHistoryStore.deleteRecords` deletes by `(groupId, surface)`
  scope in bounded id chunks.
- `HIST-10` … `HIST-14` register the behaviour and `FR-33` states the
  requirement.
