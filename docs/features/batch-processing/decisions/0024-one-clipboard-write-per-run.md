# 0024 — One clipboard write per run, made of source names

Status: accepted (copy filename)

Superseded by: `0032-the-clipboard-write-follows-the-whole-chain` (the one write now happens in Dart after the last placement/metadata stage, so a Dart-stage failure contributes no name)

## Context

"Copy the filename" is a batch action, but a clipboard is a single cell, not a
queue. Writing it for every finished item would leave only the last name, and the
user asked for the names of the whole selection. The two jobs therefore need
different scopes: the tool belongs to the run, not to the item.

The name can be either the source's or the result's. A replace-previous run
keeps the source's plain name; a keep-versions or share run adds a date. Copying
the result name would make the clipboard depend on the output mode, so the source
name is the stable choice.

## Decision

`file.copyName` is a pipeline tool with a single `includeExtension` switch, but
its work is a run-level side effect. The executor collects the source name of
every item that finished, then writes one newline-separated list on the main
thread after the loop and before `jobDone`. A cancelled run still copies the
names of the items it finished. A failed or skipped item contributes no name.
The extension is dropped unless the switch asks for it, using the same known
extension rule as the filename footer.

The write suspends on the main thread instead of posting fire-and-forget, so the
terminal event reports the names it really copied. A clipboard failure is logged
and never marks an item failed: the files are already written.

## Consequences

- The tool's position in the chain does not matter; it always acts at the end.
  This is the one tool where the sheet's order is not observable.
- A chain with only this tool still writes a result copy, because a batch action
  always produces one. The clipboard is attached to that run, not a replacement
  for it.
- Duplicate base names from different folders appear as separate lines. Only the
  filename is copied, never a path, which keeps the clipboard less sensitive than
  a full-path copy.
- The clipboard is a shared surface: on older Android versions another app may
  read it. Copying names is deliberate and user-instigated.
- A write attempted while the app is not in the foreground may be refused by the
  system; the failure is logged and the run still completes.
