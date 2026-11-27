# Sorting mode — design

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
     └── records a TriageStep with reversible changes → TriageUndoService
```

The wheel is a **view over the batch preset pool**, not a second action system.
A slot stores a preset id. The preset editor is the only place a chain is
composed; the wheel only chooses which preset to run.

## 2. Wheel layout

`TriagePad` is `{id, name, layout, slots}` in `appMeta` JSON. `slots` is a list
of preset ids (`''` is an empty slot). `TriagePadLayout` holds `rings` (1–3),
`slotsPerRing` (2–5), `arcSpanDeg` (60–120), `size` (compact/regular/large) and
the hub's normalized `anchorX/anchorY`.

The view computes the fan from the hub and the screen centre:

- the base angle points from the hub toward the centre;
- each ring's slots are spread over `arcSpanDeg` around that base;
- the ring radius grows by one button diameter plus a gap;
- each radius is clamped against the safe-area edge along its angle, so an
  outer button is pulled inward instead of leaving the screen.

The hub is dragged with a pan gesture. On drag end the anchor is saved to the
pad and snapped to the nearest corner only when it is within 110 px of it.
Session controls (undo, keep, next) sit in one bottom-centre pill, not around the
hub: the fan can reach any angle, while the bottom centre is always free and
cannot collide with a preset button. The hub's own corner carries the menu
(history, settings, exit).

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

## 5. Undo

Strict LIFO. `TriageSession.lastApplied` is the newest applied step, and undo
walks its `changes` backwards. Each change resolves its own `entryUri`, so a
step that moved then tagged can restore the tag on the moved file and then move
it back. A step with no changes is not undoable and blocks older steps; the wheel
and the history show a warning instead of silently skipping it.

The undo window is in memory and bounded by `triage.undoLimit`. Exiting the
session drops it on purpose: a stale inverse could touch a file another app has
changed since.

## 6. Session controls

- **Keep** counts the entry as reviewed. It advances only when auto-advance is
  on.
- **Next** counts the entry as skipped and advances.
- **Undo** runs the inverse plan of the newest applied step.
- **Menu** opens history, settings and exit.
- **Auto-advance** is stored in `triage.autoAdvance`, default on. A move waits
  250 ms for the viewer's own move notification before advancing, so the next
  file is never skipped.

## 7. Defaults

`BatchProfileStore` seeds three `BatchProfileKind.triage` rows once:

| Id | Name | Chain |
| --- | --- | --- |
| `triage-1` | `1` | `file.move` → `Pictures/aves_batch_results/1` |
| `triage-2` | `2` | `file.move` → `Pictures/aves_batch_results/2` |
| `triage-3` | `3` | `file.move` → `Pictures/aves_batch_results/3` |

The first pad binds exactly those three. They are normal rows in the global
preset pool, so Batch settings can rename or edit them and a batch run can use
them too.

## 8. Invariants

- **I1** A slot stores a preset id; the wheel never copies an action chain.
- **I2** Only the native batch engine writes pixel output; the wheel records no
  batch result rows.
- **I3** A move/copy acts on the current file; trash always acts on the source.
- **I4** A step is undoable iff its inverse list is non-empty.
- **I5** Undo is LIFO; a newer non-undoable step blocks older ones.
- **I6** No permanent delete is exposed. `deleteFile` is used only for a copy or
  a processed output the run itself created.
- **I7** The bin action and a preset containing it are unavailable when the bin
  is disabled.

## 9. Anti-patterns

- Running a move through the native pipeline as a copy into the results folder:
  it doubles I/O and leaves a result row pointing at a file the user moved.
- Adding a second preset/chain editor inside the wheel: the batch editor already
  owns composition, and two editors would drift.
- Keeping a per-page anchor: the anchor belongs to the pad, and the wheel is the
  only caller.
- Undoing by guessing from the in-memory entry: a move changes the MediaStore
  identity, so the step must resolve its recorded URI.
- Reaching past a non-undoable step: it would apply the inverse of an older
  action to a file a newer action already changed.
