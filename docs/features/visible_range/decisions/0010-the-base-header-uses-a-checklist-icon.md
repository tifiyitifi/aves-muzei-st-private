# 0010 — The base header uses a checklist icon

Date: 2026-11-25

## Context

The base header used `Symbols.remove_done`, a check with a strike through it,
paired with the supplement header's `Symbols.add_task`. Together they read as a
minus/plus pair for a single exclusive choice, which was the base's old model.
`0007` made the base an OR union of independently switched sources and `0008`
removed the exclusivity note from the title, but the icon still carried the old
meaning.

## Decision

- `visibleRangeBase` becomes `Symbols.checklist`: a list of checkboxes matches
  several sources that can each be switched on or off, and echoes the header's
  `active/total` count.
- The restriction (`rule`) and supplement (`add_task`) icons stay unchanged:
  they already read as AND narrowing and OR addition.

## Alternatives rejected

- **`call_merge`.** It suggests merging groups, which conflicts with the
  group-section header, and does not look like a set of toggles.
- **A new icon family for all three roles.** `filter_alt` is already the title
  filter's icon; reusing it here would overload a shared symbol.

## Consequences

- A unit test pins the three header icons, so the old exclusive reading cannot
  return unnoticed.
- This is icon-only: the section names and counts from `0008` are unchanged.
