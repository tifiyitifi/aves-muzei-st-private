# Triage — open work

## Next

- Keyboard/remote digit shortcuts (1–9) while the wheel is expanded.
- A queue model: Next currently advances; a real "later" needs an undecided set
  and a return-to-skipped pass.
- A summary sheet with per-preset counts and a review of skipped entries.
- A collection-level entry point ("Triage this album") and a selection start.
- Apply one decision to a whole stack/burst instead of hiding Triage.
- Live binding from the wheel: a non-drag gesture to bind a different preset
  without leaving the viewer (the long press is now the placement gesture).
- Per-button busy feedback: show the running button's progress instead of only
  the hub spinner.
- A bulk advance/stay action on the pad page for many-button layouts.

## Later / separate decision

- AI suggestions. The wheel is ready for a `TriageSuggestionSource` that
  highlights a preset or orders the queue. It must never move files
  automatically.
- Tag/rating support per format. The manual version fails a step when the write
  reports no changed data; a format matrix would make that predictable.
- Tablet/TV layout (a side rail instead of a thumb arc).
- Batch presets composed of date archiving, pattern renaming and target-size
  compression; those are P2 of the batch action expansion.
