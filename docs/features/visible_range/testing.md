# Visible range — testing

## Gates

| Gate | Command | Question |
| --- | --- | --- |
| Analysis | `.flutter/bin/flutter.bat analyze` | does it type-check under the repo lints |
| Host tests | `.flutter/bin/flutter.bat test test/features/visible_range` | do the model, store, gate, lock, page and editor rules hold |
| Rule register | `pwsh -NoProfile -File scripts/check-visible-range-rules.ps1` | does every `F:` token resolve |
| Device checklist | below | does it hold where the wallpaper and the library meet |

## Fixtures

- The model tests are pure: a range is built from filters and resolved in
  memory, so the two orders are compared against the same expression tree.
- The page-layout tests build `buildVisibleRangePageSections` directly: section
  order, the sentinel tile and the group's joined filter need no widget tree.
- Store and controller tests use an in-memory database injected through
  `VisibleRangeController(injectedDatabase: ...)`. A data group is created when a
  test needs a writable container; group 0 is the 「Unrestricted」 sentinel.
  Temporary tests inject a clock (`clock: () => now`) and call `checkExpiry()`
  instead of waiting for a real timer.
- The tile, section-header and save-sheet tests use `testWidgets` and the app's
  own widgets; they need no device. The sheet is pumped with a distinct key per
  open so a reopen builds a fresh state instead of reusing the old one. Pin and
  write-back tests inject an in-memory `VisibleRangeController` so the real
  seeded groups and a remembered rule are visible to the widget tree.
- Database tests need a full native sqlite3 on Windows (see `AGENTS.md`).
- `visible_range_presets.json` is parsed from the real asset, so a malformed
  bundle fails the suite rather than only the device.

## Device checklist

1. Open the range page. Expect four sections in this order: groups, outside
   restrictions, outside supplements, currently visible. Group 0 reads
   「Unrestricted」, is first and has no conditions. Every other group tile is
   dimmed. (`PAGE-1`, `PAGE-6`, `GRP-1`)
2. Open the overflow with nothing selected. Expect 「Edit current group」, greyed
   out while group 0 is current and enabled after switching to a data group.
   Long-press one group: the overflow edits that group. (`GRP-2`, `GRP-7`,
   `GRP-8`)
3. Edit a group, switch one condition off, close and discard. Expect the grid
   unchanged. Repeat and save; expect browsing, the tile count and the result to
   follow. Tap 「Unrestricted」 and expect the group's sources to stay as dimmed
   tiles, not to disappear; switch one back on and expect browsing to follow.
   (`GRP-6`, `GRP-9`)
4. Toggle an outside restriction. Expect every group to be narrowed and the
   outside header count to follow. (`PAGE-3`, `MOD-11`)
5. Save the current media set with 「save to visible range」. Expect the gallery
   section to read 「Normal groups」, the pool 「Outside groups」 and the
   wallpaper section 「Wallpaper groups」; no group starts checked and Save is
   disabled until something is ticked. Tick a group and expect its line to
   appear under 「Expected write locations」 immediately; tick a write-back rule
   in the advanced options and expect its line to appear immediately too, with
   the groups still listed first. Untick everything and expect
   「Nothing will be written.」 and a disabled Save. The two outside targets
   show `AND` / `OR` instead of the same `0`, and group 0 is absent. In the
   advanced options the remember caption names only the injection mode; the
   role is two buttons, with the custom one reopening its menu on every tap and
   never persisting, and append/replace are two named buttons. Clear the
   remember option, save, reopen and expect Automatic.
   (`SAVE-1`, `SAVE-2`, `SAVE-3`, `SAVE-4`, `SAVE-5`, `SAVE-6`, `SAVE-7`, `SAVE-8`, `GRP-2`)
6. Open the wallpaper page and then the group editor in the default separate
   mode. Expect both bar entries on the configured side, the first opened
   adjacent to the range entry, and the editor to open from the range page's
   overflow as well as from its own entry; close it and expect the range page.
   (`NAV-6`, `NAV-7`, `NAV-8`, `NAV-9`)
7. On the wallpaper group page, mark two sources for Home, then switch one off.
   Expect only that source's tile to dim while the other stays on. Tap
   「All images」 and expect both to keep their filters but lose the Home mark.
   (`POOL-1`)
8. Open a wallpaper group from the range page. Expect browsing to join the group
   range; suspend the gallery range, leave the page, and expect the gallery range
   back. (`GAT-5`, `GAT-7`, `GAT-8`)
