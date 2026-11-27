# 0009 — The fan is fitted as a whole, never per button

Status: accepted (2026-11-28)

## Context

The first wheel placed every ring at a fixed radius and clamped each button
independently against the screen edge. Rings were capped at three buttons so the
spacing happened to work; allowing four to six per ring exposed the flaw: the
buttons of one ring share a radius, so four buttons on a 90° arc overlap, and
per-button clamping pulls one button inward while its neighbour stays put.

## Decision

The layout is computed in two steps:

1. every ring's radius is derived from its button count, so the chord between two
   neighbours is at least one diameter plus one gap; each ring is then pushed out
   by at least one diameter plus one gap from the previous one;
2. the whole plan is scaled by one factor `min(1, available / outer)`, and the
   factor applies to every radius **and** to the button diameter.

No button is ever clamped on its own. When the screen cannot hold the layout, the
buttons get smaller; the editor warns when they would get too small, but the
wheel never draws an overlap.

## Consequences

- Per-ring counts from 1 to 6 are safe on any screen.
- The preview and the wheel use the same function, so the schematic cannot lie.
- A very dense layout is a small-button layout, not a broken one.
