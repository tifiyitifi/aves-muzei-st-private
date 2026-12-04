# Session restore — design

## The snapshot

```text
route        the top restorable page
filters      the collection filters, only for the collection
baseRoute    the page below a pushed page, only for a pushed page
baseFilters  the base collection's filters, only when the base is the collection
rangeWallpaper  the shared visible-range entry's wallpaper sub-page
savedAt      when the snapshot was written, in epoch milliseconds
```

It is one JSON string under one `SharedPreferences` key
(`session_restore.snapshot`). The store deliberately does not go through
`SettingsStore`, the settings-engine router or the database: a snapshot is a
session artifact, not a setting, so the `settings_engine` gate has no say in it
and clearing is one `remove`. The switch and the window are separate preferences
(`session_restore.enabled`, default off; `session_restore.max_age_minutes`,
default 30, minimum 5, `-1` = never) in the same feature; they are policy, not
snapshot content.

`SessionRestoreSnapshot.tryFromJsonString` ignores unknown keys and validates the
known ones. Filters decode through `CollectionFilter.fromJson`, so one unreadable
entry is dropped while the rest survive. A stored base survives only when the
top page is a pushed page, the base is restorable and the base differs from the
page; otherwise both the base and its filters are dropped and the page is kept.
`rangeWallpaper` survives only on the visible-range route. The same predicate
(`isValid`) guards `save`, so the writer cannot persist a record the reader would
reject.

## The observer

`SessionRestoreRouteObserver` keeps the root navigator's `Route` list and answers
two questions:

- `currentRestorableRoute` — the topmost route whose name is in the allow-list,
  so a transient sub-page (wallpaper sources, gestures, history) neither becomes
  the destination nor hides the page below it;
- `currentRestorableBaseRoute` — only for a pushed page, the nearest restorable
  route below it.

`didReplace` puts the new route in the old one's slot; an unknown old route is
appended. Because the observer is registered on the root `MaterialApp` only, the
wallpaper picker's nested navigator is invisible to it.

## The plan

`planSessionRestore` is pure: snapshot + configured home route in, a plan record
out.
```text
filters      = snapshot.filters   when the page is the collection, else null
baseRouteName = savedBase ?? standInBase   for a pushed page, else null
baseFilters  = snapshot.baseFilters   only when the base is the collection
rangeWallpaper = snapshot.rangeWallpaper && page is the visible-range route
standInBase  = homeRouteName == page ? collection : homeRouteName
```

`null` and `{}` are different states: `null` means "use the configured default"
(the home collection, or the page's own settings), `{}` means "all media".
`home_page.dart` resolves `overrideFilters ?? initialFilters ?? homeCustomCollection`,
so an empty saved set restores all media rather than the home collection.

## The switch

Restoring is opt-in: `SessionRestorePrefs.enabled` defaults to false.
`decideSessionRestore` is the pure gate. The switch is checked before the
snapshot, so turning it off wins over any stored page, including a fresh one. An
absent snapshot and a stale one stay distinct so the caller can log and clear
only what exists.

While the switch is off:

- no snapshot is written on `inactive`/`paused`;
- a plain launch opens the configured home page and clears any stored snapshot;
- a launcher tap in main mode replaces the stack with the configured home page.
  Android delivers a plain `ACTION_MAIN` intent for it, and treating that as a
  relaunch is how a wallpaper viewer used to stay on screen;
- a recents return is a resume, not an intent, so it keeps the page untouched;
- turning the switch off clears the snapshot immediately through the
  `SessionRestorePrefs.clearSnapshot` callback.

Turning the switch on restores the existing behaviour: the window decides
whether a stored page is still fresh.

## Freshness

`SessionRestoreSnapshot.isFresh(now, maxAge)` is pure: a null window means
"never", a missing `savedAt` means an older build and is accepted (the next
pause stamps it), and the boundary is exclusive (`now - savedAt < maxAge`).
`home_page.dart` awaits `SessionRestorePrefs`, asks `decideSessionRestore` at the
plain launch, and clears a stale or disabled snapshot before planning anything.
A restore does not rewrite `savedAt`; the next pause does.

## Integration seams

| Seam | File | Contract |
| --- | --- | --- |
| Lifecycle | `lib/widgets/aves_app.dart` | save on `inactive`/`paused` only in main mode, with an initialized `Settings`, the switch on and a restorable route; stamp `savedAt`; clear on back-out and `detached` |
| Restore | `lib/widgets/home/home_page.dart` | a launch without intent data asks `decideSessionRestore`: off clears and opens home, stale clears and opens home, fresh opens the plan and, for a pushed page, pushes the base then the top |
| Launcher | `lib/widgets/aves_app.dart` | a plain `ACTION_MAIN` in main mode with the switch off replaces the stack with the configured home page; with the switch on it keeps the current page; a recents return never goes through here |
| Switch and window | `lib/features/session_restore/session_restore_prefs.dart` and `view/` | `SharedPreferences` values, switch default off, window default 30/min 5/`-1` = never; two custom rows in Visible & wallpaper, the window greyed while the switch is off |
| Collection filters | `lib/widgets/collection/collection_page.dart` and `session_restore_collection_state.dart` | the mounted collection is the only writer; live query filters and picker collections are excluded; a process-wide holder survives a page rebuild before the pause |

The snapshot is not cleared after a restore: a second plain launch within the
window reopens the same page until the next main-mode pause overwrites it, it
ages out, the app is backed out of, or the task is detached.

## Anti-patterns

- Serializing the navigator stack: most pages need constructor arguments that
  cannot be rebuilt from a name.
- Restoring scroll, camera, selection or search: those live in widgets that no
  longer exist.
- Writing a snapshot outside main mode: a picker would overwrite the user's page.
- Treating a launcher tap as a relaunch: with the switch off it is a fresh open,
  not a resume.
- Treating a snapshot as a setting: it would inherit the settings engine's
  migration, seeding and gate for no benefit.
