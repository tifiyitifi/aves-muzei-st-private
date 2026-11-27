# 0004 — Wheel buttons bind batch presets

Status: accepted (2026-11-28)

Supersedes the per-button action model of the first prototype.

## Context

The first manual version stored one action per wheel button (move, tag, rating,
favourite, bin, keep). The user asked for the batch preset model instead: a
button should be a named preset, and the preset should be composed from the same
first-class actions Batch already offers. Two editors would drift, and a combined
"move + tag" or "process + move" decision would not be expressible.

## Decision

A slot stores a batch preset id. The only chain editor is the batch preset
editor. The wheel's settings page binds presets to slots and edits the layout;
it never copies a chain.

## Consequences

- A preset edited in Batch changes every wheel button bound to it.
- The global preset pool now also contains the three triage seeds, so a batch
  run can reuse the same move buckets.
- A deleted preset leaves a visibly unavailable slot instead of silently
  running the wrong chain.
- Session decisions (keep, next, undo) stay outside the preset catalog: they do
  not touch a file and have no batch equivalent.
