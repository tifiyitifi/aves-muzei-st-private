# 0044 — The output file's time is a sink policy

Status: accepted

## Context

The old `refreshTime` tool both requested a copy and stamped that copy with the
current time. A share copy and an export want opposite answers: the share copy
should look new to another app's picker, while an export should stay on the
source's timeline. Making the user add a tool for an engine correctness step was
also confusing.

## Decision

Every sink has `outputTime`:

- `now` (the default): the writer stamps the output with the run time;
- `sourceModified`: the writer keeps the source's modification time, falling back
  to the run time when it is unknown.

The `{date}` name token follows the same instant, so the name and the file's
modified time cannot disagree. Only `DATE_MODIFIED` is written; the pixels, the
capture time and EXIF are untouched.

The legacy `refreshTime` tool stays parseable for a saved preset and still means
"now"; it is no longer offered in the run sheet.

## Consequences

- `BatchItem` carries the source modification time so the native writer does not
  query it again.
- A sink can be set to keep the source time without adding an action.
- The only user-level time action is `refreshSourceTime`, which changes the
  source and writes no copy.
