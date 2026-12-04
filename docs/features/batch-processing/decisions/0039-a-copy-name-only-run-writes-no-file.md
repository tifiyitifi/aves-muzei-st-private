# 0039 — A copy-name-only run writes no file

Status: accepted

## Context

`0032` kept the name formatting native, and `copyName` was registered as a
pipeline tool, so any chain containing it started a native job. With no pixel
work and the format kept, the runner takes its byte-copy path: the run wrote a
result into the output folder and recorded it, even when the only thing the user
asked for was to copy the source names. `FR-46` says a chain without a writing
tool acts on the sources, and `FR-39` makes the clipboard a run-level effect, not
a file.

Two side effects confirmed the misclassification: a chain of copy-name plus a tag
tagged the new copy instead of the source, and the sorting wheel treated the tool
as a pixel action.

## Decision

`copyName` becomes a Dart-only `clipboard` stage. It never reaches the native
tool registry; the controller formats each finished item's source name (the same
known-extension rule the footer label uses, now in `batch_names.dart`) and writes
the one list after the record queue. `BatchAction.producesRunOutput` gives the
pipeline one predicate for "this chain writes a file": only the native `process`
stage (pixel tools, conversion and refresh time) does.

A copy-name-only run therefore starts no native job, writes no result and records
nothing. A chain that also enables a writing tool still produces its result, and
the names it copies are still the source names. A run that produces no result
reports the copied names (or the plain processed count) instead of offering an
empty results page, and a share-target run with no writing tool no longer shows
the share explainer or prunes the share folder. The native `file.copyName` tool
and its `clipboardName` event field are removed.

## Consequences

- `RUN-27` and the tightened `FR-46`/`ACT-3` describe the behaviour.
- `0032` remains true for when the write happens; only its name-formatting
  consequence moves to Dart.
- The known-extension set exists on both sides: native uses it for the footer
  label and output naming, Dart for the clipboard. The list is deliberately the
  same.
- A copy-name action in a triage preset is a no-op instead of a produced copy.
- Old profiles still decode `copyName` by its Dart enum name; only the native id
  disappeared.
