# Sorting mode — rule register

One row per case the manual sorting wheel has to get right. Behaviour is
normative; `design.md` holds the invariants behind it.

Coverage tokens:

- `F:<test file stem>#<test name>` — the test exists and fails when the rule
  breaks. `scripts/check-triage-rules.ps1` resolves every token.
- `M` — needs a human on a device; the step is in `testing.md`.
- `-:<reason>` — deliberately unfalsified.

## Pad and layout model

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| PAD-1 | Pad round trip | A pad with presets, empty slots and a custom layout | WHEN a pad is serialized and read back, THE SYSTEM SHALL preserve id, name, layout and slot ids | `0003`: pads are the user's configuration and must survive a restart | `F:triage_pad_test#a pad round-trips through its JSON` |
| PAD-2 | Legacy pad | A pad saved by the first prototype (`buttons`, no slots) | WHEN a pad has no slots, THE SYSTEM SHALL start it from the three move buckets instead of an unusable wheel | the prototype's actions no longer exist | `F:triage_pad_test#a pad from the first prototype starts from the three seeded buckets` |
| PAD-3 | Resize | A pad with three bound presets and a wider layout | WHEN the ring or slot count changes, THE SYSTEM SHALL keep the bound presets in the remaining slots | resizing must not silently unbind a user's choices | `F:triage_pad_test#changing the layout resizes the slots and keeps the bound presets` |
| PAD-4 | Layout bounds | A layout with out-of-range values | WHEN a layout is edited, THE SYSTEM SHALL clamp rings, slots, arc span and anchor to the supported range | the view assumes those ranges when it computes positions | `F:triage_pad_test#the layout clamps values that would break the wheel` |
| PAD-5 | Empty slot | A slot with no preset | WHEN a slot is empty, THE SYSTEM SHALL not count it as a button | an empty slot is a place to bind, not an action | `F:triage_pad_test#an empty slot is not counted as a button` |

## Session and undo

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SES-1 | LIFO | Two applied steps | WHEN the user undoes, THE SYSTEM SHALL take the newest applied step first | older inverses assume the newer ones are still applied | `F:triage_session_test#undo takes the newest step first` |
| SES-2 | Window limit | Three steps and a limit of two | WHEN the history exceeds the window, THE SYSTEM SHALL drop the oldest step | the window is the promise, not an unbounded log | `F:triage_session_test#the undo window keeps only the configured number of steps` |
| SES-3 | Keep and skip | The session controls | WHEN the user keeps or skips, THE SYSTEM SHALL count it and SHALL NOT add an undo step | no file changed, so there is nothing to take back | `F:triage_session_test#keep and skip advance the counters without adding an undo step` |
| SES-4 | Undone history | A step marked undone | WHEN a step is undone, THE SYSTEM SHALL remove it from the undo stack and SHALL keep it in the history | the user must still see what happened | `F:triage_session_test#an undone step leaves the undo stack but stays in the history` |
| SES-5 | Blocked undo | A newer step without a change on top of an undoable one | WHEN the newest applied step has no inverse, THE SYSTEM SHALL disable undo | reaching past it would leave the file states disagreeing | `F:triage_session_test#a newer step without a change blocks undo` |
| SES-6 | No-op counting | A preset whose target state already holds | WHEN a preset changes nothing, THE SYSTEM SHALL count it and SHALL NOT add a history row | the user still made a decision | `F:triage_session_test#a no-op preset is counted but adds no history` |
| SES-7 | Pad snapshot | A running session whose pad is resized | WHEN a session runs, THE SYSTEM SHALL keep the pad snapshot it started with | the user may edit the next pad while sorting | `F:triage_session_test#the pad snapshot survives a slot count change` |
| UND-1 | Source move inverse | A move of a user's file | WHEN a source is moved, THE SYSTEM SHALL remember its folder so undo can move it back | the file is the user's, not an output | `F:batch_entry_actions_test#a source move is undone by moving it back` |
| UND-2 | Copy inverse | A copy action | WHEN a copy is made, THE SYSTEM SHALL remember the copy for removal | the original is untouched; removing the copy restores the previous state | `F:batch_entry_actions_test#a copy is undone by deleting the copy` |
| UND-3 | Output move inverse | A produced output that is then moved | WHEN a processed output is moved, THE SYSTEM SHALL remember the final file for removal, not a move back to the results folder | the output is ours to delete | `F:batch_entry_actions_test#a produced output that is then moved is undone by deleting the final file` |
| UND-4 | No directory | A source without a known directory | WHEN a move has no source directory, THE SYSTEM SHALL record the step without an inverse | guessing a folder would undo to the wrong place | `F:batch_entry_actions_test#a move without a source directory has no inverse` |

