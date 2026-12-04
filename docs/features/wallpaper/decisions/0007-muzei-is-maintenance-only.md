# 0007 — Muzei is maintenance-only

Status: accepted.

## Context

The fork carries two live wallpapers on one shared scheduling and lock layer.
The Muzei port keeps a third-party renderer and its own state machine, while the
grouped wallpaper is the fork's own product line: ranges, groups, rules and the
wallpaper surfaces all target it. Maintaining both at feature parity would split
the wallpapers' limited device-testing capacity and keep ported code moving
without a user-visible gain.

## Decision

The Muzei wallpaper is **maintained for compatibility only**. It keeps working
on new Android releases and stays wired to the shared intervals and locks, but
new features and non-blocking fixes target the grouped wallpaper. The policy is
also on the shared Known Issues list, so a reader sees it where the limitation
matters rather than only in this directory.

## Consequences

- The grouped wallpaper is the main line for new work; a Muzei-only change needs
  a compatibility or correctness reason.
- The Muzei visibility deferral stays unimplemented (`tasks.md`, not planned);
  it is a product decision, not a bug waiting for a fix.
- A future change that does resume Muzei feature work reverses this record with a
  `Superseded by` line instead of deleting it.
