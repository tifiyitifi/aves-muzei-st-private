# 0020 — The bar is one notification with surface gates

Status: accepted.

## Context

The grouped wallpaper's bar is a foreground-service notification. Android has no
API to show a notification on the lock screen while hiding it from the unlocked
shade: a notification is posted or it is not. The service already promotes the
bar to its own foreground notification because MIUI hides a silent,
non-foreground one on the lock screen, so the foreground state is the only lever
that exists.

The old bar also applied every group step the moment it was tapped. Walking from
group 1 to group 5 therefore baked 2, 3 and 4 on the way, even though the user
only wanted 5. And its custom `RemoteViews` layout left `android.title` and
`android.text` null, which MIUI/HyperOS scores as unimportant and folds off the
lock screen.

## Decision

- **Surfaces are a set.** `lock`, `shade`, both, or none. The service keeps the
  bar and its foreground state only while the current screen state matches a
  chosen surface (`GroupedNotificationPolicy`); otherwise it demotes and cancels
  it. None is the old notification-off switch. The old boolean migrates to both
  or none and stays written for a downgrade.
- **A group switch is a picker, then one command.** Previous/next walks the
  target without touching the wallpaper, wrapping in both directions; the lock
  and photo-step buttons become confirm and cancel. Confirm sends
  `switchGroupTo:<id>` once; the engine resolves the id against the committed
  groups, so no intermediate group is baked. Cancel or a 30-second deadline
  leaves the playing group untouched.
- **The lock button names the group it locks.** `switchLockedGroupId` is compared
  with the group on screen: only the locked group offers unlocking; a lock set
  elsewhere leaves the group buttons frozen but offers to lock the group actually
  showing.
- **The standard title and text carry the custom view's text.** They are the
  input a platform notification filter can score; the custom view remains what is
  drawn.

## Consequences

- A surface that is not selected costs the foreground service: the system may
  reclaim the wallpaper there more eagerly. The setting hint and the About page
  state the trade-off.
- The picker's target is a group id, not a delta, so a group list that changes
  while the picker is open cannot apply a different group than the one shown.
- The bar's `contentKey` has to include the lock ids, the picker target and the
  rotation; otherwise the buttons describe a state the app has already left.
- A future reversal restores the old switch and the immediate step, and is
  recorded here with a `Superseded by` line rather than by deleting this record.
