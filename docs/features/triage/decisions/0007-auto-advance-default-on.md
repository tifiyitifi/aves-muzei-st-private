# 0007 — Auto-advance is on by default

Status: accepted (2026-11-28)

Superseded by [0013 — Auto-advance is a per-button setting](0013-per-button-advance.md) (2026-11-29).

## Context

Sorting is a flow of decisions over many files. Requiring a second tap to reach
the next file doubles the interaction count for the common case. Some users still
want to inspect a processed result before moving on.

## Decision

`triage.autoAdvance` defaults to true. When it is off, the wheel stays on the
entry after an action and shows a fixed Next control. Keep advances only when
auto-advance is on; Next always advances and counts the entry as skipped.

## Consequences

- The default flow is one tap per decision.
- A processed result can be inspected without flipping a global setting per
  file.
- The move path still waits for the viewer's own page shift before advancing, so
  "on" never skips the file behind the moved one.
