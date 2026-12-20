# Grouped wallpaper — testing

A behaviour change is not finished until the gates agree. They answer different
questions and none replaces another.

| Gate | Question | Cost |
| --- | --- | --- |
| `analyze` | does the code type-check under the repo's lints | seconds |
| `test` | does every named Dart rule still hold | minutes |
| Kotlin unit tests | do the native decisions still hold | minutes |
| Rule register check | does every `F:` token still resolve | seconds |
| Device checklist | does it work where the wallpaper really is | one run |
| Privacy gate | does the change leak a local path | seconds |

## 1. Analysis

```sh
./flutterw analyze
```

On Windows the wrapper is `./flutterw` from a bash-like shell; the pinned SDK can
also be called directly as `.flutter/bin/flutter.bat analyze`.

## 2. Host tests

```sh
./flutterw test test/features/grouped_wallpaper
```

Which file holds which rule family:

| File | Rule families |
| --- | --- |
| `test/features/grouped_wallpaper/grouped_wallpaper_engine_test.dart` | `DISP-1` … `DISP-7`, `PROM-1`, `SIZE-1`, `SIZE-2`, `ORD-10`, `NAV-4`, `SETW-1` |
| `test/features/grouped_wallpaper/grouped_wallpaper_entry_source_test.dart` | `ORD-10` (the permutation itself) |
| `test/features/grouped_wallpaper/grouped_wallpaper_state_test.dart` | `ORD-9`, `ORD-11` (the seed and cursor round-trip) |
| `test/features/grouped_wallpaper/grouped_wallpaper_restore_notice_test.dart` | `RSTR-1`, `RSTR-2` |
| `test/features/grouped_wallpaper/wallpaper_engine_link_test.dart` | `RSTR-4` (a bound but dead service is not playing) |
| `test/features/grouped_wallpaper/wallpaper_capability_test.dart` or `model/wallpaper_capability_test.dart` | supporting cases for `SIZE-2` |
| `test/features/grouped_wallpaper/grouped_wallpaper_engine_test.dart` (`displayed slot` group) | the display rules |
| `test/features/grouped_wallpaper/grouped_wallpaper_state_test.dart` | the pure display selection, if it is moved there |
| `test/features/grouped_wallpaper/grouped_wallpaper_view_actions_test.dart` | `NAV-2` (push versus pop), `DEST-2`, `DEST-3` |
| `test/features/grouped_wallpaper/model/grouped_wallpaper_artwork_open_target_test.dart` | `DEST-4` (default and parsing) |
| `test/features/grouped_wallpaper/wallpaper_group_store_test.dart` | `DEST-4` (preference persistence) |
| `test/features/grouped_wallpaper/grouped_wallpaper_settings_page_test.dart` | `SET-2`, `SET-3`, `SET-5`, `SET-10` |
| `test/features/grouped_wallpaper/wallpaper_group_page_settings_page_test.dart` | `SET-6`, `SET-7` |
| `test/features/grouped_wallpaper/wallpaper_menu_row_test.dart` | `SET-9` |
| `test/features/grouped_wallpaper/grouped_wallpaper_nav_test.dart` | `NAV-3` (the drawer entry's shared/separate destination) |
| `test/features/grouped_wallpaper/model/grouped_wallpaper_pad_config_test.dart` | `PAD-2` (history at row 3, column 2 and its read migration), `PAD-5` (the picker pair resolves in every shape) |
| `test/features/grouped_wallpaper/wallpaper_group_controller_test.dart` | `SETW-2` (one-entry source, idempotent per surface) |
| `test/features/grouped_wallpaper/grouped_wallpaper_history_filter_test.dart` | `HIST-5`, `HIST-7`, `HIST-8`, `HIST-9` |
| `test/features/grouped_wallpaper/grouped_wallpaper_history_content_sheet_test.dart` | `HIST-6` |
| `test/features/grouped_wallpaper/grouped_wallpaper_history_store_test.dart` | `HIST-1`, `HIST-2`, `HIST-6`, `HIST-8`, `HIST-13` |
| `test/features/grouped_wallpaper/grouped_wallpaper_history_selection_test.dart` | `HIST-11`, `HIST-12` |
| `test/features/selection_xor/selection_xor_test.dart` | `HIST-10` (the shared range rule) |
| `test/features/grouped_wallpaper/grouped_wallpaper_state_test.dart` | `HIST-15` … `HIST-17` (the walk prune) |
| `test/features/grouped_wallpaper/grouped_wallpaper_engine_test.dart` | `HIST-15` … `HIST-17` (the engine prune and its no-op) |

Database tests need a full native sqlite3 on a Windows host; see `AGENTS.md`
(`AVES_SQLITE3_DLL`). The Microsoft `winsqlite3.dll` is not a substitute.

## 3. Kotlin unit tests

```sh
cd android
./gradlew :app:testCustomDebugUnitTest "-Ptarget=lib/main_custom.dart"
```

The native decision tables that the Dart side cannot reach live here:

| Class | Rules |
| --- | --- |
| `GroupedDisplayTest` | `RET-1`, `RET-3` |
| `GroupedTextureRetentionTest` | `RET-2` |
| `GroupedAdvanceRequestQueueTest` | `PROM-2` |
| `GroupedTapGateTest` | `PROM-3` |
| `GroupedWallpaperFileStateTest` | the state file contract |

JDK 21 is required. The `-Ptarget` property matters: without it Gradle looks for
`lib/main.dart`, which this app does not have.

## 4. Rule register check

```sh
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check-grouped-wallpaper-rules.ps1
```

It parses `rules.md`, resolves every `F:` token against `test/**` (a `test('name'`
or `testWidgets('name'` declaration both count), and checks that every
`decisions/` link exists. Exit code 1 means a row claims coverage it does not
have, or a link points nowhere. It is not part of `flutter test` because a doc
edit should not need the test runner.

A row with only `-:<reason>`, `-:native <class>` or `M` is allowed; it is
unfalsified, and the reason says why. Prefer adding the fixture to widening the
reason.

**Order matters.** A new rule may be written with its `F:` token before the test
exists; the checker is red until the test is written in the same change. That is
the TDD order, not a broken gate.

## 5. Device checklist

No host fixture can prove these; `rules.md` marks them `M` or `native`.

- **R7 / `SWITCH-1`** — leave any app to the home screen and watch the
  transition. Record whether the previous Muzei wallpaper appears first, and
  whether the log shows `engine.destroy` / `engine.create` around each return.
- **R7b / `SWITCH-1`** — after a package replace (`PACKAGE_UPDATE_FINISHED` in
  `dumpsys wallpaper`), swipe home: the launcher's cached frame comes back.
  Set the current group as wallpaper once (`SET_LIVE`), change the photo, and
  swipe home again; it must show the live photo.
- **R5** — update the app, or force-stop it, then confirm the in-app restore
  strip and the one-tap notification (on an OEM that resets the wallpaper).
- **R12 / `RSTR-3`** — with the grouped wallpaper set, reboot and do not unlock
  for a minute. `adb logcat -b crash` must show no fatal for
  `GroupedLiveWallpaperService` (the engine callbacks are the second boot
  path, not only `onCreate`); after unlocking, the wallpaper must show the
  last photo (not black, not the placeholder), and `dumpsys wallpaper` must show
  `mService` and `mEngine` non-null for our component.
- **R12 / `RSTR-4`** — kill the wallpaper service while the component stays
  bound (for example `adb shell am kill <app package>`), reopen Aves: the page
  must report the wallpaper as not playing and the restore strip must offer the
  picker. Setting the current group as wallpaper must open the system picker
  instead of claiming success.
- **R12 / `RSTR-5`** — after a reboot, check `dumpsys wallpaper` before doing
  anything: home may be the OEM's live wallpaper while lock still names ours
  with `mService=null`. Opening Aves must still show the restore strip (the
  system live wallpaper is not the user's choice), and applying must open the
  picker. Repeat with a user-installed live wallpaper on one surface: no strip.
  When the service is alive but bound to one surface, the strip must say the
  wallpaper is only on the lock screen, and the group page's menu must offer
  「Re-enable grouped wallpaper」 without going through the OEM settings.
- **`RSTR-6`** — before unlocking after a reboot, the lock screen must show the
  photo it showed last, not the placeholder: `adb exec-out screencap -p` captures
  it, and `adb logcat -s AvesGroupedWallpaper` must show `reload.boot hasFrame=true`
  then `boot.uploaded`. After the unlock the log must show a `reload.loaded`
  with the real generation.
- **`RSTR-7`** — when `dumpsys wallpaper` reports `mWhich=3 mSystemWasBoth=true`
  (the lock follows home), apply from the strip: `restore.probe` must log
  `lock=null ... reason=none` and the strip must disappear. Open Aves again (and
  restart it): it must stay gone while the binding is healthy, and the group
  page's 「Re-enable grouped wallpaper」 entry must remain.
- **R3** — tap the wallpaper quickly twice while the next slot is still baking;
  both steps must land.
- **R2** — return to the home screen after the wallpaper was hidden; it must show
  the photo, never the grey placeholder.
- **`NAV-1` / `NAV-2`** — double-tap the wallpaper to open the view, then press
  back: it must land on the launcher's home screen (with the configured warning
  when "back twice to exit" is on). From the view, 「Open wallpaper groups」 must
  push the playing group's page; back must return to the view, and the view's
  back must then leave to the desktop. Open the view from the group page's menu:
  back must return to the group page.
- **`NAV-3`** — add the wallpaper-groups entry to the drawer in Settings ›
  Navigation › Drawer › Pages. In a separate navigation mode its tap opens the
  group page, and back returns to the page the user came from. In the shared
  mode it opens the single range entry on the wallpaper page, and tapping it
  again must not stack a second copy.
- **`DEST-1`** — from the view's menu, 「Open in viewer」 must open the app's
  viewer on the photo. 「Open in album」 must open the album that contains it (not
  a path condition) with the photo scrolled into view and marked; 「View whole
  group」 must open the group's media set, also with the photo revealed. Back from
  either collection must return to the photo.
- **`DEST-4` / `DEST-5`** — open **Grouped wallpaper settings** from the view's
  More menu. The title destination must default to the viewer; choose album, then
  whole group, and verify each tap on the bottom title and info line opens that
  destination with the photo revealed where applicable. Leave and reopen the view
  (and switch group or Home/Lock): the choice must persist. Force-stop and reopen
  the view, then tap the title immediately: it must wait for the saved destination
  instead of briefly opening the viewer. Quickly tap the title and then change
  its destination in settings: the stale tap must not push a route over settings.
  Long-press must still open the system chooser.
- **`SET-1` / `SET-2`** — the view's More menu must show one settings entry; the
  group page's must show two (「Grouped wallpaper settings」 and 「Wallpaper group
  page settings」) ahead of its actions. Every settings row ends in a chevron and
  every action row has none. The shared page must still reach auto-advance,
  effects, the group rule shortcut, automatic switching, notification surfaces,
  gestures, view-page buttons, share and transfer, plus the title destination.
