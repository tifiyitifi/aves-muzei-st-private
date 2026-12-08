# 0022 — The pad picker replaces slots and hides the rest

Date: 2026-12-08

Extends `0020`.

## Context

`0020` gave the notification's group switch a picker: stepping only selects a
target, and confirm applies it once. The view page's floating pad still switched
on the first tap, baking each group the walk passed through, and its +1/-1
buttons were drawn as plain up/down arrows.

The pad is user-configurable (nine fixed slots, an optional compressed shape and
an optional single bottom row), so a picker has to decide where its two extra
buttons go in every one of those shapes. The arrows also collided with the group
page's 「Move up/down」: the same glyph meant "lower group number" there and
"higher group number" on the pad.

## Decision

- The pad's group step enters the same two-step picker as the bar: the target is
  named, cancel drops it, confirm applies its id once, and a 30-second deadline
  ends it. The target walks from the target already shown, so stepping back
  undoes exactly what stepping forward selected.
- While picking, every pad button except the group steps and the two picker
  buttons is **hidden**, not merely disabled. The pad then reads as a picker
  rather than as a pad that still offers a photo step or the menu.
- The picker's two cells are stored as **slot positions** in the pad config, and
  the pair is chosen in a group-switch tab of the pad editor. Positions match
  the editor's grid and where the user's thumb is; the live pad maps each
  position through the action drawn there so a compressed grid still resolves.
  A position that is empty, compressed away, or taken by a group step falls back
  to a free non-step cell. The bottom row appends cells when its three actions
  leave no room.
- A group-step cell can never host the picker. The editor greys it and the
  fallback skips it: replacing the walk would leave no way to keep choosing.
- The picker grows the compact pad by two cells while it is open and keeps the
  pad's top-left fixed across that resize. The saved place returns when the
  picker closes unless the user dragged it meanwhile.
- Group stepping uses the +/− symbols (pad and bar), and the up/down arrows
  stay with list movement such as reordering groups. The pair is stored −1 then
  +1, so the earlier cell always walks back; the default pad already follows it,
  an untouched pad stored with the old order migrates once, and any other layout
  is normalized on read.

## Alternatives rejected

- **Store the two replaced actions instead of positions.** The actions survive a
  layout change better, but the editor is a position grid and the user thinks in
  "this corner gives way"; resolving a position through its action covers the
  compressed case without changing the mental model.
- **Disable the other buttons instead of hiding them.** A disabled grid of nine
  buttons still looks like the pad, and the two picker buttons would compete
  with eight dead ones for attention. Hiding is what makes the mode obvious.
- **Replace the group steps too, once a target is chosen.** Then the walk would
  need a second mode to keep moving, and the first step would be irreversible
  except through cancel.
- **Keep the up/down arrows and only rename the labels.** The glyph would still
  mean opposite things on two pages of the same feature; the labels are
  translated separately and cannot disambiguate an icon.
- **Force a 3x3 pad while picking.** It always has room, but it jumps the pad's
  size on every picker open even when the compact shape had a free cell.

## Consequences

- The pad's group step no longer bakes intermediate groups.
- A pad whose visible buttons are all group steps or the menu still gets both
  picker buttons: the bottom row appends them and the compact pad grows by two
  cells.
- The pad config JSON gains `groupSwitchSlots`; an older config derives it from
  the previous/next photo cells.
- `PAD-4` … `PAD-6` register the behaviour, and the bar and the pad now share
  one picker vocabulary (`BAR-2`).
