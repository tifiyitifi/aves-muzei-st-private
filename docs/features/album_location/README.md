# Album location

Where a new stored album is created. Upstream always puts it in `Pictures` on the
selected storage volume; this slice adds a system-picker grant so the user can
create it in another folder, at every entry point that opens the album creation
dialog.

Status: **in progress**. On `avest-dev`, not released.

## Scope

In scope:

- the parent folder row of the album creation dialog;
- splitting a folder picked through the system file picker into its storage
  volume and relative path;
- deciding whether Aves can put entries into the chosen folder;
- the default `Pictures` location, unchanged.

Out of scope:

- moving or copying entries into the album (owned by the media operations
  pipeline);
- typed absolute paths (the picker is the only way out of `Pictures`);
- remembering the last parent folder across dialog instances;
- creating the album directory eagerly (the first write creates it, as before).

## Version facts

| Fact | Value |
| --- | --- |
| Default parent | `Pictures/` on the selected volume (`AndroidFileUtils.standardDirPictures`) |
| Picker | `StoragePermissionService.requestSafAnyDirectoryAccess` (system `ACTION_OPEN_DOCUMENT_TREE`) |
| Grant | persisted by the platform for the picked folder |
| Writable APIs | `file` or `saf`; `mediaStore` alone is refused |
| Rule check | `scripts/check-album-location-rules.ps1` |

## Reading order

1. `spec.md` — the behaviours the dialog must keep.
2. `rules.md` — the case register; every row names its evidence.
3. `design.md` — the model, the picker pipeline and the invariants.
4. `decisions/` — why the picker is both the location and the grant.
5. `testing.md` — host coverage and the device checks.

## Code map

| Layer | Path |
| --- | --- |
| Parent model | `lib/features/album_location/model/album_location.dart` |
| Writability policy | `lib/features/album_location/services/album_location_policy.dart` |
| Picker and refusal dialog | `lib/features/album_location/view/album_location_picker.dart` |
| Dialog row | `lib/features/album_location/view/album_location_tile.dart` |
| Wiring | `lib/widgets/dialogs/filter_editors/create_stored_album_dialog.dart` |
| Strings | `lib/l10n/app_en.arb` (`newAlbumDialogParentFolderLabel`) |
| Tests | `test/features/album_location/` |

## Privacy note

The slice never writes a real folder or album name into a doc or a log. Stand-ins
only: `/storage/emulated/0/DCIM/Camera`, `Pictures`, `Trip`.
