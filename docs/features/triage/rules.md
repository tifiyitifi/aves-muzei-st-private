# Sorting mode — rule register

One row per case the manual sorting mode has to get right. Behaviour is
normative; `design.md` holds the invariants behind it.

Coverage tokens:

- `F:<test file stem>#<test name>` — the test exists and fails when the rule
  breaks. `scripts/check-triage-rules.ps1` resolves every token.
- `M` — needs a human on a device; the step is in `testing.md`.
- `-:<reason>` — deliberately unfalsified.

## Pad and action model

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| PAD-1 | Pad round trip | A pad with move and keep buttons | WHEN a pad is serialized and read back, THE SYSTEM SHALL preserve id, name, button order and every action | `0001`: pads are the user's configuration and must survive a restart | `F:triage_action_test#a pad survives a JSON round trip` |
| PAD-2 | Button order | Three buttons with different ids | WHEN a pad is read back, THE SYSTEM SHALL keep the order the editor saved | the viewer renders the list as-is | `F:triage_action_test#a pad keeps button order` |
| ACT-1 | Action round trip | Every action kind, including inverse-only kinds | WHEN an action is serialized and read back, THE SYSTEM SHALL preserve its kind and payload | the history and pads share one codec | `F:triage_action_test#an action survives a JSON round trip` |
| ACT-2 | Unknown action | A pad row names a kind this build does not know | WHEN an action cannot be parsed, THE SYSTEM SHALL drop it instead of guessing | a profile outlives a build | `F:triage_action_test#an unknown action is rejected instead of becoming a guess` |
| ACT-3 | Tag inverse | A tag edit's previous tag set | WHEN a tag step needs an inverse, THE SYSTEM SHALL carry the whole previous tag set | restoring only the touched tag would lose a concurrent removal | `F:triage_action_test#a tag step restores the previous tag set` |
| ACT-4 | Move inverse | A move action | WHEN a move is recorded, THE SYSTEM SHALL remember its destination so the inverse can name the source folder | the undo has to know where the file came from | `F:triage_action_test#a move action points at its destination` |

## Session and undo

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SES-1 | LIFO | Two applied steps | WHEN the user undoes, THE SYSTEM SHALL take the newest applied step first | older inverses assume the newer ones are still applied | `F:triage_session_test#undo takes the newest step first` |
| SES-2 | Window limit | Three steps and a limit of two | WHEN the history exceeds the window, THE SYSTEM SHALL drop the oldest step | the window is the promise, not an unbounded log | `F:triage_session_test#the undo window keeps only the configured number of steps` |
| SES-3 | Keep and skip | The fixed Skip and a Keep button | WHEN the user keeps or skips, THE SYSTEM SHALL count it and SHALL NOT add an undo step | no file changed, so there is nothing to take back | `F:triage_session_test#keep and skip advance the counters without adding an undo step` |
| SES-4 | Undone history | A step marked undone | WHEN a step is undone, THE SYSTEM SHALL remove it from the undo stack and SHALL keep it in the history | the user must still see what happened | `F:triage_session_test#an undone step leaves the undo stack but stays in the history` |
| SES-5 | Blocked undo | A newer step without an inverse on top of an undoable one | WHEN the newest applied step has no inverse, THE SYSTEM SHALL disable undo | reaching past it would leave the file states disagreeing | `F:triage_session_test#a newer step without an inverse blocks undo` |
| SES-6 | No-op counting | An action whose target state already holds | WHEN an action changes nothing, THE SYSTEM SHALL count it and SHALL NOT add a history row | the user still made a decision | `F:triage_session_test#a no-op action is counted but adds no history` |

## Runtime

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| RUN-1 | Move advances once | A move out of a stored album | WHEN a move removes the current entry, THE SYSTEM SHALL not advance a second time | the viewer's own move notification already shifts the page | `M` |
| RUN-2 | Move stays put | A move into another folder while the lens is all photos | WHEN the entry remains in the lens, THE SYSTEM SHALL advance after the source refresh | otherwise the user would have to swipe after every move | `M` |
| RUN-3 | Failure stays | A denied permission or a failed move | WHEN an action fails, THE SYSTEM SHALL keep the current entry and report it | a failed move must not look sorted | `M` |
| RUN-4 | Quiet path | A one-file move | WHEN the sorting pad moves a file, THE SYSTEM SHALL not show the blocking report or the per-file snackbar | a one-tap flow must stay one tap | `M` |
| RUN-5 | Tag failure | A format without writable metadata | WHEN a tag or rating write reports no changed data, THE SYSTEM SHALL not advance | a failed write is not a sorted file | `-:needs a platform metadata failure` |

## Viewer and settings UI

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| UI-1 | Entry point | The viewer menu | WHEN Sorting mode is chosen, THE SYSTEM SHALL show the pad and hide the normal bottom action row | the pad is the only surface during a session | `M` |
| UI-2 | Exit | A session with decisions | WHEN the user exits, THE SYSTEM SHALL confirm and then end the undo window | the window cannot survive the pad | `M` |
| UI-3 | History | The history button | WHEN the history opens, THE SYSTEM SHALL list the applied file steps newest first and offer undo only on the newest applied step | strict LIFO, made visible | `M` |
| UI-4 | Pad editor | A new pad with no buttons | WHEN the user saves a pad without buttons, THE SYSTEM SHALL refuse and keep the editor open | an empty pad has nothing to tap | `-:widget interaction, no host fixture` |
| UI-5 | Last pad | Deleting the only pad | WHEN the user tries to delete the last pad, THE SYSTEM SHALL refuse | the viewer needs at least one pad | `-:settings page interaction, no host fixture` |
| UI-6 | Seed | A fresh install | WHEN the first session starts without a pad, THE SYSTEM SHALL seed Keep, Favourite and five stars | the feature must be usable before configuration | `-:store seed, needs a database fixture` |

## Safety

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SAFE-1 | Read-only | A read-only, browse-only or locked range | WHEN the viewer action is not writable, THE SYSTEM SHALL hide Sorting mode | the existing viewer guard already defines writability | `-:delegate visibility, device` |
| SAFE-2 | Bin gate | A disabled bin | WHEN the bin is disabled, THE SYSTEM SHALL not offer the bin action | a fast pad must not become permanent deletion | `-:settings gate, device` |
| SAFE-3 | No automatic AI | A session with no pad suggestions | WHEN the session runs, THE SYSTEM SHALL only apply the button the user tapped | AI suggestions are a later, separate decision | `-:by design; the slice has no AI` |
| SAFE-4 | Stack guard | A stack card | WHEN the entry is a stack of several files, THE SYSTEM SHALL not offer Sorting mode | a move would only touch the representative | `-:delegate visibility, device` |

## Persistence

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| PER-1 | No journal persistence | A restart after a session | WHEN the app restarts, THE SYSTEM SHALL drop the undo journal | a persisted inverse cannot be verified against files changed by other apps | `-:by design; in-memory session` |
| PER-2 | Pad persistence | A saved pad | WHEN the app restarts, THE SYSTEM SHALL still list the pad | pads are configuration, not session state | `-:AppMeta read, needs a database fixture` |
