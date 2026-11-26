# 0013 — Collection membership edits the entry set in place

Date: 2026-11-27

## Context

0012 made an explicit collection a group whose source is one `EntrySetFilter`.
The first release could only create that set from one selection; a collection
could not gain or lose a member afterwards. The obvious shortcut is to pin the
new selection into the group, which appends a second source rule. That makes the
group a union, so the UI can add but has no way to express "remove these"; it
also turns the collection into a composed filter group whose visible result is
no longer the member list.

The collection already has a self-contained id list. Editing it is a data edit,
not a new entity: no second table, no second filter type and no schema change
are needed for the first membership release.

## Decision

- Membership is edited on the one `EntrySetFilter`: add is a union, remove is a
  subtraction. The rule keeps its id, role, label and position; only its filters
  change.
- Only a group whose whole definition is one active, positive entry-set source
  is a collection. A restriction, supplement, second source or reversed set
  makes it a composed group and disables membership editing.
- Adding uses a picker of permanent collections. Locked collections stay listed
  but disabled; the current group's lock is asked for after the target is
  confirmed, so cancelling costs no unlock.
- Removing is contextual to the collection being browsed. The user does not pick
  a collection they are not looking at. A snackbar can put the removed ids back.
- An empty collection stays. The group row is the container; deleting the last
  member does not delete the group.
- Temporary groups are read-only for membership. 「Keep」 is the point where a
  session becomes an editable collection.
- No schema change: the existing `entry_set` JSON already carries the ids.

## Consequences

- One group shape serves creation, temporary sessions, permanent collections and
  membership edits; the collection page, the gate and the paged predicate see
  the same filter after every edit.
- A pin that writes another source into the collection is still legal, but the
  group then stops being a collection. The picker hides it instead of guessing
  which ids are "members".
- Large sets still inline their ids in SQL. A membership table remains a later
  optimization and does not change this interface.
- The add picker's empty state opens the creation sheet in permanent mode, so a
  first-time user is not left with a dead-end list.

## Alternatives rejected

- **A membership table now.** It would add a second source of truth next to the
  filter JSON for a feature whose sets are still small; the filter remains the
  serialization until a set is too large to inline.
- **Appending a source rule per add.** It cannot support removal, changes the
  visible semantics from "these photos" to "these photos plus another filter",
  and leaves no single member list to edit.
- **A dedicated full-screen member grid.** Better for large curation sessions,
  but it needs a new paged surface and a selection model of its own. The app bar
  flow reuses the existing selection and lens.
- **Removing through a target picker.** It invites deleting from a collection
  the user is not looking at; the browsed collection is the reliable context.
- **Refusing to empty a collection.** Deleting the last photo is a normal edit;
  forcing the user to delete the container as well is destructive.
- **Editing a temporary group's membership.** A session is a snapshot, and its
  lock exists to freeze it; keep it first.
