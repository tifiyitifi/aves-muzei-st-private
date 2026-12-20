# Grouped wallpaper — specification

What the feature must do. Mechanism lives in `design.md` and in the slice
README; the case register in `rules.md` maps every requirement to the test that
holds it.

## Glossary

| Term | Meaning |
| --- | --- |
| **Group** | A saved visible range plus its per-surface effects and framing. |
| **Slot** | One baked photo the renderer can upload. Slots are the queue. |
| **Queue** | `previous → current → next`, both neighbours baked. |
| **Generation** | A counter Dart bumps on every `state.json` write. |
| **Renderer** | The native live wallpaper engine that uploads and draws slots. |
| **Displayed slot** | The slot the renderer is really drawing, which can differ from `state.json`'s `current` after a promotion. |
| **Promotion** | A step that shows a queued neighbour without a bake. |
| **Surface** | Home or lock; a split group draws a separate decoy on the lock. |

## Requirements

Each requirement is one observable behaviour. The acceptance criterion is
written as `WHEN <trigger>, THE SYSTEM SHALL <response>`; the `Rules:` line
names the register rows that hold it.

### FR-1 — The app describes the frame the renderer draws

WHEN the view page describes a home photo, THE SYSTEM SHALL describe the slot
the renderer is drawing and SHALL NOT describe the baked `current` when the
renderer has promoted another slot.

Rules: `DISP-1`, `DISP-2`, `DISP-3`.

### FR-2 — A slot id is only meaningful inside its generation

WHEN the renderer's state and the on-disk `state.json` are not the same
generation, THE SYSTEM SHALL use the renderer's own slot metadata instead of
resolving the slot id against the newer file.

Rules: `DISP-4`.

### FR-3 — A step is reflected immediately and repeatedly

WHEN the user steps the photo, THE SYSTEM SHALL describe the new photo after
every step, including consecutive steps taken before the background refill has
written the next generation.

Rules: `DISP-2`, `DISP-3`.

### FR-4 — A tap has exactly one effect

WHEN a tap can promote a queued slot, THE SYSTEM SHALL promote it and SHALL NOT
also start a bake; WHEN it cannot promote yet, THE SYSTEM SHALL buffer the tap
and replay it once the slot is uploaded, unless the wallpaper must not move at
all.

Rules: `PROM-1`, `PROM-2`, `PROM-3`.

### FR-5 — A reload never blanks or rewinds the wallpaper

WHEN a reload runs, THE SYSTEM SHALL keep the frame on screen and the uploaded
neighbours until a newer state or a deliberate step replaces them.

Rules: `RET-1`, `RET-2`, `RET-3`.

### FR-6 — A bake matches the pixels the user sees

WHEN the engine bakes a frame, THE SYSTEM SHALL size it from the real renderer
surface, not from a launcher hint that can be square.

Rules: `SIZE-1`, `SIZE-2`.

### FR-7 — A lost wallpaper is offered back, never silently taken

WHEN an OEM resets or replaces the wallpaper, THE SYSTEM SHALL offer the user a
one-tap way back and SHALL NOT rebind silently.

WHEN the device restarts before the user unlocks, THE SYSTEM SHALL start the
wallpaper service without reading credential-encrypted storage, SHALL draw the
mirrored lock-screen frame instead of its placeholder, and SHALL reload the real
state after the unlock.

WHEN the wallpaper component is bound but its service is not running, THE SYSTEM
SHALL treat it as a lost wallpaper and offer to re-apply it.

WHEN the wallpaper is bound on only one surface, THE SYSTEM SHALL judge the loss
from that surface and SHALL NOT treat the other surface's live wallpaper as the
user's choice.

WHEN the wallpaper is running on one surface only, THE SYSTEM SHALL say so and
SHALL offer to apply it again from the wallpaper page itself.

WHEN the lock surface has no wallpaper of its own, THE SYSTEM SHALL judge it by
the home surface and SHALL NOT report a one-surface loss.

Rules: `RSTR-1`, `RSTR-2`, `RSTR-3`, `RSTR-4`, `RSTR-5`, `RSTR-6`, `RSTR-7`.

### FR-8 — The system transitions to and from this wallpaper

WHEN the system rebinds the live wallpaper after its engine was destroyed, the
system may draw the wallpaper it kept as the previous one until the new engine
draws its first frame. This is outside the app; the feature documents it and
may only reduce how often the engine is killed.

Rules: `SWITCH-1`.

### FR-9 — A gesture-opened view is the root of its flow

