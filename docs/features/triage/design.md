# Triage — design

How the wheel works, and where the boundaries are.

## 1. Shape of the slice

```
TriageWheel ── taps ──> TriagePresetRunner ──> BatchProfile.actions
     │                        │
     │                        ├─ stage process   → native batch engine (one item)
     │                        ├─ stage placement → BatchEntryActionsService
     │                        ├─ stage metadata  → BatchEntryActionsService
     │                        └─ stage trash     → BatchEntryActionsService
     │
     ├── records a TriageStep with reversible changes → TriageUndoService
     └── writes the step list → TriageHistoryService → appMeta
```

The wheel is a **view over the batch preset pool**, not a second action system.
A slot stores a preset id. The preset editor is the only place a chain is
composed; the wheel only chooses which preset to run.

## 2. Wheel layout

`TriagePad` is `{id, name, layout, slots}` in `appMeta` JSON. `slots` is a flat
list of preset ids in ring order (`''` is an empty slot). `TriagePadLayout` holds
`ringSlots` (1–6 buttons per ring, 1–3 rings), `arcSpanDeg` (60–90), `size`
(compact/regular/large), the hub's normalized `anchorX/anchorY` and `placements`.
Each ring has its own count: the default wheel is one ring of three, and a second
ring can hold four, five or six.

`placements` is a parallel list of optional `(angleDeg, radius)` entries: `null`
follows the automatic fan, a value is a manual slot placement stored relative to
the hub and the base angle. The field is additive in the pad JSON, so a pad saved
before manual placement reads as fully automatic (`0011`).

### Fan geometry (`TriageFanPlan`)

The fan is fitted as a whole, never per button (`0009`):

- the base angle points from the hub toward the screen centre; the span is at
  most a quarter turn, so a hub in the lower half always fans up and never into
  the controls below it;
- for a ring with `n` buttons, the radius is at least
  `(diameter + gap) / (2·sin(span / (2·(n−1))))`, so two neighbours are never
  closer than one diameter plus one gap;
- the next ring starts at least one diameter plus one gap further out;
- the outermost radius is compared with the radius the safe area can offer along
  the sweep, and the whole plan is scaled by `min(1, available / outer)` — the
  radii **and** the diameter. A small screen shrinks the buttons; it never
  overlaps them.

The hub has two side actions (`0012`), so the plan is fitted with the cluster
radius (hub plus the undo/keep ring) rather than the bare hub radius. The fan
therefore starts outside the side actions, however it is oriented.

### Manual placement (`0011`)

`TriageFanGeometry.resolve` starts from the automatic centres and overlays the
manual placements in slot order. A placement is converted to an absolute angle
and radius, clamped to the current arc and safe radius, and accepted only when it
is at least one diameter plus one gap from every other button. A stale placement
that collides falls back to its automatic slot; the automatic slots never move to
make room for a manual one.

A drag uses `resolveCandidate`: the finger point is clamped to the sector, then
pushed out of every button it would overlap. If it still cannot clear after a few
pushes, the drag is refused and the wheel keeps the last valid position. A
placement is stored when the finger leaves the button and the button is no
longer at its automatic centre; returning it to the automatic centre clears the
placement. The pad page can reset every placement at once.

The pad page draws its preview with the same resolver, so the schematic shows the
manual positions too.

### Hub and anchors

The hub is dragged with a pan gesture and saved to the pad. Its horizontal range
now reserves the side actions so neither can leave the safe area. Its vertical
range is the lower 45% of the screen, and the bottom of the range leaves room for
the controls row. A drag that ends near a side snaps horizontally.

### Session controls

Undo and keep sit on the hub's left and right and stay visible whether the fan is
open or closed; undo carries the undoable count as a badge. Settings, history and
exit sit in one row below the hub, starting under it and running toward the
screen centre: settings nearest, then history, then exit. When at least one bound
button stays on the entry, Next joins that row nearest the hub. The row mirrors
when the hub is on the left half.

The bottom-centre pill is gone: the two one-tap decisions moved to the hub, and
Next is a row action. The history sheet is where undo goes further back.

## 3. Preset stages

`BatchActionStage` makes the native/Dart split explicit:

| Stage | Actions | Owner |
| --- | --- | --- |
| `process` | recipe, filter, adjust, rotate, flip, crop, resize, convert, footer, footer trim, refresh time, copy name | native batch engine |
| `placement` | move to album, copy to album | Dart |
| `metadata` | add/remove tag, rating, favourite | Dart |
| `trash` | move source to bin | Dart |

`BatchJob.toMap` sends only `process` tools to the native registry. The
controller applies the other stages after `itemDone`, or directly when the chain
has no process tool. This is why a move bucket does not copy the file into the
results folder first.

The stage order is fixed (process → placement → metadata → trash), regardless of
the row order the editor shows. A pixel chain runs one decode and one encode;
file and metadata work then act on the produced file. The trash stage always
acts on the **source**, even when the placement already moved the result.

## 4. Applying one preset

`TriagePresetRunner`:

1. splits the enabled actions;
2. drops a move whose destination is the file's current folder;
3. asks `BatchPlacementPermissions` for destination/origin access once;
4. runs the process stage through `BatchRunController` with a no-op recorder
   (the wheel does not create batch result rows);
5. applies the Dart stages through `BatchEntryActionsService`;
6. turns the result into a `TriageStep` with `BatchAppliedChange` entries.

`BatchAppliedChange` is the inverse plan, in application order:

- `moveBack(entryUri, directory)`;
- `restoreTags(entryUri, previousTags)`;
- `restoreRating(entryUri, previousRating)`;
- `restoreFavourite(entryUri, previous)`;
- `restoreFromBin(entryUri, directory)`;
- `deleteFile(uri)` for a copy or a produced output.

