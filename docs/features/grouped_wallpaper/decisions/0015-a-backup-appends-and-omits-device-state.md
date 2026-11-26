# A backup appends groups and omits device state

Status: accepted.

## Context

The grouped wallpaper has two kinds of data: definitions the user wants on
another device (groups, condition pools, effects, schedules, global switches)
and facts about this install (has this wallpaper ever been active, which launcher
was warned, where the pad was dragged, how large the GPU frame budget is).
Restoring the second kind as if it were a preference would produce a state the
device never had.

## Decision

The export carries every group with its condition pool, effects, interval,
ordering and lock-surface switches, plus the portable settings (notification,
button set, scroll effect, history limit, gestures, nav mode, transition, pad
configuration and title destination).

It omits `wasActive`, the capability warning, the pad position, the frame-cache
retention and the defaults marker.

Import appends. Each group gets a fresh id and is never `current`; its pool id is
derived from the new group id and its rule ids are prefixed with the pool id. The
settings are written through the same store methods the settings page uses. A
repeated import creates copies. An unknown schema is refused.

## Consequences

- A restore cannot silently change the wallpaper on the device.
- The device must apply the imported groups itself; import does not open the
  system wallpaper chooser.
- Two imports mean two copies, which the user removes explicitly.