## Batch action stages

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| ACT-1 | Dart actions | A chain with move, copy, tag, rating and trash | WHEN an action is not pixel work, THE SYSTEM SHALL classify it as placement, metadata or trash | the native pipeline can only do pixel tools | `F:batch_action_test#file and metadata actions run in Dart, pixel tools stay native` |
| ACT-2 | Native filter | A chain mixing rotate with move and tag | WHEN a job is built, THE SYSTEM SHALL send only pixel tools to the native registry | an unknown native id fails the item | `F:batch_action_test#never sends a Dart action to the native tool registry` |
| ACT-3 | Default buckets | The triage seed rows | WHEN a fresh install opens the wheel, THE SYSTEM SHALL seed move presets `1`, `2` and `3` under the batch results folder | the manual wheel must be usable before configuration | `F:batch_result_store_test#seeds the three defaults and the three triage buckets once in one global list` |
| ACT-4 | No pixel copy | A plain move bucket | WHEN a chain has no pixel action, THE SYSTEM SHALL move the source directly and SHALL NOT copy it to the results folder first | a move must stay one file operation | `-:device timing; the runner short-circuits before the native job` |
| ACT-5 | Trash availability | A disabled bin | WHEN the bin is disabled, THE SYSTEM SHALL not enable a trash row or run a preset containing it | a fast wheel must not become permanent deletion | `-:settings gate, device` |
| ACT-6 | Same-folder move | A move to the file's current folder | WHEN a move target is the current folder, THE SYSTEM SHALL skip that move and still apply the rest of the chain | a no-op move must not fail a tag in the same preset | `-:runner branch, covered by the stage split` |

## Wheel runtime

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| RUN-1 | Move advances once | A move out of a stored album | WHEN a move removes the current entry, THE SYSTEM SHALL not advance a second time | the viewer's own move notification already shifts the page | `M` |
| RUN-2 | Move stays put | A move into another folder while the lens is all photos | WHEN the entry remains in the lens, THE SYSTEM SHALL advance after the source refresh | otherwise the user would have to swipe after every move | `M` |
| RUN-3 | Failure stays | A denied permission or a failed move | WHEN a preset fails, THE SYSTEM SHALL keep the current entry and report it | a failed move must not look sorted | `M` |
| RUN-4 | Quiet path | A one-file move | WHEN the wheel moves a file, THE SYSTEM SHALL not show the blocking report or the per-file snackbar | a one-tap flow must stay one tap | `M` |
| RUN-5 | Auto-advance off | The setting off | WHEN the user applies a preset with auto-advance off, THE SYSTEM SHALL stay on the entry and show Next | some users want to inspect the result | `M` |
| RUN-6 | Fan orientation | A hub dragged to each corner | WHEN the hub moves, THE SYSTEM SHALL keep the fan oriented toward the screen centre and inside the safe area | the thumb arc must stay usable | `M` |
| RUN-7 | Missing preset | A slot bound to a deleted preset | WHEN the preset is gone, THE SYSTEM SHALL show the slot as unavailable and not run it | a dangling id must not crash or apply a wrong chain | `M` |

## Viewer and settings UI

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| UI-1 | Entry point | The viewer menu | WHEN Sorting mode is chosen, THE SYSTEM SHALL show the floating wheel and hide the normal bottom action row | the wheel is the only surface during a session | `M` |
| UI-2 | Exit | A session with decisions | WHEN the user exits, THE SYSTEM SHALL confirm and then end the undo window | the window cannot survive the wheel | `M` |
| UI-3 | History | The history sheet | WHEN the history opens, THE SYSTEM SHALL list the applied preset steps newest first and offer undo only on the newest applied step | strict LIFO, made visible | `M` |
| UI-4 | Non-undoable warning | A step whose inverse failed to build | WHEN the newest applied step cannot be undone, THE SYSTEM SHALL show a warning and suggest a copy or a move | the user must not assume every step is reversible | `-:history/feedback interaction, no host fixture` |
| UI-5 | Last pad | Deleting the only pad | WHEN the user tries to delete the last pad, THE SYSTEM SHALL refuse | the viewer needs at least one pad | `-:settings page interaction, no host fixture` |
| UI-6 | Preset binding | The pad editor | WHEN the user taps a slot, THE SYSTEM SHALL let them pick a batch preset or open the batch preset editor | the chain editor is owned by Batch | `-:widget interaction, no host fixture` |
| UI-7 | Hub drag | A drag that ends near a corner | WHEN the hub is released near a corner, THE SYSTEM SHALL snap to it and save the position | the wheel must stay reachable for the thumb | `M` |

## Safety

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SAFE-1 | Read-only | A read-only, browse-only or locked range | WHEN the viewer action is not writable, THE SYSTEM SHALL hide Sorting mode | the existing viewer guard already defines writability | `-:delegate visibility, device` |
| SAFE-2 | Bin gate | A disabled bin | WHEN the bin is disabled, THE SYSTEM SHALL not offer the bin action | a fast wheel must not become permanent deletion | `-:settings gate, device` |
| SAFE-3 | No automatic AI | A session with no suggestions | WHEN the session runs, THE SYSTEM SHALL only apply the preset the user tapped | AI suggestions are a later, separate decision | `-:by design; the slice has no AI` |
| SAFE-4 | Stack guard | A stack card | WHEN the entry is a stack of several files, THE SYSTEM SHALL not offer Sorting mode | a move would only touch the representative | `-:delegate visibility, device` |
| SAFE-5 | No permanent delete | Any preset | WHEN the user sorts, THE SYSTEM SHALL not expose permanent deletion; only a copy or a produced output is removed by undo | the wheel must always leave the originals recoverable | `-:by design; trash is the only destructive action` |

## Persistence

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| PER-1 | No journal persistence | A restart after a session | WHEN the app restarts, THE SYSTEM SHALL drop the undo journal | a persisted inverse cannot be verified against files changed by other apps | `-:by design; in-memory session` |
| PER-2 | Pad persistence | A saved pad | WHEN the app restarts, THE SYSTEM SHALL still list the pad and its hub position | pads and layout are configuration, not session state | `-:AppMeta read, needs a database fixture` |
