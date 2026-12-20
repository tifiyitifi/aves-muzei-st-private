# Grouped wallpaper — design

The mechanism, kept short. The full narrative with every past fix is
`lib/features/grouped_wallpaper/README.md`; this file holds the invariants the
rules depend on.

## Two writers, two files

| File | Owner | Holds |
| --- | --- | --- |
| `state.json` | Dart | generation, status, group, queue, slots, effects, settings snapshot |
| `runtime.json` | native renderer | generation, the slot it promoted, whether a refill is wanted |

The renderer never reads the app database. Dart never uploads a texture.
`state.json` is written by the engine after a bake; `runtime.json` is written
synchronously by the renderer the moment a promotion lands, because the app
reads it as soon as it hears about the tap.

## Slots and the queue

`GroupedWallpaperSlot.id` is a small integer, recycled from the smallest free
id. It is stable **while that slot exists**, not across generations: a bake can
reuse an id for another photo. The queue is `previous → current → next`, both
neighbours baked so a tap is a texture swap.

`current`, `previous` and `next` name slot ids. `slotById` is the only way to
resolve one.

`previous` is the older usage record. `next` is always a new photo chosen by the
ordering, never the newer record: a forward step settles into a fresh pick, and
the usage history page is the way back through older records. `_moveTo(asNew:)`
de-duplicates a forced photo and makes it the newest record, so a photo set from
the viewer or the history page follows the same bookkeeping as a forward step.

## The usage history and its walks

`grouped_wallpaper_history` is the durable record; the walks in `state.json` are
the navigation copy of it: the home `rewind` stack with `rewindCursor`, and the
lock frame's `recent` list. `previous` is a baked home slot named by the walk,
and the decoy's `recent` is what the view page's "previous lock photo" reads.

The history page selects **records**, keyed by `(entryId, groupId, surface)`:
`usedAt` moves and a reload rebuilds every row, so neither is part of identity.
Media actions collapse the selected records by entry id (one run per photo);
record actions keep every row. The page re-resolves the selection against the
listed rows after every reload and leaves selection mode when nothing survives
(`decisions/0030`).

Deleting records removes rows only. The playing group's walks are pruned in the
same flow (`pruneHistory`): records are dropped from `rewind` and from the lock
`recent`, the photo on screen stays the anchor, the cursor is moved to it, and a
queued `previous` frame naming a deleted record is dropped. A delete that the
walk did not hold writes nothing; otherwise one generation bump reloads the
renderer and refreshes the bar. Another group's walk is untouched because a
rewind entry carries only an entry id and the walk belongs to the playing group.
Clearing the whole history resets both walks to the photo on screen
(`decisions/0031`).

## Ordering and the random cycle

`inOrder` walks the collection offset, so its cursor is a date-order position.
`newThenRandom` serves photos added after the group's marker first; once none are
left, both it and `random` walk a permutation of the whole range.

The permutation is generated locally from `shuffleSeed` (a deterministic
xorshift32, not `Random(seed)`, so a Flutter upgrade cannot reshuffle an
in-flight cycle). `shuffleTotal` records the pool size it was built for and
`cursor` is the position in it. A changed group, range, ordering or pool starts
a new cycle; a restart rebuilds the same permutation from the persisted seed.
Home and lock carry separate seeds, because their ranges differ and the decoy
must not reveal how far the home queue has walked.

## Forcing a photo

`showEntry(id)` builds the state a forward step would leave (current, `previous`,
rewind head, usage history) and then hands it to the normal settle, so the next
photo is picked and baked by the same code path. `showLockEntry(id)` uses the
lock surface's `forceEntryId`. Callers first make the photo part of the playing
group: `ensureEntrySource` adds an `EntrySetFilter` source marked for the chosen
surface, exactly the one-entry set a temporary collection uses, and skips an
entry that is already covered. Adding a source changes the pool, so the group's
random cycle starts over; that is the same restart a pool edit causes.

## The generation invariant

