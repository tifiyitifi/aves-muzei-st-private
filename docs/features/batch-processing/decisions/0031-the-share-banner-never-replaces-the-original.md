# 0031 — The share banner never replaces the original

Date: 2026-11-29

## Context

Both output roots now write recorded rows, and both output folders show the same
results banner. Recording share copies gave them a thumbnail and a move-back
decision, but it also inherited the batch folder's "Replace original" button.
A share copy is temporary and may be resized or re-encoded for sending, so using
it to overwrite its source is destructive and has no undo. The results page keeps
that decision for real batch outputs; the share album's banner does not need it.

## Decision

`BatchResultsBannerSliver` checks its output directory. When the directory is in
the copy & share tree, it omits the replace button and its confirmation flow.
Move back, "not now" and the overflow menu stay available, and the rows stay
pending until one of those decisions is taken.

The discriminator is the banner's directory, not a new row field: the banner
already scopes its rows to one folder, so the folder is the fact it owns.

## Consequences

- `UI-12` covers the share banner; the results page is unchanged.
- The share banner still offers move back, which is non-destructive.
- A callback that builds a banner must pass the folder it is showing; a banner
  built without a directory cannot decide which decisions apply.
