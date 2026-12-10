# 0025 — The boot frame is one mirrored file

Date: 2026-12-11

Supersedes the "no pre-unlock frame" part of `0023`; extends `0024`.

## Context

`0023` guarded the boot window and accepted the renderer's placeholder until the
first unlock. A device report made that unacceptable: every reboot showed the
grey placeholder on the lock screen for the whole boot-to-unlock window, even
though the wallpaper was healthy (the service stayed alive, the state and frames
were intact, and the unlock restored the photo).

The state, the queue and the frames live in credential-encrypted storage, which
the `directBootAware` service cannot read before the unlock. Something must
therefore be readable in device-protected storage, and the question is only
*what*.

## Decision

- Dart mirrors **one file**: the image the lock screen draws — `state.lock` when
  the group splits its surfaces, otherwise the current photo's lock effect.
  `boot.webp` and a small `boot.json` are written into device-protected storage
  after every state write; a state with no photo deletes them.
- It is a **copy**, not a second encode: the baked frame already has the pixels,
  so the extra cost is one file write per state change.
- The renderer reads it only when `state.json` is unreadable, draws it (with the
  same pan window as a slot) instead of the placeholder, and deletes the texture
  as soon as the real state loads.
- The snapshot is refreshed on every write, so after a photo change the next boot
  shows the photo that was on screen, not the first one ever baked.

## Alternatives rejected

- **Mirror the whole state root.** The queue, up to 24 cached frames, the effects
  and the decoy would all be duplicated and double-cleaned, and a second writer
  would have to agree with the first about generations (`C1`, `C2`). One file
  cannot drift.
- **Keep the placeholder.** Honest, but the user reads it as "the wallpaper is
  broken" — the same report that opened this decision.
- **Draw a bundled or solid-color still.** Cheap, but it is a picture the user
  never chose, shown on the screen they look at most.
- **Bind the service after the unlock only (drop `directBootAware`).** The OEM on
  this device family already resets the wallpaper instead of rebinding it
  (`R5`, `R7b`), so the lock screen would show the OEM default and the component
  could be lost.

## Privacy

Device-protected storage is readable before the unlock, which is the point. The
file is restricted to the frame the lock screen itself draws, so it reveals
nothing the screen behind the keyguard does not already show: a split group's
decoy is what the snapshot holds, never the home photo. The screenshot a user can
take of their own lock screen is the same content.

## Consequences

- A reboot shows the last photo on the lock screen, then the real state takes over
  after the unlock; the placeholder only appears when no snapshot exists yet.
- A stale snapshot can survive a group change until the next write, which is the
  same window a static preview would have.
- `RSTR-6` registers the behaviour; `testing.md` gains the reboot step.
