# 0013 — Auto-advance is a per-button setting

Status: accepted (2026-11-29)

Supersedes [0007 — Auto-advance is on by default](0007-auto-advance-default-on.md).

## Context

`0007` made auto-advance one global session switch. That forces the same flow on
every preset: a move bucket and a processed export cannot differ. Inspecting one
result means turning the switch off for every file, which breaks the one-tap
flow the wheel exists for.

## Decision

Each pad slot owns an `advance` flag. It defaults to true, is stored as a list
parallel to the slot list in the pad JSON, and belongs to the button rather than
the batch preset. A pad saved before this change takes the old global
`triage.autoAdvance` value for every button; the old key stays read-only so the
migration and an older build still work.

Keep always advances, because it is the reviewed-and-continue decision. Next
joins the controls row only when at least one bound button stays. It advances
without counting the current entry as skipped when the entry was already
decided, and counts it as skipped otherwise. The wheel marks a stay button and
explains the state in its tooltip.

## Consequences

- A move bucket can advance while an export stays for inspection in the same pad.
- The same preset can behave differently in two pads; the preset and its chain
  are still shared.
- A move that removes the entry from the collection still lets the viewer move
  on: staying is only possible while the entry is visible.
- The pad page gains one toggle per bound slot; the global switch is gone.
- The exit summary's skip count no longer includes entries that were sorted and
  then continued with Next.
