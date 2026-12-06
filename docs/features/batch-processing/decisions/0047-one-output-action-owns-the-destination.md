# 0047 — One Output action owns the destination

Status: accepted (`avest-dev`)

## Context

The destination had grown three shapes: the sink a preset carried, the
`fileCopy`/`fileMove` placement tools, and the run-level output spec built from
both. A chain could copy to the sink *and* to an album, the editor showed a sink
picker next to two placement rows, and the confirmation panel had no single
answer to "where does this go?". The sink was also doing two jobs: the folder a
run writes into, and the identity cleanup records under.

## Decision

The destination is one action, `BatchToolKind.output`, at the end of the chain:

| Mode | Destination | Recording | Cleanup |
| --- | --- | --- | --- |
| `sink` | A `BatchSink` (results, share, wallpaper or a custom one) | yes | only when the sink has a retention rule |
| `albumCopy` | A MediaStore album | yes | never |
| `albumMove` | A MediaStore album | yes | never |
| `none` | no file | no | never |

- The action is unique and always last; the editor renders it in its own
  section, not in the reorderable list.
- `fileCopy`/`fileMove` stay parseable but are folded into this action when a
  chain is read (`normalizeBatchActions`), so old presets keep working.
- An album destination records under `album:<relative path>`, which no sink
  cleanup can match.
- An album output keeps the source's modification time unless the user asks for
  the run time; a sink keeps its own output-time policy.
- Moving a processed result is not offered: the user would have to decide
  whether the source is replaced or kept, and the results page already owns the
  write-back decisions. The editor disables the mode and the controller refuses
  it with `move-with-process`.
- A chain that writes no file (clipboard only, metadata only, refresh source
  time) does not need the output row. A share/wallpaper entry still copies on an
  empty chain, because copying into its sink is what the entry means.

## Consequences

- `BatchOutput` is built from the output action; the sink id is the container
  for a sink, and a reserved album id otherwise.
- `batch_profiles.sinkId` is now a legacy fallback; the chain carries the
  destination.
- The run sheet, preset editor and share panel all show one destination.
- The permissions step asks for the album folder when the output is an album.

## Alternatives rejected

- Keep placement tools beside the sink: two destinations in one chain, and the
  user has to know which one wins.
- Make the album a sink: a sink is a managed container with retention; the
  user's album must never be cleaned by the batch feature.
