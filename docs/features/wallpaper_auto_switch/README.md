# Automatic wallpaper group switch

Switches the grouped wallpaper to a chosen group when a rule's conditions all
hold: the active network (Wi-Fi name or mobile data), the time of day, the
weekday or a date window.

Status: **in progress** (implemented on `avest-dev`, not released).

## Scope

In scope:

- an ordered list of rules, each one a target group plus an AND of conditions;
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
- evaluation from the app, the wallpaper service and the headless worker.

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
| Native channel | `deckers.thibault/aves/grouped_wallpaper`, method `scheduleAutoSwitch`; `deckers.thibault/aves/wallpaper_auto_switch`, method `wifiIdentity` |
| Worker command | `applyAutoSwitch` (`GroupedWallpaperCommand.applyAutoSwitch`) |
| WorkManager names | `live_wallpaper_grouped_auto_switch`, `live_wallpaper_grouped_auto_switch_now` |
| Page route | `/wallpaper_auto_switch`; rule editor `/wallpaper_auto_switch/rule` |
| Permissions | `ACCESS_FINE_LOCATION` + `ACCESS_COARSE_LOCATION` (every release; precise location and location services are required to unredact the SSID and identity), `NEARBY_WIFI_DEVICES` (API 33+, never for location, also required on some OEM builds), `ACCESS_NETWORK_STATE` (read the active transport, no prompt) |

## Known limitation

Android redacts the connected Wi-Fi name and the saved-network identity unless
the app holds precise location and location services are on, on every release
(decision 0009). Without them, SSID and hidden-network conditions fail closed;
「Any Wi-Fi」, mobile data, time, weekday and date conditions keep working. The
permission rationale dialog and the in-app Known issue (entry 10) tell the user
the same thing.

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
| Native Wi-Fi identity | `features/wallpaper_auto_switch/WallpaperAutoSwitchHandler.kt` |
| Tests | `test/features/wallpaper_auto_switch/` |

## Privacy note

Every network name, group name and path in this directory is a stand-in. See
`docs/README.md`.
