# The preset editor edits the whole pool

Status: accepted.

## Context

The preset editor was a form for one row: the caller passed the profile, and the
page could change that row's name, description and chain but nothing else. The
grouped wallpaper settings row opened a picker dialog first, then pushed the
editor for the chosen row. Tapping the row, switching rows and adding a row were
three different surfaces, and the editor could not reach the other two. The batch
processing sheet already worked differently: it lists the whole pool, lets the
user switch rows and save a new one without leaving.

## Decision

The preset editor is a view of the whole global pool:

- a dropdown lists every saved preset and selects the row the page was opened
  with;
- a plus button starts a new preset in the same page;
- Save writes the selected row and stays on the page;
- Save as new creates a copy from the current chain;
- Delete removes the selected row and selects another (or the new state);
- switching rows only loads the target; it never changes a binding;
- explicit `Use this preset` binds the selected row, independent of the save
  policy;
- unsaved edits guard switching, starting a new preset and closing with
  Save / Discard / Cancel.

Every entry point that opened the one-row editor now gets the pool view. The
triage pad passes `bindEntryPoint: false`: its slots are the selection, so the
editor must not change a `BatchProfileKind` binding.

## Why

- One editor should answer "which preset?" and "what does it do?" together. The
  old split made the user leave the editor to change the row it was editing.
- A grouped wallpaper settings row that opens a picker and then a second page does
  not match the batch-processing sheet the user already knows.
- Staying on the page keeps a row visit useful after a save and makes the pool
  the natural unit of work.

## Consequences

- The page keeps mutable form state and reloads the controllers on a switch; a
  dirty flag guards the switch and the close.
- Callers pass the entry point kind, not the row's kind. A saved row keeps its own
  kind through `existing.kind`; the entry point is the binding target.
- The triage pad receives the last saved row id on exit and fills the slot that
  opened the editor.
- The grouped settings page no longer has its own picker dialog.

## Alternatives rejected

- Keep the one-row editor and add a second "preset picker" button: it is the same
  split in a new place, and the page still cannot add a row.
- Reuse the batch run sheet: it is a run surface (target, retention, history, run
  button), not a save surface.
