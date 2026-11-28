# 0006 — Rules live in AppMeta, not in a new table

Date: 2026-11-28

## Context

The rules are an ordered list of small value objects that the editor reads and
writes as a whole. The batch presets use a Drift table, but they are a named pool
shared by three entry points and queried by kind; the wallpaper view pad, the
gestures and the transition are AppMeta values because they are one blob each.

## Decision

Store the rules, the master switch and the edge memory as three AppMeta values
(JSON). No table, no schema bump, no migration test, and no generated code.

`AppMetaStore` is still the app's single database layer, and the write is one row
per value, which is atomic enough for a list that is replaced as a whole.

## Alternatives rejected

- **A Drift table.** Needs `MigrationV23`, generated code and a migration test for
  a list nothing queries per row.
- **One shared JSON value.** The edge memory is written far more often than the
  rules; splitting them keeps a rule edit from rewriting the runtime state and
  vice versa.

## Consequences

- The feature is easy to drop if upstream ships an equivalent.
- Export/import needs a mapping from stored group ids to the imported ones; it is
  a follow-up in `tasks.md`, not part of this change.
- `rules.md` STO-1 … STO-3 hold the behaviour.
