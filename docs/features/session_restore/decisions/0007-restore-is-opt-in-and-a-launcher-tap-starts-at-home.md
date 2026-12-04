# Restore is opt-in, and a launcher tap is a fresh open

Status: accepted.

## Context

The 30-minute window (`0006`) made an old snapshot expire, but it did not cover a
deliberate launcher tap: while the process was alive, the app received a plain
`ACTION_MAIN` intent and treated it as a relaunch, so a wallpaper viewer stayed
on screen. After a process death Android gives the app the same plain launch for
a launcher tap and a recents return, so the app cannot tell them apart. The user
asked for the album on a deliberate open, for the viewer to survive a background
return, and for the restore itself to be off by default.

## Decision

`session_restore.enabled` is a switch in Settings › Visible & wallpaper, default
**off**. The 30-minute window remains and applies only when the switch is on.

- Off: no snapshot is written; a cold start ignores and clears any snapshot; a
  launcher tap in main mode replaces the stack with the configured home page; a
  recents return keeps the current page; turning the switch off clears the
  snapshot.
- On: the existing behaviour (30 minutes, minimum 5, never) is unchanged.

The launcher reset follows the switch: with restore on, a launcher tap keeps the
last page; with restore off, it starts at home.

## Why

- The switch is the only deterministic control after process death: Android does
  not distinguish a launcher tap from a recents return in that case.
- A warm launcher tap is distinguishable (it is a new intent), so the album can
  be opened without waiting for the process to die.
- Defaulting off makes the reported wallpaper-viewer leak disappear for users
  who never opted in, while keeping the window for users who want continuity.

## Consequences

- Upgrading users start at the configured home page until they turn the switch
  on.
- `SessionRestorePrefs` gains the second preference and a clear callback; the
  pure `decideSessionRestore` is the test surface.
- The window row is greyed while the switch is off; its value stays stored.

## Alternatives rejected

- A wallpaper-only switch: the same cold-start ambiguity would remain for every
  other page, and the user asked for the restore itself to be off.
- Detecting the icon via launch flags: after process death both entries are a
  plain launch; flags only identify the warm case, which the intent already
  identifies.
- Clearing only on `detached`: Android does not guarantee the callback, so a
  swiped task could still restore; the off switch is the backstop.
