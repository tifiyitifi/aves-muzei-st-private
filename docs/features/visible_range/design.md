# Visible range — design

## One expression, three readers

```
VisibleRange (base + rules + order)
        │ resolve()
        ▼
   CollectionFilter?
        │
        ├──► paged predicate (collection_paging)
        ├──► summary exclusion (counts, covers, album lists)
        └──► legacy in-memory scan
```

`VisibleRangeGate` is the only seam the three browsing paths ask. Each path used
to decide for itself whether a range applied, which is how a range could restrict
the grid and not the counts (or the reverse). The gate also hands out the
complement (`summaryExclusion`) so summary queries model the same set as
"entries to exclude" instead of re-deriving the range.

The trash filter is exempt: the recycle bin is a management surface, and its
contents must stay visible to restore or empty them.

## The expression, not a saved list

A range stores a base filter set, restriction rules (AND), supplement rules (OR)
and an order. `resolve()` builds one `CollectionFilter` tree:

- `intersectFirst`: `(base AND restrictions) OR supplements` — a supplement can
  reach outside the base, which the page labels 「范围外补充」.
- `unionFirst`: `(base OR supplements) AND restrictions` — supplements are then
  narrowed by the restrictions, 「限制外补充」.

Both are built from the same pieces, so an unrestricted base collapses to no-op
in either order. `resolvedIntermediate` mirrors the exact first half of
`resolve()`: the page shows a cumulative count after that step, and a different
tree would show a count that does not match the result.

`isRestricted` deliberately ignores supplements: a supplement can only add
entries the base already allowed when the base is unrestricted, so it can never
make browsing narrower.

## Two scopes, one table

Every range row is qualified by `(scope, ownerId)`. The gallery keeps one range
with the fixed ids `gallery/gallery`; a wallpaper group owns a row under its
group id. Store reads take both values, so a group range can never leak into the
gallery. Rule ids are globally unique and are used for applied-target bookkeeping.

## Defaults are data, re-seeded by version

Built-in base presets and rules come from `assets/visible_range_presets.json`.
`defaultsVersion` is stored next to the range. A bump re-seeds the set:

- defaults the user deleted come back;
- defaults removed from the bundle, and their activation state, are pruned from
  the outside rule pool; a built-in group is never pruned (`0005`);
- user rules and presets are untouched;
- an active or renamed default keeps its state.

A per-item tombstone would preserve deletions, at the cost of a second source of
truth (see `0003`). Restriction and supplement defaults are materialized switched
off, because they are candidates, not a decision.

A base entry may declare `sources: [[...], [...]]` instead of one flat `filters`
list; each entry becomes its own OR-ed source rule. This is what lets the Camera
group hold `Camera` and `100ANDRO` as two editable sources. A source's own
filters are still AND-ed.

Standard album tokens (`camera`, `screenshots_*`, `pictures`, ...) are resolved
while seeding, never persisted: the group stores ordinary `StoredAlbumFilter`
paths, and several existing variants/volumes become one `SetOrFilter` inside the
source. The group is therefore a snapshot of the device at seed time (see
`0017`).

## A disabled group is data, not a browsing choice

`enabled` lives on the group row (schema v24). The page and the save targets read
only enabled groups; the management page reads every group so the switch can be
reversed. The controller's `gallery` getter falls back to group 0 when the stored
current group is disabled, so a hidden group can never keep filtering. Group 0 is
always enabled, and disabling the current group writes the pointer back to it.
Copies mirror the source's enabled state and conditions with fresh rule ids (see
`0016`).

## The wallpaper page overlays, it does not replace

The wallpaper page's group range is browsing state, not a second gallery range:

- `claimWallpaperScope` returns a per-page token; `publish` and `release` only
  apply for the current token. Value equality is not enough: a replacement page
  often publishes the same group, and an older page closing must not clear it.
- `gallerySuspended` is a temporary view choice; dropping the overlay restores
  the gallery range, and nothing is written.
- The overlay is in-memory. A process restart returns to the gallery range alone.
- The live wallpaper never reads the gate; it resolves its saved group range
  directly, so gallery browsing can never narrow the wallpaper.

