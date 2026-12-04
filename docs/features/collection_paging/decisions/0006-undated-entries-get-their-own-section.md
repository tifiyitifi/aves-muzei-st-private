# 0006 — Undated entries get their own section

Status: accepted.

## Context

The month/day groupings built their headers from `bestDateIfSetExpression`, so a
row without a usable date had no bucket. The window total still counted it while
the sections did not, and the grid could not reach it: the count line and the
tiles disagreed, and those rows were effectively hidden. Grouping on the
epoch-fallback expression instead would have invented a 1970 bucket that no
date window covers, which is a different lie.

## Decision

A month/day grouping gives rows without a usable date one **No-date** section.
The section has its own label (`sectionNoDate`) and its own count, and its
windows select `bestDateIfSetExpression IS NULL` like any other section selects
its range. The calendar projection is unchanged: it counts days, and an undated
row has no day.

The section is placed at the **collection order's timeline edge**: last when
dates descend (newest first), first when they ascend. That is exactly where the
database's own date ordering puts the epoch-fallback rows, so
`countEntriesBefore` still answers the global index the flat list uses. Pinning
it to one end regardless of direction would make the viewer open on a different
row than the section shows.

## Consequences

- Every row of the view is in exactly one section, so the counts add up.
- The No-date section behaves like any other suite: windowing, skeletons,
  section-wide selection and the mosaic ratio channel need no special case.
- The calendar layout still omits undated rows; adding a dayless row there would
  need a different projection and is out of scope for now.
- A reader that needs the date columns must handle the No-date key explicitly;
  it is not a `EntryDateSectionKey` with empty fields, so a stray cast fails at
  the widget instead of silently rendering 1970.