WHEN a wallpaper gesture or a notification opens the view, THE SYSTEM SHALL make
it the app's root route, so backing out leaves to the desktop through the
double-back setting; 「Open wallpaper groups」 SHALL push the playing group's page
over it, and backing out of that page SHALL land on the view again. A view opened
from the group page SHALL keep that page below it and pop back to it.

Rules: `NAV-1`, `NAV-2`.

### FR-10 — The view hands the photo to the gallery

WHEN the user opens the photo from the view, THE SYSTEM SHALL offer the viewer,
the photo's own album and the group's whole media set. The album destination
SHALL be the stored album the photo belongs to, never a path condition, and both
gallery destinations SHALL reveal the photo in the list instead of starting at
its top.

WHEN the user taps the bottom photo title or info line, THE SYSTEM SHALL open the
saved destination: the viewer by default, the photo's album, or the current
group's whole media set. The choice SHALL persist across restarts, group changes
and home/lock surface changes.

Rules: `DEST-1`, `DEST-2`, `DEST-3`, `DEST-4`, `DEST-5`.

### FR-11 — The drawer opens the wallpaper page the range opens

WHEN the user opens the wallpaper groups from the drawer, THE SYSTEM SHALL open
the same destination as the visible range's「Open wallpaper groups」action: the
page itself in a separate navigation mode, and the single range entry on the
wallpaper page in the shared mode.

Rules: `NAV-3`.

### FR-12 — The new-photo marker is seeded when a surface starts

WHEN a group (or its split lock range) starts playing or moves to a different
range, THE SYSTEM SHALL seed the new-photo marker from that source's id
high-water before the first pick, so "new" means added after setup rather than
not yet shown. WHEN the same group starts its walk over, THE SYSTEM SHALL keep
the marker it already has.

Rules: `ORD-1`, `ORD-2`, `ORD-3`, `ORD-4`, `ORD-5`.

### FR-13 — A group's filters are source conditions

WHEN a group stores its filters, THE SYSTEM SHALL store them as `source`
conditions of the group's visibility pool, not as a base slot: the source section
is a union, and Home/Lock mark each condition independently.

WHEN a source base tile is tapped, THE SYSTEM SHALL toggle only that source's
mark on the lamped surface. A group SHALL NOT start with an implicit 「All images」
or 「Unrestricted」 source: WHEN its base has no source, THE SYSTEM SHALL show one
internal empty-filter placeholder with a zero count. A user who wants every image
SHALL pin the image filter into that group's base, and that source SHALL appear
like any other source.

WHEN the pool's base header is titled, THE SYSTEM SHALL count the sources marked
on the lamped surface over all its sources, and a pool without sources SHALL show
no count.

WHEN a group's base has no active source, THE SYSTEM SHALL resolve its media set,
its browsing result and its card count to zero, even though the pool still stores
restrictions or supplements: those roles only narrow or widen what a base allows
and SHALL NOT stand in for a missing one. Only group 0 SHALL mean 「no wallpaper
range」, and that is the one case where browsing is narrowed by the gallery range
alone.

WHEN a group is created from the bundled definitions, THE SYSTEM SHALL start its
source on Home; the first split SHALL also mark it for Lock so the two surfaces
start identical.

Rules: `MOD-2`, `MOD-10`, `STO-2`, `MIG-5`, `POOL-1`, `POOL-2`, `POOL-3`, `POOL-4`, `POOL-6`.

### FR-14 — An unseeded marker is re-seeded before the next pick

WHEN a surface carries a new-photo marker that was not seeded from its source's
id high-water, THE SYSTEM SHALL re-seed it before the next new photo is picked,
so a state written before seeding exists cannot walk the library in id order.
A marker seeded under another ordering is unseeded for the current one, so WHEN
the ordering changes, THE SYSTEM SHALL re-seed both surfaces without re-baking
the photo on screen. A re-seeded marker SHALL be persisted as seeded so a
same-group restart keeps it.

Rules: `ORD-6`, `ORD-7`, `ORD-8`, `ORD-9`.

### FR-15 — Low-frequency settings share one entry per scope

WHEN the user opens the wallpaper view's More menu, THE SYSTEM SHALL offer one
「Grouped wallpaper settings」 entry instead of listing auto-advance,
notification, gestures, view-page buttons and effects separately. WHEN the user
opens the wallpaper group page's More menu, THE SYSTEM SHALL offer
「Grouped wallpaper settings」 and 「Wallpaper group page settings」 as its only
settings entries, ahead of every action.

