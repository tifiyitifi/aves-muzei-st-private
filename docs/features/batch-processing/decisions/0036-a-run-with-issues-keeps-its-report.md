# 0036 — A run with issues keeps its report

Status: accepted

## Context

The completion page showed "Processed X of Y" and a skipped count, and the
progress dialog could auto-close as soon as the native job reported `jobDone`.
The reason an item was skipped or failed existed only in the log. A user who saw
"some photos did not get their band removed" had no way to tell which files were
affected or why, and a late placement/metadata failure could happen after the
page was already gone.

## Decision

`itemFailed` and `itemSkipped` carry a stable reason code, not display text. The
controller keeps one `BatchIssue` per affected item in run order: file name,
kind (`failed`/`skipped`) and reason code. The completion page lists every issue
with a localized reason, shows the failed count, and auto-closes only a clean
run. `chainSettled` becomes true after the record queue and the clipboard write
are done, so a late Dart-stage failure is part of the report rather than hidden
by a page that closed at `jobDone`.

The issue list is in memory. A skipped item still records no result row
(`RUN-17`), so the report cannot be a database row without inventing one for a
file that does not exist.

## Consequences

- A run with a failure or a skip keeps the completion page open; the auto-close
  setting applies to a clean run.
- Native reasons are codes (`no-footer-band`, `decode-failed`,
  `process-failed`, `write-failed`, `error`); the view owns the translations.
  An unknown code falls back to one generic line instead of leaking English.
- Dart-stage reasons (`no-destination`, `move`, `metadata`, `trash`,
  `bin-disabled`, `result-unavailable`) share the same model.
- Cancelled and stream-error runs still close themselves; the report is about
  items the run could not process, not about a run the user stopped.
- No schema change: the list is run-scoped and dies with the controller.
