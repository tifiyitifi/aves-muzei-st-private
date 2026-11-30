# Visible range — spec

Acceptance criteria in EARS form. `rules.md` turns each one into a case with
evidence.

## Groups and conditions

A range is one **visibility group**. The gallery owns several mutually exclusive
groups plus one scope-wide outside pool; a wallpaper group owns exactly one
group. Inside a group, conditions play one of three roles:

- **source** — OR-ed with the other sources; each source ANDs its own filters.
- **restriction** — AND-ed on top of the sources.
- **supplement** — OR-ed back in.

- WHEN a range has no active condition, THE SYSTEM SHALL restrict nothing.
- WHEN the order is `intersectFirst`, THE SYSTEM SHALL resolve the group as
  `(sources AND restrictions) OR supplements`.
- WHEN the order is `unionFirst`, THE SYSTEM SHALL resolve the group as
  `(sources OR supplements) AND restrictions`.
- WHEN the sources are unrestricted, THE SYSTEM SHALL make the union step a no-op
  in both orders.
- WHEN a rule is switched off, THE SYSTEM SHALL ignore its filters.
- WHEN a rule holds several filters, THE SYSTEM SHALL AND them inside the rule.
- WHEN several sources are active, THE SYSTEM SHALL OR their rules.
- WHEN a group is unrestricted, THE SYSTEM SHALL report `isRestricted` false and
  apply no browsing filter.
- WHEN only supplements are active, THE SYSTEM SHALL not restrict browsing.
- WHEN `isRestricted` is evaluated, THE SYSTEM SHALL consider the active sources
  and restrictions only.

## Exclusive groups

- WHEN a group is made current, THE SYSTEM SHALL browse with it and write the
  pointer so a restart returns to it.
- WHEN a group is deleted and it was current, THE SYSTEM SHALL fall back to the
  first remaining group.
- WHEN the last group would be deleted, THE SYSTEM SHALL refuse and keep one.
- WHEN a group is disabled, THE SYSTEM SHALL keep its conditions and hide it from
  the page and the save targets.
- WHEN the current group is disabled, THE SYSTEM SHALL browse 「Unrestricted」
  until another enabled group is selected.
- WHEN group 0 is disabled, THE SYSTEM SHALL keep it enabled.
- WHEN a group is copied, THE SYSTEM SHALL copy its conditions, order and
  enabled state, SHALL give the copy fresh ids, SHALL insert it after the source,
  and SHALL NOT copy the current pointer, a temporary session, a lock,
  its permissions or a range shortcut.
- WHEN a lock is on, THE SYSTEM SHALL refuse to switch groups, create them or
  edit any condition until the PIN unlocks it.
- WHEN the gallery lock is on, THE SYSTEM SHALL freeze the whole gallery scope:
  every group, the outside pool and the current pointer.

### Group 0 is the 「Unrestricted」 sentinel

- WHEN group 0 is listed, THE SYSTEM SHALL label it 「Unrestricted」 and keep it
  first, empty and undeletable.
- WHEN a condition is written to group 0, THE SYSTEM SHALL refuse it.
- WHEN the save sheet lists targets, THE SYSTEM SHALL not offer group 0.
- WHEN a group is numbered, THE SYSTEM SHALL number group 0 as `0` and the data
  groups from `1`.

## The gallery page

- WHEN the page is built, THE SYSTEM SHALL list the enabled groups, then the
  outside restrictions, then the outside supplements, then the current result.
- WHEN a group is disabled, THE SYSTEM SHALL not list it on the page.
- WHEN the add-group tile is built, THE SYSTEM SHALL draw a plus action and SHALL
  NOT borrow a group's cover, count or state icon.
- WHEN the overflow is opened, THE SYSTEM SHALL offer group management; the same
  page SHALL be reachable from Settings › Visible & wallpaper.
- WHEN group management is opened, THE SYSTEM SHALL list enabled and disabled
  groups, let each data group be switched, and let it be copied.
- WHEN a group tile is built, THE SYSTEM SHALL show the group's browsed result
  (its own conditions joined with the outside pool) as its cover and count.
- WHEN a group tile is not the current group, THE SYSTEM SHALL dim it like a
  switched-off condition, so the exclusive choice reads at a glance.
- WHEN the outside pool is empty, THE SYSTEM SHALL still show both outside
  sections.
