# Grouped wallpaper — rule register

One row per case the feature has to get right. A behaviour that is not listed
here is a side effect nobody has named yet.

Columns:

- **Case** — the situation, in one line.
- **Evidence** — what the row has to show for the behaviour to be allowed.
- **Behaviour** — what the feature must do. Normative; `design.md` holds the
  invariants behind it.
- **Why** — the commit that made this a rule, then the sentence. No real path,
  title or account name.
- **Coverage** — `;`-separated tokens in one cell:
  - `F:<test file stem>#<test name>` — a Dart test with exactly that name exists
    and fails when the rule breaks. `scripts/check-grouped-wallpaper-rules.ps1`
    resolves every token.
  - `-:native <test class>` — a Kotlin host test holds the rule.
  - `M` — needs a human on a device; the step is in `testing.md`.
  - `-:<reason>` — deliberately unfalsified.

A rule that stops being true is **superseded**, not deleted: keep the row, mark
it `superseded by <ID>` and leave the coverage that used to hold it.

## Display

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| DISP-1 | The renderer promoted a neighbour | The renderer draws `next` while `state.json` still says `current` | WHEN the view page describes a home photo, THE SYSTEM SHALL describe the slot the renderer draws | `b70fe105c`, `cfd6c25d2`: the app described a photo the user was not looking at | `F:grouped_wallpaper_engine_test#describes the slot the engine draws, not the baked current` |
| DISP-2 | A view-page step promotes | The promotion writes `runtime.json` before the bake | WHEN a home step promotes, THE SYSTEM SHALL describe the promoted slot without waiting for the refill | `409366823`: a step is a texture swap and the page can name it at once | `F:grouped_wallpaper_engine_test#a promotion is described before the refill` |
| DISP-3 | Several steps before the refill writes | Consecutive steps each promote a queued slot | WHEN the user steps more than once before the next state is written, THE SYSTEM SHALL describe the drawn slot after every step | `b70fe105c`, `83a03140d`: the drift returned whenever a reader resolved the id against a newer file | `F:grouped_wallpaper_state_test#consecutive steps keep describing the drawn slot` |
| DISP-4 | Renderer and file disagree on generation | The renderer draws generation `G`, the file is `G+1` | WHEN the generations differ, THE SYSTEM SHALL use the renderer's own slot metadata and SHALL NOT resolve the id against the newer file | `b70fe105c`, `cfd6c25d2`: a slot id is only valid in its generation | `F:grouped_wallpaper_state_test#a slot id is resolved in the renderer generation, not the newer file` |
| DISP-5 | No renderer is attached | Nothing is drawing the wallpaper | WHEN no renderer runs, THE SYSTEM SHALL fall back to the baked `current` | `b70fe105c`: a stale answer beats none | `F:grouped_wallpaper_engine_test#falls back to the baked current when no engine runs` |
| DISP-6 | The drawn slot was pruned | The renderer kept a slot the new state no longer queues | WHEN the drawn slot is missing from the state, THE SYSTEM SHALL fall back to the baked `current` | `b70fe105c`: a promoted slot can be pruned by a later reload | `F:grouped_wallpaper_engine_test#falls back when the drawn slot was pruned` |
| DISP-7 | The surface is the lock | The group splits its surfaces | WHEN the lock surface is described, THE SYSTEM SHALL describe the state's decoy frame, not a queue slot | `035a0b10c`, `58f152778`: the decoy is not a queue slot | `F:grouped_wallpaper_engine_test#describes the effect image of the surface on screen` |
| DISP-8 | A step had to bake | The renderer still draws the frame the step replaced | WHEN a step falls back to a bake, THE SYSTEM SHALL describe the baked current immediately and SHALL NOT wait for the renderer to reload | device report, 2026: the page stayed on the old photo or the empty placeholder while the desktop changed | `F:grouped_wallpaper_engine_test#after a bake, describes the baked current, not the renderer behind it` |
| DISP-9 | The drawn frame is gone | The renderer names a slot whose frame the cache evicted | WHEN the selected slot has no file, THE SYSTEM SHALL fall back to the baked current instead of the placeholder | device report, 2026: a stale slot's missing frame left the page empty | `F:grouped_wallpaper_engine_test#a drawn frame whose file was evicted falls back to the baked current` |
| DISP-10 | A deliberate state replaces the frame on screen | A history step, a group change or a restarted walk writes a queue that looks like a promotion | WHEN the engine writes a deliberate state, THE SYSTEM SHALL mark it so the renderer honors its `current` | device report, 2026-11-29: after a group switch the desktop showed the new group's queued photo while the view page named its first one, and the usage history held both (`recurrences.md` R1d) | `F:grouped_wallpaper_engine_test#switching group makes the new group current and re-bakes`; `F:grouped_wallpaper_engine_test#a same-group restart keeps the seeded marker` |
| DISP-11 | A newer state queues the drawn frame by a recycled id | Slot ids restart from the smallest free one, so a fresh queue's `next` can carry the id of the old frame | WHEN a reload keeps the frame on screen, THE SYSTEM SHALL keep it only when the queued next is the photo on screen in the same group, and SHALL NOT match a recycled slot id | device report, 2026-11-29: a group switch kept the old frame's id, drew the new group's `next` and recorded two photos (`recurrences.md` R1d) | `-:native GroupedDisplayTest` |

