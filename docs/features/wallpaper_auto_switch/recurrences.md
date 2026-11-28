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
5. The boundary passed while the device slept; it is applied on the next show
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

## C3 — The edge memory and the app's group list

A switch writes the `current` flag and the edge. The wallpaper page's draft,
`WallpaperGroupController.reloadSaved` and the notification's native switch all
read that flag. A change to how `current` is written must keep
`selectCurrent(markDirty: false)` for trigger switches, or the page starts asking
to save changes the user did not make.