- WHEN a group is selected, THE SYSTEM SHALL switch the current group; a group
  tile SHALL NOT be applied to the media set like a condition.
- WHEN the overflow is opened with nothing selected, THE SYSTEM SHALL offer
  editing the current group; the offer SHALL be disabled while the current group
  is group 0.
- WHEN exactly one group tile is selected, THE SYSTEM SHALL offer editing that
  group; a condition or a multi-group selection SHALL offer no group edit.

## The group editor

- WHEN the user asks to edit a group, THE SYSTEM SHALL open a page that edits
  that group's base sources, restrictions and supplements.
- WHEN the editor is open, THE SYSTEM SHALL keep the edits in a draft and SHALL
  ask to save or discard when the page closes.
- WHEN a condition is switched in the editor, THE SYSTEM SHALL toggle its
  `active` state and keep the filters.
- WHEN 「Unrestricted」 is chosen in the editor, THE SYSTEM SHALL switch the
  group's sources off and keep their filters, so a parked source can be switched
  back on instead of being lost.
- WHEN the group is saved, THE SYSTEM SHALL replace the group and its conditions
  together.
- WHEN the edited group is group 0, THE SYSTEM SHALL not offer the editor.

## The outside pool (gallery)

- WHEN a group resolves, THE SYSTEM SHALL apply the outside pool last:
  `(group AND outsideRestrictions) OR outsideSupplements`.
- WHEN the group is unrestricted, THE SYSTEM SHALL let an outside supplement
  restrict nothing.
- WHEN only an outside restriction is active, THE SYSTEM SHALL narrow with it.
- WHEN the outside pool is edited, THE SYSTEM SHALL accept restrictions and
  supplements only; it SHALL have no source role.
- WHEN the gallery is locked, THE SYSTEM SHALL freeze the outside pool too.

## Saving into a range

The user-facing action is 「save to visible range」, distinct from the filter
pin: one confirmation writes the media set's filters into the chosen targets
immediately (it is not a draft).

- WHEN a media set is pinned to a group, THE SYSTEM SHALL split it: a source-only
  union becomes one source per member, every other positive source stays one
  conjunctive source, and the rest becomes restrictions.
- WHEN a filter is reversed or mixes a source with a narrowing filter, THE SYSTEM
  SHALL keep it a restriction.
- WHEN a whole-library image filter is pinned to a wallpaper group, THE SYSTEM
  SHALL write it as a source even though the automatic split would call it a
  restriction: only the base union gives it the meaning 「all images」.
- WHEN the user forces a role, THE SYSTEM SHALL override the automatic split and
  SHALL NOT promise equivalence with the media set.
- WHEN a group has no conditions yet, THE SYSTEM SHALL enable the first pinned
  conditions; otherwise it SHALL park them, unless the pin overrides the mode.
- WHEN the same conditions are pinned again, THE SYSTEM SHALL update the existing
  condition and keep its state.
- WHEN the write mode is replace, THE SYSTEM SHALL drop the conditions already in
  the group.
- WHEN the target is the outside pool, THE SYSTEM SHALL write one condition per
  filter in that pool's role.
- WHEN the target is the gallery and it is locked, THE SYSTEM SHALL skip every
  gallery target and count it.
- WHEN the user asks to remember the injection mode, THE SYSTEM SHALL read it
  back; otherwise the sheet SHALL start from `auto`.
- WHEN the remember option is cleared, THE SYSTEM SHALL drop the stored mode so
  the next open starts from `auto`.
- WHEN the save sheet is opened, THE SYSTEM SHALL name the injection mode as the
  only remembered option; the role, append/replace and write-back selection
  SHALL start fresh every time.
- WHEN the automatic split is chosen, THE SYSTEM SHALL select it directly; a
  custom role SHALL be picked from a menu on every tap and SHALL apply to this
  save only.
- WHEN a group already holds conditions, THE SYSTEM SHALL offer append and
  replace as two named choices.
- WHEN the save sheet is opened, THE SYSTEM SHALL start with no group selected.
- WHEN the sheet lists targets, THE SYSTEM SHALL name the gallery section
  「Normal groups」 apart from 「Wallpaper groups」 and SHALL name the scope-wide
  pool 「Outside groups」.

### Creating a group from the save sheet

- WHEN the save sheet stages a new group, THE SYSTEM SHALL create it only when the
  confirmation writes the pin, together with its first conditions.
