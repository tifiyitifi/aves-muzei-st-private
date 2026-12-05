# 0043 — Cleanup is a sink policy, not an action

Status: accepted (supersedes the retention part of `0012`)

## Context

The old share folder had one retention setting and pruned by file modified time.
Results, share copies and a user's export folder need different windows, and the
user also wants a folder that only records. Adding a "record" or "clean up" action
would put a container rule in the per-file chain and make an empty chain
ambiguous.

## Decision

A sink owns `retentionDays` and `capacity`. A result row is deleted when it is
older than the window **or** beyond the newest `capacity` rows; the two rules are
an OR, the oldest rows go first, and a row exactly at the cutoff is kept. Every
recorded row carries its `sinkId`, so two sinks can share a folder without
cleaning each other.

A sink with both rules off records without pruning. Deleting is permanent, only
touches a direct child of that sink's folder, and a failed delete keeps the row
for the next pass.

## Consequences

- The cleanup countdown uses `batch_results.createdAt`, not the file's modified
  time: an output-time policy never resets the window.
- `BatchShareService` is retired; `BatchCleanupService.pruneSink` is the only
  cleanup implementation.
