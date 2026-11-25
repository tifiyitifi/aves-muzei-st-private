# 0011 — A group created by the save sheet is data only

Date: 2026-11-25

## Context

The save sheet lists the groups a pin can write into, but a user who has no
suitable group yet has to leave the sheet, create one on a page, and come back.
Adding a group in the sheet is the obvious fix; the question is what kind of
group the confirmation creates.

The wallpaper page already has an in-memory draft, and the group editor drafts
one group, so "put the new group in a draft and save it later" looks tempting.
Neither sheet owns a save action: it closes on confirm, and the save/discard UI
lives on a page the user may never open again. A pin reported as saved could then
be discarded by an unrelated visit to that page, and the remembered usage rows
would point at a rule that no longer exists.

## Decision

- A group staged in the save sheet is sheet-local state with no id and no row.
- It is created on confirm together with its first pinned conditions, in one
  write; closing the sheet without confirming creates nothing.
- The group name comes from a field separate from the pinned condition's
  Name/Description.
- A gallery group is appended without changing the current group.
- A wallpaper group is disabled, not current, outside the group rotation, and
  seeded with no demonstration rules. Under automatic injection its first pin
  marks both surfaces.
- A locked scope refuses its new group and counts it as skipped.

## Consequences

- "未保存就失效" is satisfied as "未确认就不存在": there is no long-lived draft
  group to lose, and no false success followed by a discard.
- A newly created group does not appear in the sheet's target grid until the next
  open; the staged card and the expected-writes line carry its name instead.
- The live wallpaper never sees a sheet-created group until the user enables it.

## Alternatives rejected

- **A cross-sheet draft group.** The sheet has no place to save it, so a later
  discard on another page silently removes a pin the sheet already reported as
  written.
- **Create first, pin second.** Two writes leave an empty group when the second
  fails, and the sheet's `pinFilters` reloads targets, so the new id is not
  selectable yet.
- **Create the group and make it current.** That changes browsing (or starts
  playing a wallpaper group) as a side effect of adding data.
