# Search filters (assist) — requirements

## The relative window

- WHEN a token is an amount followed by `h` or `d`, THE SYSTEM SHALL parse it into
  a positive span, ignoring case and spaces.
- WHEN a token is null, empty, unit-only, amount-only, zero, negative, unknown or
  fractional, THE SYSTEM SHALL reject it.
- WHEN a span is serialized, THE SYSTEM SHALL emit `<amount><h|d>` and parse back
  to the same value.
- WHEN a relative filter is constructed, THE SYSTEM SHALL anchor its cutoff at the
  current time minus the span, once.
- WHEN a relative filter tests an entry, THE SYSTEM SHALL accept entries whose
  best date is at or after the cutoff.
- WHEN an entry has no best date, THE SYSTEM SHALL not match it in the window.
- WHEN a relative filter is reversed, THE SYSTEM SHALL match the entries the
  positive test rejects, undated entries included.
- WHEN a relative filter is reversed, THE SYSTEM SHALL keep the window's cutoff.
- WHEN two relative filters are compared, THE SYSTEM SHALL compare span and
  reversal only, not the anchor.
- WHEN a relative filter round-trips through JSON, THE SYSTEM SHALL persist its
  span and reversal and re-anchor on restore.
- WHEN a stored span is corrupt, THE SYSTEM SHALL drop the filter.

## The numeric range

- WHEN a range is tested, THE SYSTEM SHALL honour each bound's inclusivity:
  inclusive bounds include equality, exclusive bounds exclude it, and an absent
  bound is open.
- WHEN both bounds are equal and inclusive, THE SYSTEM SHALL treat the range as
  an exact value.
- WHEN the bounds are contradictory — a lower bound above the upper, or equal
  bounds with an exclusive side — THE SYSTEM SHALL recognise the empty set and
  SHALL refuse to apply it.
- WHEN the entry has no value for the field, THE SYSTEM SHALL not match it; the
  reversed range SHALL match it.
- WHEN the field is a taken date, THE SYSTEM SHALL read the best date.
- WHEN the field is the size, THE SYSTEM SHALL read the file size.
- WHEN the field is the width or height, THE SYSTEM SHALL read the displayed size,
  including the rotation swap.
- WHEN the field is a content id, THE SYSTEM SHALL match only entries that carry
  one.
- WHEN a range round-trips through JSON, THE SYSTEM SHALL preserve field, bounds,
  per-bound inclusivity and reversal, writing an inclusivity flag only when it is
  false so stored ranges from before strict bounds stay inclusive.
- WHEN the stored field is unknown, THE SYSTEM SHALL drop the filter.

## Composition

- WHEN the assist is empty, THE SYSTEM SHALL build no filter.
- WHEN a path condition is included or excluded, THE SYSTEM SHALL build the
  corresponding `PathFilter`.
- WHEN date, size and content-id ranges are set, THE SYSTEM SHALL build one
  `RangeAssistFilter` per field.
- WHEN a dimension range is set, THE SYSTEM SHALL build a width filter and a
  height filter.
- WHEN a dimension range is empty, THE SYSTEM SHALL add nothing.
- WHEN a recent window is set, THE SYSTEM SHALL build a relative filter with that
  span.
- WHEN one extension is set, THE SYSTEM SHALL build the single `EXT=` query; WHEN
  several are set, THE SYSTEM SHALL OR them.
- WHEN extensions are stored, THE SYSTEM SHALL lowercase them and strip the
  leading dot.
- WHEN a wallpaper usage condition is applied, THE SYSTEM SHALL resolve the
  matching entry ids once and build one `WallpaperUsageFilter`; selected groups
  SHALL be OR-ed and selected surfaces SHALL be unioned.
- WHEN no usage record matches the chosen groups and surfaces, THE SYSTEM SHALL
  refuse to add the condition.
- WHEN the wallpaper usage chip is shown, THE SYSTEM SHALL summarize the chosen
  groups (or "all") and surfaces.
- WHEN a condition is removed or the "other" conditions are cleared, THE SYSTEM
  SHALL keep the remaining conditions, the path and the wallpaper usage
  condition.

## SQL parity

- WHEN SQL and the in-memory predicate run over the same rows, THE SYSTEM SHALL
  select the same ids for every assist field.
- WHEN a range or a window is reversed, THE SYSTEM SHALL keep the rows without the
  field in SQL exactly as the Dart test does.
- WHEN an assist set compiles, THE SYSTEM SHALL AND the fragments and require only
  the joins each field needs.

## Lists and sheets

- WHEN the assist section renders, THE SYSTEM SHALL offer a wallpaper usage chip
  next to the path and "more filters" chips.
- WHEN the wallpaper usage sheet opens, THE SYSTEM SHALL list the wallpaper
  groups for multi-selection and let the user choose home, lock or both.
- WHEN the sheet shows a match count, THE SYSTEM SHALL treat it as advisory and
  omit it rather than block.
- WHEN the user picks a date preset or a custom range, THE SYSTEM SHALL compute a
  local-day window and add no new filter type.
- WHEN the size unit changes, THE SYSTEM SHALL convert both fields so the byte
  value is unchanged.
- WHEN a size bound is reloaded, THE SYSTEM SHALL show it in the largest unit
  that represents it exactly, and SHALL NOT round a positive bound to zero.
- WHEN a size field is blank, unparsable or not positive, THE SYSTEM SHALL treat
  it as no bound.
- WHEN the draft changes repeatedly, THE SYSTEM SHALL count once after the edits
  settle.
- WHEN a count answers after a newer edit or a closed sheet, THE SYSTEM SHALL
  discard it.
- WHEN the unit menu renders, THE SYSTEM SHALL use the localized unit label.
- WHEN the lower bound exceeds the upper, or equal bounds have an exclusive
  side, THE SYSTEM SHALL refuse to apply the range.
- WHEN the size tab offers presets, THE SYSTEM SHALL offer `≤ 1 MB`, `≤ 5 MB` and
  `≤ 20 MB`; other bounds SHALL be entered with a per-bound operator (`≥`/`>` or
  `≤`/`<`) and a unit.
- WHEN a numeric field has no bound, THE SYSTEM SHALL show that field's own empty
  label rather than reusing "Any date".
- WHEN storage is not ready or a folder cannot be listed, THE SYSTEM SHALL say so
  instead of reporting that the folder has no subfolders.
- WHEN hidden folders are toggled on, THE SYSTEM SHALL list dot-directories.
- WHEN the search page renders, THE SYSTEM SHALL place the assist section below
  the recent-history row and above the date filters.
- WHEN the user applies the assist, THE SYSTEM SHALL union the built filters with
  the typed query and add them to the collection.

## Regression requirements

- WHEN a container holding a relative-time filter is reversed, THE SYSTEM SHALL keep the filter's cutoff.

## Cleanup tag

- WHEN the user opens the cleanup-tag condition, THE SYSTEM SHALL offer every
  output sink that is not `none`.
- WHEN the user confirms a sink, THE SYSTEM SHALL snapshot the entry ids of its
  recorded results and SHALL apply a filter that matches exactly those entries.
- WHEN the sink's retention later deletes a row, THE SYSTEM SHALL NOT change a
  filter that is already in the query.
- WHEN the filter is reversed, THE SYSTEM SHALL select the entries outside the
  snapshot.
