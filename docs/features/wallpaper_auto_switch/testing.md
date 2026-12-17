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

## Device checks

0. **Condition semantics (COND-1, COND-4).** Add two network conditions for
   `home-wifi` and `office-wifi` to one rule targeting group B, with the phone on
   one of them: the rule matches either network, not only both. Add a time window
   that is not active: the rule stops matching until the window opens (different
   kinds AND). Two time windows or two weekday sets behave as alternatives.
1. **Current Wi-Fi name (PERM-1, PERM-7).** Open a rule, add a network condition.
   The row shows whether the name can be read and offers 「Grant permission」.
   Tapping it first shows the rationale dialog (why precise location, what is read,
   what stops working without it); continuing asks for precise location on every
   release and, on Android 13+, also for nearby Wi-Fi devices. Choose Precise and
   turn location services on. The connected name appears without quotes, and
   「Use current Wi-Fi」 adds it as a chip.
2. **Permanent denial (PERM-3).** Deny the request twice (or choose 「Don't ask
   again」). The action becomes 「Open app settings」, the settings page opens on
   this app, and granting there and returning fills the name without reopening the
   dialog.
3. **Location services (PERM-4).** On any release, grant precise location and turn
   location services off: the row says to turn them on instead of blaming the
   permission and offers 「Open location settings」; turning them on and returning
   fills the name.
4. **Hidden name (PERM-5).** With the permission granted, disconnect from Wi-Fi:
   the row says no Wi-Fi. Join a network that hides its SSID: the row says the name
   is hidden, and either offers 「Use this network」 or says the identity is
   unavailable. With location services off on any release the row names location
   services instead. None of these is reported as a permission problem.
5. **Hidden network capture (NET-5).** On the hidden network, press 「Use this
   network」: a dialog asks for a label (prefilled 「Hidden Wi-Fi」). Saving adds a
   chip with that label and the rule summary shows it. Two hidden networks captured
   in turn get two distinct chips.
6. **Hidden network switch (NET-5).** Close the app, leave the hidden network, then
   join it again: the rule switches once, within the same delay as a named network,
   and a second evaluation does not switch again. Capture and verify with the same
   build type: the salt is scoped to the signing key.
7. **Stale identity (NET-6).** Forget the hidden network and re-add it, then open
   the rule: the old chip no longer matches, the row offers the capture action
   again, and the rule does not fire until the new identity is added.
8. **No identity (NET-7, PERM-6).** If the device exposes no identity for the
   hidden network even with the permission granted, the row says the device does
   not expose it and offers no dead button; the rule keeps failing closed.
9. **Unreadable name (PERM-2).** Save a rule that names a network while the name is
   unreadable, and open the list: the banner explains it and offers the same
   permission action; the rule does not switch while joined to that Wi-Fi. A rule
   that stores the connected identity does not raise the banner.
10. **Already current (EDGE-5).** Make the rule's target the current group and press
    「Apply now」: the snackbar says the group is already showing, no frame is baked,
    and the rule's last-applied time does not change.
11. **Lock follow (LOCK-5).** Lock group A, make a rule targeting B with 「Ignore
    the lock」 (prove the PIN), and let it fire. The wallpaper shows B, the bar's
    group buttons stay greyed, and unlocking with the PIN clears the lock on B.
12. **Overdue boundary (SCHED-4).** Arm a window that is already open, force-stop
    the app, lock the phone, wait past the boundary, and unlock. The home screen
    shows the group after the service's visibility check, without opening the app.
13. **Background boundary.** With the app closed, a window that opens while the
    phone is awake switches within a couple of minutes on a device without
    aggressive battery saving. Treat a longer delay as expected (decision 0004),
    not a failure.
14. **One writer.** With the app open on the wallpaper page, change the network so
    a rule fires. The page's current-group mark moves without reopening it.
15. **Clean page draft (DRAFT-2).** Open the wallpaper group page and change
    nothing, then change the network so a rule fires. The wallpaper switches, the
    page's current-group mark follows, the page does not become dirty and leaving
    it asks for no discard. With an unsaved edit on the page, the same event must
    postpone the switch instead (DRAFT-1).
16. **Blocked named Wi-Fi notice (NOTICE-1, NOTICE-2, NOTICE-3, ENTRY-2).** With automatic
    switching and the grouped wallpaper on, a rule naming `home-wifi`, a current
    group different from its target, and the phone on Wi-Fi: turn location
    services off. Connect/reconnect Wi-Fi while the device is unlocked: one
    dismissible 「壁纸自动切换」 notice must appear (permission cause first if precise
    location is missing; location cause otherwise), the group must not change,
    and the rule edge must not be consumed. On MIUI test it in the shade and with
    the screen locked; it must not be silent, it must not be ongoing (it can be
    swiped), and it survives killing Aves. Tap the body, then repeat with
    「去开启」, then with 「取消」: the matching repair surface opens for the first
    two (with permission missing the page's rationale and system prompt appear),
    the notice disappears each time, the group stays unchanged, and no later
    evaluation in this connection re-posts it; after enabling access the next
    evaluation switches normally. Swiping it away has the same effect.
    Deny the notification permission or disable the channel: the notice is not
    shown and the in-app Wi-Fi banner offers the same repair. Reboot while still
    connected: it is not re-posted for the same connection. Disconnect and
    reconnect Wi-Fi: the next blocked evaluation asks once again.
    Add a time window that is not active to that rule: no notice appears, and
    when the window opens later in the same connection it asks once.
    Open the rule and turn off 「Wi-Fi 权限提醒」 while still blocked on Wi-Fi with
    location off: the notice and in-app banner clear and the rule does not
    switch. Turn the switch back on in the same connection: no new notice; only a
    new Wi-Fi connection re-arms it.
17. **Why location and manual turn-off (PERM-8).** Open the rule editor, tap
    「条件说明」: the dialog explains same-kind OR / different-kind AND, the
    inclusive/exclusive bounds, why Android ties the Wi-Fi name to location, and
    that Aves cannot turn location off. The permission rationale and Known issue
    10 say the same. After enabling location, switching works; the app never
    turns location off by itself—the user closes it from Quick Settings, and the
    named Wi-Fi rule then fails closed (silently if its notice is off).

## Fixtures

- Use stand-in names: `home-wifi`, `office-wifi`, `group-a`, `group-b`.
- Time windows in tests are built from `DateTime(2026, ...)` constants, never from
  the wall clock, so a run at any hour is deterministic.

## Commit discipline

- A behaviour change updates `spec.md` and `rules.md` in the same change.
- A new condition kind adds: the enum value, the matcher branch, the editor row,
  the summary label, the boundary rule (if time-based) and at least one test.
