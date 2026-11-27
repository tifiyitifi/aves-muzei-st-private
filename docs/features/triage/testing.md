# Sorting mode — testing

## Host gates

- `./flutterw analyze` must pass.
- `./flutterw test test/features/triage` must pass.
- `pwsh -NoProfile -File scripts/check-triage-rules.ps1` resolves every `F:`
  token and decision link.
- `pwsh -NoProfile -File scripts/check-feature-docs.ps1 -All` must pass after
  the slice is indexed.

No database fixture is required for the manual version: pads are a thin
`appMeta` JSON store and the undo journal is in memory.

## Manual checks (device)

Use a throwaway album of photos and two empty destination folders. Do not record
real paths or titles in notes.

1. Open a photo in a gallery collection, open the viewer menu, choose
   **Sorting mode**. The pad appears and the normal bottom action row is gone.
2. Add a move button in Settings → Sorting, bound to a destination folder.
   Start a session and tap it. The file moves, the next photo appears, and the
   bottom row still shows the pad.
3. Move the last file of a stored album. The viewer must advance once, not skip
   the next file.
4. Sort a file in the **All photos** lens. The file stays in the lens; the pad
   must advance by itself.
5. Tap Undo. The file returns to its source folder. Tap Undo again; the next
   newest step is taken back, in order.
6. Open the history. The newest applied row offers Undo; older rows do not.
7. Add an Add-tag button, apply it, and undo. The tag disappears from the file's
   metadata view.
8. Try a tag on a format without writable metadata. The pad stays on the entry
   and reports the failure.
9. Enable the bin, add a bin button, apply it. The viewer removes the file; Undo
   restores it.
10. Disable the bin and reopen the pad editor. The bin action is not offered.
11. Open a read-only or locked-range photo. Sorting mode is not in the menu.
12. Exit a session with decisions. The confirmation appears; after Exit the pad
    and undo window are gone, while the applied moves remain.

## Regressions to watch

- The normal move path (batch, album contents) must still show its report and
  snackbar: `quiet` defaults to false.
- The normal metadata edit still shows its generic feedback.
- The viewer button row and the wallpaper-picker hook still render when no
  sorting session is active.
