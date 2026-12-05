# 0042 — A preset carries its output sink

Status: accepted (reverses the target-as-run-choice part of `0021`)

## Context

`0021` kept the output target on the run: the same preset could be run into the
results folder or the share folder, and the sheet chose the target each time. The
cleanup work gives the target a policy (a folder, a retention window, a capacity
and an output time), and a shortcut's confirmation has to show what that shortcut
will actually do before the user starts it.

## Decision

A sink is a named output row (`batch_sinks`) and a preset stores its `sinkId`.
The run sheet may switch the sink for one run, and saving the preset stores the
choice. An entry point binds a preset; it does not choose a folder.

## Consequences

- The four seeds are `results`, `share`, `wallpaper` and `none`; share and
  wallpaper deliberately point at one folder while staying separate identities.
- `share`/`wallpaper` keep their own retention and their own result scope even
  though a user sees one album.
- The share/wallpaper shortcuts seed an empty chain: the sink is the copy.
