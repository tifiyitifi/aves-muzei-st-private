# Search filters (assist) — testing

## Host coverage

- `time_to_now_test.dart` — token parsing, rejection, round-trip, window length.
- `relative_time_filter_test.dart` — the window at construction and on test, the
  reversed window with undated entries, equality ignoring the anchor, JSON, a
  corrupt span, and the assist parity.
- `range_assist_filter_test.dart` — inclusive and strict bounds, missing values,
  each field's value (best date, size, displayed size including rotation, content
  id), JSON with mixed inclusivity and legacy records, contradiction detection and
  an unknown field.
- `search_assist_test.dart` — every composition rule: path, ranges, dimensions,
  recent, extensions, removal, clearing, the full conjunction, and inclusivity
  reaching the built filters.
- `assist_sql_test.dart` — the parity fixture: an in-memory Drift database with
  four rows (day 0, day 1 with a size and a width, day 3 with another, one undated
  row), where each test asserts that the SQL ids equal the in-memory predicate's
  ids, both positive and reversed, including strict bounds.
- `assist_counter_test.dart` �� the advisory count: the empty and inexpressible
  cases, an unready store, hidden albums, locked vaults and stacks.
- `size_assist_unit_test.dart` �� the size tab's arithmetic: a unit change keeps
  the byte value, a round trip returns to the same bound, the largest exact unit,
  a tiny bound surviving the formatting, and a blank bound reading as none.

- `count_debouncer_test.dart` — one count after the edits settle, a stale answer
  dropped, a disposed debouncer silent, and an answer for a closed sheet ignored.
- `wallpaper_usage_filter_test.dart` — the snapshot predicate, reversal, the empty
  snapshot, id normalisation, JSON, an unknown surface and the key.

The parity fixture is the important one: a mismatch between the two engines is a
library that changes shape when the paged engine kicks in.

## Sheet checks

The two sheets are layout; verify on a device:

| Check | Steps |
| --- | --- |
| Path breadcrumb | Open the picker: the breadcrumb line has its own height and the folder list below is visible; tap a crumb to go up |
| Path include/exclude | Pick a folder with include, apply, then repeat with exclude; both chips show the folder |
| Path states | With storage unready see "Storage is not ready."; open a denied folder and see "This folder cannot be read." instead of an empty list |
| Hidden folders | Enter a folder containing dot-directories; toggle the eye button and they appear |
| Path start | Open the picker with no path condition after browsing; it reopens at the last folder, not the volume root |
| Date presets | Choose "last 7 days"; the count drops and the chip reads the same preset |
| Strict bounds | Enter a size minimum, switch its operator to `>`; the chip and hint read `> …`, and an entry exactly at the bound is excluded |
| Field empty labels | On each of size, dimensions and content id with no bound, read the field's own "Any …" label, never "Any date" |
| Wallpaper usage groups | Open the wallpaper usage chip, select two groups, and confirm the result is the union of their records |
| Wallpaper usage surfaces | Choose home only, then lock only, then both; the count and chip summary change accordingly |
| Wallpaper usage empty | Pick a group with no recorded photo; Done is disabled and the empty hint is shown |
| Assist order | On the search page, Assist sits below "Recent" and above the date row |
| Custom range | Pick a start/end day; the window covers the whole first and last day |
| Size units | Enter 1 GB, switch to MB and back; the byte-bound is unchanged |
| Inverted bounds | Set a minimum above the maximum; Done is disabled |
| Extensions | Pick two formats; the chip count is one and the result is their union |
| Apply is additive | Type a query, then apply an assist; the result honours both |

## Debt

These are testable on the host but have no test yet; they are listed here rather
than claimed by a rule:

- Contradictory-bound gating in the sheet (the empty-set rule is covered by the
  model test; the disabled Done button is layout).

The visible-range presets reuse `RelativeTimeFilter`; their own register covers
the shipped bundle.

## Discipline

- A new field starts with its in-memory test, its SQL parity test and a
  `RangeAssistFilter` case, in that order.
- A change to the relative window updates the SQL fragment and the parity test
  together: the two engines must never disagree.
- A new preset is data in `assets/visible_range_presets.json`, not a new filter
  type.
