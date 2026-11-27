# 0023 — The first completed run keeps its page

Status: accepted (completion feedback)

## Context

The progress dialog used to close itself the moment the job reached a terminal
state. That kept a run from leaving a modal behind, but the only place the user
could read what was written was a snackbar that appeared after the dialog was
gone. A summary that mentions failures, skips and copied names deserves to be
read once before the user dismisses it.

Auto-closing is still the right behaviour for someone who runs the same chain
every day, so neither default can serve both.

## Decision

A successful run keeps the progress dialog on a completion page. The page shows
the summary, the "copied N file names" line when the chain copied any, and a
checkbox "Auto-close the progress dialog when done". Checking it persists
`batch.doneAutoClose` for later runs; the current page still waits for Close.
Cancelled and failed runs keep the old behaviour and close themselves.

The batch settings page exposes the same switch, so a user who checked the box
by habit can turn it off again; otherwise the completion page would never return
to offer the checkbox.

## Consequences

- The results snackbar and the superseded-file cleanup run after the user closes
  the page, not the moment the job settles. The page itself is the feedback until
  then.
- An existing install sees the completion page once after upgrading: the stored
  value is absent and therefore `false`.
- The switch lives in `appMeta` with the other batch bookkeeping, so a preference
  reset does not silently flip it.
