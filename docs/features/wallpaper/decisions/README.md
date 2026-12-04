# Wallpaper family — decisions

Append-only records. A reversed decision keeps its text and gains a
`Superseded by` line.

| ID | Decision |
| --- | --- |
| [`0001-a-tap-promotes-it-never-bakes.md`](0001-a-tap-promotes-it-never-bakes.md) | A wallpaper tap promotes a queued slot; baking happens behind it |
| [`0002-the-interval-list-is-global.md`](0002-the-interval-list-is-global.md) | The option list is shared; each wallpaper stores only its selected value |
| [`0003-the-locks-are-casual-and-per-kind.md`](0003-the-locks-are-casual-and-per-kind.md) | Wallpaper locks are convenience guards with one PIN per kind |
| [`0004-the-refill-is-one-engine-per-request.md`](0004-the-refill-is-one-engine-per-request.md) | The background refill boots a short-lived Flutter engine per request |
| [`0005-the-state-files-are-the-contract.md`](0005-the-state-files-are-the-contract.md) | Dart and Kotlin share `state.json` / `runtime.json`, with the generation as the validity key |
| [`0006-the-writer-lock-fails-open-with-a-generation-guard.md`](0006-the-writer-lock-fails-open-with-a-generation-guard.md) | A timed-out writer lock still runs, but refuses to replace a newer state generation |
| [`0007-muzei-is-maintenance-only.md`](0007-muzei-is-maintenance-only.md) | The Muzei wallpaper is maintained for compatibility only; the grouped wallpaper is the main line |
