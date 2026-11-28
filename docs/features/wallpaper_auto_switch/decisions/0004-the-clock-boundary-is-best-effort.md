# 0004 — The clock boundary is best effort; visibility is the guarantee

Date: 2026-11-28

## Context

A time window should ideally switch at its exact minute. The options are:

- WorkManager, which the wallpaper family already uses for auto-advance: survives
  reboots, needs no special permission, but is deferred by Doze.
- `AlarmManager.setExactAndAllowWhileIdle`: closer to the instant, but needs the
  `SCHEDULE_EXACT_ALARM` special access and is throttled while idle.
- A timer in the wallpaper service: exact while the process lives, but the CPU is
  asleep when the screen is off, and the wallpaper is not visible then anyway.

## Decision

Use the shared WorkManager worker for the pre-bake, and evaluate again at every
moment the wallpaper can be seen:

- the service's `onVisibilityChanged(true)` when a boundary is overdue;
- the app returning to the foreground;
- a connectivity change (the service watches the network when a rule names one);
- `ACTION_TIME_CHANGED`, `ACTION_TIMEZONE_CHANGED` and `ACTION_DATE_CHANGED`.

The promise is therefore: **the group is right the first time the user can see the
wallpaper**, not "at 07:00:00". This is the same direction the visible range's
temporary sessions take, which also expire on access rather than on a timer.

## Alternatives rejected

- **Exact alarms.** A special access prompt for a wallpaper nicety, and still
  throttled under Doze.
- **A Dart timer only.** It dies with the app process, which is the case a
  background feature exists for.

## Consequences

- A boundary that passes while the device sleeps is applied at the next unlock,
  which may already be after the window closed; it then correctly does nothing.
- `rules.md` SCHED-1 … SCHED-4 hold the behaviour; SCHED-4 is a device check.
