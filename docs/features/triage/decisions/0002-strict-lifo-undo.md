# 0002 — Undo is strict LIFO

Status: accepted (2026-11-27)

## Context

A sorting session can apply several steps to the same file (move, then tag,
then move again). An inverse is a snapshot of the state before its step, so it is
only valid while every newer step is still applied. Undoing an older step first
would let the two snapshots disagree.

## Decision

Undo always takes the newest applied step. If that step has no inverse (for
example a move out of a content URI without a directory), undo is disabled rather
than reaching past it. The history lists undone rows but no longer offers them.

## Consequences

- Undo of several steps is repeated taps, in order.
- A failed undo keeps its step applied; the user can retry or leave it.
- A future "undo to this row" must unwind every newer step first, in order, and
  stop at the first failure.