- **`SET-10`** — on the shared page, auto-advance and effects must sit under the
  「Current group」 header (named after the group on screen) and every other row
  under 「General settings」; the rule shortcut must be next to automatic
  switching. With group 0 or a deleted group selected, the first header must
  lose its name and its rows must be disabled, not hidden.
- **`SET-6` / `SET-7`** — open **Wallpaper group page settings** from the group
  page. Change the switcher and the active range style: the page behind must use
  them after returning, and they must survive a restart. Turn on **Separate lock**:
  the page must show the lock section and the wall must not be written until
  **Save changes**; the surface selector must only offer **Lock screen** after the
  split. Turn it off again: the editor must return to Home.
- **`SET-8`** — long-press a group card: with one card selected the actions
  must offer rename, duplicate, move up, move down and enable/disable beside
  delete; with several, only delete. The main More menu must not carry them, and
  a clean draft must not show Save/Discard.
- **`SET-3`** — with group 0 selected, and again with a group that no longer
  resolves, auto-advance and effects must be disabled while notification, gestures,
  the title destination and view-page buttons remain usable.
- **`SET-4` / `BAR-1`** — open **Notification surfaces** in the settings page.
  Choose both: the bar is in the unlocked shade and on the lock screen. Choose
  **Lock screen**: the bar appears on the lock screen, and unlocking removes it
  from the shade. Choose **Notification shade**: the bar is in the shade, and the
  lock screen has none. Clear both: no bar anywhere. Each change applies without
  a new bake, and the choice survives reopening the page and a process restart;
  the old on/off value must migrate to both or to none.
