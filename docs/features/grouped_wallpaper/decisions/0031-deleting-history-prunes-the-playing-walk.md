# 0031 — Deleting history prunes the playing walk

Date: 2026-12-20

## Context

Clearing the whole usage history already resets the engine's rewind stack, so
"previous" cannot walk records the user removed. A record-by-record delete
would otherwise leave the stack holding them: the history page would no longer
list a photo while the notification's previous button still brought it back.
The lock surface has its own walk (`GroupedWallpaperLockFrame.recent`), and the
existing clear did not reset it either.

## Decision

- Deleting records prunes the walks of the **playing group only**: the home
  `rewind` stack and the lock frame's `recent` list. Another group's walk is
  never touched, even when the history page is scoped to it.
- The photo on screen stays as the anchor. Its record may be deleted, but the
  queue is positioned by the photo; removing it would make `previous` point at
  an unrelated frame. A queued `previous` slot that names a deleted record is
  dropped.
- The cursor follows the anchor: records newer than it are removed by a delete,
  the cursor is recomputed to the anchor's new index.
- A delete that no walk held writes nothing: no generation bump, no reload.
  When something changed, one write bumps the generation once, then reloads and
  refreshes the bar, exactly like a history-limit trim.
- Clearing the whole history resets both walks to the photo on screen.

## Alternatives rejected

- **Delete rows and leave the walks alone.** "Previous" would keep walking a
  private copy of records the user deleted; the existing clear already rejects
  that.
- **Clear the whole walk on a partial delete.** That would throw away records
  the user kept.
- **Match by entry id only, ignoring the group.** A rewind entry carries no
  group, but the walk belongs to the playing group; scoping the ids by that
  group is what keeps another group's records intact.

## Consequences

- `WallpaperEngineConnection.pruneHistory` joins the link; the engine applies
  `GroupedWallpaperState.withoutHistoryRecords` under the state-store lock.
- `state.json` gains no field and keeps its version: `rewind`, `rewindCursor`,
  `previous` and the lock frame's `recent` already carry the walk.
- `HIST-15` … `HIST-17` register the behaviour and `FR-34` states the
  requirement.
