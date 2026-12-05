# 0045 — The cleanup tag condition is a snapshot

Status: accepted

## Context

The cleanup tag lists the files a sink still records. The search assist is a
synchronous value: it builds filters when the user confirms, and a filter must be
able to test an entry without awaiting a database. The grouped wallpaper's usage
condition already solved the same shape.

## Decision

`CleanupTagFilter` carries the result entry ids resolved when the assist condition
is applied, plus the sink id and its display name. The filter tests a set and the
SQL compiler emits `e.id IN (...)`, exactly like an explicit media set. Changing
the sink's retention later never mutates a filter already in the query.

## Consequences

- The assist sheet has to resolve the sink's rows before it can confirm.
- A stale snapshot is an accepted cost, matching `WallpaperUsageFilter`.
- The filter serializes with its sink so search history can restore it.
