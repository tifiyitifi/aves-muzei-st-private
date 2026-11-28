# 0028 — A preset has a serial and a description

Status: accepted (`avest-dev`)

## Context

The preset name was suggested as `serial + localized time`, which made every row
long and made the list hard to scan. The only way to change a saved preset from
the batch sheet was "Save as profile", which always inserted a new row; the share
panel's Edit opened the batch sheet, so the bound share preset could not be
overwritten from the flow the user actually used. Editing a share seed from the
share settings page also wrote `kind = share` even when the row started as a
batch preset, which could suppress the batch seed on the next start.

## Decision

`batch_profiles` gains two columns:

- `description` — a free note. Empty means "show the creation time"; the view
  formats `createdAt`, so the default follows the locale and is never frozen into
  the row.
- `serial` — the user-preset number. Seeded rows keep `0`, so the first user
  preset is `Preset 1` regardless of how many seeds exist.

A new user preset is suggested as `Preset {serial}`. The editor previews the next
number without consuming it and claims the number on save, so cancelling does not
burn one. The mode is a Batch setting:

- monotonic (default) — a high-water mark in `appMeta`; deleting a preset never
  reuses its number;
- gap filling — the lowest free number; the high-water still rises, so switching
  back to monotonic never renumbers an existing row.

A saved preset is updated in place. The editor, the batch sheet's `Update preset`
menu action and the share panel's `Edit preset` all write the same id. The
sheet's update path changes only the chain and `updatedAt`; the editor may also
change the name and description. Every path preserves the row's serial, kind and
creation time.

## Consequences

- Schema v23 is additive; the migration assigns serials to existing user rows in
  creation order and leaves seeded rows at `0`.
- The serial is not a row id. Renaming a preset does not change it, and the list
  shows the name plus the description rather than a separate number badge.
- A row's seed origin survives an edit from a page for a different entry point.
- The old `serial + time` suggestion and the "always save a new row" path are
  superseded; a user who wants a copy still has `Save as new preset`.