- **`BAR-2`** — on a phone with several groups, tap **Next group** twice without
  confirming: the badge and title must show the target group and the wallpaper
  must not move. Tap **Cancel**: the playing group stays. Repeat, then tap
  **Confirm**: the bar shows 「Switching groups」 and exactly one bake applies the
  target, without the intermediate groups. Walk backward from the first group:
  the target wraps to the last one. Leave the picker idle for 30 seconds: it must
  cancel itself.
- **`BAR-3`** — lock a group, then move to another group through an authorized
  automatic switch (or group 0 with the lock set elsewhere). The group buttons
  must stay frozen; the lock button must show an open lock and lock the group on
  screen when tapped. On the locked group itself the button must show a closed
  lock and open the PIN page, including on Android 12+ where a broadcast-started
  activity would be blocked.
- **`BAR-4`** — after choosing **Lock screen** above, lock the phone. The bar must
  be visible on the lock screen on MIUI/HyperOS (the standard title/text and
  `CATEGORY_SERVICE` keep it out of the "unimportant" fold); `dumpsys
  notification` must show non-null `android.title`/`android.text`.
- **`BAR-5`** — with one enabled group, tap previous/next group: no command may
  run and the same group must not be re-baked. Run the rewind stack until
  "previous" greys out, then let a new bake refill it: the button must re-enable
  without waiting for an unrelated bar change.
