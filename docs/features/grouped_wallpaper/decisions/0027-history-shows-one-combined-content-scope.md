# 0027 — History shows one combined content scope

Date: 2026-12-15

## Context

The usage-history page had two independent menu entries: switch group and a
home/lock toggle. The group list came straight from the stored groups, so the
bundled group named 「All」 appeared at the bottom as a normal group with no
records, and there was no aggregate row for every recorded group. A photo shown
on both screens also produced two records, which a single-screen view hid but a
combined view would make ambiguous.

## Decision

- One "Show content" sheet owns both the group scope and the screen scope.
- The first group row is the aggregate All groups scope. It is not a stored
  group: its count includes every row under the selected screens, including
  records a deleted group left behind.
- Group selection has single and multiple modes. Single mode replaces the
  previous group; multiple mode keeps choices. Checking every existing group
  stays an explicit selection instead of folding into All groups, because only
  All includes deleted groups' rows. Switching from multiple to single keeps the
  preferred current group when selected, otherwise the first selected group.
- Both home and lock are selected by default. Screens union their records and
  at least one screen stays selected. With no group selected in multiple mode,
  Apply is disabled and the store's empty set also matches no rows.
- The page starts on the current group when it is a real group, otherwise on
  All groups. Group 0 and unknown ids are not real groups. With the
  group-switch lock on, the group scope stays on the locked group id even if the
  group was deleted, while the screen chips remain usable.
- When both screens are selected, each row carries a Home or Lock badge from the
  row's recorded surface. The same photo recorded on both screens stays two
  rows; they are separate usage records, not duplicates to merge.
- The selection is kept for the life of the page only and is not persisted.

## Alternatives rejected

- **Let the real bundled 「All」 group double as the aggregate row.** It is a
  conditional range with its own records, so it can be empty while other groups
  have history.
- **Normalize an explicit selection of every existing group into All.** That
  would silently add rows from deleted groups and change the count.
- **Keep two menu entries and add more surface options.** Groups and screens
  interact, and two controls let the user build scopes they cannot see together.
- **Deduplicate the same photo across screens in the list.** The history table
  records a use per screen and the actions act on a record; the badge keeps the
  rows distinct without losing either record.

## Consequences

- The history page defaults to the current group on both screens instead of one
  screen.
- `GroupedWallpaperHistoryStore.load` and `count` take set filters with `null`
  meaning every group/screen and an empty set meaning no rows; the content sheet
  reads per-group counts in one query per screen change.
- `HIST-5` … `HIST-9` register the behaviour and `FR-32` states the requirement.
