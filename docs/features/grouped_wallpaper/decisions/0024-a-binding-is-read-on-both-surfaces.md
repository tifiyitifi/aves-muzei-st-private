# 0024 — A binding is read on both surfaces, and liveness is not ownership

Date: 2026-12-10

Extends `0023`.

## Context

`0023` guarded `GroupedLiveWallpaperService.onCreate` against credential-encrypted
storage before the first unlock. A reboot after that fix still crashed: the
engine attaches in the same window, and `onVisibilityChanged → recordSeen` read
the seen flags from `SharedPreferences`. The auto-switch clock, the network/clock
signals and WorkManager enqueueing are the same kind of access.

The same reboot exposed a second gap. `restoreOffer` read only
`WallpaperManager.wallpaperInfo` (home). After the crash, home had fallen back to
MIUI's own live wallpaper while the lock surface still named our dead component
with `mService=null`. The code read "another live wallpaper" as "the user picked
it" and offered nothing, even though the OEM fallback is a live wallpaper too.

## Decision

- Every pre-unlock engine path that touches CE storage is skipped: the seen
  flags, the auto-switch instant, the signal receivers and WorkManager
  enqueueing. `ACTION_USER_UNLOCKED` re-registers the signals; the unlock
  broadcast fills the seen flags afterwards.
- `restoreOffer` reads `FLAG_SYSTEM` and `FLAG_LOCK` separately (one surface
  before Android 14). Ours on either surface wins over whatever the other one
  shows.
- Only when ours is nowhere does another live wallpaper's package decide: one
  from the system image is the OEM's fallback, one the user installed is their
  choice. An unclassifiable package is treated as the user's.
- The pure decision (`restoreBinding`, `shouldOfferRestore`) is unit-tested
  without a device.

## Alternatives rejected

- **Move the preferences to device-protected storage.** It would make the
  pre-unlock engine safe by construction, but it moves shared preferences used
  by the worker too, needs a migration, and the pre-unlock window should not
  auto-advance or record "seen" anyway. Skipping is the smaller, honest fix.
- **Treat every live wallpaper as the user's choice (the old rule).** It keeps
  the conservative behaviour but makes an OEM reset permanently invisible: the
  OEM's fallback is exactly a live wallpaper.
- **Treat every live wallpaper as the OEM's fallback.** It would offer over a
  wallpaper the user deliberately installed. The system-image flag is the
  available distinction; an unknown package stays the user's.
- **Read the lock surface only when home is ours.** That is the state we are
  trying to detect; it inverts the question.

## Consequences

- A reboot before unlock no longer crashes the engine callbacks; the lock screen
  draws the placeholder until the unlock, then reloads.
- A reset is offered again even when the OEM leaves its live wallpaper behind,
  on either surface.
- A user who picks a preinstalled live wallpaper after ours was in use can see
  one dismissible restore offer; a user-installed one never does.
- `RSTR-5` and `R12` register the behaviour; `0023`'s "every reader is guarded"
  claim is extended by this record, not hidden.
