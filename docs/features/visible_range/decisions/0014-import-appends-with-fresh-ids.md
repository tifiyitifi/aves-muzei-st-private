# Import appends with fresh ids

Status: accepted.

## Context

The same export can be restored on the device it came from, on a second device,
or imported twice by mistake. The file carries group definitions, not media, so
the safe failure mode is a duplicate group the user can delete, never a silently
overwritten group or a moved current pointer.

## Decision

Import appends. Every group gets a fresh `group.<epoch>.<n>` id; its rules are
re-prefixed with the new range id. The current gallery group and temporary
sessions are not exported, so an import cannot switch browsing. The outside pool
is a singleton: imported rules are appended to the existing pool instead of
replacing the user's own cross-group restrictions.

Presets arrive as user presets; bundled presets are re-seeded by the defaults
pass. An unknown schema is refused.

## Consequences

- Importing the same file twice creates two copies. Deleting is explicit.
- A rule id is never reused, so write-back targets in the imported copy point at
  its own rules.
- A user who wants a clean restore deletes the old groups first; the import has
  no "replace" mode on purpose.
