# 0012 — A blocked named Wi-Fi rule asks through an ongoing notice

Superseded by: [0014](0014-the-wifi-access-notice-asks-once-per-wifi-connection.md) for the ongoing notice and its Cancel suppression; the fail-closed, no-fallback decision stands.

Date: 2026-12-17

## Context

Android redacts the connected SSID, `networkId` and BSSID while location services
are off on every release, regardless of `NEARBY_WIFI_DEVICES` (decision 0009).
A rule that names a Wi-Fi network must fail closed without that data. A user who
keeps location services off most of the time still wants automatic switching for
a specific Wi-Fi, so the app must make the missing access visible and actionable
without silently degrading specificity.

Two alternatives were considered:

- **A network-layer fingerprint fallback** (IPv6 prefix, gateway, DNS) captured
  while location was temporarily on. This was rejected explicitly by the user:
  it is not the Wi-Fi name, it can change with router/ISP changes, and collisions
  between identical private networks are possible.
- **A fallback to 「Any Wi-Fi」** when the name is unreadable. Rejected: it loses
  the specificity the rule was created for and could switch on a stranger's
  network.

## Decision

- A named Wi-Fi or identity rule stays fail-closed: no switch, no edge consumed,
  no fallback to any network, no indirect fingerprint.
- When automatic switching and the grouped wallpaper are enabled, the device is
  on Wi-Fi and an enabled named condition cannot be judged, the app posts an
  **ongoing high-importance notification** on a dedicated channel (`壁纸自动切换`
  in Chinese, `Wallpaper auto switch` in English).
- The notice picks **permission** before **location services** when both are
  missing. Permission opens the app's `/wallpaper_auto_switch/fix_wifi` deep link
  (rationale → precise location + nearby Wi-Fi permission; permanent denial opens
  app settings). Location off opens the system location settings directly.
- The notice is `setOngoing(true)` with `setOnlyAlertOnce(true)` and uses a sound
  like the grouped wallpaper bar because MIUI/HyperOS filters silent
  notifications. Only **Cancel** or resolving the cause removes it. Cancel
  records the canceled cause in device-protected preferences and suppresses the
  same cause until it clears or changes; the current group is unchanged.
- Before posting, native code checks `areNotificationsEnabled()` and channel
  importance. When notifications are unavailable, it does not pretend to post,
  and the in-app Wi-Fi banner remains the fallback; enabling automatic switching
  requests the notification permission.
- A manifest-declared, non-exported receiver handles Cancel so it works after the
  app process was killed.
- The notice shows generic text only, never the SSID or rule name.

## Consequences

- `NOTICE-1`, `NOTICE-2`, `ENTRY-2` and `SCHED-7` register the behavior; native
  decision tests cover cause classification and dedupe/cancel.
- `WallpaperAutoSwitchNotice` owns channel `wallpaper_auto_switch`, notice ID
  `7310`, cause prefs and the repair deep link; `WallpaperAutoSwitchHandler`
  exposes `updateWifiAccessNotice`.
- The native network callback debounces connectivity signals by 3 seconds like
  the in-app listener, and `PlatformWallpaperNetworkReader.changes` no longer
  drops updates after the first.

## Supersedes

No prior decision is reversed; this complements `0009`. The earlier plan to use
a network-layer fingerprint is rejected here and was not implemented.
