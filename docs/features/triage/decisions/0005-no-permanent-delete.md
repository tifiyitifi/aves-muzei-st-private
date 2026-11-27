# 0005 — No permanent delete; the bin is the only destructive action

Status: accepted (2026-11-28)

## Context

The wheel is tuned for speed: one tap after another. A permanent-delete button
next to a move button is a single mis-tap away from data loss, and the manual
version has no redo. The app already has a recycle bin, and Batch already limits
its own permanent delete to files it produced.

## Decision

The wheel never exposes permanent delete. The only destructive action is Move to
bin. When the bin is disabled, the trash action is greyed and a preset containing
it cannot run. Undo may permanently remove a copy or a processed output the run
itself created, because that file did not exist before.

## Consequences

- A user who wants a file gone for good does it through the normal viewer delete,
  outside the fast wheel.
- A preset saved while the bin was on is visibly blocked, not silently skipped,
  when the bin is turned off later.
