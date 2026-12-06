# Decision records

Append-only. A decision keeps its text when it is reversed; it gains a
`Superseded by` line and the new record explains why.

| Record | Decision |
| --- | --- |
| [0001](0001-results-live-in-the-database.md) | A result is actionable only through a database row |
| [0002](0002-a-run-never-modifies-an-original.md) | A run writes only the results folder |
| [0003](0003-replace-previous-parks-the-old-result.md) | Park the older result before reusing its name |
| [0004](0004-replace-overwrites-in-place-with-a-write-request.md) | Replace in place, with one write request per batch |
| [0005](0005-no-delete-action-in-the-results-view.md) | The results UI has no delete action |
| [0006](0006-the-results-folder-is-an-app-album.md) | The results folder is an app album, pinned once |
| [0007](0007-copy-share-reuses-the-engine.md) | Copy & share reuses the engine, separated by the output path |
| [0008](0008-the-result-carries-the-source-exif.md) | A result carries the source's capture metadata |
| [0009](0009-no-undo-history-in-v1.md) | v1 has no undo history |
| [0010](0010-profiles-share-one-table-by-kind.md) | Profiles share one table, keyed by kind |
| [0011](0011-record-on-item-done.md) | Record on `itemDone`, not at the end of the job |
| [0012](0012-share-output-is-temporary.md) | Share output is temporary and lives in its own folder |
| [0013](0013-no-auto-share-sheet.md) | A share run does not open the share sheet |
| [0014](0014-refresh-time-is-for-other-apps-pickers.md) | Refresh time is for other apps' pickers |
| [0015](0015-footer-removal-is-per-image-detection.md) | Footer removal is per-image detection |
| [0016](0016-starter-presets-are-code-not-rows.md) | Starter presets are code, not rows |
| [0017](0017-a-no-op-run-copies-bytes.md) | A run with no pixel work copies the bytes |
| [0018](0018-share-copy-is-a-batch-target.md) | Share copy is a batch target, not a second engine |
| [0019](0019-three-preset-kinds-are-independent.md) | The three preset kinds are independent |
| [0020](0020-both-output-roots-are-recorded.md) | Both output roots are recorded |
| [0021](0021-one-preset-pool-per-entry-binding.md) | One preset pool, one binding per entry point |
| [0022](0022-actions-are-draggable-with-a-global-default-order.md) | Actions are draggable with a global default order |
| [0023](0023-the-first-done-dialog-stays.md) | The first completed run keeps its completion page |
| [0024](0024-one-clipboard-write-per-run.md) | One clipboard write per run, made of source names |
| [0025](0025-ad-hoc-runs-get-a-history.md) | Ad-hoc normal runs get a history; saved presets and share runs do not |
| [0026](0026-editing-a-preset-keeps-its-name.md) | Editing a preset keeps its label; a new one gets a suggestion (superseded by 0028) |
| [0027](0027-the-share-folder-names-its-copies.md) | The share folder names its copies |
| [0028](0028-a-preset-has-a-serial-and-a-description.md) | A preset has a serial and a description |
| [0029](0029-the-share-panel-is-a-menu.md) | The share panel is a menu, not a static summary |
| [0030](0030-the-triage-seeds-are-named-sample-move.md) | The triage seeds are named sample move |
| [0031](0031-the-share-banner-never-replaces-the-original.md) | The share banner never replaces the original |
| [0032](0032-the-clipboard-write-follows-the-whole-chain.md) | The clipboard write follows the whole chain (partially superseded by 0039 on the name formatting) |
| [0033](0033-a-footer-band-reads-blank-label-blank.md) | A footer band reads blank, label, blank (superseded by 0037 on the outer margin) |
| [0034](0034-the-hit-test-uses-the-section-origin.md) | The selection hit test derives its origin from the sectioned sliver |
| [0035](0035-the-copied-name-list-uses-a-blank-line-by-default.md) | The copied name list uses a blank line by default |
| [0036](0036-a-run-with-issues-keeps-its-report.md) | A run with issues keeps its report |
| [0037](0037-a-filename-band-is-one-tool-pair-across-four-edges.md) | A filename band is one tool pair across four edges |
| [0038](0038-the-tool-albums-are-pinned-by-default.md) | The tool-owned albums are pinned by default |
| [0039](0039-a-copy-name-only-run-writes-no-file.md) | A copy-name-only run writes no file |
| [0040](0040-the-preset-editor-edits-the-whole-pool.md) | The preset editor edits the whole pool |
| [0041](0041-save-binding-is-a-per-entry-setting.md) | Saving a preset binds it per entry point |
| [0051](0051-records-are-scoped-by-sink.md) | Records are one page, filtered by sink |