## Promotion and taps

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| PROM-1 | A promotable tap | The next slot's texture is uploaded | WHEN a tap can promote, THE SYSTEM SHALL promote the queued neighbour and SHALL NOT also bake | `760439753`, `409366823`: a tap is one texture swap | `F:grouped_wallpaper_engine_test#a promotion swaps the queued neighbour and refills in the background` |
| PROM-2 | A tap before the upload | The next slot is still baking | WHEN a tap arrives before the neighbour is uploaded, THE SYSTEM SHALL buffer it and replay it after the refill | `56393f4ef`, `2da262cf3`: a late command used to lose the tap | `-:native GroupedAdvanceRequestQueueTest` |
| PROM-3 | A wallpaper that must not move | The group is turned off or is group 0 | WHEN the wallpaper must not move, THE SYSTEM SHALL NOT buffer the tap | `2da262cf3`: a request buffered across an off switch fires long after the user tapped | `-:native GroupedTapGateTest` |

## Reload and retention

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| RET-1 | A reload settles the drawn slot | The state's current has no texture yet | WHEN a reload runs, THE SYSTEM SHALL keep the slot on screen and make the fallback reversible | `83a03140d`, `4c9d005d1`: a fallback that never comes back left the previous photo for good | `-:native GroupedDisplayTest` |
| RET-2 | A reload decides which frames to drop | A frame is on the GPU but this reload did not decode it | WHEN a reload keeps a slot, THE SYSTEM SHALL keep its uploaded texture | `3eadeada2`: judging by the decoded set deleted every neighbour | `-:native GroupedTextureRetentionTest` |
| RET-3 | An older state arrives | A reload raced a writer | WHEN a loaded state is older than the one on screen, THE SYSTEM SHALL discard it | `83a03140d`: retention would treat the newer slots as garbage | `-:native GroupedDisplayTest` |

## Sizing

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SIZE-1 | The frame size | The renderer measured its surface | WHEN a frame is baked, THE SYSTEM SHALL size it from the real renderer surface, not from `WallpaperManager`'s desired size | `3fb31e417`: MIUI reported a square canvas and no photo was ever turned | `F:grouped_wallpaper_engine_test#bakes the photo's whole width at the surface height` |
| SIZE-2 | The launcher changed | The step and offset belong to the previous launcher | WHEN the resolved launcher differs, THE SYSTEM SHALL drop the previous measurement | `9f493f8e2`: a phone that once panned never narrowed again | `F:grouped_wallpaper_engine_test#a launcher that stops panning narrows once and stays narrow` |

## Restore

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| RSTR-1 | The wallpaper is gone | The platform says the component is not ours and no other wallpaper was picked | WHEN the loss is real, THE SYSTEM SHALL offer one tap to re-apply | `643b992fc`, `de0aa5173`: an OEM reset is not a user choice | `F:grouped_wallpaper_restore_notice_test#offers nothing until the platform says the wallpaper is gone` |
| RSTR-2 | The user accepts | The offer is tapped | WHEN the user accepts, THE SYSTEM SHALL open the system picker and SHALL NOT rebind silently | `643b992fc`: `SET_WALLPAPER_COMPONENT` is `signature\|privileged` | `F:grouped_wallpaper_restore_notice_test#re-applying opens the system picker` |

## System transition

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SWITCH-1 | The system rebinds the wallpaper | The engine was destroyed and the system kept the replaced wallpaper | WHEN the system rebinds, THE SYSTEM MAY draw the previous wallpaper until the new engine draws; the app SHALL document this and SHALL NOT claim to remove it | system `WallpaperManagerService` keeps the previous component; observed on MIUI after the engine was killed | `M` |

