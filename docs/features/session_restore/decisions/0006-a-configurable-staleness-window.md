# The session window is a setting, defaulting to thirty minutes

Status: accepted. Supersedes `0002-no-expiry-the-lifecycle-clears-it`.

## Context

The snapshot survives a process death while paused. `0002` treated the
lifecycle signals (back-out, task swipe) as exact and restored the snapshot at
any age. In practice the process can be killed days after the last pause, and
the next launcher tap then reopens a page the user no longer remembers opening,
such as the wallpaper page reached from another surface.

## Decision

The snapshot carries `savedAt` (epoch milliseconds). A plain launch reopens it
only when it is younger than the configured window. The window is a user
setting in Settings › Visible & wallpaper:

- default **30 minutes**, matching Android's own task-stack reset;
- minimum **5 minutes**;
- **never** disables age-based expiry and keeps the previous behaviour.

The window is stored in `SharedPreferences` next to the snapshot
(`SessionRestorePrefs`), not in the settings engine: it is a policy for this
session artifact, not a migrated setting. A snapshot written before `savedAt`
existed is accepted; the next pause stamps it, so an upgrade does not discard the
current page.

Restoring does not refresh the timestamp. The next pause writes a fresh one, so
a snapshot describes when the user last left the app, not how often they
reopened it.

## Why

- Thirty minutes is the OS's own "this task is stale" threshold, so the app and
  the platform agree instead of inventing a second notion of old.
- A configurable window covers both users who want a day of continuity and
  users who want the wallpaper page to disappear after a quick switch.
- A missing timestamp keeps the upgrade path lossless without inventing an age.

## Consequences

- A snapshot saved days ago is discarded on a plain launch; the configured home
  page opens instead.
- "Never" restores the previous any-age behaviour, while back-out and task
  swipe still clear the snapshot immediately.
- The window applies to the whole app, not only the wallpaper page: the policy
  lives in the session feature, and the settings row is placed in Visible &
  wallpaper because that is the surface the report came from.

## Alternatives rejected

- A fixed, non-configurable TTL: the user explicitly asked for a free-form
  window with a floor and a "never" option.
- A per-route TTL (wallpaper only): it would leave the same stale-page problem
  for any other pushed page and adds a second policy to maintain.
- Refreshing the timestamp on restore: repeated launches would keep an ancient
  snapshot alive forever.
