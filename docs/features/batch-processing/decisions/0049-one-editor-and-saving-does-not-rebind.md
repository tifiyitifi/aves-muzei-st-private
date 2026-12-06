# 0049 — One editor, and saving does not rebind

Status: accepted (`avest-dev`)

Supersedes [0041](0041-save-binding-is-a-per-entry-setting.md).

## Context

There were two editors: the batch run sheet (a bottom sheet with presets,
history and Run) and the preset pool editor (a page with a save menu). The share
entry could reach both from the same panel: its Preset row opened one and its
Actions row opened the other. New presets started from the catalog defaults,
which are enabled, so every new preset began with the whole tool list switched
on. The `presetSaveBinding` policy decided per entry point whether a save also
changed the binding, which made "Save" and "Use" overlap.

## Decision

- One page, `BatchEditorPage`, serves every entry point. It edits the whole
  pool and, when entries are passed, also runs the chain. Share and wallpaper
  open it from their info panel; settings and triage open it without entries.
- A new preset starts with every action disabled.
- The empty `default` preset of the normal batch entry is a starting point, not
  a row to overwrite: saving it offers only "save as new".
- Saving a new preset binds it to the entry point that created it; updating an
  existing preset never changes a binding; `Use this preset` is the explicit
  switch.
- `presetSaveBinding` and its per-entry policy are removed.

## Consequences

- The run sheet and the pool editor are one file; the share panel has one edit
  path.
- The grouped wallpaper settings row the editor was its only picker for now
  relies on Use (or on the new-row binding), not on save.
- The old `batch_run_sheet_test` and `batch_preset_editor_test` become
  `batch_editor_page_test`.

## Alternatives rejected

- Keep the save policy: two ways to change a binding with no visible
  difference.
- Keep two editors: the same preset is edited with different rules depending on
  the entry point.
