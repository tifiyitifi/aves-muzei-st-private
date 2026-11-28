# 0026 — Editing a preset keeps its name; a new one gets a suggestion

> Superseded by [0028](0028-a-preset-has-a-serial-and-a-description.md): the
> suggestion is now `Preset {serial}`, with the creation time moved into a
> separate description.

Date: 2026-11-27

## Context

A seeded profile stores an empty name so its label follows the locale. The editor
initialized the field from that empty string, so editing the default preset asked
for a new name and a save without typing was refused. A new preset had no
suggestion either.

## Decision

- Editing a preset prefills the resolved label. When the stored name is empty and
  the user does not change that label, the save writes the empty name back, so
  the row keeps following the locale.
- A new preset is suggested as `serial + localized time`. An empty field falls
  back to that suggestion instead of blocking the save.
- The run sheet's "Save as profile" dialog uses the same suggestion.

## Consequences

- A user can edit a chain without naming it again.
- A seed label is never frozen into a translated string by an unrelated edit.
- The serial is a suggestion, not an id; deleting a preset can make a later
  suggestion reuse a number, which is harmless because the row id is the
  microsecond timestamp.