Every `state.json` write bumps `generation`. The renderer records the generation
it adopted. A promotion keeps the renderer's generation and writes the target to
`runtime.json`; the background refill then bakes a newer state.

Two races follow from this:

- **renderer behind**: the renderer still draws generation `G`, while the file
  already holds `G+1`. Slot id `3` in `G` may be another photo in `G+1`.
- **renderer ahead**: the renderer kept the slot on screen while the state was
  rewritten; a reload must not rewind to the new `current` unless the step was
  deliberate (`navigated`). "Deliberate" covers a history step, a group change and
  a restarted walk: each rebuilds the queue, so the new `next` can carry the id of
  the frame on screen while naming another photo (`R1d`).

A reload keeps the frame on screen only when the state's `next` is the photo
already drawn, in the same group; the comparison is on the entry, not the slot
id. A deliberate state is marked `navigated` so the renderer honors its `current`
even when an id collides.

`GroupedDisplay` is the pure decision for a reload: it separates the state's
intent (`desired`) from what is really drawn (`displayed`), so a temporary
fallback is reversible, and it owns both the keep predicate and the generation
guard.

## The displayed frame is a renderer snapshot

The view page, the notification and the effects editor must describe the frame
the user sees. The renderer is the only authority: it can promote a slot without
Dart writing, and it can keep drawing a slot a reload no longer calls current.

`displayedSlot` therefore returns, from the renderer's own state:

- the drawn slot id and surface;
- the renderer's `state.generation`;
- the drawn slot's metadata (entry id, uri, title, sharp photo, effects,
  width, height, quarter turns).

The Dart side builds a `GroupedWallpaperSlot` from that snapshot and injects it
for the drawn id. It does **not** resolve the id against a newer `state.json`,
because an id is only valid in its generation. When no renderer runs, the baked
`current` is the fallback.

A step picks the source by the path it took, not by the same call:

- a **promotion** reads the snapshot, because the renderer is ahead of
  `state.json` and draws the promoted slot;
- a **bake** reads the baked current, because the step just wrote it and the
  renderer reloads asynchronously.

Reading the snapshot right after a bake describes the frame the step replaced,
and the cache may already have evicted its file. `readDisplayedFrame` also falls
back to the baked current when the drawn slot has no file, so a stale id never
turns into the empty placeholder.

## The settings boundary

Both grouped wallpaper surfaces separate three kinds of entry: **actions** (run
now), the **shared settings** (what the wallpaper does), and, on the group page,
the **page settings** (how that page presents and edits). A settings entry is a
noun phrase ending in a chevron; an action is a verb phrase without one
(`WallpaperMenuRow`, shared by both More menus).

`GroupedWallpaperSettingsPage` is the shared settings surface, reached from one
More entry on the view and from the group page's first entry. It composes the
existing auto-advance, effects, gestures, auto-switch and pad editors rather than
keeping a second implementation of them; the group rule shortcut sits next to
the auto-switch row it feeds.

The shared page is one list with two scopes, not two pages: 「当前组」 holds the
rows bound to the group it opened on, 「通用设置」 holds everything that outlives
a group. The rule shortcut is a general row even though it starts from a group,
because it edits the global rule list with that group preselected. Transfer
stays there too: it migrates the whole feature, not one group's preference.
Group 0 and an unresolved id have nothing to name, so the first header stays
plain and its rows are disabled rather than hidden.

`WallpaperGroupPageSettingsPage` owns only what
shapes the group page: the switcher style, the active range style, the separate
lock range and the surface being edited. It edits the page's live
`WallpaperGroupRangeController`, so a split change is part of the same draft the
page saves and a direct write cannot be overwritten by that save.

Group management (rename, duplicate, move, enable, delete) is a selection
action on the group cards, not a More entry: the long press already selects,
and a multi-selection only offers what applies to every item.

