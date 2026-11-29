# 0017 — The group tile's lamp marks the current group, not an enabled one

Date: 2026-11-29

## Context

The wallpaper page's group cards gave every **enabled** group a primary-blue lamp,
and the group actually playing a smaller play icon. The lamp therefore drew more
attention than the real state, and it could not say which group was on screen. A
disabled group was dimmed in the card layouts but only had a grey label in chips.

The page already has two independent group states:

- the **current** group, which the live wallpaper shows;
- the **viewed** group, whose range the page edits (a neutral border).

The lamp was serving neither: it was an "enabled" flag.

## Decision

One state language on every group surface:

- the **current group** carries the lamp, and nothing else carries it;
- while the wallpaper plays, every other enabled group carries **pause**;
- while the wallpaper is off, the group that was current carries **pause** (it is
  the one that will resume) and every other enabled group carries **stop**;
- a disabled group is dimmed, loses the primary badge tint, carries no state mark
  and keeps only a neutral border when it is the viewed group;
- group 0 carries the stop mark while nothing plays.

The per-group play icon is removed: the lamp is the only "playing" mark, so the
two marks no longer compete. Chips follow the same rules and dim the whole chip
for a disabled group.

## Alternatives rejected

- **Keep the play icon and demote the lamp.** Two marks for one state; the user
  still has to know which one is authoritative.
- **Show pause only while the wallpaper plays.** The off state then leaves the
  last current group indistinguishable from another enabled group; the user loses
  the "this is the one that resumes" cue.
- **Keep the enabled lamp and add a second current mark.** The page would carry
  three marks and the loudest would still be the wrong one.

## Consequences

- `WallpaperGroupFilter` carries `paused`; the page derives all three marks from
  `wallpaperEngineLink.isPlaying` and the group's `current` flag.
- `test/features/grouped_wallpaper/wallpaper_group_tile_test.dart` holds the state
  marks; `rules.md` SWITCHUI-1 and `spec.md` FR-15 name the behaviour.
