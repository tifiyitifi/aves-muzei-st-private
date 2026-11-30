# 0016 — A disabled group is kept as data, not deleted

Date: 2026-11-30

## Context

The visible-range page lists every gallery group it has ever seeded. A fresh
install now ships enough groups (media types, camera paths and albums,
screenshots, shapes, time, sizes) that the page is long, and the reference
groups (panorama, RAW, motion photo) are useful examples rather than browsing
choices every user wants. Deleting a group is the only way to get it out of the
way today, and that loses its conditions.

## Decision

- A gallery group carries an `enabled` flag in `visible_ranges` (schema v24).
  Existing rows default to `true`, so an upgrade never hides a group.
- The visible-range page lists only enabled groups. A disabled group is still
  returned by the controller and listed by the group management page, with all
  of its rules, order and permissions intact.
- A disabled group is not a save target: `loadPinTargets` skips it. A range
  shortcut pointing at a disabled group is ignored, like a shortcut to a deleted
  group.
- Disabling the current group returns browsing to group 0 (「Unrestricted」).
  Enabling a group does not select it.
- Group 0 is always enabled; it is the browsing fallback and the only safe state
  when every data group is hidden.
- Copying a group keeps the source's enabled state, conditions and order, but
  starts unlocked, non-current and without a temporary session. Rule ids are
  fresh. The copy is inserted after its source.
- The bundled panorama, RAW and motion-photo groups ship disabled. They are
  examples of the hidden state, so the management page is discoverable without
  cluttering the browsing page. Old installs keep the enabled state they already
  have; the same management page hides them on request.

## Consequences

- Hiding a group is reversible and loses no data. Deleting is still explicit.
- A hidden group can hand out a stale home-screen shortcut. The launch ignores
  it, exactly like a deleted target.
- The `enabled` flag is added to export/import. Old files import as enabled.
- The database gains one additive column and one migration (`MigrationV24`); the
  defaults bundle moves to version 5.

## Alternatives rejected

- **Delete instead of disable.** It destroys conditions the user may want back
  and makes a defaults bump destructive.
- **A separate hidden-group table.** It duplicates the group aggregate and has
  to be joined on every list read.
- **Keep group 0 disabled.** It is the fallback; a scope with no enabled group
  must still browse something.
- **Always copy as disabled.** The copy must mirror the source's state; an
  enabled source whose copy immediately disappears is harder to find than one
  that appears once. The management page can still hide it explicitly.
