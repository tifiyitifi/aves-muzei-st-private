# 0014 — Refresh time is for other apps' pickers

Status: accepted

## Context

A batch result is a new file, so Aves already shows it as recent in its own
lists. The timestamp tool exists for a different surface: a wallpaper, chat or
avatar picker in another app that lists its newest page first. A plain copy of an
old photo normally lands deep in that list, and the user has to scroll to find it.

Rewriting `DATE_MODIFIED` is not the same as rewriting the capture date. The
capture date and EXIF are part of the photo's provenance and stay untouched
(`0008`). Some providers also inherit the source's dates when bytes are streamed
into a new row, so the write has to be explicit rather than assumed.

## Decision

Keep `file.time` as a tool, and describe it by its purpose: make the copy the
newest item in other apps' pickers. It writes `DATE_MODIFIED` only. It is not
implied by any other tool; a preset that changes pixels (such as the filename
footer) does not enable it.

## Consequences

- "Copy with fresh dates" is a real use case and has its own preset.
- A run whose only work is this tool copies the bytes instead of re-encoding
  them (`0017`).
- Aves' own sort order does not change: `bestDate` still prefers the catalog or
  capture time.
- A photo that was already the newest is copied anyway; the user asked for it.