## Ordering

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| ORD-1 | A group starts its first walk | No state for the group exists yet | WHEN a group starts playing, THE SYSTEM SHALL seed the new-photo marker from the group's id high-water before the first pick | starting at zero made the whole library look new and play in id order | `F:grouped_wallpaper_engine_test#the new-photo marker is seeded from the group before the first pick` |
| ORD-2 | The same group starts over | The current photo left the range | WHEN the same group restarts its walk, THE SYSTEM SHALL keep the marker instead of re-seeding it | a fresh marker would swallow new photos still queued for this group | `F:grouped_wallpaper_engine_test#a same-group restart keeps the seeded marker` |
| ORD-3 | The playing group changes | The plan now names another group | WHEN a different group starts playing, THE SYSTEM SHALL seed a fresh marker from that group | "new" is relative to when the group started playing | `F:grouped_wallpaper_engine_test#switching group seeds a fresh marker from the new group` |
| ORD-4 | A split lock surface starts | The decoy has no frame yet | WHEN the decoy starts picking, THE SYSTEM SHALL seed its marker from the lock range and persist it on the frame | the decoy is its own source and must not walk the whole range in id order | `F:grouped_wallpaper_engine_test#the decoy seeds its new-photo marker from the lock range` |
| ORD-5 | The lock range changes | The split surface points at another range | WHEN the lock range changes, THE SYSTEM SHALL re-seed the decoy's marker from the new range | the previous range's high-water says nothing about the new source | `F:grouped_wallpaper_engine_test#the decoy re-seeds its marker when its range changes` |
| ORD-6 | An old state carries an unseeded home marker | The state predates seeding and holds a photo id | WHEN the next new photo is picked, THE SYSTEM SHALL re-seed the home marker from the group before picking and persist it as seeded | a last-shown id makes "new then random" play the whole library in order | `F:grouped_wallpaper_engine_test#a marker that was never seeded is re-seeded before the next new photo` |
| ORD-7 | The ordering changes while a group plays | The plan names another ordering; `updatedAt` did not move | WHEN the ordering changes, THE SYSTEM SHALL re-seed both surfaces' markers and SHALL keep the photo on screen | ordering edits only change future picks, so no frame is re-baked, but the old marker belongs to the previous strategy | `F:grouped_wallpaper_engine_test#changing the ordering re-seeds the marker without re-baking the photo` |
| ORD-8 | An old decoy carries an unseeded marker | The split frame predates seeding | WHEN the decoy advances, THE SYSTEM SHALL re-seed its marker from the lock range and persist it as seeded on the frame | the decoy is its own source and must not walk its range in id order | `F:grouped_wallpaper_engine_test#the decoy re-seeds a marker left by a build that did not seed it` |
| ORD-9 | The seeded flag crosses a restart | A state with a seeded marker is written and read back | WHEN the state is parsed, THE SYSTEM SHALL read the seeded flag and SHALL read an older file without it as unseeded | the engine must distinguish a seeded high-water from a stale photo id after an app restart | `F:grouped_wallpaper_state_test#a marker seeded for the current group survives the state round-trip`; `F:grouped_wallpaper_state_test#a state written before seeding reads as unseeded` |
| ORD-10 | A random order visits every photo once | A group is larger than the old 32-photo recent window | WHEN a random ordering picks a photo, THE SYSTEM SHALL walk a permutation of the whole group and SHALL NOT repeat until every offset has been used | the old implementation only excluded 32 recent photos, so an 8000-photo group repeated long before it was exhausted | `F:grouped_wallpaper_entry_source_test#a seeded random ordering walks every photo once before repeating`; `F:grouped_wallpaper_engine_test#a random cycle plays every photo before repeating` |
| ORD-11 | The random cycle survives a restart | A state is written and read with its seed and cursor | WHEN the state is parsed, THE SYSTEM SHALL restore the same cycle, and a different pool or ordering SHALL start a new one | a re-seeded cycle on every app start would repeat photos the user already saw | `F:grouped_wallpaper_state_test#round-trips every field`; `F:grouped_wallpaper_engine_test#a changed pool starts a new random cycle` |

