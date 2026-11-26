# 0022 — Actions are draggable with a global default order

## Context

The run sheet showed the tools in a fixed catalog order. The user's common runs
start with refresh time and the two footer tools, but another user's do not, and a
fixed order makes every run re-scan rows it does not need. The same order is the
native chain order, so reordering must be more than cosmetic.

## Decision

- The default catalog order starts with refresh time, add filename footer, and
  remove filename footer; the remaining tools follow.
- A long press moves a row in the run sheet and in the preset editor.
- The resulting order is written to `batch.actionOrder` in `appMeta` and used the
  next time either list opens.
- A saved preset keeps its own order in `actionsJson`; applying it reorders the
  sheet accordingly, appending any tool the preset predates as disabled.

The progress dialog also closes itself on a terminal state instead of waiting for
a tap; Cancel remains available while the job runs.

## Consequences

- The reorder helper lives in the model (`reorderBatchItems`) so the run sheet and
  the editor share one index rule.
- The native chain order is the sheet order; a drag is a real processing change,
  not a display preference.
- A newer tool the stored order does not know is appended after the remembered
  rows, so an upgrade cannot hide it.