- WHEN the sheet is closed without confirming, THE SYSTEM SHALL create no group.
- WHEN a gallery group is created from the sheet, THE SYSTEM SHALL name it from the
  sheet's separate group-name field and SHALL NOT change the current group.
- WHEN a wallpaper group is created from the sheet, THE SYSTEM SHALL create it
  disabled and not current, SHALL keep it out of the group rotation, and SHALL NOT
  seed demonstration rules.
- WHEN a wallpaper group's first pin is written under automatic injection, THE
  SYSTEM SHALL mark the condition for both Home and Lock.
- WHEN a scope is locked, THE SYSTEM SHALL not offer a new group for that scope
  and SHALL count a refused create as skipped.
- WHEN the page's wallpaper draft is open, THE SYSTEM SHALL write a new group and
  its pool immediately and SHALL keep the draft's in-memory list in sync, so a
  later save or discard does not drop it.
- WHEN the save sheet previews writes, THE SYSTEM SHALL name staged groups as new
  and inactive.
- WHEN the write-back rules are folded away, THE SYSTEM SHALL name every selected
  write location outside the collapsible section: the checked groups first, then
  the checked rules, and no others.
- WHEN a group or a rule is ticked, THE SYSTEM SHALL update that list in the same
  frame it updates the checkbox or the tile, without re-reading the store.
- WHEN nothing is selected at all, THE SYSTEM SHALL say that nothing will be
  written and SHALL keep the save action disabled.

## Candidates and the page

- WHEN a section header is titled, THE SYSTEM SHALL name its role — base
  sources, restrictions or supplements — without an exclusivity note, and SHALL
  lead the base with a checklist icon that reads as independently switchable
  sources rather than an exclusive pick.
- WHEN a section header shows a count, THE SYSTEM SHALL show the active
  conditions over the total, excluding the unrestricted choice from both.
- WHEN a section has no condition, THE SYSTEM SHALL show its header without a
  count.
- WHEN the page lists the base section, THE SYSTEM SHALL start it with the
  unrestricted tile.
- WHEN a source exists, THE SYSTEM SHALL show the unrestricted tile as an
  unselected option and the source as a selected one.
- WHEN several sources exist, THE SYSTEM SHALL list them as parallel tiles.
- WHEN rules are listed, THE SYSTEM SHALL group them by kind and put defaults
  first.
- WHEN candidates share a filter set, THE SYSTEM SHALL share one stats key.
- WHEN a built-in candidate is named, THE SYSTEM SHALL use a localized key; a
  user rename SHALL stay plain text.
- WHEN the active section is built, THE SYSTEM SHALL repeat the sources and the
  enabled rules, and SHALL omit an unrestricted source.
- WHEN a candidate has no explicit label, THE SYSTEM SHALL fall back to its filter
  labels.
- WHEN a candidate pair is reversed, THE SYSTEM SHALL keep the reverse semantics.
- WHEN no source is named, THE SYSTEM SHALL fall back to its filters in the
  summary.

## Explicit media sets and temporary visibility

An explicit collection is a group whose source is one **entry-set filter**: a
list of catalog ids. Temporary visible is the same group with a session clock, so
the collection and its visibility are one data shape with two lifecycles.

- WHEN the user chooses temporary visible for selected entries, THE SYSTEM SHALL
  create a gallery group whose source is one entry-set filter over those ids.
- WHEN an entry-set filter is tested, THE SYSTEM SHALL match exactly the entries
  whose catalog id is in the set.
- WHEN an entry-set filter is empty, THE SYSTEM SHALL match nothing; reversed, it
  SHALL match every entry not in the set.
- WHEN an entry-set filter is compiled to SQL, THE SYSTEM SHALL select the same
  rows as its in-memory test.
- WHEN the temporary option is off, THE SYSTEM SHALL create the same group with
  no clock, no transient flag and no return target.
- WHEN the temporary option is on, THE SYSTEM SHALL store an absolute expiry for
  the chosen duration, or no expiry when the user chooses 「Until I end it」.
- WHEN a temporary group is created, THE SYSTEM SHALL make it current and SHALL
  record the group browsing returns to.
- WHEN the temporary group's return target is another temporary group, THE
  SYSTEM SHALL follow that group's return target instead of returning to it.
- WHEN the lock option is on, THE SYSTEM SHALL lock the new temporary group with
  the read-only preset.
