# Search filters (assist) — design

## The value

`SearchAssist` is an immutable `Equatable` value with `with*`/`without`/`clearOther`
and a `const empty`. The sheets never mutate it: they hand a new copy back, or
`null` when dismissed. The search delegate owns the single
`ValueNotifier<SearchAssist>`, so nothing is persisted and nothing leaks between
search sessions.

`hasOther` deliberately excludes the path condition: the section shows two chips
("Path" and "More filters") and they must light independently.

The filter count is a field count, not a bound count: `AssistIntRange.toFilter`
returns `null` when both bounds are absent, so an empty range disappears rather
than becoming a match-all. A dimension adds two filters but one chip, so removing
the chip cannot leave half a condition behind.

## The two filter types

```text
relative_time   span (3h/7d) + optional reversed
assist_range    field (takenDate|size|width|height|contentId) + bounds
                (each inclusive or exclusive) + optional reversed
```

Both implement the app's `CollectionFilter` contract, so they round-trip through
JSON, take part in filter equality, and reach the SQL seam through the shared
`WindowFragment` contract in `collection_filter_sql.dart`.

`RelativeTimeFilter` anchors `cutoffMillis` once, at construction, and persists
only the span. Equality ignores the anchor, so a restored filter dedupes against
the one it came from. A reversal keeps that cutoff and flips only the condition:
a visible range browses with the positive filter and excludes with its reversal,
so two anchors would stop the two sides partitioning the library.

`RangeAssistFilter` reads, per field:

| Field | Value |
| --- | --- |
| `takenDate` | `AvesEntry.bestDate` |
| `size` | `sizeBytes ?? 0` |
| `width`/`height` | `displaySize` (rotation-swapped) |
| `contentId` | the content id, absent for some rows |

Each bound carries an inclusive flag, so one filter expresses `≥`, `>`, `≤`,
`<` and `=` (equal inclusive bounds). `AssistIntRange` owns the flags and the
empty-set test: reversed bounds, or equal bounds with an exclusive side, select
nothing and disable the sheet's Done button. JSON writes a flag only when it is
false, so ranges stored before strict bounds existed keep their inclusive meaning.
`formatAssistRange` in `range_assist_filter.dart` is the single label builder for
the filter chip and the sheet hint, so the two places cannot drift on operators.

## SQL parity

The SQL fragment mirrors each Dart test, including the NULL behaviour: a reversed
range compiles to `COALESCE((fragment), 0) = 0`, which keeps the rows whose field
is absent exactly as `!test` does. The relative window interpolates the filter's
cutoff, never the clock, so a paged window and an in-memory browse cannot disagree
about where the window starts.

Width and height swap their comparison sides when the rotation is a quarter turn,
using the catalogue rotation with the source rotation as a fallback.

## Extensions

Extensions are not a new filter type: one extension becomes
`QueryFilter('EXT=<ext>')`, several become a `SetOrFilter` over the same queries.
The app's query compiler keeps owning extension matching, and upstream's filter
factory does not gain a case.

## The sheets

- **Path** — a folder browser over the platform's storage volumes. The breadcrumb
  line is a horizontal `ListView` and must be given
  `CrumbLine.getPreferredHeight`, otherwise the directory list below it collapses
  to zero height inside the `Column`. The sheet remembers the last browsed folder
  per session, offers a hidden-folder toggle, and reports an unready volume store
  or an unreadable directory explicitly instead of showing an empty list. The mode
  is two choice chips (include/exclude), not a segmented button, because the labels
  are long.
- **More filters** — six tabs: date, size, dimensions, format, content id, recent.
  Every numeric bound has its own operator dropdown (`≥`/`>` for the lower bound,
  `≤`/`<` for the upper). Size presets are `≤1 MB`, `≤5 MB`, `≤20 MB`; other bounds
  use the manual fields with the unit dropdown. Date keeps its presets and custom
  range without an operator. Each field shows its own empty label, so the size tab
  no longer reads "Any date". Date presets and the custom range are computed in the
  sheet as local-day epoch bounds; the size arithmetic lives in
  `size_assist_unit.dart` (unit conversion, exact-unit choice and formatting), so
  both fields keep the byte value and a positive bound never rounds to zero; the
  label comes from `formatAssistRange` and the localization. Done is disabled while
  the range is contradictory.
- The match count is advisory and describes what the grid shows: the visible
  range, hidden albums, locked vaults and the stack filter all apply, so a stack
  counts once. Any doubt (empty set, inexpressible filter, unready store) reports
  `null` and the sheet omits the number. `CountDebouncer` coalesces edits and
  ignores an answer that arrives after a newer draft or a closed sheet.
- **Wallpaper usage** — a third chip with its own sheet. It queries
  `GroupedWallpaperHistoryStore.entryIdsFor`: the selected groups are OR-ed and
  the selected surfaces are unioned, and an empty group selection means every
  group. The result is a **snapshot** stored in `WallpaperUsageFilter`, because
  the assist value is synchronous and the SQL fragment has to agree with the
  in-memory predicate (`e.id IN (...)`). The chip keeps the criteria for display
  only; changing the history later does not rewrite a filter already applied.

## Anti-patterns

- Persisting the resolved instant of a relative window: a saved search must keep
  meaning "the last N".
- Adding a filter type for extensions: the query language already has `EXT`.
- Letting an empty range match everything: an empty condition must vanish.
- Comparing a relative filter by its anchor: two identical conditions would stop
  deduping.
- Treating the match count as the view's total: it does not apply the stack filter
  or the locked vaults.
- Reusing the date empty label on a numeric tab: "Any date" on the size tab reads
  as a condition the user never set.
- Leaving a horizontal `ListView` unbounded inside a `Column`: the picker looks
  empty even though the volume and directory data are present.
- Querying the history from the filter's `positiveTest`: the predicate is
  synchronous; the snapshot is resolved once when the sheet confirms.