The shared page SHALL edit the title destination, the current group's
auto-advance, effects and rule shortcut, the global automatic switch, the
notification surfaces, gestures, view-page buttons, the share preset and the
transfer actions. The group page settings SHALL edit only what shapes that page:
the group switcher style, the active range style, the separate lock range and
the surface being edited. Group-specific rows SHALL be disabled when no
wallpaper group is resolved.

The shared page SHALL show the current group's rows first under a
「Current group」 header and every other row under a 「General settings」 header;
WHEN no group resolves, THE SYSTEM SHALL keep the current-group header without a
name and disable those rows instead of hiding them.

A settings entry SHALL be a noun phrase ending in a chevron; an action entry
SHALL be a verb phrase without one, so an action never reads as a setting.

WHEN the notification switch is changed there, THE SYSTEM SHALL persist it and
apply it to the running wallpaper without waiting for another bake.

WHEN the viewed group's auto-advance changes while the page is open, THE SYSTEM
SHALL update its summary without requiring the page to be reopened.

Rules: `SET-1`, `SET-2`, `SET-3`, `SET-4`, `SET-5`, `SET-6`, `SET-7`, `SET-9`, `SET-10`.

### FR-16 — An empty group or a failed sync keeps the picture

WHEN a group resolves to no image, or reading, querying, baking or writing fails,
THE SYSTEM SHALL leave the wallpaper on the picture already showing and SHALL NOT
replace it with a placeholder. The new group SHALL still be recorded so the page
and the notification describe the group the user selected. WHEN there is no
picture to keep, THE SYSTEM SHALL show its placeholder. The page SHALL explain a
kept picture once per no-change episode.

Rules: `NOP-1`, `NOP-2`, `NOP-3`.

### FR-17 — The view pad can copy the photo for sharing

WHEN the view page's pad carries the Share copy action, THE SYSTEM SHALL run the
preset bound to `groupedWallpaper` on the photo on screen. That binding SHALL
default to its own seeded row ("Wallpaper copy"), so the normal Share copy
binding ("Share copy") SHALL NOT change it; the same row MAY be bound to both by
the user. The grouped wallpaper settings row SHALL open the whole-pool preset
editor directly, without a separate picker, and SHALL start on the bound row; the
editor SHALL list the global pool, offer adding, editing and deleting presets,
and bind the edited row on save under the `groupedWallpaper` save policy (default
`always`). The binding is global, not per wallpaper group. The pad action SHALL
run silently by default, and SHALL show a confirmation panel only when the
grouped silence switch is off. The panel SHALL be the shared share panel: its rows
open the preset editor, the action editor or the share settings page, and its
"don't show this again" checkbox SHALL turn the grouped silence switch on when
Run is tapped.

A pad stored with the historical default layout SHALL gain Share copy at row 2,
column 3 when read; a customized pad SHALL keep its arrangement and find the
action in the editor.

Rules: `PAD-1`, `PAD-2`, `PAD-3`.

### FR-18 — The notification bar can copy the current photo for sharing

WHEN the notification's copy button is tapped, THE SYSTEM SHALL open the app's
copy route, resolve the photo the home surface is displaying, and run the
grouped wallpaper's share preset. The button SHALL NOT implement a second native
copy path: the preset, confirmation and recording live in the Dart share flow.
The route SHALL be an overlay route, so closing it returns to the app instead of
leaving the user on a blank page.

Rules: `SHARE-1`, `SHARE-2`.

### FR-19 — Groups and view settings are portable

WHEN the wallpaper groups are exported, THE SYSTEM SHALL include each group, its
condition pool, its effects, interval, ordering and lock-surface switches, and
the portable global settings. Device-local state (was the wallpaper active, the
launcher warning, the pad position, the frame cache and the defaults marker) SHALL
be omitted. WHEN a file is imported, THE SYSTEM SHALL append the groups with
fresh ids, keep an imported group out of the current slot, and restore the
portable settings. An unknown schema SHALL be refused.

Rules: `XFER-1` … `XFER-7`.

### FR-20 — The usage record resolves a search snapshot

WHEN the search assist asks for wallpaper usage records, THE SYSTEM SHALL union
the selected groups and surfaces and return the distinct entry ids. An empty
group selection SHALL mean every group, including records a deleted group left
behind. The search condition SHALL carry that snapshot so its in-memory predicate
and its SQL `IN` list agree.

Rules: `HIST-1`, `HIST-2`.

### FR-21 — A random order visits the whole group before repeating

WHEN a surface uses the random ordering, or the random fallback of
"new then random", THE SYSTEM SHALL walk a permutation of the whole group and
SHALL show every photo once before any photo repeats. The permutation SHALL be
derived from a persisted seed and cursor, so a restart resumes the same cycle,
and SHALL start over when the group, range, ordering or pool size changes.