- WHEN a temporary group expires, THE SYSTEM SHALL restore its return target and
  SHALL delete the group when it was created for the session, or clear its
  session fields and unlock it when it was user-created.
- WHEN the app starts, THE SYSTEM SHALL clear every expired temporary group
  before browsing is served.
- WHEN the current group is expired but its cleanup has not run yet, THE SYSTEM
  SHALL browse the return target instead, so a late timer never extends the
  restriction or its lock.
- WHEN the user keeps a temporary group, THE SYSTEM SHALL clear its expiry, its
  transient flag and its session lock, and SHALL keep it current as an ordinary
  collection.
- WHEN the user ends a temporary group, THE SYSTEM SHALL restore its return
  target and delete or clear it with the same rule as expiry.
- WHEN a temporary group is deleted by the user while current, THE SYSTEM SHALL
  restore its return target instead of the first remaining group.
- WHEN a temporary group is locked, THE SYSTEM SHALL refuse user edits until the
  PIN unlocks it, while expiry SHALL bypass the lock.
- WHEN a temporary group is shown, THE SYSTEM SHALL still apply the scope's
  outside restrictions and supplements; it SHALL NOT edit or bypass the outside
  pool.
- WHEN a selection is a whole-scope mark rather than an enumerated set, THE
  SYSTEM SHALL not offer temporary visible, because the mark holds no ids.

### Collection membership

- WHEN the user adds selected entries to a collection, THE SYSTEM SHALL union
  those ids into the collection's one entry set.
- WHEN the user removes selected entries from the collection being browsed, THE
  SYSTEM SHALL subtract those ids from its entry set.
- WHEN a collection's last member is removed, THE SYSTEM SHALL keep it as an
  empty collection; deleting the group is a separate action.
- WHEN membership changes, THE SYSTEM SHALL keep the group's name, position,
  session fields and its single source rule, replacing only the entry set.
- WHEN a group is not exactly one active, positive entry-set source, THE SYSTEM
  SHALL not offer membership editing.
- WHEN a collection is temporary or locked, THE SYSTEM SHALL not edit its
  membership.
- WHEN the add picker opens, THE SYSTEM SHALL list permanent entry-set
  collections with their member counts and disable locked ones.
- WHEN a membership edit changes nothing, THE SYSTEM SHALL not write the group.
- WHEN the current collection's membership changes, THE SYSTEM SHALL re-resolve
  browsing from the updated set.
- WHEN the selection is a whole-scope mark rather than an enumerated set, THE
  SYSTEM SHALL not offer add or remove membership, because the mark holds no ids.

## Persistence

- WHEN a range is saved, THE SYSTEM SHALL store the range and its rules as one
  aggregate, including its expiry, transient flag and return target.
- WHEN a v20 database upgrades, THE SYSTEM SHALL add the temporary-session
  columns with values that keep existing groups permanent.
- WHEN groups are listed, THE SYSTEM SHALL return only groups in display order;
  the outside pool SHALL NOT be listed as a browsable group.
- WHEN a range is locked, THE SYSTEM SHALL persist its permissions; WHEN it is
  unlocked, THE SYSTEM SHALL drop the stale permissions.
- WHEN a rule set is replaced, THE SYSTEM SHALL replace the whole set.
- WHEN a range is deleted, THE SYSTEM SHALL delete its rules and applied targets.
- WHEN presets or view state are written, THE SYSTEM SHALL read the same values
  back after a restart.
- WHEN a v18 database upgrades, THE SYSTEM SHALL turn each base into a source
  rule, move the old gallery rules to the outside pool, make the old preset group
  current, and keep the legacy base columns one release for a rollback.
- WHEN an applied target is recorded, THE SYSTEM SHALL keep it tied to its rule.
- WHEN a corrupt filter value is read, THE SYSTEM SHALL treat it as an empty set
  instead of crashing the browse.

## Applying and writing back

- WHEN candidates are applied, THE SYSTEM SHALL union their filters, deduplicated.
- WHEN the caller does not ask to replace, THE SYSTEM SHALL append the filters to
  the media set's current filters.
- WHEN candidates are applied, THE SYSTEM SHALL remember the applied targets.
- WHEN the current filters are written back, THE SYSTEM SHALL overwrite only the
  selected rule and the range's source.
- WHEN a target is locked, THE SYSTEM SHALL skip it and count it, not fail the
  request.
