# 0017 — Standard albums resolve while seeding, not through a new filter type

Date: 2026-11-30

## Context

The default groups need non-recursive Camera, Screenshots and Pictures albums.
`StoredAlbumFilter` matches one exact directory, which is the right semantic, but
the bundled asset cannot carry an absolute path: storage differs per device and
the camera folder is `DCIM/Camera` on most devices and `DCIM/100ANDRO` on some.
Screenshots may live under `DCIM/Screenshots` or `Pictures/Screenshots`.

`PathFilter` is already resolved from a `standard` token while the asset is
parsed. The same mechanism can describe an album, but one album token can expand
to several existing directories (variants and volumes), and several directories
must stay an OR condition rather than become an AND.

## Decision

- The asset keeps ordinary `StoredAlbumFilter` JSON; a `standard` token is a
  seed-time input only, never persisted. The parsed group stores absolute album
  paths, so browsing, SQL and export use the existing filter types unchanged.
- The resolver returns every existing directory for a token:
  - `camera` → `DCIM/Camera`;
  - `camera_100andro` → `DCIM/100ANDRO`;
  - `camera_any` → both (used by the Camera · last 6 hours group);
  - `screenshots_dcim` → `DCIM/Screenshots`;
  - `screenshots_pictures` → `Pictures/Screenshots`;
  - `pictures` → the `Pictures` root;
  - `dcim` → the `DCIM` root album.
  It walks `androidFileUtils.storageVolumes`, so a secondary volume contributes
  its own directories, and keeps only paths that exist.
- Several directories from one token become one `SetOrFilter`; two album filters
  in a rule's filter set would AND and match nothing.
- A base entry may declare several OR-ed sources. Each source becomes its own
  rule, which is how the Camera group shows `Camera` and `100ANDRO` as two base
  sources and the Screenshots group shows the DCIM and Pictures folders as two.
  A legacy entry with a flat `filters` list keeps its one-source meaning.
- An unresolved album or standard path drops the whole source, not just that
  filter: a source such as “Camera + last 6 hours” must not degrade into “last
  6 hours” of every entry. The Pictures root is seeded even when empty: the user
  asked for the album, and its count is the honest answer.
- `Pictures`/`DCIM` remain path groups and stay recursive; their names say
  "with subfolders" so the two meanings are not confused.

## Consequences

- The stored group is a snapshot: renaming the camera folder or inserting a new
  volume does not move an already-seeded group. That is the same limitation as a
  standard path default; a truly live album token would need a new filter type
  and a runtime resolver.
- A fresh install covers the variants that exist at seed time. An upgraded
  install applies the new bundle's **new** groups; an existing group's rules are
  not rewritten, which keeps user edits intact.
- The parser stays testable without a device: the resolver is injectable, and
  the shipped-bundle test supplies a fake album map.

## Alternatives rejected

- **Hardcoded paths in the asset.** They are device-specific and leak a local
  path into a tracked file.
- **A live `StandardAlbumFilter`.** It would avoid the snapshot but adds a new
  filter type, a runtime resolver and SQL work for a default that is already
  editable; the feature can grow into it later.
- **Putting both camera variants in one rule's `filters`.** A rule ANDs its
  filters, so the group would match nothing.
