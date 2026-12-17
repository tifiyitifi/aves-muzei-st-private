# Automatic wallpaper group switch

Switches the grouped wallpaper to a chosen group when a rule's conditions hold:
different kinds AND together, several conditions of the same kind OR together
(the active network, the time of day, the weekday or a date window).

Status: **in progress** (implemented on `avest-dev`, not released).

## Scope

In scope:

- an ordered list of rules, each one a target group plus conditions: different kinds AND together, several conditions of the same kind OR together;
- the master switch and the per-rule enable switch, which are independent of
  saving a rule;
- a network condition by transport and, for Wi-Fi, by one or more SSID names, or
  by the device-local identity of a saved network whose name the platform hides;
- time-of-day windows that may cross midnight, weekday sets with workday/weekend
  presets, and inclusive date windows;
- an edge trigger: a rule switches when it starts matching, never on every
  evaluation;
- the group lock: respect it (the switch silently fails) or ignore it with the
  PIN proved once, which lapses when the PIN changes;
- evaluation from the app, the wallpaper service and the headless worker;
- a one-shot, dismissible high-importance notice per Wi-Fi connection that asks
  for Wi-Fi permission/location services or offers Cancel (no switch, no fallback
  to any Wi-Fi), with a per-rule switch that makes the rule fail silently instead.

Out of scope:

- public holidays (the weekday condition is a plain day set);
- switching the Muzei wallpaper;
- picking a new photo within the group (that is `wallpaper_auto_advance`);
- exact-instant alarms: the background boundary is best effort, and the switch
  is guaranteed at the first moment the wallpaper can be seen.

## Version facts

| Fact | Value |
| --- | --- |
| Storage | AppMeta: `wallpaper.autoSwitch.rules`, `.master`, `.state` (no schema change) |
| PIN generation | AppMeta `wallpaper.lock.pinGeneration`, bumped by `WallpaperLockService.changePin` |
| Native channel | `deckers.thibault/aves/grouped_wallpaper`, method `scheduleAutoSwitch`; `deckers.thibault/aves/wallpaper_auto_switch`, methods `wifiIdentity`, `openLocationSettings`, `updateWifiAccessNotice` |
| Notice | Notification channel `wallpaper_auto_switch` (「壁纸自动切换」); fixed notice ID `7310`; one-shot per Wi-Fi connection, dismissible; action receiver `WallpaperAutoSwitchNoticeReceiver`; fix deep link `/wallpaper_auto_switch/fix_wifi` |
| Worker command | `applyAutoSwitch` (`GroupedWallpaperCommand.applyAutoSwitch`) |
| WorkManager names | `live_wallpaper_grouped_auto_switch`, `live_wallpaper_grouped_auto_switch_now` |
| Page route | `/wallpaper_auto_switch`; rule editor `/wallpaper_auto_switch/rule` |
| Permissions | `ACCESS_FINE_LOCATION` + `ACCESS_COARSE_LOCATION` (every release; precise location and location services are required to unredact the SSID and identity), `NEARBY_WIFI_DEVICES` (API 33+, never for location, also required on some OEM builds), `ACCESS_NETWORK_STATE` (read the active transport, no prompt) |

## Known limitation

Android redacts the connected Wi-Fi name and the saved-network identity unless
the app holds precise location and location services are on, on every release
(decision 0009). Without them, SSID and hidden-network conditions fail closed;
「Any Wi-Fi」, mobile data, time, weekday and date conditions keep working. The
permission rationale dialog, the condition help dialog and the in-app Known
issue (entry 10) tell the user the same thing, including that the app cannot
turn location services off and the user must do so manually in Quick Settings or
system settings. While an otherwise-eligible named Wi-Fi rule is blocked on
Wi-Fi and its Wi-Fi permission notice is on, a dismissible high-importance notice
asks for the permission or location services once per Wi-Fi connection, with
Cancel that leaves the current group unchanged; only the observed end of the
connection re-arms it (decisions 0011–0014). A rule with its notice off still
fails closed but stays silent; the page banner uses the same predicate. No
network-layer fingerprint or 「Any Wi-Fi」 fallback is used: the rule stays
specific and fails closed.

## Reading order

1. `spec.md` — the acceptance criteria.
2. `rules.md` — the case register; every row names its evidence.
3. `decisions/` — why the judgement calls went the way they did.
4. `recurrences.md` — the complaints this feature is expected to collect.
5. `testing.md` — gates and the device checks.
6. `tasks.md` — what is still open.
7. `docs/features/grouped_wallpaper/` and `docs/features/wallpaper/` — the engine,
   the lock and the background refill this feature drives.

## Code map

| Layer | Path |
| --- | --- |
| Models (rule, condition, decision, schedule) | `lib/features/wallpaper_auto_switch/model/` |
| Store | `lib/features/wallpaper_auto_switch/db/wallpaper_auto_switch_store.dart` |
| Service, network reader, Wi-Fi access, applier, platform call | `lib/features/wallpaper_auto_switch/services/` |
| Pages and widgets | `lib/features/wallpaper_auto_switch/view/` |
| Native schedule and signals | `LiveWallpaperRefillScheduler.kt`, `LiveWallpaperRefillTargets.kt`, `GroupedLiveWallpaperService.kt`, `GroupedWallpaperHandler.kt` |
| Native Wi-Fi identity and notice | `features/wallpaper_auto_switch/WallpaperAutoSwitchHandler.kt`, `WallpaperAutoSwitchNotice.kt`, `WallpaperAutoSwitchNoticeReceiver.kt`, `WifiConnectionTracker.kt` |
| Tests | `test/features/wallpaper_auto_switch/` |

## Privacy note

Every network name, group name and path in this directory is a stand-in. See
`docs/README.md`.