## Setting a photo

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SETW-1 | A photo is forced as the wallpaper | The user picks a photo from the viewer or the usage history | WHEN a photo is set as the current wallpaper, THE SYSTEM SHALL make it the newest usage record, keep the old frame as `previous` and pre-bake the next photo, exactly like a forward step that picked it | "set as wallpaper" must not be a separate display path that skips the ordering's bookkeeping | `F:grouped_wallpaper_engine_test#showEntry records the given photo as a new forward step`; `F:grouped_wallpaper_engine_test#showEntry refuses a photo outside the group` |
| SETW-2 | The photo is outside the group | An image from another album is picked | WHEN the photo is not in the playing group's media set, THE SYSTEM SHALL add it as a one-entry source marked for the chosen surface before showing it, and SHALL be idempotent per entry and surface | the engine can only show a photo its range contains; a duplicate source would widen the group twice | `F:wallpaper_group_controller_test#ensureEntrySource adds one entry once per surface` |

## Navigation

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| NAV-1 | A gesture or notification opens the view | The view is the entry page of a cold-start intent | WHEN a gesture or notification opens the view, THE SYSTEM SHALL make it the app's root route and SHALL leave to the desktop on back, honouring the double-back setting | a gesture comes from the desktop; returning there is where the user came from | `M` |
| NAV-2 | The view asks for the group page | The group page is or is not below the view | WHEN the view is the root of its flow, 「Open wallpaper groups」 SHALL push the group page over it; WHEN the group page is already below, it SHALL pop back to it | a gesture-opened view has no page below it, while the group page's menu opens the view from itself | `F:grouped_wallpaper_view_actions_test#a gesture- or notification-opened view pushes the group page`; `F:grouped_wallpaper_view_actions_test#a view opened from the group page goes back` |
| NAV-3 | The drawer asks for the group page | The drawer entry and the range's menu are two ways to the same destination | WHEN the wallpaper groups are opened from the drawer, THE SYSTEM SHALL open the destination the visible range's 「Open wallpaper groups」action opens: the page itself with a separate entry, and the single shared entry on the wallpaper page in the shared mode | two ways to one page must not disagree about the shared navigation mode | `F:grouped_wallpaper_nav_test#the shared entry on screen only flips its sub-page`; `F:grouped_wallpaper_nav_test#a shared entry the user is not on is opened on the wallpaper page`; `F:grouped_wallpaper_nav_test#a separate entry opens the wallpaper page itself`; `M` |
| NAV-4 | A forward step while rewound | `rewindCursor > 0` and the user taps next, the interval fires or the renderer promotes `next` | WHEN a surface advances, THE SYSTEM SHALL pick a new photo per the ordering and SHALL NOT move the cursor to the newer usage record | a next that replayed recent photos made "random" look broken; history belongs to the usage-history page | `F:grouped_wallpaper_engine_test#next while rewound creates a new photo instead of replaying history`; `F:grouped_wallpaper_engine_test#a native forward promotion records a new photo` |
| NAV-5 | A lowered history limit | The user reduces the limit after walking forward | WHEN the history limit is lowered, THE SYSTEM SHALL clear a baked previous neighbour that falls outside the new window | otherwise "previous" walks to a record the new limit just dropped | `F:grouped_wallpaper_engine_test#lowering the history limit clears the baked previous step` |

## Destinations

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| DEST-1 | The photo is opened in the viewer | The menu names the viewer, not the album it used to name | WHEN 「Open in viewer」 is chosen, THE SYSTEM SHALL open the app's viewer on the photo on screen | the old label said album while the action already opened the viewer | `M` |
| DEST-2 | The photo's album is opened | The group's conditions are path filters | WHEN 「Open in album」 is chosen, THE SYSTEM SHALL open the stored album that contains the photo, SHALL NOT use a path condition, and SHALL reveal the photo in it | a path condition covers a folder tree, while the album is the one shelf the photo is filed under | `F:grouped_wallpaper_view_actions_test#the album target is the photo's stored album and locates it`; `F:grouped_wallpaper_view_actions_test#the album target needs a directory` |
| DEST-3 | The whole group is opened | The view shows one photo of the group | WHEN 「View whole group」 is chosen, THE SYSTEM SHALL open the group's media set and SHALL reveal the photo on screen in it | the user came from that photo, not from the top of the list | `F:grouped_wallpaper_view_actions_test#the whole group target is the group media set and locates the photo` |
| DEST-4 | The title destination is stored | The view preference is global to the page | WHEN the title destination is missing or unreadable, THE SYSTEM SHALL use the viewer; WHEN a valid destination is stored, THE SYSTEM SHALL read it back unchanged | feature request, 2026-11-25: upgrades must keep the historical viewer behaviour, and a corrupt preference must not block the photo | `F:grouped_wallpaper_artwork_open_target_test#the artwork title opens in the viewer by default`; `F:grouped_wallpaper_artwork_open_target_test#an unknown artwork title target falls back to the viewer`; `F:wallpaper_group_store_test#the artwork title target defaults to the viewer and round-trips`; `F:wallpaper_group_store_test#an unreadable artwork title target falls back to the viewer` |
| DEST-5 | The title or info line is tapped | The user saved viewer, album or whole group | WHEN the bottom title or info line is tapped, THE SYSTEM SHALL open the saved destination and SHALL keep long-press as the system open-with action | feature request, 2026-11-25: the filename is the main way back to the library, and its destination is a per-user preference | `M` |

