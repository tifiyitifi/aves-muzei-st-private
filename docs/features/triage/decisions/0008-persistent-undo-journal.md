# 0008 — The undo journal persists across sessions

Status: accepted (2026-11-28)

Supersedes: the in-memory only rule (`PER-1` in `../rules.md`) and the
"exiting the session drops it on purpose" paragraph of `../design.md`.

## Context

The wheel is used in bursts: a few files after a shoot, then the user leaves the
viewer and comes back later. An undo window that dies with the session makes the
last move unrecoverable exactly when it is most likely to be noticed, and it
forces a strict one-tap-at-a-time undo even when several steps belong to the same
mistake.

## Decision

Every applied step is written to the generic `appMeta` table under
`triage.history.v1`, capped by `triage.undoLimit` (100 by default). A new session
reloads the steps and prunes them to the limit. Leaving the viewer no longer
clears anything, and neither does an app restart.

The inverse plan is never trusted blindly. Each change resolves its file again
when it runs; if a target is gone the step fails, stays applied and keeps the
rest of the plan intact. A step that can no longer be undone can be **forgotten**:
it keeps its history row but leaves the undo stack, so it stops blocking older
steps.

## Consequences

- Multi-step undo is the same LIFO plan executed repeatedly, stopping at the
  first failure.
- Cross-session undo is best effort: a file moved by another app after the step
  may not have a reliable inverse any more, which is why forgetting exists.
- The journal is one JSON row in `appMeta`; no schema change and no new table.
- The history sheet must show undone and forgotten rows, not just the applied
  ones, or a persistent journal would look like it lost steps.
