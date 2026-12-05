# 0046 — An empty chain with a sink is a copy

Status: accepted

## Context

Copy & share was "refresh time" plus a copy. The refresh-time tool was the only
writing tool, so a share preset could not be empty. With the sink owning the
copy and the output time, the chain no longer has to describe the container.

## Decision

A non-`none` sink asks the native writer for a file. An empty chain therefore
copies the source bytes, and a chain with only the run-level clipboard tool still
copies while it writes the names. A chain made only of placement or metadata
actions keeps acting on the source, so a tag or move preset does not start
duplicating photos when the sink changes.

With the `none` sink, a process action is refused (it has nowhere to write) and a
metadata/placement chain runs in Dart only.

## Consequences

- The share and wallpaper seeds become an empty chain.
- `batch_results` records the copy without a second ledger.
- A copy-name-only chain with a sink now copies and records; the old
  no-file behaviour is the `none` sink case (`RUN-27` is superseded by `RUN-28`).
