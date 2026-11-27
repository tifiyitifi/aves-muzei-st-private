# 0025 — Ad-hoc normal runs get a history, saved presets do not

Date: 2026-11-27

## Context

A user can configure a one-off chain in the run sheet and lose it as soon as the
sheet closes. Saving a preset is an explicit decision, so the temporary
configuration had no way back. Saved presets and share runs already have their
own lists, and recording them again would duplicate them.

## Decision

A normal batch started from a temporary chain writes one row to
`batch_run_history` before the job starts. The record stores the chain, the
target and the selected count; the label is derived from the time and count.

Two cases are skipped:

- a run to the share folder, because its preset is already bound and the output
  is temporary;
- a run from an untouched saved preset, because the preset is already in the
  pool. Editing, toggling or reordering a row clears the selected preset, so the
  changed chain is ad-hoc again.

Recording at start, not on completion, keeps a cancelled or failed run
recoverable.

## Consequences

- The list can contain repeats of the same chain; that is the point of a run
  history, not a deduplicated preset pool.
- The limit is a user setting (`batch.runHistoryLimit`, default 100, 0 off), and
  lowering it prunes immediately.
- No localized text is stored, so changing the locale or the 12/24-hour format
  relabels old rows.