9. Lock the gallery range with the read-only preset. Expect delete, move and edit
   to be withheld while sharing still works; the editor refuses to open.
   (`LCK-2`, `GRP-1`)
10. Delete a built-in rule, then bump `defaultsVersion` and restart. Expect the
    rule back, switched off, with user rules intact. (`CTL-14`, `CTL-17`)
11. Save a preset that names a standard directory. Expect it to resolve on the
    device rather than show a stand-in path. (`DEF-3`)
12. Select a few photos, open 「Show only these temporarily」, choose a short
    clock and keep the lock on. Expect only those photos in every browsing
    surface, a temporary banner naming the end time, the outside pool still
    applied, and group switching refused until the PIN unlocks it. Let it run
    out; expect the previous group, the outside pool and browsing restored.
    Repeat with 「Keep as a collection」 and expect the same set to stay without
    a clock. (`TEMP-1`, `TEMP-3`, `TEMP-5`, `TEMP-11`, `TEMP-15`)
13. Select a few photos, open 「Add to collection…」 and tick the collection kept
    above. Expect its member count to grow and the new photos in it. Browse that
    collection, select one photo, choose 「Remove from collection」 and expect it
    gone; undo from the snackbar and expect it back. Make the collection empty
    and expect the group to stay. Lock it: expect its picker row disabled and
    the removal action to ask for the PIN. (`SET-6`, `SET-7`, `SET-10`,
    `SET-12`)

## Group management

14. Open More → 「Manage groups」 and expect every data group, enabled and
    disabled, with a switch and a copy action. Disable the current group; expect
    browsing to return to 「Unrestricted」, the page to drop the group, and a
    restart to keep it hidden. Re-enable it and expect it back without becoming
    current. (`CTL-19`, `CTL-20`, `PAGE-7`)
15. Disable group 0 from the management page if the switch is offered; expect it
    to stay enabled. (`CTL-21`)
16. Copy a group; expect the name to default to “<name> copy”, the copy to appear
    right after its source, the same conditions and enabled state, and the same
    browsing group unchanged. (`CTL-22`)
17. On a fresh install expect the Camera album group to list two base sources
    (`Camera` and `100ANDRO`) when both folders exist, the Screenshots group to
    list the DCIM and Pictures folders when both exist, and the Pictures album
    group to show its real count even when it is zero. (`DEF-8`, `DEF-9`,
    `DEF-10`, `DEF-11`)
18. Expect the add-group tile at the end of the group list to draw a plus, never a
    photo or a count; tapping it opens the name dialog. (`UI-10`)

## Range shortcuts

19. From a group's overflow, create a shortcut with a name, a cover, the lock
    behavior, the read-only preset and the keep policy. Expect the launcher pin
    dialog; after pinning, open it and expect that group current and locked.
    Open the app from its normal icon and expect the same locked range. (`SC-22`,
    `SC-23`)
20. Edit the shortcut from the same overflow. Expect the label and policy
    pre-filled; change the preset to manageable without choosing a new cover and
    update. Expect the icon unchanged, and the next launch to re-apply the new
    preset. (`SC-1`, `SC-12`, `SC-24`)
21. While the range is locked, create a shortcut for another group with the
    toggle behavior and the switch policy. Expect the visible-range PIN once on
    save; cancel and expect nothing pinned, then confirm. Launch it and expect
    the target range unlocked without a second PIN prompt; launch again and
    expect it locked. (`SC-5`, `SC-13`, `SC-17`, `SC-25`)
22. Lock group A, then launch a keep shortcut for group B, then an accept
    shortcut for B. Expect both to stay on group A with its lock. (`SC-15`,
    `SC-18`)
23. Delete group A and launch its still-pinned shortcut. Expect the app to open
    normally on the current range; remove the stale icon by long-pressing it on
    the launcher. (`SC-19`)
24. On an Android version or launcher without pinned-shortcut support, expect
    the action to report that the platform cannot pin, without changing the
    range. (`SC-26`)

## Import and export

25. Export the ranges, delete a group, then import the file. Expect the deleted
    group to come back as a copy, the current group to stay where it was, and a
    second import to add another copy. Import a file with an unsupported schema
    and expect a failure message, not a partial set. (`XFER-1`…`XFER-7`)

## Privacy

Describe photos and albums by kind. Never paste a real preset path or album name
into a test or a note.