Releasing is deferred to a microtask: closing a page can run while the framework
is finishing a route transition, where notifying listeners would throw.

## The lock is a permission preset, not a password

A locked range freezes a set of operations for the browsing session. The three
presets are data (`readOnly`, `manageable`, `full`); `allows()` maps each library
mutation to the permission it needs, and returns true immediately for an unlocked
range, so callers need no separate check. The lock is casual protection inside
Aves and is documented as such in the UI.

## A range shortcut is a pinned intent, not a saved entry

Android stores the whole shortcut, so a range shortcut keeps its configuration
in the pinned intent instead of a database row:

```
RangeShortcutSpec (groupId, behavior, preset, whenLocked)
        │ toJsonString()
        ▼
pinned intent extra `rangeShortcut`   +   stable id `aves_range_<groupId>`
        │
        ├──► native RangeShortcutHandler: pin / update / list
        └──► HomePage intent data: planRangeShortcutLaunch → applyRangeShortcutPlan
```

A group owns one shortcut id, so re-creating it updates the pinned entry instead
of stacking duplicates, and the editor re-reads the label and policy from the
platform. Deleting a group leaves a stale shortcut: the launch ignores a missing
group, and the user removes the icon as any other pinned shortcut.

`HomePage` applies the shortcut before the collection resolves, so the first
load is already the target range and lock state instead of flashing the previous
one. The helper never throws: a stale group, a corrupt payload or a failed write
falls back to the normal launch and is logged on `log.visible_range`.

The state machine is pure (`planRangeShortcutLaunch`) and is applied through the
controller:

| At launch | lock | toggle | accept |
| --- | --- | --- | --- |
| unlocked | select + lock(preset) | select + lock(preset) | select only |
| locked on target | re-apply preset | unlock | keep |
| locked elsewhere, keep | no change | no change | keep |
| locked elsewhere, switch | unlock, select, lock(preset) | unlock, select, stay unlocked | keep |

The lock is global: it freezes the current group and the pointer, so a normal
launcher icon keeps showing the locked range until the range is unlocked. A
switch-capable shortcut asks for the visible-range PIN once when it is
configured; its later launches are already authorized and never prompt. That is
a configuration gate, not a security boundary, consistent with `0004`.

## Visibility groups: three tiers, one formula

A gallery scope stores N mutually exclusive groups plus one `outside` row; a
wallpaper group stores exactly one group. Every condition is a rule with one of
three roles: `source` (OR between rules, AND inside a rule), `restriction` (AND)
and `supplement` (OR).

`resolve()` evaluates the group with its own order, then applies the outside pool
last:

```
group   = (sources AND restrictions) OR supplements        // or the union-first variant
browsing = (group AND outsideRestrictions) OR outsideSupplements
```

The exclusive/multi-select difference is not a second model: it is a guard on the
enable toggle. The gallery enables exactly one source per group; wallpaper groups
mark conditions per surface. `WallpaperConditionSurfaces` is the only place that
knows Home is `1` and Lock is `2`.

The gallery lock therefore freezes the scope, not one row: switching groups,
creating groups, editing any condition and editing the outside pool all ask the
same gate. The wallpaper group lock hides the other groups and freezes every
group, the locked one included.

## Pinning is a split, not a dump

A pinned media set is split with `splitVisibleRangePin`: a source-only union
becomes one source per member, every other positive source stays one conjunctive
source, and the rest becomes restrictions. A reversed filter or a mixed union
stays a restriction, because turning it into a positive source would invert its
meaning. Forced roles are an explicit semantic change and are not promised to be
equivalent to the media set. The outside pool has no attributes: its two targets
put every filter in their own role.

The first pin into a group enables its conditions; later pins park them, so a
second visit never silently changes what browsing shows. Re-pinning an existing
condition keeps its state.

## The save sheet folds the rules, not their destination

