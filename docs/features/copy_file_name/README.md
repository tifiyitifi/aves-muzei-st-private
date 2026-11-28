# Copy file name

The viewer's info page shows a file name in its title row. A small inline copy
button next to that value puts the name on the clipboard in one tap, without
selecting text or opening the overflow menu.

Status: **in progress**. Implemented on the development branch, not released.

## Scope

In scope:

- an inline copy affordance on the info page's title row;
- copying the base name (no extension) from the entry's path;
- success and failure feedback through the app's existing feedback channel.

Out of scope:

- copying the URI, path, metadata title or any other info row;
- copying the extension or the full path;
- a top app bar action or an overflow-menu entry;
- batch copy of several entries' names (owned by `batch_ops`).

## Version facts

| Fact | Value |
| --- | --- |
| Button | `lib/features/copy_file_name/view/copy_file_name_button.dart` |
| Wiring | `InfoRowGroup.spanBuilders` in `basic_section.dart` |
| Clipboard seam | `AppService.copyToClipboard(text:, label:)` |
| Rule check | `scripts/check-copy-file-name-rules.ps1` |

## Reading order

1. `spec.md` — the behaviour as EARS sentences.
2. `rules.md` — the case register; every row names its evidence.
3. `design.md` — the span wiring and why the base name is copied.
4. `decisions/` — why the button is inline and why the extension is dropped.

## Code map

| Layer | Path |
| --- | --- |
| Widget and span | `lib/features/copy_file_name/view/copy_file_name_button.dart` |
| Info page wiring | `lib/widgets/viewer/info/basic_section.dart` |
| Strings | `lib/l10n/app_en.arb` (`viewerInfoCopyFileName*`) |
| Tests | `test/features/copy_file_name/copy_file_name_button_test.dart` |

## Privacy note

Test fixtures use stand-in paths such as `/storage/emulated/0/DCIM/Camera`,
never a real path or title. See `docs/README.md`.
