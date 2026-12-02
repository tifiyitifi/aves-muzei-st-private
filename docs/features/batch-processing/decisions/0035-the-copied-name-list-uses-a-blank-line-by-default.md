# 0035 — The copied name list uses a blank line by default

Status: accepted

## Context

A batch run can put dozens of names on the clipboard. One name per line is
correct but dense: pasted into a note or a chat, the list reads as one block and
is hard to scan. A blank line between names costs nothing and makes the list
readable, but a single name must not gain a trailing blank line, and a user who
wants the old compact list still needs a way back to it.

## Decision

`file.copyName` stores `blankLineBetween`, on by default. The controller joins
the finished source names with one blank line (`\n\n`) when it is on and with a
single newline when it is off. The setting belongs to the tool, so a saved
profile keeps its choice. A profile saved before the setting existed has no key
and is read as on: the default is the readable list.

## Consequences

- A single name has no trailing separator; the blank line is only between names.
- Existing profiles change their output once, to the readable default. The
  compact list is one switch away.
- The clipboard holds display text, not a file format; a consumer that collapses
  blank lines is not a failure.
- Failed and skipped items still contribute no name, whatever the separator.
