# Album location — design

## Model

A stored album is a directory, so its location is its parent folder: a
`VolumeRelativeDirectory` (volume path plus relative directory ending in a
separator, or empty for the volume root). Reusing the type the storage permission
layer already speaks keeps the volume picker and the picked folder from
disagreeing.

- `defaultAlbumParent(volume)` — `Pictures/` on that volume.
- `albumDirectory(parent, name)` — the absolute album directory.
- `albumParentFromPickedDirectory(picked, volumes)` — splits a directory path
  reported by the picker into its volume and relative folder, or null when the
  path is on no known volume.

## Pipeline

```
album creation dialog
  ├─ volume radios ──────────────▶ defaultAlbumParent(selected volume)
  └─ parent folder row ──────────▶ pickAlbumParent
                                     ├─ deviceService.isSystemFilePickerEnabled
                                     ├─ storagePermissionService.requestSafAnyDirectoryAccess
                                     │    (the picker result is also the persisted grant)
                                     ├─ albumParentFromPickedDirectory
                                     └─ getEditionApis(insertion: true)
                                          ├─ file | saf  → accept
                                          └─ otherwise   → restricted dialog, keep previous
  album name ────────────────────▶ albumDirectory(parent, name)
  create ────────────────────────▶ case resolution (best effort)
                                ─▶ pop(path) → CollectionSource.createStoredAlbum
```

The dialog still answers a single `String` path, so both callers (the album page
action and the album picker page) are unchanged.

## Invariants

- The default location is untouched: no new platform call and no prompt.
- The picker is the only way to leave `Pictures`. There is no typed absolute
  path, so nothing can point outside a volume or at a folder the picker can
  never grant.
- `file` or `saf` make a folder usable. `mediaStore` alone does not: on Android
  11+, `Download` accepts insertion but the media operation plan refuses to move
  images or videos there, and SAF cannot grant it either, so such an album would
  receive nothing.
- The grant is at the folder the user picked, persisted by the platform; creating
  the album and later moves reuse it without a second prompt.
- The parent folder is per dialog instance; a new dialog starts from `Pictures`.
- Case resolution lists each existing segment with `dart:io`. A folder reachable
  only through SAF cannot be listed, so the user's spelling is kept instead of
  failing.
- The album directory is not created eagerly; the first write creates it, as
  before.

## Anti-patterns

- Don't accept a typed path as the parent: SAF can only grant an existing folder
  and a typed path can escape the volume.
- Don't request a second storage permission for a folder the picker just granted.
- Don't use `getEditionApis` APIs as an ordered preference here; only the
  presence of `file` or `saf` matters.
- Don't create the directory at creation time to make the album visible: Aves
  lists albums from media, and an empty folder would not change that.

## Known limits

- A provider that the platform cannot map to a local path (cloud storage) answers
  null, which the dialog treats as a cancelled pick.
- A read-only grant that the provider still reports as writable fails on the
  first write, with the existing error path.
