# The wallpaper usage condition is a snapshot

Status: accepted.

## Context

"The photos shown as the grouped wallpaper" comes from
`grouped_wallpaper_history`, which changes every time the wallpaper moves. The
search assist is an immutable, synchronous value: `toFilters()` cannot await a
database query, and the SQL fragment and the in-memory predicate must select the
same entries.

## Decision

When the sheet confirms, it resolves the chosen groups and surfaces against the
history and stores the distinct entry ids in `WallpaperUsageFilter`. The filter's
predicate tests that snapshot and the SQL branch inlines the same ids as
`e.id IN (...)`.

The selected groups and surfaces are kept on the filter for display only. A
history change after the condition is applied does not rewrite it; reopening the
sheet and applying again refreshes the snapshot.

## Consequences

- The condition can be pinned or saved without a database dependency.
- A long-lived applied search does not grow as the wallpaper moves.
- The snapshot can contain ids the media store no longer serves; they simply
  match nothing.