When the file is an output of this run (`resultIsProduct`), a move adds
`deleteFile(finalUri)` instead of `moveBack`: undoing the step removes the
product rather than returning it to the source folder. A processed chain with no
placement adds `deleteFile(resultUri)` after the service's changes.

## 5. Undo and the journal

Every applied step is written to `appMeta` (`triage.history.v1`) by
`TriageHistoryService`, capped by `triage.undoLimit` (`0008`). The journal
outlives the session; entering the wheel reloads it and prunes it.

Undo is strict LIFO. `TriageSession.undoPlanTo(target)` returns the applied steps
from the newest down to `target`, and stops before the first step without an
inverse; `undoPlan` is the same walk without a target. The wheel executes the
plan one step at a time and stops at the first failure, leaving the remaining
steps applied.

Each change resolves its own `entryUri` when it runs, so a step that moved then
tagged restores the tag on the moved file and then moves it back. A step with no
changes is not undoable and blocks the walk; the history explains it and offers
two ways out: retry, or **forget** it (`discarded`), which keeps the row but
removes it from the stack so older steps become reachable again.

## 6. Session controls

- **Keep** counts the entry as reviewed and always advances; the button sits on
  the hub's right.
- **Next** joins the row below the hub when at least one bound button stays. It
  advances without counting the current entry as skipped when the entry was
  already decided, and counts it as skipped otherwise.
- **Undo** beside the hub takes back the newest applied step.
- **History** opens the journal: newest first, undo-to-here on the reachable
  rows, undo-all at the top, and a forget action on a stuck row.
- **Settings** opens the pad page directly.
- **Exit** asks for confirmation and closes the wheel; the journal stays.
- **Advance** is per button: `TriagePad.advance` is parallel to the slot list,
  defaults to true, and is stored in the pad JSON. A pad saved before it takes
  the old `triage.autoAdvance` value for every button; the old key is read-only
  after that. A move waits 250 ms for the viewer's own move notification before
  advancing, so the next file is never skipped. A stay button keeps the entry
  only while the entry is still in the collection.

## 7. Pad page

`TriagePadEditorPage` is both the wheel's settings button and the app-settings
pad page (`0010`). Above the divider is the draft: name, ring count, one stepper
per ring, arc span, button size and one row per slot with an inline preset
dropdown ("new preset" included), an advance/stay toggle and a shortcut to the
batch preset editor. Below the divider is the undo limit, persisted immediately
and used from the next session. The divider is the contract: above
needs Save, below is instant.

The app settings list still creates, defaults and deletes pads; it opens the same
page.

## 8. Defaults

`BatchProfileStore` seeds three `BatchProfileKind.triage` rows once:

| Id | Name | Chain |
| --- | --- | --- |
| `triage-1` | `sample move 1` (stored empty, localized) | `file.move` → `Pictures/aves_batch_results/sample move 1` |
| `triage-2` | `sample move 2` (stored empty, localized) | `file.move` → `Pictures/aves_batch_results/sample move 2` |
| `triage-3` | `sample move 3` (stored empty, localized) | `file.move` → `Pictures/aves_batch_results/sample move 3` |

An untouched old seed (`1/2/3`, moving into `.../1..3`) is upgraded on the next
read; a seed the user renamed or retargeted is left alone, and the old folders
are never renamed or moved.

The first pad binds exactly those three in one ring. They are normal rows in the
global preset pool, so Batch settings can rename or edit them and a batch run can
use them too.

## 9. Invariants

- **I1** A slot stores a preset id; the wheel never copies an action chain.
- **I2** Only the native batch engine writes pixel output; the wheel records no
  batch result rows.
- **I3** A move/copy acts on the current file; trash always acts on the source.
- **I4** A step is undoable iff its inverse list is non-empty.
- **I5** Undo is LIFO; a newer non-undoable step blocks older ones until it is
  forgotten.
- **I6** No permanent delete is exposed. `deleteFile` is used only for a copy or
  a processed output the run itself created.
- **I7** The bin action and a preset containing it are unavailable when the bin
  is disabled.
- **I8** The automatic fan never overlaps: ring radii come from the density and
  the whole fan is scaled uniformly. A manual placement is accepted only when it
  is one diameter plus one gap from every other button, and a stale placement
  falls back to its automatic slot.
- **I9** The journal survives the session and the app; an inverse is re-resolved
  when it runs, never trusted from the stored identity.
- **I10** The advance flag belongs to the slot, not the preset: the same preset
  can advance in one pad and stay in another.

## 10. Anti-patterns

- Running a move through the native pipeline as a copy into the results folder:
  it doubles I/O and leaves a result row pointing at a file the user moved.
- Adding a second preset/chain editor inside the wheel: the batch editor already
  owns composition, and two editors would drift.
- Clamping a single button to the edge: it overlaps its neighbour and breaks the
  density guarantee.
- Storing a manual placement in screen pixels: the pad would drift whenever the
  fan is scaled for another screen. Store the polar form instead.
- Reflowing every automatic slot when one button is dragged: the user moved one
  button, not the whole wheel.
- Storing the undo journal only in memory: leaving the viewer loses the step the
  user is about to notice (`0008`).
- Trusting a stored inverse without re-resolving its file: a file changed by
  another app would be moved to the wrong place.
- Reaching past a non-undoable step instead of forgetting it: it would apply the
  inverse of an older action to a file a newer action already changed.
- Storing the advance flag on the batch preset: the preset is shared by batch
  runs and every pad, but the flow belongs to one button (`0013`).
