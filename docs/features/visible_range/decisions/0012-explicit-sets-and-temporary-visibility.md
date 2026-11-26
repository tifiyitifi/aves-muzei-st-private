# 0012 — An explicit set is a filter; temporary visible is a group session

Date: 2026-11-26

## Context

`visible_range` groups are filter expressions. The fork had no way to say
"show exactly these photos", which the ST analysis called `Assign` / temporary
assignment: a set chosen by entry id, not by a filter predicate.

Adding a second range or a scenario table for it would duplicate the group
model, the outside pool, the lock and every browsing reader. The user also does
not want a second naming layer: a collection and a "temporary assignment" are
the same selection, only one of them has an end.

## Decision

- An explicit media set is an ordinary `CollectionFilter`: `EntrySetFilter`
  stores sorted catalog ids and is serialized in the rule's filter JSON.
- A collection is still one `VisibleRange` group. A temporary view is that group
  with `expiresAt` (optional clock), `transient` (created for the session) and
  `returnToGroupId` (where browsing goes back).
- Temporary/permanent is a lifecycle, not a type. 「Keep as a collection」 clears
  the session fields; the same group then behaves like any other.
- A transient group is deleted when its session ends; a user-created collection
  only loses the clock and the session lock.
- The outside pool still applies. The selected entries were visible under the
  current range, so preserving the outside layer does not hide them; the lock is
  what freezes the user's outside rules while showing the set. No `sealed` flag
  is added.
- Expiry bypasses the lock; user actions do not. An expired current group is
  resolved to its return target even before the cleanup write lands.
- The schema moves to v21. An older build would drop the unknown `entry_set`
  filter and could make the group unrestricted, so refusing a newer database is
  the safe rollback behaviour.

## Consequences

- One filter tree serves paged browsing, summary exclusion and the legacy scan;
  the temporary group needs no second resolve path.
- The first release stores ids only. Rescans keep ids, but deleting and
  re-adding a file gives it a new one, so it drops out of a persistent
  collection. A future membership table can add a stronger identity without
  changing the group model.
- A large set inlines its ids into the SQL predicate. A membership table is a
  later optimization; the filter JSON and the group fields stay the same.
- Only one temporary view is current at a time; creating another flattens its
  return target to the original group instead of nesting sessions.

## Alternatives rejected

- **A separate Assign/scenario table.** Duplicates the group lifecycle, lock,
  page and outside semantics; the product would have two kinds of collection.
- **A temporary restriction on the current group.** It would need a second
  pointer, would entangle the lock with the user's group, and could not become a
  permanent collection without moving data.
- **Editing or ignoring the outside pool for 「only these」.** The user owns that
  configuration; mutating it needs a backup/rollback story, and ignoring it would
  surprise every other group.
- **Keeping the session fields as JSON in a name or description.** The page,
  cleanup and store need typed fields with an upgrade path.