- WHEN a source is pinned to a group, THE SYSTEM SHALL keep it on the range, not
  in the preset catalog.
- WHEN a condition is pinned, THE SYSTEM SHALL update the existing condition for
  the same conditions instead of stacking a duplicate.

## The lock

- WHEN the range is unlocked, THE SYSTEM SHALL allow every operation.
- WHEN the lock is read-only, THE SYSTEM SHALL withhold every edit but sharing.
- WHEN the lock is manageable, THE SYSTEM SHALL allow the operations it names.
- WHEN the range is unlocked, THE SYSTEM SHALL restore every operation.
- WHEN an action is mapped to the lock, THE SYSTEM SHALL use the permission the
  action needs.
- WHEN the gallery lock is on, THE SYSTEM SHALL freeze every gallery group, the
  outside pool and the current pointer, and SHALL require the PIN to unlock.
- WHEN the wallpaper group lock is on, THE SYSTEM SHALL hide the other groups,
  refuse switching and freeze edits to every group, the locked one included.

## Range shortcuts

A range shortcut is an Android home-screen shortcut that opens the gallery
through one gallery group and applies its lock policy. A group owns one
shortcut, and its configuration lives in the pinned intent instead of a
database row.

- WHEN a range shortcut is created for a gallery group, THE SYSTEM SHALL pin one
  home-screen shortcut whose intent carries the group, the open behavior, the
  lock preset and the existing-lock policy.
- WHEN a shortcut is created again for the same group, THE SYSTEM SHALL update
  the pinned shortcut instead of pinning a duplicate.
- WHEN a shortcut is configured, THE SYSTEM SHALL let the user choose its name,
  cover, behavior, lock preset and existing-lock policy.
- WHEN the user updates a shortcut without choosing a new cover, THE SYSTEM
  SHALL keep the icon already pinned.
- WHEN a shortcut targets group 0 or a temporary group, THE SYSTEM SHALL refuse
  to create it.
- WHEN a shortcut is launched for a group that no longer exists, THE SYSTEM
  SHALL leave the current range untouched.
- WHEN an unlocked shortcut opens with the lock behavior, THE SYSTEM SHALL
  select the target group and lock it with the shortcut's preset.
- WHEN an unlocked shortcut opens with the toggle behavior, THE SYSTEM SHALL
  select the target group and lock it with the shortcut's preset.
- WHEN an unlocked shortcut opens with the accept behavior, THE SYSTEM SHALL
  select the target group and leave it unlocked.
- WHEN a locked shortcut opens on its own group with the lock behavior, THE
  SYSTEM SHALL re-apply the shortcut's preset.
- WHEN a locked shortcut opens on its own group with the toggle behavior, THE
  SYSTEM SHALL unlock it.
- WHEN a locked shortcut opens on its own group with the accept behavior, THE
  SYSTEM SHALL keep the lock.
- WHEN a locked shortcut targets another group and its existing-lock policy is
  keep, THE SYSTEM SHALL not change the current group or the lock.
- WHEN a locked shortcut targets another group and its existing-lock policy is
  switch, THE SYSTEM SHALL unlock the current group, select the target group and
  apply the behavior's lock step.
- WHEN the accept behavior meets an existing lock, THE SYSTEM SHALL never switch
  the group or the lock, even when the existing-lock policy is switch.
- WHEN a shortcut opens after the user unlocked the range, THE SYSTEM SHALL
  apply its lock behavior again.
- WHEN a switch-capable shortcut is configured, THE SYSTEM SHALL require the
  visible-range PIN once at configuration and SHALL NOT ask again on launch.
- WHEN a normal launch carries no range shortcut, THE SYSTEM SHALL keep the
  persisted current group and lock.
- WHEN the launch carries a shortcut payload that is missing, corrupt or from an
  unknown schema version, THE SYSTEM SHALL ignore it.
- WHEN the platform cannot pin and update shortcuts, THE SYSTEM SHALL explain
  that instead of pinning.
- WHEN the app is not Android, THE SYSTEM SHALL not offer the action.
- WHEN the platform lists a pinned shortcut whose payload is unreadable, THE
  SYSTEM SHALL skip it.

## Browsing and the wallpaper overlay

- WHEN the gallery range is set or cleared, THE SYSTEM SHALL apply or clear it
  through the one gate every browsing path reads.
