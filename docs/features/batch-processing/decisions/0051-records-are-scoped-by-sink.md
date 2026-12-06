# 0051 — Records are one page, filtered by sink

Status: accepted (`avest-dev`)

## Context

`batch_results` already stores a `sinkId` on every row, and share copies,
wallpaper copies and custom sinks all write into that table. The results page
listed every valid row without saying which sink it came from, so a share copy
and a batch result were indistinguishable, and the share/wallpaper surfaces had
no way to reach their own records. The wallpaper copy bar offered the album
instead.

## Decision

- The results page lists every sink's rows and filters them with one chip per
  sink, whose label carries the row count. It can open on a sink named by its
  caller.
- The editor, the copy & share settings, the grouped wallpaper settings and the
  wallpaper copy bar each link to it, scoped to their sink.
- A row recorded before sinks existed resolves its sink from its path.
- A completed normal run reports "done with N items", not "N results ready".

## Consequences

- Share and wallpaper records are reachable without a second page or a second
  ledger.
- The chips are a view over one table; cleanup still owns deletion and the
  replace/move decisions keep their own rules.
- `BatchResultsService.sinks()` is the read seam, so a test drives the page
  against an in-memory database.

## Alternatives rejected

- A page per sink: three entry points and a custom sink would duplicate the same
  list and the same decisions.
- Sections instead of chips: a long history would push the other sinks below
  the fold, and the page already has a selection mode.
