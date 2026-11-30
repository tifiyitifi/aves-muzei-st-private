# Visible range

Visibility groups applied to browsing. A group holds OR-ed **sources**, AND-ed
**restrictions** and OR-ed **supplements**; the gallery owns several mutually
exclusive groups plus one shared outside pool, and each wallpaper group owns one
group whose conditions are marked per surface. A casual lock freezes the whole
scope the current session may change. A group can also be an **explicit media
set** (an entry-id filter) and can carry a **temporary visibility** session that
expires and returns to the group the user came from.

Status: **in progress**. The range model, the page, the lock and the wallpaper
integration are on `avest-dev`; nothing is released yet.

## Scope

In scope:

- several mutually exclusive gallery groups plus one shared outside pool, and one
  group per wallpaper group, isolated by scope + owner;
- a gallery page that lists the enabled groups, the outside restrictions, the
  outside supplements and the current result; group 0 is the 「Unrestricted」
  sentinel and can never be disabled;
- group management: enabling/disabling a group keeps its data but hides it from
  browsing and the save targets, and a group can be copied into a new one;
- a group editor that edits the group's base range, restrictions and supplements
  on a draft, with each condition switched in or out;
- source (OR), restriction (AND) and supplement (OR) conditions inside a group;
- two evaluation orders, inherited from the old scenario chips;
- saving a media set into a group (automatic split, optional forced role) or into
  the outside pool, with an inject-and-enable / inject-only policy;
- staging a new gallery or wallpaper group in the save sheet, created with its
  first pin and left inactive so neither browsing nor the wallpaper switches to it;
- an explicit entry-set filter, used as the source of a collection group;
- a temporary visible group created from selected photos, with an optional
  clock and lock, and with keep/expire/end returning to the previous group;
- editing a permanent collection's membership: add selected photos through a
  picker, remove the browsed collection's selected photos, and keep an empty
  collection as a container;
- applying candidates to the media set (append by default, replace for a rule);
- writing the current filters back over the rules a save sheet targets;
- a lock with three permission presets that freezes a whole scope: the gallery's
  groups and outside pool, or the wallpaper group set;
- Android home-screen shortcuts that open the gallery through one group, with a
  per-shortcut lock behavior and preset, authorized once when configured;
- the wallpaper page's browsing overlay, which joins the gallery group instead of
  replacing it;
- bundled default groups and outside rules, versioned and re-seeded on a bump;
- a portable JSON export/import of the gallery groups, the outside pool and user
  presets, shared by Settings and the page's More menu.

Out of scope:

- a security boundary: the lock is casual protection inside Aves;
- range shortcuts for wallpaper groups, temporary groups or the group 0 sentinel;
- narrowing the live wallpaper through the browsing overlay (it reads the saved
  group range directly);
- a full-screen member editor for a large collection; membership is edited from
  the existing selection and the browsed collection;
- bypassing the outside pool from a temporary group: the lock freezes the user's
  outside rules, but the feature does not edit or ignore them.

## Version facts

| Fact | Value |
| --- | --- |
| Scopes | `gallery`, `wallpaper` |
| Range kinds | `group`, `outside` |
| Filter types | `entry_set` (explicit catalog ids) |
| Collection membership | add/remove rewrites the source entry set in place; only a pure active set is editable |
| Temporary fields | `expiresAt`, `transient`, `returnToGroupId` |
| Orders | `intersectFirst`, `unionFirst` |
| Rule kinds | `source`, `restriction`, `supplement` |
| Injection modes | `auto`, `enable`, `park` |
| Pin write modes | `append`, `replace` |
| Lock presets | `readOnly`, `manageable`, `full` |
| Shortcut behaviors | `lock`, `toggle`, `accept` |
| Shortcut existing-lock policies | `switchToThis`, `keep` |
| Shortcut presets | shortcut-owned; not `lock.preset` |
| Shortcut id | `aves_range_<groupId>` |
| Shortcut channel | `deckers.thibault/aves/range_shortcut` |
| Shortcut platform | Android 8+ with launcher pin support |
| Active styles | `section`, `compactChips`, `tiles` |
| Defaults bundle | `assets/visible_range_presets.json` |
| Defaults version | 5 (`VisibleRangeStore.defaultsVersion`) |
| Standard album tokens | `camera`, `camera_100andro`, `camera_any`, `screenshots_dcim`, `screenshots_pictures`, `pictures`, `dcim` |
| Store keys | `gallery.current`, `lock.preset`, `seeded`, `defaults.version`, `view.activeStyle`, `pin.injection.mode`, `pin.injection.remembered` |
| Migrations | v5 tables, v6 descriptions, v9 base activation flag, v19 visibility groups, v20 gallery reset, v21 temporary fields, v24 group enabled flag |
| Schema version | 24 |
| Entry points | visible-range page, group editor, gallery chip, save sheet, selection app bar, wallpaper group page |
| Rule check | `scripts/check-visible-range-rules.ps1` |

## Reading order

1. `spec.md` — what a range is and what it must do.
2. `rules.md` — the case register; every row names its evidence.
3. `design.md` — how the model, the store, the gate and the lock fit.
4. `decisions/` — why a range is a filter expression, why the wallpaper scope
   joins instead of replacing, and why defaults are re-seeded.
5. `testing.md` — gates, fixtures and the manual checks.

## Code map

| Layer | Path |
| --- | --- |
| Model | `lib/features/visible_range/model/` (explicit set in `entry_set_filter.dart`) |
| Bundled defaults | `lib/features/visible_range/data/default_presets.dart`, `assets/visible_range_presets.json` |
| Store | `lib/features/visible_range/db/` |
| Controller | `lib/features/visible_range/services/visible_range_controller.dart` |
| Portability | `lib/features/visible_range/services/visible_range_transfer.dart`, `view/visible_range_transfer_actions.dart` |
| Editor session / nav | `lib/features/visible_range/services/visible_range_editor_session.dart`, `view/visible_range_group_open.dart` |
| Browsing gate | `lib/features/visible_range/services/visible_range_gate.dart` |
| Locks | `lib/features/visible_range/services/visible_range_locks.dart` |
| Shortcuts | `lib/features/visible_range/model/range_shortcut.dart`, `services/range_shortcut_launch.dart`, `services/range_shortcut_service.dart`, `view/range_shortcut_dialog.dart`, `view/range_shortcut_actions.dart` |
| Native shortcut channel | `android/app/src/main/kotlin/deckers/thibault/aves/features/visible_range/RangeShortcutHandler.kt` |
| Stats | `lib/features/visible_range/services/visible_range_candidate_stats.dart` |
| Page layout | `lib/features/visible_range/view/visible_range_page_sections.dart` |
| Views | `lib/features/visible_range/view/`, `visible_range_group_editor_page.dart`, `visible_range_groups_page.dart`, `visible_range_temporary_sheet.dart`, `visible_range_membership_sheet.dart` |
| Tests | `test/features/visible_range/` |

## Privacy note

Every path in this directory is a stand-in. See `docs/README.md`.