## View settings

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SET-1 | The view's More menu is opened | Low-frequency settings used to be separate entries | WHEN the More menu is opened, THE SYSTEM SHALL show one 「Grouped wallpaper settings」 entry and SHALL keep viewer, album, whole-group, share, history, surface, lock and disable actions directly reachable | feature request, 2026-11-25: settings are used less often than the photo and wallpaper controls | `M` |
| SET-2 | The consolidated settings page is opened | The existing editors can be composed | WHEN the settings page is opened, THE SYSTEM SHALL offer the title destination, auto-advance, effects, notification, gestures and view-page buttons | one page must preserve every setting removed from the More menu | `F:grouped_wallpaper_settings_page_test#the settings page groups the low-frequency view settings` |
| SET-3 | The settings page has no playing group | Group 0 or an unresolved group is on screen | WHEN no wallpaper group is playing, THE SYSTEM SHALL disable auto-advance and effects while keeping the global view settings available | feature request, 2026-11-25: group settings need a group to edit, but notification, gestures and the title destination do not | `F:grouped_wallpaper_settings_page_test#group settings are disabled without a playing group`; `F:grouped_wallpaper_settings_page_test#group settings are disabled for an unresolved group` |
| SET-4 | The notification surfaces are changed | The settings page writes the same AppMeta key as the old switch | WHEN the notification surfaces are changed, THE SYSTEM SHALL persist them and apply them to the running wallpaper without waiting for another bake | feature request, 2026-11-25: moving the choice must not make it deferred or stale | `F:grouped_wallpaper_settings_page_test#the notification surfaces are chosen with a multi-select` |
| SET-5 | Auto-advance changes while settings are open | The controller replaces the immutable group | WHEN the viewed group's auto-advance changes, THE SYSTEM SHALL update the settings summary without reopening the page | a cached aggregate made the row describe the old interval | `F:grouped_wallpaper_settings_page_test#the auto-advance summary follows controller changes` |
| PAD-1 | Share copy action | The pad has a copy-for-sharing action | WHEN the pad's Share copy action runs, THE SYSTEM SHALL use the preset bound to `groupedWallpaper`, which defaults to its own seeded row ("Wallpaper copy") | the grouped wallpaper button owns its own binding | `F:grouped_wallpaper_pad_config_test#the historical staircase is kept, with share copy and history in their gaps`; `F:batch_preset_service_test#each entry point keeps its own bound preset` |
| PAD-2 | Legacy pad migration | An untouched default gains the new cell | WHEN a stored pad still matches a historical default, THE SYSTEM SHALL add Share copy at row 2, column 3 and History at row 3, column 2 while keeping its switches; a customized pad SHALL NOT be rewritten | existing installs should see the new actions without losing their layout | `F:grouped_wallpaper_pad_config_test#an untouched legacy pad gains share copy and history`; `F:grouped_wallpaper_pad_config_test#the share-copy default gains history without losing its switches` |
| PAD-3 | Usage history is directly reachable | The history used to require the More menu | WHEN the default pad is built, THE SYSTEM SHALL put the history action at row 3, column 2, directly after delete | the user reaches history while looking at the wallpaper, not through a menu | `F:grouped_wallpaper_pad_config_test#the historical staircase is kept, with share copy and history in their gaps` |