Rules: `ORD-10`, `ORD-11`.

### FR-22 — The group switcher marks the playing group

WHEN the grouped wallpaper is playing a group, THE SYSTEM SHALL mark exactly that
group with the active lamp and SHALL mark every other enabled group as paused.
WHEN the wallpaper is off, THE SYSTEM SHALL mark the group that was current as
paused and every other enabled group as stopped; group 0 SHALL carry the stop
mark while nothing plays. A disabled group SHALL be dimmed, SHALL lose its primary
badge tint and SHALL carry no state mark. The chips and the group cards SHALL use
the same marks, and no separate play icon SHALL compete with the lamp.

Rules: `SWITCHUI-1`.

### FR-23 — A forward step is a new photo, not a history walk

WHEN a surface advances (a tap, the interval, the notification's next, a
scheduled run or a forward renderer promotion), THE SYSTEM SHALL pick a new
photo according to the group's ordering. It SHALL NOT replay the newer usage
records. A usage record SHALL move the next slot only when the user explicitly
browses the history.

Rules: `NAV-4`.

### FR-24 — A photo outside the group can become the current wallpaper

WHEN the user chooses "set as group wallpaper" for a photo, THE SYSTEM SHALL add
the photo to the playing group as a one-entry source when it is not already in
the media set, then show it exactly as a forward step that picked that photo:
it becomes the newest usage record, the previous frame stays as `previous`, and
the next photo is pre-baked. The action SHALL be offered only while a group is
playing and the entry is an image. WHEN the playing group has a separate lock
range, THE SYSTEM SHALL ask whether to set the home or the lock wallpaper;
otherwise it SHALL set the home wallpaper without asking.

Rules: `SETW-1`, `SETW-2`.

### FR-25 — A usage-history row carries actions

WHEN a usage-history row is opened, THE SYSTEM SHALL offer "set as current
wallpaper", open in viewer, share and share copy. "Set as current wallpaper"
SHALL use the same forward-step semantics as FR-24 and SHALL move the tapped
record to the front of the usage history. It SHALL offer the home/lock choice
only when the playing group has a separate lock range.

Rules: `HIST-3`, `HIST-4`.

### FR-26 — The bar follows the chosen surfaces

WHEN the notification surfaces are changed, THE SYSTEM SHALL post the bar only
on the selected surfaces. No surface SHALL mean no bar and no foreground
service; one surface SHALL keep the foreground service only while that surface
is showing; both SHALL keep the previous always-on behaviour. The old on/off
switch SHALL migrate to both or to none. The lock screen is the keyguard; the
shade is the unlocked notification list, and a sleeping screen belongs to the
lock screen because that is what comes next.

Rules: `BAR-1`.

### FR-27 — A group switch is confirmed before it applies

WHEN a group switch button on the bar is tapped, THE SYSTEM SHALL select the
adjacent group without changing the wallpaper; repeated taps SHALL walk the
rotation and SHALL wrap from the first group back to the last and vice versa.
The lock and the photo-step buttons SHALL become confirm and cancel. Confirm
SHALL apply the selected group once; cancel or the selection deadline SHALL
leave the playing group untouched.

Rules: `BAR-2`, `BAR-5`.

### FR-28 — The lock button describes the group on screen

WHEN the group-switch lock is on and the group on screen is the locked one, THE
SYSTEM SHALL offer unlocking. WHEN the lock was set on another group, the group
buttons SHALL stay frozen by the switch lock and the lock button SHALL offer to
lock the group on screen instead of pretending it already is.

Rules: `BAR-3`.

### FR-29 — The bar carries a standard title and text

WHEN the bar is built, THE SYSTEM SHALL set the notification's standard title and
text to the same group and photo description as the custom view, so a platform
notification filter that reads those fields has content to score, and SHALL keep
the notification public and ongoing.

Rules: `BAR-4`.

### FR-30 — Group management is a selection action

WHEN one wallpaper group card is selected, THE SYSTEM SHALL offer rename,
duplicate, move up, move down and enable/disable beside delete. WHEN several
groups are selected, THE SYSTEM SHALL offer only delete, the one action that
applies to every item. The group page's More menu SHALL NOT carry those entries:
it keeps the actions that do not start from a card (add, lock, set the wallpaper,
sync, view, close, restriction order, about), and the draft rows SHALL only
appear while the draft has unsaved changes.

Rules: `SET-8`.

### FR-31 — The view pad picks a group before it switches

