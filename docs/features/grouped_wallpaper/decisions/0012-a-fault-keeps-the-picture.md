# 0012 — A fault keeps the picture

Date: 2026-11-25

## Context

The engine already kept the frame for an empty group and when the feature was
turned off, but a failed sync did the opposite: `_recordFailure` cleared the
slots and wrote an `unavailable` state with no slot, so the native renderer drew
its placeholder. Its comment said a stale photo would "claim the wallpaper is
still following the group". A read, query, bake or write failure therefore
looked worse than a group with no photos, and replaced a working wallpaper.

The user's requirement is that a grouped-wallpaper fault leaves the last picture
untouched: the feature stays installed but behaves as if it is not there.

## Decision

- A failure with a picture already baked keeps the previous slots, current slot
  and decoy. Only group metadata and `status = unavailable` are rewritten; no
  files are cleared. A first-run failure has no picture to keep and still draws
  the placeholder.
- The state is not rewritten on a repeated failure for the same group, so a sync
  loop cannot churn generations.
- Native `currentSlot` accepts `unavailable` when a slot exists, matching the
  existing `emptyGroup` behaviour; `canPromote`/`canRegress` stay false, so a
  kept picture cannot be navigated as if it were a fresh bake.
- The plan is read after the state so even a plan-read failure knows what to
  keep.
- The one-time page notice now covers a kept picture from either cause. It
  distinguishes an empty group from a failure in its message and keeps the
  per-episode dedupe: a successful bake ends the episode.

## Alternatives rejected

- **Keep the placeholder as the honest error signal.** It is accurate but
  destroys a working wallpaper; the user asked for "as if the feature is not
  there", which means no visible change.
- **Record the failure but let the renderer decide.** The native side would need
  to guess from slot files alone; putting the decision in the state keeps both
  sides reading the same rule.

## Consequences

- A group switch that fails to bake now leaves the previous group's picture on
  screen while the notification names the group the user picked.
- The empty-group and failure paths share one notice mechanism, so the page
  explains a no-op once whichever cause produced it.