`GroupedWallpaperArtworkOpenTarget` is a global AppMeta preference
(`wallpaper.groupedViewOpenTarget`), defaulting to `viewer`. It belongs to the
view, not a group or a surface: changing the wallpaper must not change where the
user explores a photo. Both the title and info line dispatch through it, while
long-press remains the system open-with action. The preference needs no schema
migration because AppMeta is the existing home for view-pad and notification
settings.

Auto-advance and effects remain group-owned. The shared settings page receives
the group id currently drawn by the view (or selected on the group page) and
disables those rows for group 0 or an unresolved group; notification, gestures,
the title destination, share and pad layout remain global and available. The
page stays bound to the group it opened on, so a background group switch cannot
retarget an edit under the user's finger; it reads the current aggregate from
the controller on every notification so summaries do not go stale.

## The view pad's group picker

The pad's +1/-1 buttons mirror the bar's picker instead of switching at once: a
tap only moves the picked target, the panel names it, and the two cells chosen in
the editor become cancel and confirm. Every other button is hidden, not merely
disabled, so the pad cannot be read as still offering a photo step or the menu
while a group is pending. Confirm sends the target id through `switchGroupTo`,
the same once-only resolution the bar's confirmed command uses, so walking from
group 1 to 5 bakes only group 5.

The pair is stored as two slot positions in the pad config
(`groupSwitchSlots`, in AppMeta with the rest of the pad JSON), because the
editor is a position grid and the user places the buttons where the thumb can
reach them. The live pad resolves each position through the action drawn there:
a compressed grid (`fitToActions`) renumbers the cells, so the position maps to
the action's drawn index; an empty or compressed-away position falls back to a
free cell that is not a group step. A group-step cell is never eligible, in the
editor or in the fallback, because the walk is what the picker depends on. The
bottom row draws at most three actions, so a pair that does not fit is appended
after them.

The picker grows the pad by its two extra cells while it is open (the shape asks
for `actionCount + 2`), so a compact pad never runs out of room. The pad's
top-left is kept fixed across that resize, and its saved place is restored
afterwards unless the user dragged it meanwhile. The picker ends on cancel, on
confirm, after 30 seconds, or as soon as its target disappears or the group lock
turns on.

Group stepping is drawn as +/−, not as up/down arrows: the group page's
"move up/down" reorders the list (up means a lower number) while a rotation step
under the same arrow means the opposite. The +/− pair says which number changes
and leaves the arrows to list movement.

## Reload and retention

A reload only drops frames the new state no longer names. The slot on screen and
a frame still fading out survive whatever the state says; a slot that left the
queue or whose `(entryId, photo)` changed is dropped. The decision is
`GroupedTextureRetention`, and the surface epoch guards an EGL rebuild.

## Promotion and taps

A tap promotes `next` only when its texture is uploaded. A tap that arrives
before the upload is buffered (capacity and window in
`GroupedAdvanceRequestQueue`) and replayed after the refill, unless the wallpaper
must not move at all (turned off or group 0). A promotion is forward-only; the
app adopts `runtime.json` instead of racing its write.

## Sizing

Frames are baked for the renderer's real surface. `WallpaperManager`'s desired
size can be a square on some ROMs (`2340×2340` on MIUI), which would tell a
portrait screen that every photo already matches it. The surface is recorded by
the real engine only; a launcher change drops the measurement.

## Rebind and restore

A system update or an OEM force-stop can drop the wallpaper. The app cannot
rebind silently (`SET_WALLPAPER_COMPONENT` is `signature|privileged`), so it
offers: a one-tap notification when the app is closed, and an in-app strip when
it is open. The decision (`restoreOffer`) distinguishes a reset from a wallpaper
the user deliberately picked.

The binding is not the liveness. `WallpaperManager.wallpaperInfo` keeps naming
our component after the service crashed, so `isActive` only answers "the system
still binds us" and `isRunning` (the service's `onCreate`/`onDestroy`) answers
"something is there to draw". `isPlaying` is both plus the feature switch, and
`restoreOffer` offers a re-apply when the component is bound but the service is
not running and a recent state says it was playing. Without that pair, "set as
wallpaper" prepared a frame and reported success while the screen stayed black.