`Injection options` is the one collapsible block: injection mode, the remember
option, role, append/replace and the write-back rule list all live inside it.
Only the injection mode is stored; the caption says so explicitly, and clearing
the option rewrites the stored mode to `auto` so the switch cannot disagree with
the next open. Role is a two-button control — a direct automatic split and a
menu button that asks on every tap — and is never persisted. Append and replace
are named buttons because a switch labelled 「Append」 does not say what the off
state means. The save writes in two places, so the list outside the fold names
both: the checked groups (pins) first, then the checked write-back rules. A
forced role is named on a group pin because it is known at save time; an
automatic split is not, so only the owner is named. A wallpaper pin is prefixed
with its section so it cannot be confused with a same-numbered gallery group.

The sheet opens with nothing checked. The two selections are separate: pin
targets are ordinary `setState` state because a tile must repaint, while the
rule selection is a single `ValueNotifier<Set<String>>`. The folded row list and
the summary outside it are the only listeners, so ticking a rule repaints those
two subtrees and the save button — the grids, chips and text fields never
rebuild for it. Everything in the summary is derived from the same ids the
confirmation passes to `pinFilters` and `writeBackTargets`.

## The page lists groups; a group's conditions live in its editor

The gallery page is a four-part selection surface: the **groups** (exclusive),
the **outside restrictions**, the **outside supplements**, and the **currently
visible** result. A group tile previews the group's browsed result — its own
conditions joined with the outside pool — so the cover and count say what
switching to it would show. The tile is a selector: its long press enters the
selection, and the overflow offers the group actions; it never appends filters
to the media set.