- **`NAV-4`** — step **Previous** a few times, then press **Next** (pad,
  notification or interval). It must show a photo not in the recent history, not
  the record the previous step left. The usage history page must still list the
  photos from the back steps.
- **`SETW-1` / `SETW-2`** — from the viewer's ⋮ menu choose **Set as group
  wallpaper** on a photo outside the playing group. The wallpaper must change to
  that photo, the usage history must gain it at the top, and the group's source
  list must gain a short **Show temporarily** entry. Repeat with the same photo:
  the source list must not gain a second entry.
- **`HIST-5` – `HIST-9`** — open the usage history from the view's pad (row 3,
  column 2). It must start on the current group with both Home and Lock selected.
  Open **Show content**: **All groups** must be the first row with the total
  count under the selected screens, not a real group at the bottom. Switch
  between **Single** and **Multiple** group selection: Single replaces the
  previous group, Multiple keeps several; unchecking every group must disable
  **Apply** and show the hint. Toggle Home and Lock: the last selected screen
  cannot be cleared, counts reload, and with both screens selected each row
  shows a Home or Lock badge. Apply, then reopen the page from another entry:
  the selection resets to that entry's current group and both screens. Lock a
  group and reopen history: only the locked group is selectable while the
  screen chips still work.
- **`HIST-3` / `HIST-4`** — open the usage history from the view's pad (row 3,
  column 2). Open a row's ⋮ menu: **Set as current wallpaper**, Open in viewer,
  Share and Share copy must be there. Choose **Set as current wallpaper**; with a
  split group it must ask home or lock before changing anything, and without a
  split it must change the home wallpaper directly. The row must move to the top
  of the list after the change.
- **`HIST-10` – `HIST-14`** — long-press a history row: it must enter selection
  with a checkbox on every row and a count in the bar. Long-press a far row: the
  rows between the anchor and it must flip in one range, and ranging back must
  undo it. Scroll, open a menu and come back: the selection must follow the rows.
  Select two records of the same photo (home and lock): batch/share must run
  once for that photo, while the title still counts two records. Run batch
  process, share, share copy, move and copy: each must go through the existing
  flow, and the destination picker must appear for move/copy. Choose **Show in
  collection**: a temporary visible-range group with exactly the selected photos
  must be created. Choose **Copy record info**: the clipboard must hold one line
  per record. Delete records: the confirmation must say the photos are kept, the
  rows must disappear, and the photos must still be in the library. With one
  record selected, open in viewer and set as wallpaper must be offered; with
  several they must be greyed. Uncheck every row: the page must leave selection
  instead of acting on all rows. Press back in selection: it must leave
  selection, not the page.
