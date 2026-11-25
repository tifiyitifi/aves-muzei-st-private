# 0013 — An external group write joins the draft, it does not wait for it

Date: 2026-11-25

## Context

The wallpaper page's draft owns the group list and every pool while it is open.
`saveDraft` writes the whole in-memory list, and `discardDraft` reloads the
database. A group created by the save sheet while that draft is open is an
external write: if it only changes the database, the page's next save can forget
it; if it only changes the draft, a discard can delete it even though the sheet
already reported the pin as saved.

Effects and auto-advance already had this shape and solved it by writing
immediately and updating the in-memory list too, so the page's later save writes
the same values.

## Decision

- Creating a data-only group from another surface writes its group row and pool
  immediately, in one transaction, even while the page draft is open.
- The new group and pool are inserted into the draft's in-memory list and range
  map, without changing the draft's dirty flag: the group itself is saved.
- Only the new row is inserted. The whole-list writer is reserved for the page's
  own save, so other unsaved draft groups are not persisted by this write.
- The insert position is past every stored row; the page's next save rewrites the
  positions contiguously.

## Consequences

- `saveDraft` includes the group and its pool; `discardDraft` keeps them because
  they are in the database. No pinned condition is silently lost.
- The page shows the group as soon as the controller notifies, and does not ask
  to save a draft the page did not make.
- A single-row insert is needed because `saveGroups` owns the whole list and
  would otherwise persist the page's other unsaved groups.

## Alternatives rejected

- **Disable group creation while a draft is open.** Correct but makes the feature
  unavailable for an unrelated reason, and the user cannot tell why.
- **Write only into the draft.** A discard then undoes a pin the sheet reported
  as saved, with no second confirmation to warn about it.
- **Write only to the database.** The page's whole-list save overwrites the row
  from a stale in-memory list.
