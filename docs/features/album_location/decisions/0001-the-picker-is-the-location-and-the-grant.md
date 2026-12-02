# The system picker is both the location and the grant

Status: accepted.

## Context

Upstream creates every stored album in `Pictures` of the selected storage volume.
Users need albums elsewhere. On Android 11+ MediaStore accepts insertion only in
`DCIM`, `Pictures` and `Download`, and writing to any other folder requires a
persisted SAF grant that can only be obtained by letting the user pick an existing
folder.

## Decision

A custom parent folder is chosen only through the system file picker. The picked
folder is the parent of the new album, and the picker result is the storage access
grant; no typed path and no second permission prompt.

## Why

- The picker is the only way to obtain a write grant for an arbitrary folder on
  Android 11+, and it already persists it.
- One gesture produces both the location and the permission, so the two can never
  disagree.
- A typed relative path cannot be granted unless the folder exists and is picked
  anyway, and an absolute path could escape the volume.

## Consequences

- `Download` and `Android` cannot host a writable album on Android 11+; the policy
  refuses them because `mediaStore` insertion alone does not make the folder
  movable.
- A provider without a local path (cloud storage) answers null and is ignored like
  a cancelled pick.
- The parent folder is not remembered across dialog instances.
- The album directory is still created by the first write, not when the dialog is
  confirmed.

## Alternatives rejected

- A typed relative path: no grant semantics, and a nonexistent parent cannot be
  selected in the picker.
- An in-app folder browser plus a SAF grant afterwards: needs a native listing API
  and still ends in the same picker.
- Allowing `mediaStore`-only folders: the album would accept insertion but no
  move, which is a broken promise.