- **`HIST-15` – `HIST-17`** — with several photos walked, delete one record of
  the playing group and press the bar's previous button repeatedly: the deleted
  photo must not come back, while records of other groups that were not deleted
  must stay. Delete a record from another group's scope: the playing group's
  previous walk must not change. Clear the whole history: both previous (home)
  and previous lock photo must stop at the photo on screen.
- **`PAD-4` / `PAD-6`** — open the view page and tap the +1 group button on the
  pad: the panel must name the target, the wallpaper must not move, and the pad
  must keep only the group steps and the cross/check. Tap +1 twice more and the
  cross: nothing may bake. Repeat and tap the check: the panel must show
  「Switching groups」 and exactly one bake must apply the target, without the
  groups in between. Walk back to the playing group and confirm: nothing bakes.
  Leave the picker idle for 30 seconds: it must cancel itself. In **View page
  buttons › Group switch**, a cell holding a group step must be greyed and
  untappable, and the chosen cross/check cells must be the ones that change.
  The group step symbols must read +/−, with − before +, while the group page's
  move up/down keeps its arrows.
- **`PAD-1` – `PAD-3`** — open the view page: row 2, column 3 must be **Share
  copy**, and row 3, column 2 must be **History**, on a fresh or untouched older
  pad. Tap **Share copy**: the current photo is copied
  to `Pictures/aves_copied_to_share` silently. Open **Grouped wallpaper
  settings**: the preset row opens the whole-pool editor directly on **Wallpaper
  copy**. Switch to another row, save, and confirm the pad runs it; confirm the
  normal Share copy shortcut still runs **Share copy**. Set
  Batch settings › **Grouped wallpaper** save behavior to **Never**: saving no
  longer switches the pad, and **Use this preset** does. Turn the grouped silence
  switch off and confirm the panel appears before the run. Tap Preset and edit
  the bound row: the change is visible on the next run. Tick "Don't show this
  again" and Run: later copies are silent again. A customized pad must keep its
  own layout and offer Share copy in the editor.

## 6. Gates before a commit

```sh
./flutterw analyze
./flutterw test test/features/grouped_wallpaper
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check-grouped-wallpaper-rules.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check-local-paths.ps1
```

The Kotlin unit task and the device checklist run when the change touches the
native renderer or a rule marked `M`.

## Host coverage for the new seams

- `grouped_wallpaper_history_store_test.dart` — the group/surface union used by
  the search assist (`HIST-1`, `HIST-2`) and the exact-row delete (`HIST-13`).
- `grouped_wallpaper_history_selection_test.dart` — key-stable selection across
  a reload, stale-row pruning and photo de-duplication (`HIST-11`, `HIST-12`).
- `grouped_wallpaper_transfer_test.dart` — export content, device-local
  omissions, append-with-fresh-ids, settings restore, repeated import and an
  unknown schema (`XFER-1`…`XFER-6`).
- `grouped_wallpaper_share_route_test.dart` — the copy route is whitelisted and
  an overlay (`SHARE-1`). The native button itself is a device check (`SHARE-2`).

## Device checks for this change

- Copy from the notification bar while the app is closed: the app opens, the
  grouped share preset runs, and closing the result returns to the app rather
  than a blank page (`SHARE-1`, `SHARE-2`).
- Copy while the confirmation switch is on: the grouped confirmation panel
  appears instead of a silent run. Its Preset row opens the bound grouped preset
  in the editor; its checkbox turns the grouped silence switch back on after Run.
- Export the wallpaper groups, delete one group, then import: the deleted group
  returns as a copy, the current wallpaper does not move, and the portable
  switches come back.
