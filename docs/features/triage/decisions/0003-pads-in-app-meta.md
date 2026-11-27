# 0003 — Pads live in `appMeta`, not in the settings engine

Status: accepted (2026-11-27)

## Context

A pad is structured configuration (a JSON array of buttons). The settings engine
v2 is catalog-driven and can be switched back to v1; a pad written through it
would be tied to the active engine. A new Drift table would need a schema bump,
a migration and an upgrade test for a few kilobytes of configuration.

## Decision

Store the pads and the undo limit in the generic `appMeta` table under
`triage.pads.v1`, `triage.defaultPadId` and `triage.undoLimit`. Add a settings
sub-page for editing; no schema change.

## Consequences

- The feature ships without a migration and survives an engine switch.
- Pads are not part of settings export/import (they are fork-owned fork data,
  like the wallpaper locks), which is acceptable for the manual version.
- If pads grow their own history, a dedicated table becomes worthwhile; the
  store is the only module that has to change.
