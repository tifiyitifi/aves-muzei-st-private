# 0006 — File and metadata actions run in Dart after the native pipeline

Status: accepted (2026-11-28)

## Context

The native batch engine applies one pixel chain per image in a single decode and
encode. Moving, copying, tagging and rating are file/metadata operations, not
pixel ones. A chain with none of them must not be copied into the results folder
just to be moved to its real destination.

## Decision

Classify every batch action into `process`, `placement`, `metadata` or `trash`.
The native job receives only `process` tools. Dart applies the other stages after
`itemDone`, or directly when there is no process tool. The stage order is fixed:
process → placement → metadata → trash.

## Consequences

- A plain move bucket is one file operation, not a copy and a move.
- A combined `resize + move` writes the result, then moves it; the inverse of a
  move on an output is `deleteFile`, not `moveBack`.
- The editor can keep a flat, reorderable row list without its row order
  changing the execution semantics.
- The controller has one extra asynchronous stage after the native event, so the
  progress dialog must await `recordsSettled`, not just `settled`.
