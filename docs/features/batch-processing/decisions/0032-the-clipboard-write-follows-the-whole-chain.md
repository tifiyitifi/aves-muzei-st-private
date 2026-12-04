# 0032 — The clipboard write follows the whole chain

Status: accepted

Partially superseded by: `0039-a-copy-name-only-run-writes-no-file` (the name formatting moves to Dart; the one write still follows the whole chain)

## Context

`0024` put the single clipboard write at the end of the native loop, so the
terminal event could report the names it had copied. That boundary is too early:
a chain can combine a pixel tool with placement and metadata, which run in Dart
after `itemDone`. When the tag write or the move fails, the file was produced by
the native stage but the item as a whole failed, and its name had already been
written to the clipboard.

The spec (`FR-39`) is explicit that a failed item adds no name. The native engine
cannot decide that alone: it never sees the Dart stage.

## Decision

The native executor formats the source name of every item it finishes and reports
it with `itemDone`; it no longer touches the clipboard. The controller collects
those names, drops the indices whose Dart stage failed, and writes the one
newline-separated list through the app service after the record queue has drained
— that is, after the last item's placement and metadata stage settled.

The write stays run-level: one call, one list, never per item. A chain with no
Dart stage writes at `jobDone`, because nothing can fail after it; a mixed chain
appends the write to the queue the result rows use, so `recordsSettled` also
covers it and the completion page reads the count only when the clipboard really
accepted the list. A clipboard failure is still logged and never fails an item;
an empty list still leaves the previous clipboard content alone.

## Consequences

- A native success whose Dart stage fails contributes no name, matching `FR-39`.
- The completion page can update its "copied N names" line one rebuild after the
  dialog reaches the done state, because the write is queued behind the records.
- The formatting rule (`BatchNames`) stays native; the controller only joins the
  already-formatted lines, so both the footer and the clipboard keep one stem
  rule.
- A cancelled run keeps the names of the items whose whole chain finished before
  the cancellation.
