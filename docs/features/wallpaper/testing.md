# Wallpaper family — testing

## Gates

| Gate | Command | Question |
| --- | --- | --- |
| Analysis | `.flutter/bin/flutter.bat analyze` | does it type-check under the repo lints |
| Dart tests | `.flutter/bin/flutter.bat test test/features/muzei_wallpaper test/features/wallpaper_auto_advance test/features/wallpaper_lock` | do the state, bake, source, interval and lock rules hold |
| Kotlin unit tests | `./gradlew :app:testCustomDebugUnitTest "-Ptarget=lib/main_custom.dart"` | do the native state, queue, viewport and interval decisions still hold |
| Rule register | `pwsh -NoProfile -File scripts/check-wallpaper-rules.ps1` | does every `F:` token resolve |
| Device checklist | below | does it work on a real launcher |

The Kotlin tests the family relies on are `AdvanceRequestQueueTest`,
`WallpaperFileStateTest`, `WallpaperViewportTest` (Muzei) and
`AutoAdvanceIntervalTest` (refill). The register records them as `-:native`
because the host register checker only resolves Dart test names.

## Fixtures

- State, bake, source, prefs and interval tests are host tests; the state store
  uses a temporary directory and the app's in-memory services.
- The refill isolate itself needs the native worker and a real Flutter engine,
  but its dispatch is pure and covered on the host
  (`test/features/live_wallpaper_refill/refill_entry_test.dart`): target
  selection, strict `advance`, malformed calls and the missing callback handle.
  The `initialized` handshake remains device-only.
- `wallpaper_lock_service_test` injects the security service and the store, so
  the PIN rules run against fakes.

## Device checklist

1. Set the Muzei wallpaper, then tap twice quickly. Expect both taps to advance
   instantly and the page to describe the photo actually shown. (`CTL-2`,
   `CTL-10`)
2. Force-stop the app, then tap the wallpaper. Expect the background refill to
   advance and the next launch to adopt it. (`REF-1`, `REF-3`)
3. Change the effects while dragging, then release. Expect the preview to follow
   the slider and the desktop to rebake once. (`APL-1`, `CTL-9`)
4. Pick a single picture, delete the original from the library, restart. Expect
   the wallpaper to keep showing the private copy. (`SRC-13`)
5. Open the interval editor, add a custom value at the bounds, delete it, then
   reset all. Expect both wallpapers' selections to follow and `Off` to remain.
   (`AUT-1`, `AUT-5`)
6. Lock the group switch with a PIN, restart the app, then try to leave the
   group. Expect the PIN prompt and the group to stay on a wrong PIN. (`LCK-4`,
   `LCK-6`)
7. Set a short interval on a split group. Stay in another app for three cycles:
   expect at most one change per surface, then none until that surface is seen.
   Return home and expect one frame, not a change on top of it. Stay on the lock
   screen for three cycles: expect the decoy to change and the home photo to
   stay. Turn the screen off across a cycle and turn it back on: expect no bake
   while off, then one catch-up on the first visible surface that had already
   seen its photo, and the next change a full interval after that catch-up. A
   photo baked while unseen must not be replaced on wake; its next change must
   be a full interval after it was first seen. (`AUT-13`, `AUT-16`, `AUT-17`,
   `AUT-18`, `AUT-19`)
8. Tap the wallpaper once while a home/lock surface switch is still decoding,
   then force-stop and relaunch. Expect the promoted photo to be the one the
   renderer adopted, not the surface that finished decoding later. (`RND-1`)

## Privacy

Describe photos and albums by kind. Never record a real wallpaper path, a PIN or
a device account in a test or this file.
