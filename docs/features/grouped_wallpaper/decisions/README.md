# Decision records

Append-only. A decision keeps its text when it is reversed; it gains a
`Superseded by` line and the new record explains why.

| Record | Decision |
| --- | --- |
| [0001](0001-a-slot-id-is-only-valid-in-its-generation.md) | A slot id is only valid inside the generation that produced it |
| [0002](0002-the-previous-wallpaper-flash-is-the-system.md) | The previous-wallpaper flash belongs to the system, not the app |
| [0003](0003-the-slice-readme-stays-the-mechanism-doc.md) | The slice README stays the mechanism doc until the register is stable |
| [0004](0004-a-step-that-baked-reads-the-baked-frame.md) | A step that baked reads the baked frame, not the renderer's stale slot |
| [0005](0005-the-flash-is-a-launcher-cache-refreshed-by-a-re-apply.md) | The flash is a launcher cache refreshed by a re-apply, not the renderer |
| [0006](0006-the-gesture-view-is-the-root-of-its-flow.md) | A gesture-opened view is the root of its flow, so back leaves to the desktop |
| [0007](0007-the-album-destination-is-a-stored-album.md) | The album destination is the photo's stored album, not a path condition |
| [0008](0008-the-drawer-entry-opens-the-ranges-wallpaper-page.md) | The drawer's wallpaper-groups entry opens the same destination as the range's action |
| [0009](0009-a-marker-carries-its-seeded-flag.md) | A new-photo marker carries its seeded flag |
| [0010](0010-reading-the-marker-may-burn-an-entry-id.md) | Reading the marker may burn one entry id — accepted |
| [0011](0011-the-base-has-no-implicit-all-images.md) | The wallpaper base has no implicit 「all images」; an empty base fails closed and the user pins the image filter |
| [0012](0012-a-fault-keeps-the-picture.md) | A failed sync keeps the picture already on screen and reports once |
| [0013](0013-an-external-group-write-joins-the-draft.md) | An external group write is saved immediately and joined into the page draft |
| [0014](0014-the-interval-waits-for-the-photo-to-be-seen.md) | A boundary moves only a surface whose photo has been seen; no catch-up on show. Superseded by [0028](0028-the-screen-off-boundary-defers-one-catch-up.md) for the screen-off deferral |
| [0015](0015-a-backup-appends-and-omits-device-state.md) | A backup appends groups with fresh ids, omits device facts and never makes a group current |
| [0016](0016-random-is-a-whole-group-cycle.md) | Random is a persisted whole-group cycle, not a 32-photo recent-window filter |
| [0017](0017-the-group-tile-marks-the-current-group.md) | The group tile's lamp marks the current group; other enabled groups are paused while playing and stopped when off |
| [0018](0018-a-kept-frame-is-not-a-slot-id.md) | A kept frame is the photo on screen in the same group, never a recycled slot id |
| [0019](0019-next-is-a-new-photo-not-a-history-step.md) | Next is a new photo; history is the usage-history page |
| [0020](0020-the-bar-is-one-notification-with-surface-gates.md) | The bar is one notification: surfaces gate its foreground state, a group switch is confirmed before it applies, and the standard title/text carry the custom view's text |
| [0021](0021-a-restriction-cannot-replace-a-base.md) | A restriction or supplement cannot replace a missing base source; a source-less group resolves to zero everywhere |
| [0022](0022-the-pad-picker-replaces-slots-and-hides-the-rest.md) | The view pad picks a group before switching, hides the other buttons, and stores its two picker cells as positions |
| [0023](0023-the-reboot-window-is-guarded-not-mirrored.md) | The reboot window is guarded, not mirrored: no pre-unlock frame in device-protected storage |
| [0024](0024-a-binding-is-read-on-both-surfaces.md) | A binding is read on both surfaces, and liveness is not ownership |
| [0025](0025-the-boot-frame-is-one-mirrored-file.md) | The boot frame is one mirrored file, not a mirrored state |
| [0026](0026-a-null-lock-wallpaper-follows-home.md) | A null lock wallpaper follows the home one |
| [0027](0027-history-shows-one-combined-content-scope.md) | History shows one combined content scope, with an aggregate All groups row and a surface badge for mixed screens |
| [0028](0028-the-screen-off-boundary-defers-one-catch-up.md) | A boundary that lands while the screen is off defers per seen surface and catches up once when that surface is visible. Superseded by [0029](0029-the-advance-grid-keeps-its-phase.md) |
| [0029](0029-the-advance-grid-keeps-its-phase.md) | The advance grid keeps its phase, and a sleeping screen still advances an already-seen photo once |
| [0030](0030-history-selection-is-row-based.md) | History selection is row-based: media actions dedupe photos, record actions keep rows, and the page reuses the app's action pipelines |
| [0031](0031-deleting-history-prunes-the-playing-walk.md) | Deleting history records prunes the playing group's home and lock walks, keeping the photo on screen as the anchor |