## Group switcher

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SWITCHUI-1 | A group card says what the wallpaper is doing | The lamp meant "enabled" on every enabled group, and the play icon meant "playing" on one | WHEN the wallpaper plays a group, THE SYSTEM SHALL mark that group with the lamp and every other enabled group with pause; WHEN it is off, THE SYSTEM SHALL mark the group that was current with pause and every other enabled group with stop; a disabled group SHALL be dimmed and carry no state mark; group 0 SHALL carry the stop mark while nothing plays | feature request, 2026-11-29: the loudest mark said "enabled", not "playing", so the page could not be read at a glance | `F:wallpaper_group_tile_test#the lamp marks the playing group`; `F:wallpaper_group_tile_test#an enabled group that is not playing shows pause`; `F:wallpaper_group_tile_test#a stopped group shows the stop mark`; `F:wallpaper_group_tile_test#a disabled group carries no state mark and is dimmed`; `F:wallpaper_group_tile_test#group 0 shows the stop mark while nothing plays` |

## Notification bar

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| BAR-1 | The bar follows the chosen surfaces | One notification cannot be shown on one surface and hidden on the other | WHEN the surfaces are chosen, THE SYSTEM SHALL post the bar only on the selected ones; none SHALL mean no bar and no foreground service, one SHALL keep the service only while that surface is showing | the foreground state is the only way to make a notification surface-specific | `F:wallpaper_group_store_test#the notification surfaces default to both and migrate the old switch`; `F:grouped_wallpaper_state_test#the notification surfaces travel with the state`; `-:native GroupedNotificationPolicyTest` |
| BAR-2 | A group switch is confirmed first | The old bar applied every intermediate group with a bake | WHEN a group switch is tapped, THE SYSTEM SHALL select the adjacent group without switching; confirm SHALL apply the selected id once, cancel or the deadline SHALL leave the playing group | walking from 1 to 5 must not apply 2, 3 and 4 on the way | `F:grouped_wallpaper_plan_test#a confirmed target jumps over the groups in between`; `F:grouped_wallpaper_engine_test#a confirmed group command applies the selected target once`; `-:native GroupedGroupSelectionTest` |
| BAR-3 | The lock button names the group it locks | The bar used to report every group as locked | WHEN the lock is on and the group on screen is the locked one, THE SYSTEM SHALL offer unlocking; WHEN it was set on another group, the group buttons SHALL stay frozen and the lock button SHALL offer to lock the group on screen | a lock set elsewhere must not pretend the current group carries it | `F:grouped_wallpaper_engine_test#a confirmed group command is refused while the switch lock is on`; `M` |
| BAR-4 | The bar carries standard text | A custom RemoteViews-only bar has null title and text | WHEN the bar is built, THE SYSTEM SHALL set the standard title and text to the same group and photo description, keeping the notification public and ongoing | a platform filter that reads those fields otherwise folds the bar off the lock screen | `-:native render, no host fixture`; `M` |
| BAR-5 | The buttons match what the app accepts | A stale bar can outlive a lock or a queue change | WHEN there is one group or the target already shows, THE SYSTEM SHALL send no group command; the previous button SHALL follow the same regress flag the command uses | an enabled button that re-bakes the same group is a lie | `M` |