The binding is also per surface from Android 14. `restoreOffer` reads
`FLAG_SYSTEM` and `FLAG_LOCK`, and ours on either one wins: after a reboot the
home surface can show the OEM's fallback live wallpaper while the lock surface
still names our dead component. Only when ours is nowhere does the other live
wallpaper's package decide: one from the system image is the OEM's fallback,
one the user installed is their choice. Reading only `wallpaperInfo` (home) made
every OEM reset look like a wallpaper the user picked.

The service is `directBootAware`, so a reboot starts it before the first unlock,
when `filesDir` and the default preferences are credential-encrypted. `onCreate`
does only what is safe in that window (instance, channel, liveness) and resumes
the rest on `ACTION_USER_UNLOCKED`: the restore hint bookkeeping, the bar and a
renderer reload, since the first reload read no state. Every engine callback
that touches CE storage stops in the same window: the seen flags, the
auto-switch instant, the network/clock signals and WorkManager enqueueing are
skipped until the unlock, and the unlock path re-registers the signals.

The boot frame is one file, not a mirrored state. Dart copies the image the lock
screen draws (`state.lock` when the group splits, else the current photo's lock
effect) into **device-protected** storage after every state write, and the
renderer draws it while `state.json` is unreadable, then drops it as soon as the
real state loads. It is a copy, not a second encode, and it exposes exactly what
the screen behind the keyguard already shows
([0025](decisions/0025-the-boot-frame-is-one-mirrored-file.md)).

A binding on one surface only is a loss the user can see: the app reports it as
`partial`, names it in the strip and in the wallpaper page's menu, and offers the
system picker — never a silent success
([0024](decisions/0024-a-binding-is-read-on-both-surfaces.md)).

A null lock answer is not a missing surface. When the lock screen follows the
home wallpaper (`mSystemWasBoth`), `getWallpaperInfo(FLAG_LOCK)` is null and the
lock draws whatever home draws; the restore, capability and lock-surface probes
all resolve it that way. Reading the null as "lock is not ours" kept the
one-surface strip on a correctly applied wallpaper
([0026](decisions/0026-a-null-lock-wallpaper-follows-home.md)).

## The previous-wallpaper transition

Switching to this service replaces the previous live wallpaper. The system keeps
the replaced wallpaper as its previous one and may draw it while the new engine
starts. The app cannot remove that frame; it can only reduce engine churn. This
is a system transition, documented in `recurrences.md` R7 and `decisions/0002`.

## Notification share

The notification bar is native and the share pipeline is Dart. The copy button
therefore opens `/grouped_wallpaper/share`, an app route registered as an overlay
so the normal home page stays underneath. `GroupedWallpaperSharePage` reads the
displayed home frame, resolves its URI through the local media database and calls
`runGroupedWallpaperShare`, which owns the preset binding, the silent setting and
the confirmation sheet. There is no native copy path: a second implementation
would bypass the preset, the results record and the grouped silence switch.

## Portability

`GroupedWallpaperTransfer` exports groups and the portable settings as JSON. A
group carries its condition pool (one `visible_ranges` row plus rules), effects,
interval, ordering and the lock-surface switches. The global part is the
notification switch/button set, scroll effect, history limit, gestures, nav mode,
transition, pad configuration and the title destination. Device facts are left
out on purpose: `wasActive`, the capability warning, the pad's screen position,
the frame-cache budget and the defaults marker describe this install, not a
backup.

Import appends. Each group gets a fresh `group.<epoch>.<n>` id; its pool id is
derived from the new id and its rule ids are prefixed with the pool id. Imported
groups are never `current`, so restoring a file cannot silently change the
wallpaper. A repeated file creates copies. The settings are written through the
same store methods the settings page uses; the caller then reloads the group
controller so the page and the engine see the new list.
