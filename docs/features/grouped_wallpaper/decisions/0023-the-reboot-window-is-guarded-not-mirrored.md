# 0023 — The reboot window is guarded, not mirrored

Date: 2026-12-10

Superseded by `0025` for the "no pre-unlock frame" part: the guard stays, the
placeholder does not.

## Context

The grouped wallpaper service is `directBootAware`, like Muzei's, so a reboot
creates it before the first unlock. `onCreate` called
`GroupedWallpaperRestore.onWallpaperActive`, which reads `SharedPreferences`:
credential-encrypted storage is unavailable in that window, so the service
crashed at boot and the wallpaper stayed black.

The crash exposed a second gap. The system kept the component bound, and
`isActive` only reads that binding, so the app believed the wallpaper was playing:
"set as wallpaper" prepared a frame, reported success and never opened the system
picker. Only replacing the wallpaper (Muzei, then back) changed the binding and
made the picker reachable.

The lock screen draws this service (the device reports one wallpaper for both
surfaces), so before the unlock the renderer can only read what direct boot
allows: nothing in `filesDir/grouped_wallpaper`.

## Decision

- Keep the service `directBootAware`, matching Muzei and the existing decision to
  stay bound through OEM restarts.
- Before the unlock, `onCreate` does only the storage-free work (instance,
  notification channel, liveness) and registers `ACTION_USER_UNLOCKED`. After
  the unlock it runs the restore bookkeeping, re-posts the bar and asks the
  renderer to reload.
- Every credential-storage reader is guarded (`canUseCredentialStorage`), so a
  future call site cannot reintroduce the crash.
- `isRunning` is a separate platform answer from `isActive`. `isPlaying` needs
  both, and `restoreOffer` offers a re-apply when the component is bound but the
  service is dead and a recent state says it was playing.
- `BOOT_COMPLETED` joins `MY_PACKAGE_REPLACED` in the restore receiver, so the
  hint can reach the user without opening the app.

## Alternatives rejected

- **Stop being `directBootAware`.** The lock screen would be black until the
  unlock and the system would have to rebind afterwards; OEMs on this device
  family have already reset the component instead of rebinding it (`R5`,
  `R7b`), so losing the binding is the worse failure.
- **Move the state and frames to device-protected storage.** Then the lock screen
  could draw the last photo before the unlock. It also means the full queue
  (state, up to 24 cached frames, effects, the decoy) lives in storage readable
  before the unlock, double-written and double-cleaned with the app's files, and
  the locked-group decoy promise would depend on a second writer agreeing with
  the first. The window is one boot-to-unlock per reboot, so this cost is not
  paid.
- **Write one downscaled snapshot of the lock-screen frame to device-protected
  storage.** Smaller than a mirror, but it adds a second, pre-unlock-readable
  copy of a possibly private frame and a lifecycle (group change, disable,
  eviction) that must never leak into the post-unlock state. The placeholder is
  honest for that window, and the reload after unlock is what the user actually
  needs.
- **Treat the binding as enough.** It is exactly the assumption that hid the
  crash: the app cannot offer a way back for a loss it does not see.

## Consequences

- A reboot no longer crashes the service; the lock screen shows the placeholder
  until the first unlock, then the last frame.
- A bound but dead service is reported as not playing, and the restore strip (or
  the boot notification) offers the picker.
- `RSTR-3` / `RSTR-4` register the behaviour; `R12` notes what comes back if the
  guard or the liveness pair is dropped.