Group 0 is the **「Unrestricted」 sentinel**: always present, always empty, always
first, never a save target, never numbered as a data group (the data groups are
`1..n`, like the wallpaper page's group 0 = "no group"). The controller refuses
condition writes to it in one guard (`isGroupZero`), and the seeder/init clears a
legacy condition so a migrated base cannot linger.

A group's own **base sources / restrictions / supplements** are edited on
`VisibleRangeGroupEditorPage`, reached from the group's overflow action. The page
works on a draft, exactly like the wallpaper group page: every switch edits the
draft, closing asks to save or discard, and only the save writes the aggregate.
It has no surface axis, because the gallery has one surface.

Both surfaces that render a group's own conditions title the base section
「base sources」 / 「基础来源」 and share one header count: `active/total` of the
real conditions, excluding the unrestricted choice (「Unrestricted」 or
「All images」, the same id). A section with no condition keeps its 「None」 tile
but drops the count (`UI-5`, `UI-8`, `POOL-4`).

The save action is named **「save to visible range」** and writes immediately; it
is distinct from the filter pin, which the user may mean when they say "pin".

## A group created by the save sheet is data only

The sheet can stage a new group beside the existing targets. Staging writes
nothing: the group has no id and no row until the confirmation creates it with
the first pinned conditions in one write. Closing the sheet therefore needs no
discard action — nothing was ever saved. The pin's Name/Description still name the
condition; the new group has its own name field, because one names the filter set
and the other names its container.

Neither family becomes active. A gallery group is appended without touching the
current pointer, so browsing stays where it was. A wallpaper group is created
`enabled: false` and `current: false`, outside `enabledWallpaperGroups` (the
notification rotation), with no demonstration rules seeded: it is a place to put
conditions until the user switches it on. Under automatic injection its first
condition is marked for both surfaces — nothing is playing it yet, so there is no
reason to mark only one.

The wallpaper page's draft is the one cross-surface hazard. Its `saveDraft`
rewrites the whole group list from page memory, so an out-of-band row could be
forgotten; a `discardDraft` reloads the database, so a draft-only row would be
lost. The owner writes the new group and pool immediately **and** inserts them
into the draft's in-memory maps without marking the draft dirty. A later save
writes the same row; a later discard reloads it from the database. The pattern is
the same one effects use: a write from another surface joins the draft's memory
instead of waiting for the page to save it.

## The bar places both fork pages on one side

The wallpaper page and the group editor are peers of the range entry. Their
entries are derived, never written into the user's list: the configured side
(`GroupedWallpaperNavMode`) decides left or right, and their open ticks decide
the order — the first opened sits nearest the range entry. In the shared mode
neither entry exists; the single shell entry flips between the range page, the
wallpaper page and the editor, and a closed editor session falls back to the
range page. In a separate mode the editor is pushed over the page it was opened
from (the range page included), so closing it returns there and a process death
restores the range page: the edited group is session state, not a stored
destination.

## An explicit media set is a filter; temporary is a session

A group built from selected photos is still a normal visibility group: its only
source is an `EntrySetFilter`, which serializes the sorted catalog ids. That keeps
one filter tree for every reader (paged predicate, summary exclusion and legacy
scan), and lets the collection be reversed, counted and pinned like any other
filter. The filter is self-contained; no second collection entity or membership
table is needed for the first release.

Temporary/permanent is not a second kind of data. The group row carries:

- `expiresAt` — an absolute end, or null for no clock;
- `transient` — the group was created for one session and is deleted at its end;
- `returnToGroupId` — where browsing goes when the session ends.

Keeping a collection clears the first two and the return target; ending a session
deletes a transient group or clears a user-created one. A group is temporary when
either field is set, so 「until I end it」 is `transient` with no clock.

The outside pool still applies. The selected entries were visible under the
current range when they were chosen, so keeping the outside layer does not hide
them; a group also ignores nothing and needs no `sealed` flag. The lock is the
tool for freezing the outside rules while the user is showing the set. Mutating
or bypassing the outside pool would make the temporary view disagree with every
other group and would need a rollback story for data the user did not change.

Expiry is a safety boundary, not a user edit. `VisibleRangeController.gallery`
resolves an expired current group to its return target before the cleanup write
lands, so a late timer can neither keep restricting browsing nor keep a PIN lock.
The cleanup itself writes through the internal path and therefore bypasses the
lock; user actions such as keep and end still require the PIN.

The ids are catalog ids. A rescan keeps a row's id, but deleting a file and
adding it again gives it a new id, so it drops out of a persistent collection. A
future membership table is the place to store a second identity; it does not
change the filter JSON or the group model.

### Membership edits the collection's filter

A permanent collection is curated in place: adding unions ids into its
`EntrySetFilter`, removing subtracts ids. The rule keeps its id, role, label and
position, so the write cannot turn the collection into a different shape or
split it into several sources. A second source would make the group a union that
subtraction cannot undo, so only a group whose whole definition is one active
positive entry set is a collection; everything else is a composed filter group.

The add picker lists permanent collections and leaves a locked one visible but
disabled. The current group's lock is asked for only after the user confirms a
target, so opening and cancelling costs no unlock. Removal is contextual: the
collection being browsed is the only sensible source of "remove these", so it
does not ask the user to pick a collection they may not be looking at.

An empty collection is valid. The container is the group row, and deleting the
last member should not silently delete the group; the user deletes the group
itself. A temporary group is not curated: it is a session, and 「Keep」 is the
point where it becomes a collection that can be edited.

The schema moves to v21 even though the change is additive: a build without the
`entry_set` filter type would drop an unknown filter and could turn the group
into 「Unrestricted」. Refusing to open a newer database is the safe rollback
behaviour for a visibility feature.

## Anti-patterns

- **Reading `visibleRangeController.gallery.resolve()` directly in a browsing
  path.** Ask the gate, or the wallpaper overlay is silently ignored.
- **Deriving the summary exclusion by re-filtering in memory.** Use
  `summaryExclusion`, or counts and grid disagree.
- **Writing `gallerySuspended` into the saved range.** Suspension is a view
  choice; persisting it would make leaving the page destructive.
- **Comparing overlay values to decide ownership.** Use the page token.
- **Adding a default preset by editing the JSON without bumping
  `defaultsVersion`.** Existing installs would never see it.
- **Offering group 0 as a save target or letting a condition into it.** The
  sentinel stops meaning 「Unrestricted」 the moment it can carry a filter.
- **Writing the editor draft on every tap.** The page is an aggregate; a
  half-applied group is what the discard action must be able to undo.
- **Treating a base as one on/off unit.** The base is a union: each source is an
  OR member and is switched on its own. Widget-level code must not clear or set
  the whole set for a single tile (`POOL-1`).
- **Deleting a source when the user picks 「Unrestricted」.** Park it instead: a
  source carries the user's filter, and 「Unrestricted」 is the absence of an
  *active* source, not of a stored one (`GRP-9`).
- **Adding a fork route without an `AvesNavItem` page builder.** `routeBuilder`
  resolves the page eagerly, so a missing case throws `unknown route` and the bar
  entry looks dead while the page itself is fine (`NAV-8`).
- **Writing the remembered flag only when the switch is checked.** An unchecked
  switch then leaves the old mode stored and silently restores it (`SAVE-3`).
- **Folding away the write destination with the rule list.** The list is an
  advanced edit; the location it will overwrite is not (`SAVE-6`).
- **Preselecting the current group.** A save is an explicit act; beginning with a
  tick silently assigns the group the user happens to be viewing (`SAVE-7`).
- **Keeping range-shortcut configuration in a second store.** The pinned intent
  is the configuration Android persists; a shadow row would drift from the icon
  the launcher actually starts (`SC-1`, `SC-3`).
- **Letting a shortcut switch away from a locked group without the switch
  policy.** The lock is what keeps the browsing inside the range; only an entry
  the user authorized once may move it (`SC-15`, `SC-16`).
- **Creating a draft group the sheet cannot save.** The sheet closes on confirm;
  a group left in another surface's draft would be discarded by a page the user
  may never visit (`SAVE-9`, `SAVE-13`).
- **Making a sheet-created group current or enabled.** The confirmation adds a
  place to store conditions, not a browsing or wallpaper choice (`SAVE-10`,
  `SAVE-11`).
- **Refreshing the summary by re-reading the store or rebuilding the sheet.**
  Both selections are live in memory; a tap only notifies the readers of that
  one value (`SAVE-6`).
- **Adding a second temporary range or scenario table.** A temporary view is the
  same group with an expiry; a second model duplicates resolve, lock and the
  page (`TEMP-1`).
- **Bypassing or rewriting the outside pool to force 「only these」.** The chosen
  entries already came from the visible set; the lock freezes the existing
  outside rules, and the feature never edits them (`TEMP-11`).
- **Deleting a user-created collection when its session ends.** Only a group
  created for the session is transient; a kept group loses its clock and stays
  (`TEMP-3`, `TEMP-5`).
- **Requiring the PIN for expiry.** The lock freezes user actions, not the
  session's own end (`TEMP-3`, `TEMP-10`).
- **Adding a member by appending a second source rule.** It turns the collection
  into a union that can be added to but never subtracted from (`SET-6`, `SET-8`).
- **Treating any group that contains an entry set as a collection.** A
  restriction, supplement or second source gives "member" no single meaning
  (`SET-8`).
- **Deleting a collection when its last member is removed.** The empty set is a
  valid collection; the group row is the container (`SET-7`).
- **Offering a temporary group for membership editing.** Keep it first; a session
  is not a collection (`SET-9`).
- **Reading `DateTime.now()` for expiry inside the controller.** Use the injected
  clock, or a test cannot move the session without waiting for a real timer.
- **Calling the gallery groups just 「Groups」 next to 「Wallpaper groups」.**
  The two sections write different scopes (`SAVE-8`).

## Import and export

`VisibleRangeTransfer` reads the same aggregate the page reads: gallery groups
with their source/restriction/supplement rules and the scope-wide outside pool,
plus user presets. It deliberately omits the current pointer and every temporary
session, because those are browsing state rather than a definition of the
library.

Import is append-only. Each imported group gets a fresh `group.<epoch>.<n>` id
and its rules get ids prefixed with the new range id, so a repeated file creates
copies instead of colliding with the first import. The outside pool is a
singleton: its imported rules are appended to the existing list, with new
positions and ids, so the user's own cross-group restrictions survive. Presets
arrive as user presets; bundled presets are re-seeded by the defaults pass, not
restored from a file. An unknown `schema` is refused outright.

The same JSON is used by Settings > Export/Import and by the page's More menu;
the two entry points are interchangeable. After an import the caller reloads
`visibleRangeController`, which re-reads the store and notifies the browsing
surfaces.