- WHEN a wallpaper page publishes its group, THE SYSTEM SHALL join that group
  scope to the gallery range instead of replacing it.
- WHEN the user suspends the gallery range on the wallpaper page, THE SYSTEM SHALL
  keep it a browsing choice and SHALL NOT write the saved range.
- WHEN the overlay value does not change, THE SYSTEM SHALL not notify listeners.
- WHEN the wallpaper page shows group 0, THE SYSTEM SHALL fall back to the gallery
  range alone.
- WHEN a newer page claims the overlay, THE SYSTEM SHALL let it publish and SHALL
  let the older page's release be a no-op.
- WHEN the trash filter is in the view, THE SYSTEM SHALL not apply a range to it.
- WHEN a summary query excludes the range, THE SYSTEM SHALL use the range's
  complement so counts agree with browsing.

## Bundled defaults

- WHEN the preset document is parsed, THE SYSTEM SHALL skip malformed entries.
- WHEN a preset names a standard directory, THE SYSTEM SHALL resolve it instead of
  hardcoding a path.
- WHEN a preset names a standard album, THE SYSTEM SHALL resolve it to the
  existing album directories of every storage volume instead of hardcoding a
  path.
- WHEN a standard album names several existing variants or volumes, THE SYSTEM
  SHALL combine them into one OR condition inside that source.
- WHEN a base definition declares several sources, THE SYSTEM SHALL seed one
  source rule per declared source.
- WHEN a standard directory or album cannot be resolved, THE SYSTEM SHALL drop
  the whole source instead of keeping its remaining filters.
- WHEN every source of a candidate is dropped, THE SYSTEM SHALL skip that
  candidate.
- WHEN the Pictures album is resolved but empty, THE SYSTEM SHALL still seed it.
- WHEN the defaults version is newer than the stored one, THE SYSTEM SHALL
  re-seed built-in rules and groups, prune removed built-in outside rules, and
  keep user rules, groups and state; a built-in group SHALL never be pruned.
- WHEN defaults are seeded, THE SYSTEM SHALL switch restriction and supplement
  defaults off.
- WHEN a deleted default is restored, THE SYSTEM SHALL restore it switched off.
- WHEN a bundled group is declared disabled, THE SYSTEM SHALL seed it disabled;
  the panorama, RAW and motion-photo reference groups ship that way.
- WHEN the bundled time presets are listed, THE SYSTEM SHALL offer 6 hours,
  24 hours and 7 days.
- WHEN the bundled size restrictions are listed, THE SYSTEM SHALL offer at most
  5 MB, at most 20 MB and more than 20 MB.

## The bar and the two fork pages

- WHEN the wallpaper page and the group editor are both open, THE SYSTEM SHALL
  derive both bar entries on the configured side and order them by open time:
  the first opened sits nearest the visible-range entry.
- WHEN the editor is opened in the shared mode, THE SYSTEM SHALL replace the
  visible-range entry in place, like the wallpaper page.
- WHEN the editor is opened in a separate mode, THE SYSTEM SHALL push it over
  the page it was opened from and SHALL resolve its bar entry to the editor
  page: an unregistered fork route leaves the entry dead.
- WHEN the editor's entry is tapped while the editor is on top, THE SYSTEM SHALL
  keep the single page instead of stacking another one.

## Import and export

- WHEN the visibility ranges are exported, THE SYSTEM SHALL include the gallery
  groups, the scope-wide outside pool and the user presets.
- WHEN a temporary group or the current pointer is present, THE SYSTEM SHALL keep
  it out of the exported file.
- WHEN a file is imported, THE SYSTEM SHALL append the groups as new rows with
  fresh ids and SHALL NOT change the current gallery group.
- WHEN the outside rules are imported, THE SYSTEM SHALL append them to the existing
  pool instead of replacing the user's own rules.
- WHEN a file uses an unknown schema, THE SYSTEM SHALL refuse it instead of
  importing partial data.
- WHEN the same file is imported twice, THE SYSTEM SHALL create a second set of
  copies rather than overwrite the first.
- WHEN the editor's session is closed, THE SYSTEM SHALL render the range page.
- WHEN the group editor's page is restored after a process death, THE SYSTEM
  SHALL land on the visible-range page: the editor's group is session state.

## Regression requirements

- WHEN a lock withholds metadata edits, THE SYSTEM SHALL refuse metadata actions while still allowing the raster edits it permits.
