# Visible range — decisions

Append-only records. A reversed decision keeps its text and gains a
`Superseded by` line.

| ID | Decision |
| --- | --- |
| [`0001-a-range-is-a-filter-expression.md`](0001-a-range-is-a-filter-expression.md) | A range resolves to one filter tree; it is not a saved entry list |
| [`0002-the-wallpaper-scope-joins-the-gallery-range.md`](0002-the-wallpaper-scope-joins-the-gallery-range.md) | A wallpaper group's range overlays the gallery range instead of replacing it |
| [`0003-defaults-are-reseeded-by-version.md`](0003-defaults-are-reseeded-by-version.md) | The bundled defaults are re-seeded on a version bump; user data outranks the bundle |
| [`0004-the-lock-is-casual-protection.md`](0004-the-lock-is-casual-protection.md) | The lock freezes permissions for a browsing session; it is not a security boundary |
| [`0005-visibility-groups.md`](0005-visibility-groups.md) | A range is one visibility group with source/restriction/supplement roles; the gallery is exclusive groups plus a shared outside pool |
| [`0006-group-zero-and-the-group-editor.md`](0006-group-zero-and-the-group-editor.md) | Group 0 is the 「Unrestricted」 sentinel; a group's conditions are edited on its own draft page |
| [`0007-base-is-an-or-union.md`](0007-base-is-an-or-union.md) | The base range is a union of independently switched sources; 「Unrestricted」 parks them, and the editor is a bar destination |
| [`0008-the-base-header-names-sources-not-exclusivity.md`](0008-the-base-header-names-sources-not-exclusivity.md) | The base section is named 「base sources」 / 「基础来源」, and both editing surfaces share one header count |
| [`0009-a-wallpaper-all-images-pin-is-a-source.md`](0009-a-wallpaper-all-images-pin-is-a-source.md) | A whole-library image filter pinned to a wallpaper group is a base source |
| [`0010-the-base-header-uses-a-checklist-icon.md`](0010-the-base-header-uses-a-checklist-icon.md) | The base header leads with a checklist icon, not an exclusive pick |
| [`0011-a-sheet-created-group-is-data-only.md`](0011-a-sheet-created-group-is-data-only.md) | A group staged in the save sheet is created on confirm as data only, never as a draft or an active group |
| [`0012-explicit-sets-and-temporary-visibility.md`](0012-explicit-sets-and-temporary-visibility.md) | An explicit set is an entry-set filter; temporary/permanent is a group session, and the outside pool is not bypassed |
| [`0013-membership-edits-the-entry-set-in-place.md`](0013-membership-edits-the-entry-set-in-place.md) | Collection membership unions/subtracts the one entry set; only a pure collection is editable |
| [`0014-import-appends-with-fresh-ids.md`](0014-import-appends-with-fresh-ids.md) | Import appends groups with fresh ids; the outside rules merge and the current pointer is not restored |
| [`0015-range-shortcuts-are-pinned-intents.md`](0015-range-shortcuts-are-pinned-intents.md) | A range shortcut stores its configuration in the pinned intent; a switch-capable one is authorized once, not on every launch |
| [`0016-disabled-groups-stay-data.md`](0016-disabled-groups-stay-data.md) | A disabled group keeps its conditions and is hidden from browsing and save targets; copying mirrors its enabled state |
| [`0017-standard-albums-resolve-at-seed-time.md`](0017-standard-albums-resolve-at-seed-time.md) | Standard albums resolve to absolute paths while seeding; each declared source is a separate rule |
