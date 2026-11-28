# Automatic group switch — testing

## Gates

- `flutter test test/features/wallpaper_auto_switch` — the model, decision,
  schedule, store and service. They need a full native sqlite3 on a Windows host
  (see `AGENTS.md`), like the other database tests.
- `flutter test test/features/wallpaper_lock` — the PIN generation the override
  depends on.
- `flutter analyze`
- `pwsh -NoProfile -File scripts/check-wallpaper-auto-switch-rules.ps1` after
  editing `rules.md`.

## Device checks (`M` rows)

1. **Current Wi-Fi name (PERM-1).** Open a rule, add a network condition, tap
   「Use current Wi-Fi」. Android 13+ asks for nearby Wi-Fi devices; Android 12 and
   older ask for location and need location services on. The connected name
   appears as a chip, once, without quotes.
2. **Unreadable name (PERM-2).** Deny the permission (or hide the SSID), save a
   rule that names a network, and open the list: the banner says the name cannot
   be read, and the rule does not switch while joined to that Wi-Fi.
3. **Lock follow (LOCK-5).** Lock group A, make a rule targeting B with 「Ignore
   the lock」 (prove the PIN), and let it fire. The wallpaper shows B, the bar's
   group buttons stay greyed, and unlocking with the PIN clears the lock on B.
4. **Overdue boundary (SCHED-4).** Arm a window that is already open, force-stop
   the app, lock the phone, wait past the boundary, and unlock. The home screen
   shows the group after the service's visibility check, without opening the app.
5. **Background boundary.** With the app closed, a window that opens while the
   phone is awake switches within a couple of minutes on a device without
   aggressive battery saving. Treat a longer delay as expected (decision 0004),
   not a failure.
6. **One writer.** With the app open on the wallpaper page, change the network so
   a rule fires. The page's current-group mark moves without reopening it.

## Fixtures

- Use stand-in names: `home-wifi`, `office-wifi`, `group-a`, `group-b`.
- Time windows in tests are built from `DateTime(2026, ...)` constants, never from
  the wall clock, so a run at any hour is deterministic.

## Commit discipline

- A behaviour change updates `spec.md` and `rules.md` in the same change.
- A new condition kind adds: the enum value, the matcher branch, the editor row,
  the summary label, the boundary rule (if time-based) and at least one test.
