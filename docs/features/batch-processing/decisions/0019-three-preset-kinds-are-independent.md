# 0019 — The three preset kinds are independent

> Superseded by [0021](0021-one-preset-pool-per-entry-binding.md): presets are
> one global pool; a per-entry binding preserves the independence by default.

## Context

The grouped wallpaper view page needed a one-tap share copy button. Reusing the
normal `share` preset would have made the wallpaper button and the collection
Share copy action change each other: editing one chain would silently change the
other, even though they are used in different contexts.

## Decision

`batch_profiles.kind` now has three values:

- `batch` — normal batch processing;
- `share` — the normal Share copy shortcut;
- `groupedWallpaper` — the grouped wallpaper pad's Share copy shortcut.

A shortcut reads and writes only its own kind. The grouped wallpaper settings page
selects an active `groupedWallpaper` preset; it is global to the grouped wallpaper
feature, not per wallpaper group. The normal Share copy settings page selects an
active `share` preset. Neither list is shown in the other surface.

The share folder and retention remain global because both shortcuts write to the
same temporary folder; that is a property of the target, not of the preset.

## Consequences

- No schema change: `kind` is a text column and the new value is appended.
- Existing seeded share profiles with an empty chain are upgraded to refresh
  time; a user-saved profile is never rewritten.
- The grouped wallpaper pad defaults to silent; a switch restores the confirmation
  panel. The normal Share copy action defaults to confirmation, with an opt-in
  silent switch.