## Notification share and portability

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| SHARE-1 | Copy route is an overlay | The bar cannot start the Dart share flow | WHEN the notification's copy button opens a page, THE SYSTEM SHALL register it as an allowed overlay route | the share pipeline lives in Dart; a cold-start page needs the home page below it | `F:grouped_wallpaper_share_route_test#the notification copy route is an allowed overlay route` |
| SHARE-2 | Native button wiring | The button has no host fixture | WHEN the notification renders the copy button, THE SYSTEM SHALL enable it and point it at the share route | the historical placeholder stayed disabled after the feature shipped | `M` |
| HIST-1 | Group union | The assist can select several groups | WHEN several groups are selected, THE SYSTEM SHALL return the union of their recorded entries | group selection is OR, not AND | `F:grouped_wallpaper_history_store_test#the condition snapshot unions the selected groups` |
| HIST-2 | Surface union | The assist can select home, lock or both | WHEN several surfaces are selected, THE SYSTEM SHALL return the union of their records | "both" means either surface, not both at once | `F:grouped_wallpaper_history_store_test#the condition snapshot unions the selected surfaces` |
| HIST-3 | A history row is set as the wallpaper | The row is shown on the wallpaper history page | WHEN 「Set as current wallpaper」 is chosen, THE SYSTEM SHALL show that record through the forward-step path and SHALL move the record to the front of the usage history | the record the user picked is the newest use, not a rewind | `M` |
| HIST-4 | A history row offers the photo actions | A row is long-pressed or its More menu is opened | WHEN the row's menu is opened, THE SYSTEM SHALL offer set-as-current-wallpaper, open in viewer, share and share copy; the surface choice SHALL appear only when the playing group has a separate lock range | the page is a browsing surface, so the same photo actions must be reachable without opening the viewer | `M` |
| XFER-1 | Export content | A backup must describe every group | WHEN the groups are exported, THE SYSTEM SHALL include each group, its pool and its settings | a group without its conditions restores a different wallpaper | `F:grouped_wallpaper_transfer_test#export carries each group with its range and settings` |
| XFER-2 | Device-local state | Some facts belong to this device | WHEN the file is written, THE SYSTEM SHALL omit active/warning/pad-position state | restoring a backup must not claim this device had that wallpaper | `F:grouped_wallpaper_transfer_test#export omits device-local state` |
| XFER-3 | Append with fresh ids | Import never overwrites the device | WHEN a file is imported, THE SYSTEM SHALL append the group with a fresh id and its conditions | a repeated file must create copies | `F:grouped_wallpaper_transfer_test#import appends a fresh group and keeps the range content` |
| XFER-4 | Portable settings | The global switches are part of the design | WHEN the file is imported, THE SYSTEM SHALL restore the portable settings | a backup that loses the notification or transition is incomplete | `F:grouped_wallpaper_transfer_test#import restores the portable settings` |
| XFER-5 | Repeated import | Append is the policy | WHEN the same file is imported twice, THE SYSTEM SHALL create another copy | deleting is explicit | `F:grouped_wallpaper_transfer_test#a second import appends another copy` |
| XFER-6 | Unknown schema | Partial data is worse than none | WHEN the file schema is unknown, THE SYSTEM SHALL refuse the import | a future format must fail loudly | `F:grouped_wallpaper_transfer_test#an unsupported schema is refused` |
| PAD-3 | Grouped preset binding | The settings row opens the pool editor | WHEN the grouped wallpaper settings page opens, THE SYSTEM SHALL open the bound preset in the whole-pool editor directly, SHALL offer its silence switch, and SHALL bind the edited row on save under the `groupedWallpaper` policy (default `always`) | the binding is global to the grouped wallpaper, not per group, and its row has no separate picker | `F:grouped_wallpaper_settings_page_test#the settings page groups the low-frequency view settings`; `F:grouped_wallpaper_settings_page_test#the preset tile opens the pool editor directly`; `F:batch_preset_service_test#each entry point keeps its own bound preset` |

## The group's source union

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| POOL-1 | A base tap | The base section is a union, one tile per source | WHEN a source base tile is tapped, THE SYSTEM SHALL toggle only that source's mark on the lamped surface; no sentinel clears the whole surface | treating the base as one unit made several sources impossible to keep on together | `F:wallpaper_group_range_controller_test#each source is marked independently on a surface`; `F:wallpaper_base_tap_test#a source tile toggles only its own mark`; `F:wallpaper_base_tap_test#the unrestricted sentinel asks for nothing in a wallpaper pool` |
| POOL-2 | No implicit all-images | A group with no source used to mean every image | WHEN a group's base has no source, THE SYSTEM SHALL show one internal empty-filter placeholder with a zero count and SHALL NOT default to all images | a privacy feature must fail closed; an implicit everything source made an empty group show the whole library | `F:wallpaper_group_sections_test#an empty group keeps one internal empty base placeholder`; `F:wallpaper_media_set_test#an unrestricted base keeps no image instead of defaulting to everything` |
| POOL-3 | A user pins all-images | The image filter is a real filter a user can pin | WHEN a whole-library image filter is pinned to a wallpaper group, THE SYSTEM SHALL store it as a base source and SHALL NOT file it as a restriction | the generic split would make it an AND no-op; only the base union gives it the meaning 「all images」 | `F:visible_range_apply_test#a whole-image filter pinned to a group becomes a base source, not a restriction`; `F:wallpaper_group_sections_test#a pinned whole-image filter appears as a base source` |
| POOL-4 | Base header count | The wallpaper pool and the group editor share one header | WHEN the pool's base header is titled, THE SYSTEM SHALL count the sources marked on the lamped surface over all its sources, and SHALL show no count when the pool has none | the two surfaces that edit the same union must read the same way | `F:wallpaper_group_sections_test#the base header counts the sources marked on the lamped surface`; `F:wallpaper_group_sections_test#an empty base has no count while its placeholder stays` |
| POOL-5 | External group write | A group created by the save sheet could be clobbered by the page draft | WHEN another surface creates a data-only group while the page draft is open, THE SYSTEM SHALL write the group and its pool immediately and SHALL mirror them into the draft, without making the draft dirty | the page's later save rewrites its whole list and its discard reloads the database; both must keep a group the sheet already reported as saved | `F:wallpaper_group_target_source_test#a new group written to a clean page draft does not make it dirty`; `F:wallpaper_group_target_source_test#discarding a page draft keeps a group written by the save sheet` |

