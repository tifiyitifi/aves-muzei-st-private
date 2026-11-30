# 0034 — The selection hit test derives its origin from the sectioned sliver

Date: 2026-12-01

## Context

The results album shows the waiting card as a sliver between the app bar and the
sections. The gesture layer mapped a press to a tile with
`scrollOffset - appBarHeight - headerHeight`, so every page had to measure the
slivers it put above the sections and pass their extent. `FilterGridPage`
measured its chips header; the collection page passed nothing, so the card's
extent moved every press down by a row: a long press highlighted the row below
the finger, and presses near a section boundary resolved to no row at all.

Measuring in the page is also the wrong owner: the fact that decides the mapping
is where the sections start, which the sectioned sliver already knows.

## Decision

`SectionedListSliver` publishes its `constraints.precedingScrollExtent` through
`RenderSectionedListSliver.layoutOrigin`, and
`GridSelectionGestureDetector` reads it from the render tree of the scrollable's
viewport. The press position becomes `scrollOffset + localPosition - origin`.

The page-supplied `headerHeight` seam is removed, along with `FilterGridPage`'s
frame-deferred measurement. `GridItemTracker` uses the same origin for its
orientation pivot, and `appBarHeight` stays for the auto-scroll insets, which are
about the pinned bar covering the viewport rather than about layout coordinates.

## Consequences

- Any sliver a page puts above the sections is covered, including ones added
  after the first frame (the waiting card loads asynchronously), without a
  measurement or a parameter to keep in sync.
- A page with no sectioned sliver maps no press; that is the empty or pending
  view, which has no row to pick.
- The first sectioned sliver in the viewport wins. Current pages have one; a page
  that shows two would have to scope the lookup.
- A `center`-anchored viewport would need its own offset convention; none is in
  use today.
- `UI-13` covers the mapping, with `selector_test` as its evidence.
