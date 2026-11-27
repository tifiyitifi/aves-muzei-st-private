# Sorting mode — design

How the manual sorting mode works and the invariants a change must preserve.
The behaviour is specified in `spec.md`; the testable cases are in `rules.md`.

## 1. Shape of the slice

```
lib/features/triage/
  model/     triage_action, triage_pad, triage_step, triage_session
  db/        triage_pad_store (appMeta keys, no schema change)
  services/  triage_pad_service, triage_action_runner, triage_undo_service
  view/      triage_pad, triage_history_sheet, triage_settings_page,
             triage_pad_editor_page, triage_action_labels, triage_notifications
```

The slice owns the pad, the session, the undo window and the UI. It does not
own moving or metadata editing: those stay in `EntryStorageMixin.doQuickMove`
and `SingleEntryEditorMixin.edit`, so the MediaStore write, the source update,
the tag summary invalidation and the permission flow have one implementation.

## 2. Session pipeline

```
viewer menu (EntryAction.sortMode)
  -> EntryActionDelegate._startTriage()
  -> TriagePadService.defaultPad()            appMeta read/seed
  -> TriageStartNotification(pad, undoLimit)
  -> EntryViewerStack creates TriageSession
  -> TriagePad (above the viewer, normal button row hidden)
  -> TriageActionRunner.apply()
  -> doQuickMove(quiet: true) / edit(quiet: true)
  -> TriageStep recorded (action + inverse + result URI)
  -> advance or let EntryMovedNotification advance
```

`EntryAction.sortMode` is added to the model, the text/icon extension and the
viewer action delegate, the same way `batchProcess` and `batchShare` were. The
viewer already has the `CollectionViewHooksScope.buildViewerAction` seam, but it
only exists while a hooked page is above the viewer; the pad therefore sits at
the one bottom-overlay insertion point in `EntryViewerStack`, next to the hook.

### Quiet operations

A sorting session applies one file per tap. The blocking `ReportOverlay` and the
success snackbar of the normal move would turn that into a modal flow, so
`doQuickMove` gained `quiet`. The quiet path consumes the same stream, runs the
same `source.updateAfterMove`, dispatches the same `EntryMovedNotification` and
calls the same `onMoveOutcome`/`onOpsProcessed`; only `showOpReport` and the
snackbar are skipped. The batch callers keep the default `quiet: false`.

`SingleEntryEditorMixin.edit` gained `quiet` and now returns whether the
operation changed anything. The permission check, the entry refresh and the
filter-summary invalidation are unchanged; the generic snackbar is the only thing
suppressed.

The quiet move also skips the name-conflict choice dialog and uses the default
`NameConflictStrategy.rename`, so a busy folder cannot turn a one-tap sort into a
modal question. A conflict therefore renames the file instead of overwriting it;
the step's result URI records the name the MediaStore assigned.

## 3. Data model

### Pad

```
TriagePad { id, name, buttons[] }
TriageButton { id, label, action }
TriageAction { kind, target?, rating?, favourite?, tags? }
```

`label` is optional; an empty label renders the action's short name (folder
basename, tag, star count). The pad is one ordered list; the viewer renders that
order and the editor's drag is the only reorder.

Kinds offered in the editor: `moveTo`, `addTag`, `removeTag`, `setRating`,
`favourite`, `deleteToBin`, `keep`. `skip` is the fixed button. `restoreTags`,
`restoreRating`, `restoreFavourite` and `restoreFromBin` are inverse-only kinds
and are never offered.

### Persistence

`appMeta` keys, not a new table:

- `triage.pads.v1` — JSON array of pads;
- `triage.defaultPadId` — the pad a new session starts with;
- `triage.undoLimit` — 20/50/100/200, default 100.

Pads are fork-owned configuration, so they must not live in the settings engine
that can be switched between v1 and v2. `appMeta` already exists, which keeps the
feature free of a schema migration; a dedicated table becomes worthwhile only if
pads grow history of their own.

### Step and session

```
TriageStep { id, entryUri, entryPath?, entryName, action, inverse?,
             resultUri?, resultPath?, createdAt, status }
TriageSession { pad, undoLimit, history[], counts{}, kept, skipped, busy }
```

`TriageSession` is a `ChangeNotifier` held by `EntryViewerStack`. It is disposed
when the pad closes or the viewer is popped. The journal is deliberately not
persisted: a step restored after a restart cannot be verified against files that
another app may have moved.

`_prune` drops the oldest history row when the window is exceeded. The inverse
is a value, not a closure, so the history is serializable if persistence is
added later.

## 4. Undo invariants

1. **Strict LIFO.** The undo action takes `lastApplied`, the newest applied step.
   If it has no inverse, undo is disabled. Reaching past it would let an older
   step and a newer step disagree about the same file.
2. **Resolve by result URI.** A move changes the MediaStore identity, so undo
   resolves the entry from `resultUri` (falling back to `entryUri`) through
   `localMediaDb`, not from the in-memory row the pad started with.
3. **Verify before acting.** Undo of a move succeeds without a write when the
   entry is already back in the target folder. A missing entry fails the undo
   and keeps the step applied.
4. **Failure does not pop the stack.** The step stays applied; the user can retry
   or leave it. The history sheet shows it as applied.
5. **Undone stays visible.** The history keeps the row with status `undone`; the
   undo stack no longer offers it.

### Why no redo

Redo would have to re-apply a move or a metadata write that may now conflict with
a newer step. The manual version does not need it; a future redo must first prove
the file state still matches.

## 5. Viewer integration

- `EntryViewerStack` holds `TriageSession? _triageSession`.
- `TriageStartNotification` sets it; `TriageStopNotification` disposes it.
- While it is set, the bottom overlay renders `TriagePad` instead of
  `ViewerBottomOverlay`. The top overlay, pager, video and info page are
  untouched.
- The pad receives the current `mainEntry` and `collection` from the bottom
  overlay's existing `ValueListenableBuilder`, so it follows page changes.
- After a move/delete the pad waits 250 ms and advances only when
  `widget.entry.uri` is still the entry it acted on. A move out of a stored album
  already shifted the page through `EntryMovedNotification`; advancing again
  would skip the next file.

## 6. Guards

- `EntryAction.sortMode` visibility: `canWrite`, a non-null collection and
  `entry.canEdit`; trashed entries are excluded by the existing trashed branch.
- `visibleRangeLocksEntryAction(.sortMode)` withholds the action when either
  move or edit is locked.
- `deleteToBin` is offered only when `settings.enableBin` is true; permanent
  delete is never a pad action.
- Stacks are excluded: a stack card represents several files, and a move would
  only move its representative. Applying one decision to the whole stack is
  open work, not a silent partial move.
- Tag/rating writes can fail on formats without writable metadata; a failed edit
  returns `false` and the pad stays on the entry.

## 7. Anti-patterns

- Do not add these actions to `BatchToolKind`: batch is a pixel pipeline, sorting
  is a decision stream.
- Do not reimplement move in the slice. `doQuickMove` owns the MediaStore write,
  permission flow, name conflicts and source update.
- Do not auto-apply a suggestion. The manual version has no AI; a future
  suggestion layer is a separate `TriageSuggestionSource` and never moves files.
- Do not persist the journal by accident. Persistence needs the verification
  rules above, not just a new table.
- Do not undo a non-newest step. Strict LIFO is what makes the inverses safe.
