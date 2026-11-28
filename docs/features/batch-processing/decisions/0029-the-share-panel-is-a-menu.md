# 0029 — The share panel is a menu, not a static summary

Status: accepted (`avest-dev`)

## Context

The share confirmation panel showed four rows (Preset, Actions, Target folder,
Cleanup) with the visual affordance of a settings list, but only the bottom Edit
and Run buttons responded. Users tapped the rows expecting the matching editor.
The Edit button opened the batch run sheet, where the only save path created a
new preset, so the bound share preset could not be overwritten from the panel.
The panel also had no way to stop asking on later runs.

## Decision

Each row returns a `BatchShareConfirmAction`:

- Preset and the bottom Edit button open the bound preset's editor, where Save
  overwrites the same row;
- Actions opens the batch run sheet for the share target; the grouped wallpaper
  flow opens the preset editor instead;
- Target folder and Cleanup open the share settings page, which owns the folder,
  album and retention.

The caller navigates and then re-reads the bound profile, its actions and the
retention before showing the panel again, so an edit made in the page is visible
immediately.

A "don't show this again" checkbox is returned with the result. When Run is
tapped with it checked, the normal flow turns `batch.shareCopySilent` on; the
grouped flow turns `batch.groupedShareCopySilent` on. The Batch settings switch
turns the panel back on. Checking the box and then editing does not change the
setting, because only Run acts on it.

## Consequences

- A row that looks tappable now does something.
- The panel stays a summary: it never becomes a second editor.
- The silent switches remain the single source of truth; the checkbox is a
  shortcut to the same key.
- The share panel and the grouped panel share one widget and one result type.
