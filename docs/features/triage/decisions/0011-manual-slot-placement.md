# 0011 — A manual placement overlays the automatic fan

Status: accepted (2026-11-28)

## Context

The automatic fan is fitted as a whole (`0009`). At low ring counts the hub
clearance leaves some slack, but at high counts the spacing is exactly one
diameter plus one gap, so an angle-only drag would have nowhere to go. The user
wants to place frequent actions where the thumb reaches them, not only in the
order the slots happen to have.

## Decision

A slot may carry a manual placement `(angleDeg, radius)` relative to the hub and
the fan's base angle. The automatic fan remains the default and is computed
exactly as before. `TriageFanGeometry.resolve` overlays the placements:

1. convert the placement to an absolute centre, clamped to the current arc and
   the safe radius;
2. accept it only when it is at least one diameter plus one gap from every other
   button;
3. otherwise keep the automatic slot.

A drag is clamped and pushed against the other buttons live; if it cannot fit,
the last valid position stays. The placement is stored in the pad JSON as an
additive field and survives restarts. The pad page can reset every placement.

## Consequences

- The auto layout is still the baseline; an untouched pad looks exactly like the
  automatic fan.
- A manual placement is a slot property, so rebinding a preset keeps its
  position and an empty slot can be placed before it is bound.
- Manual placement does not weaken the no-overlap guarantee; it makes the
  guarantee a filter rather than only an automatic result.
- A layout change keeps the placements of the surviving slots and falls back on
  any that no longer fit.
- This extends `0009`; it does not reverse it. The automatic fan is still fitted
  as a whole and scaled by one factor.