## No change

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| NOP-1 | A group resolves to no image | The group's range matches nothing | WHEN the group is empty, THE SYSTEM SHALL record the new group and SHALL keep the picture already on screen | switching to an empty group looked like the feature broke when it was replaced by a placeholder | `F:grouped_wallpaper_engine_test#an empty group records the new group and keeps the frame already on screen` |
| NOP-2 | A sync fails | Reading, querying, baking or writing failed after a picture was baked | WHEN the sync fails, THE SYSTEM SHALL keep the picture already on screen, record the group, and explain the no-op once per episode | a fault must not blank the wallpaper or look like a group switch | `F:grouped_wallpaper_engine_test#a plan read failure keeps the frame already on screen and reports once` |
| NOP-3 | Nothing was ever baked | A first-run failure has no frame to keep | WHEN there is no picture to keep, THE SYSTEM SHALL show its placeholder | there is nothing to preserve on a first run | `F:grouped_wallpaper_engine_test#a bake failure on the first frame clears the photos and shows the placeholder`; `-:native GroupedWallpaperFileStateTest` |


## Regression fixes

| ID | Case | Scenario | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| STA-REG-1 | Cross-process write | The page and the headless worker write the same state root | WHEN two writers run, THE SYSTEM SHALL serialize the read-modify-write with the writer lock | both isolates used to read generation G and write G+1 | `F:grouped_wallpaper_state_store_test#two store instances serialize a read-modify-write` |
| STA-REG-2 | Upgrade under lock | An old state is upgraded while the headless worker attaches | WHEN the state is upgraded, THE SYSTEM SHALL read and write it under the writer lock | the upgrade snapshot used to overwrite a newer bake | `-:engine attach interleaving with the headless worker` |
| CFG-REG-1 | Empty group config | An empty group is renamed or its ordering/gestures change | WHEN the empty group's config differs, THE SYSTEM SHALL rewrite the state even though status and count match | the bar and renderer read that config from the state | `F:grouped_wallpaper_engine_test#an empty group rewrites when its config changes` |
| STEP-REG-1 | Single bump | A deliberate step writes the queue | WHEN one step is persisted, THE SYSTEM SHALL bump the generation once | pre-bumping made one step look like two and defeated runtime adoption | `F:grouped_wallpaper_engine_test#a step bumps the generation once` |
| STEP-REG-2 | Adopted step wins | An interval or next-photo run overlaps a back promotion the renderer already made | WHEN the run adopts the promotion, THE SYSTEM SHALL not also advance from the adopted frame | the adopted frame is the user's newest tap, and its forward spare is the frame the step left | `F:grouped_wallpaper_engine_test#a back promotion wins over a concurrent advance` |
| STA-REG-3 | Failure after write | A bake writes the state, then the renderer reload fails | WHEN a run fails after its state write landed, THE SYSTEM SHALL keep the newer state and SHALL NOT write the pre-run snapshot over it | a second write bumped the generation again and rewound the queue to a slot the run had freed | `F:grouped_wallpaper_engine_test#a reload failure after the write does not rewind the queue` |
| STA-REG-4 | Lock timeout | The writer lock times out while another writer commits | WHEN the section runs fail-open, THE SYSTEM SHALL NOT write a state older than the generation already on disk | a crashed writer must not wedge the wallpaper, but a live one must not be overwritten | `F:grouped_wallpaper_state_store_test#a timed-out section does not overwrite a newer state` |
| CACHE-REG-1 | Cache bound | The history limit is raised | WHEN frames are pruned after a limit change, THE SYSTEM SHALL use the same 6..24 cache bound as every other prune | a limit of 1000 kept hundreds of frames until the next settle | `-:store prune bound, no host assertion on the limit change` |
