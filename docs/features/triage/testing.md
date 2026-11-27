# Triage — testing

## Host gates

- `./flutterw analyze` must pass.
- `./flutterw test test/features/triage test/features/batch_ops` must pass.
- `pwsh -NoProfile -File scripts/check-triage-rules.ps1` resolves every `F:`
  token and decision link.
- `pwsh -NoProfile -File scripts/check-feature-docs.ps1 -All` must pass after
  the slice is indexed.

No database fixture is required for the wheel model: pads and the journal are
thin `appMeta` JSON stores, and the fan/session tests are pure. The journal
service itself is exercised through the session's `TriageJournal` port. The batch
action tests use the in-memory database fixture because they exercise the preset
store.

## Manual checks (device)

Use a throwaway album of photos and two empty destination folders. Do not record
real paths or titles in notes.

1. Open a photo in a gallery collection, open the viewer menu, choose **Triage**.
   The floating hub appears in the lower right, the normal bottom action row is
   gone, and settings/history/exit sit in a row under the hub.
2. Tap the hub: the three preset buttons fan out toward the upper-left, inside
   the screen. Drag the hub to each side; the fan follows, the controls mirror,
   and the hub stays in the lower half.
3. Open Settings → Triage → Edit pad (or the wheel's gear). Add a second ring of
   five buttons. Every button stays separate; no two overlap at any count from 1
   to 6.
4. Set ring 1 to 5 on a small screen. The buttons shrink instead of overlapping;
   the pad page warns when they would be small.
5. Bind a preset to a slot from its inline dropdown, tap it: the file moves to
   its bucket, the next photo appears, and the count badge increments.
6. Turn auto-advance off. Apply a preset: the wheel stays on the entry and shows
   Next; tap Next to advance.
7. Move the last file of a stored album. The viewer must advance once, not skip
   the next file.
8. Sort a file in the **All photos** lens. The file stays in the lens; the wheel
   must advance by itself when auto-advance is on.
9. Tap Undo in the pill. The file returns to its source folder. Tap Undo again;
   the next newest step is taken back, in order.
10. Open the history: the newest row is on top, an older row offers undo-to-here,
    and Undo all takes back several steps. A step that could not build an inverse
    shows a warning and a forget action; forgetting it unblocks the older rows.
11. Exit the wheel, reopen Triage from the menu: the history is still there and
    the last step can still be undone. Restart the app and check again.
12. Build a preset with a resize/convert action plus a move, bind it, and apply
    it. The result is produced and moved; undo removes the output, not the
    source.
13. Add a copy action. Apply it; the original remains and the copy is in the
    target album. Undo removes the copy.
14. Enable the bin, add a trash action, apply it. The viewer removes the file;
    Undo restores it. Disable the bin; the trash row and a preset containing it
    are greyed.
15. Open a read-only or locked-range photo. Triage is not in the menu.
16. Exit a session with decisions. The confirmation appears; after Exit the wheel
    is gone, the applied moves remain and the journal is kept.

## Regressions to watch

- A normal batch run (no file/metadata action) still writes to the results
  folder and records a result row.
- A batch run with only move/copy/trash must not copy the file into the results
  folder first.
- The normal move path (batch, album contents) must still show its report and
  snackbar: `quiet` defaults to false.
- The normal metadata edit still shows its generic feedback.
- The viewer button row and the wallpaper-picker hook still render when no
  triage session is active.
- A pad saved before per-ring counts still opens with the same number of buttons
  on every ring.
