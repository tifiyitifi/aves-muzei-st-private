# Sorting mode — testing

## Host gates

- `./flutterw analyze` must pass.
- `./flutterw test test/features/triage test/features/batch_ops` must pass.
- `pwsh -NoProfile -File scripts/check-triage-rules.ps1` resolves every `F:`
  token and decision link.
- `pwsh -NoProfile -File scripts/check-feature-docs.ps1 -All` must pass after
  the slice is indexed.

No database fixture is required for the wheel model: pads are a thin `appMeta`
JSON store and the undo journal is in memory. The batch action tests use the
in-memory database fixture because they exercise the preset store.

## Manual checks (device)

Use a throwaway album of photos and two empty destination folders. Do not record
real paths or titles in notes.

1. Open a photo in a gallery collection, open the viewer menu, choose
   **Sorting mode**. The floating hub appears at the bottom-right and the normal
   bottom action row is gone.
2. Tap the hub: the three preset buttons fan out toward the upper-left, inside
   the screen. Drag the hub to each corner; the fan follows and snaps near a
   corner.
3. Open Settings → Sorting and change the layout to 2 rings × 4 slots. Reopen
   the wheel: the fan has two rings and the original three bindings survive.
4. Bind a preset to a slot, tap it: the file moves to its bucket, the next photo
   appears, and the count badge increments.
5. Turn auto-advance off. Apply a preset: the wheel stays on the entry and shows
   Next; tap Next to advance.
6. Move the last file of a stored album. The viewer must advance once, not skip
   the next file.
7. Sort a file in the **All photos** lens. The file stays in the lens; the wheel
   must advance by itself when auto-advance is on.
8. Tap Undo. The file returns to its source folder. Tap Undo again; the next
   newest step is taken back, in order.
9. Open the history. The newest applied row offers Undo; older rows do not. A
   step that could not build an inverse shows a warning instead.
10. Build a preset with a resize/convert action plus a move, bind it, and apply
    it. The result is produced and moved; undo removes the output, not the
    source.
11. Add a copy action. Apply it; the original remains and the copy is in the
    target album. Undo removes the copy.
12. Enable the bin, add a trash action, apply it. The viewer removes the file;
    Undo restores it. Disable the bin; the trash row and a preset containing it
    are greyed.
13. Open a read-only or locked-range photo. Sorting mode is not in the menu.
14. Exit a session with decisions. The confirmation appears; after Exit the wheel
    and undo window are gone, while the applied moves remain.

## Regressions to watch

- A normal batch run (no file/metadata action) still writes to the results
  folder and records a result row.
- A batch run with only move/copy/trash must not copy the file into the results
  folder first.
- The normal move path (batch, album contents) must still show its report and
  snackbar: `quiet` defaults to false.
- The normal metadata edit still shows its generic feedback.
- The viewer button row and the wallpaper-picker hook still render when no
  sorting session is active.
