# 0021 — One preset pool, one binding per entry point

## Context

The previous model partitioned presets by `kind`: the batch sheet, the normal
Share copy shortcut and the grouped wallpaper pad each read only their own rows.
That kept the two shortcuts from changing each other, but it also meant a preset
saved in one page was invisible in another. In practice a preset is just an
action chain: the entry point is the target plus the chain it passes, so the
store should not be partitioned.

## Decision

Presets are one global pool:

- every picker lists the whole table;
- a preset saved from any page is selectable everywhere;
- the `kind` column records only which entry point seeded the row.

Each entry point owns a binding in `appMeta`:

| Role | Seeded row | Default label |
| --- | --- | --- |
| `batch` | `default` | Default |
| `share` | `default-share` | Share copy |
| `groupedWallpaper` | `default-groupedWallpaper` | Wallpaper copy |

The share and grouped roles default to different rows, so they still do not
change each other out of the box; the same row may be bound to both when the user
asks. A null binding after the one-time migration is deliberate (the user deleted
it) and is never re-adopted. Deleting a bound preset clears every binding that
referenced it.

The run sheet lists the global pool. The target only decides the output folder and
retention; changing it does not reset the chosen chain.

## Consequences

- The default labels are resolved from the stable seed ids, so the database still
  stores no translated string.
- A first read migrates the old per-kind `isActive` row into each binding and
  writes `batch.presetBindingsMigrated`.
- `BatchProfileKind` now names an entry role, not a partition.