WHEN a group step button on the view page's pad is tapped, THE SYSTEM SHALL
select the adjacent enabled group without changing the wallpaper; repeated taps
SHALL walk the rotation and SHALL wrap. While a target is selected, THE SYSTEM
SHALL show it in the panel, SHALL turn two configured cells into cancel and
confirm, and SHALL hide every other pad button. Confirm SHALL apply the selected
group once; cancel or a 30-second deadline SHALL leave the playing group
untouched. The pad editor SHALL offer a group-switch tab that chooses the two
cells; a cell holding a group step SHALL NOT be selectable, and the default pair
SHALL be the previous/next photo cells. A compressed grid or the single bottom
row SHALL still resolve both cells. Group stepping SHALL be presented as a
group-number change (the +/− pair), never as a list-direction arrow.

Rules: `PAD-4`, `PAD-5`, `PAD-6`.

### FR-32 — The history page picks one combined content scope

WHEN the usage-history page opens for a valid current group, THE SYSTEM SHALL
start on that group with both home and lock screens selected; WHEN there is no
valid current group, THE SYSTEM SHALL start on All groups with both screens
selected. WHEN the user opens "Show content", THE SYSTEM SHALL offer the groups
and screens in one sheet. The sheet SHALL list All groups first as an aggregate
scope counting every record under the chosen screens, including records a
deleted group left behind; it SHALL NOT present All groups as a real group. In
single mode, choosing a group SHALL replace the previous choice; in multiple
mode, choices SHALL be kept. Choosing all existing groups explicitly SHALL stay
an explicit selection instead of folding into All groups, and switching to
single mode SHALL keep the current or first selected group. At least one screen
SHALL stay selected, and the screens SHALL union their records. WHEN no group is
selected in multiple mode, THE SYSTEM SHALL disable Apply. WHEN both screens are
selected, THE SYSTEM SHALL mark each row with its recorded screen. The selection
SHALL remain for the life of the page only, and the group-switch lock SHALL keep
the group scope on the locked group while the screens stay selectable.

Rules: `HIST-5` … `HIST-9`.

### FR-33 — The history page selects records for batch actions

WHEN the user long-presses a history row, THE SYSTEM SHALL enter selection mode with that row selected and anchored. WHEN the user long-presses another row while selecting, THE SYSTEM SHALL flip every row between the anchor and the target, excluding the anchor and including the target, and SHALL move the anchor to the target. WHEN the list reloads or the content scope changes, THE SYSTEM SHALL keep a selection only for records still listed and SHALL leave selection mode when none remain. THE SYSTEM SHALL offer select all over the listed rows, invert selection and select none. WHEN several records are selected, THE SYSTEM SHALL run a media action once per unique photo and SHALL keep every record for a record action. THE SYSTEM SHALL offer batch process, share, share copy, move, copy, show in collection, copy record info and delete records; WHEN exactly one record is selected, THE SYSTEM SHALL also offer open in viewer and set as current wallpaper. Deleting records SHALL remove only the history rows and SHALL NOT delete the photos. The selection SHALL last for the life of the page only.

Rules: `HIST-10` … `HIST-14`.

### FR-34 — Deleting history records prunes the playing walk

WHEN history records of the playing group are deleted, THE SYSTEM SHALL drop the matching records from the home rewind stack and from the lock decoy's recent list, SHALL keep the photo on screen as the anchor, and SHALL drop a queued previous frame that names a deleted record. THE SYSTEM SHALL NOT touch another group's walk, and SHALL write nothing when no walk held a deleted record. WHEN the whole usage history is cleared, THE SYSTEM SHALL reset both walks to the photo on screen.

Rules: `HIST-15` … `HIST-17`.

## Regression requirements

- WHEN the page and the headless worker write the same state root, THE SYSTEM SHALL serialize the read-modify-write.
- WHEN the stored state is upgraded, THE SYSTEM SHALL do it under the writer lock.
- WHEN the writer lock times out, THE SYSTEM SHALL still run the section but
  SHALL NOT replace a state whose generation is newer than the one it writes.
- WHEN an empty group's config changes, THE SYSTEM SHALL rewrite the state.
- WHEN one step is persisted, THE SYSTEM SHALL bump the generation once.
- WHEN a run adopts a promotion the renderer already made, THE SYSTEM SHALL not
  also apply its own advance in that run.
- WHEN a run fails after its state write landed, THE SYSTEM SHALL keep the newer
  state instead of writing the pre-run snapshot over it.
- WHEN frames are pruned after a history-limit change, THE SYSTEM SHALL use the same 6..24 cache bound as every other prune.
- WHEN the history limit is lowered, THE SYSTEM SHALL clear a previous neighbour that is no longer inside the kept window.
