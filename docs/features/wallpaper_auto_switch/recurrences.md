# Automatic group switch — recurrences

Complaints that return, and the couplings that spread a change.

## R1 — "It did not switch when it should have"

The likely causes, in the order to check them:

1. The rule's edge was already consumed and the rule still matches (decision
   0002). The list shows 「Matches now」 instead of a switch.
2. The group lock protects another group and the rule respects it (`LOCK-1`), or
   the PIN changed and the override is stale (`LOCK-4`). The list names both.
3. The target group was disabled or deleted (`TARGET-1`/`TARGET-2`).
4. The Wi-Fi name cannot be read, so a named condition never matches (`NET-3`).
   Check precise location and location services first (decision 0009): without
   both, every SSID and identity read is redacted, even on Android 13+. A hidden
   network needs a captured identity (`NET-5`); without one, or after the network
   was forgotten and re-added, the rule fails closed (`NET-6`/`NET-7`). While a
   named Wi-Fi rule is blocked on Wi-Fi, a one-shot notice asks for permission or
   location with Cancel; it is posted once per Wi-Fi connection, Cancel only
   dismisses it, and the next observed connection re-arms it (`NOTICE-1`/
   `NOTICE-2`, decision 0014). A rule can turn the notice off to fail silently
   (`NOTICE-3`), and only an otherwise-eligible rule that names Wi-Fi prompts.
5. A same-kind condition group is an OR, so two Wi-Fi conditions `CMCC-zAne` and
   `CMCC-nVen` match either network (`COND-4`); different kinds such as network
   and time remain AND.
6. The boundary passed while the device slept; it is applied on the next show
   (`SCHED-4`).

The page's live hint is the first answer; the `log.wallpaper_auto_switch` channel
is the second.

## R2 — "It switched back after I picked another group"

That is decision 0002 working: the rule only fires on the edge. Turning the rule
off and on, or 「Apply now」, is the explicit re-trigger. If this is requested often
enough, the `tasks.md` re-assert option is the answer — not a silent change to the
default.

## C1 — The lock's PIN generation

`WallpaperLockService.changePin` bumps the generation, and every override reads
it. Changing the PIN flow, the AppMeta key or the authorization rule touches both
`wallpaper_lock` and this feature.

## C2 — The worker command

`applyAutoSwitch` is one string shared by `GroupedWallpaperCommand` (Dart),
`LiveWallpaperRefillScheduler.TRIGGER_COMMAND` (Kotlin) and
`LiveWallpaperRefillTargets` (routing). Renaming it in one place silently disables
the background path.

## R3 — "Two Wi-Fi conditions never matched"

A rule with two network conditions used to AND them, so `CMCC-zAne` and
`CMCC-nVen` could never both hold. Same-kind conditions are alternatives
(decision 0011, `COND-4`); different kinds still AND. The condition summary joins
same-kind alternatives with the name separator and kinds with ` + `.

## C3 — The edge memory and the app's group list

A switch writes the `current` flag and the edge. The wallpaper page's draft,
`WallpaperGroupController.reloadSaved` and the notification's native switch all
read that flag. A change to how `current` is written must keep
`selectCurrent(markDirty: false)` for trigger switches, or the page starts asking
to save changes the user did not make.

## C4 — The Wi-Fi identity

`WallpaperAutoSwitchHandler.CHANNEL` (Kotlin) and
`wallpaperAutoSwitchChannelName` (Dart) are the same string, and the handler is
registered in both the app engine and `LiveWallpaperRefillEngine.registerChannels`;
a missing registration makes hidden-network rules fire only while the app is open.
The stored fingerprint is `SHA-256(ANDROID_ID + ":" + networkId)`: changing the
shape, the salt or the id source silently invalidates every captured identity, and
a rule keeps failing closed without an error. The id is location sensitive like the
SSID: without precise location and location services it is redacted to `-1`, so
the capture action must not be offered then (decision 0009). Bump a decision record with any such
change, and add the device step from `testing.md` that re-captures a hidden network.

## C5 — The Wi-Fi access notice

The Dart predicate `wallpaperSwitchWifiAccessBlocked`, the native notice's cause
classification (`permission` before `locationOff`), the one-shot marker in
device-protected preferences (`notified`, `postedCause`), the connection reset in
`WifiConnectionTracker`, the channel ID, the deep link
`/wallpaper_auto_switch/fix_wifi` (registered in `HomePage.allowedShortcutRoutes`
and `HomePage`'s route switch) and the manifest action receiver all name the same
blocked issue. Changing one without the others leaves a notice that cannot be
posted, opened, dismissed or re-armed; see decisions 0012–0014 and
`NOTICE-1`/`NOTICE-2`.
