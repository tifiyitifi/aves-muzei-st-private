# 0018 — Share copy is a batch target, not a second engine

> The "records nothing" clause is superseded by
> [0020](0020-both-output-roots-are-recorded.md); the target model stays.
>
> The `shareCopy` folder name is superseded by
> [0027](0027-the-share-folder-names-its-copies.md).

## Context

The original copy & share entry point ran a separate flow: a fixed intro, its own
sheet, and a `kind` that decided the output. That made the normal Share copy
action a hidden batch run with no visible target, and it could not be configured
from the normal batch sheet.

## Decision

A run chooses a **target**:

- `batchResults` writes below `Pictures/aves_batch_results`, records results, and
  has no retention;
- `shareCopy` writes below `Pictures/aves_share`, records nothing, and applies
  the global share retention before the run.

The run sheet exposes both targets, shows the selected folder, and shows the
retention only for `shareCopy`. The normal Share copy action opens a confirmation
panel for its active `share` preset by default; a setting skips the panel. The
panel is a summary, not an editor: detailed changes open the full batch sheet.

## Consequences

- The native engine, the controller, the recorder gate and the share service are
  unchanged; only the entry and the target selection are new.
- The normal Share copy action and the grouped wallpaper pad are still separate
  shortcuts, but both run the same batch engine.
- The share folder and its retention are global: both share targets prune the
  same folder. Only the action chains are independent.
