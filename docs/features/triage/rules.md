# Triage — rule register

One row per case the triage wheel has to get right. Behaviour is normative;
`design.md` holds the invariants behind it.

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
| PAD-4 | Layout bounds | A layout with out-of-range values | WHEN a layout is edited, THE SYSTEM SHALL clamp rings, per-ring counts, arc span and anchor to the supported range | the view assumes those ranges when it computes positions | `F:triage_pad_test#the layout clamps values that would break the wheel` |
| PAD-5 | Empty slot | A slot with no preset | WHEN a slot is empty, THE SYSTEM SHALL not count it as a button | an empty slot is a place to bind, not an action | `F:triage_pad_test#an empty slot is not counted as a button` |
| PAD-6 | Ring independence | A pad with two rings and a different count on one of them | WHEN a ring's count changes, THE SYSTEM SHALL keep the bindings of every other ring in place | a resize must not shuffle a ring the user did not touch | `F:triage_pad_test#changing one ring does not move another ring's presets` |
| PAD-7 | Legacy ring counts | A pad saved with one count for every ring | WHEN a legacy pad is read, THE SYSTEM SHALL spread that count over each of its rings | a pad from before per-ring counts must keep its buttons | `F:triage_pad_test#a pad saved with one count per ring spreads it over every ring` |
| PAD-8 | Placement round trip | A pad with manual placements | WHEN a pad is serialized and read back, THE SYSTEM SHALL preserve each manual placement | placements are the user's layout, not session state | `F:triage_pad_test#a pad preserves manual slot placements through its JSON` |
| PAD-9 | Placement resize | A pad with manual placements and a changed ring count | WHEN the wheel shape changes, THE SYSTEM SHALL keep the manual placements of the surviving slots | a resize must not throw away the user's layout | `F:triage_pad_test#resizing a layout keeps the manual placements of the surviving slots` |
| PAD-10 | Placement legacy | A pad saved before manual placements | WHEN a pad has no placements, THE SYSTEM SHALL use the automatic fan | old pads must still open with the same wheel | `F:triage_pad_test#a pad saved before manual placements reads them as automatic` |
| PAD-11 | Placement clamp | A stored placement outside the supported angle or radius | WHEN a placement is read, THE SYSTEM SHALL clamp it to the supported range | a corrupt or legacy value must not break the fan | `F:triage_pad_test#a stored placement outside the fan is clamped` |
| PAD-12 | Reset positions | A pad with manual placements | WHEN the user resets the positions, THE SYSTEM SHALL clear every placement and use the automatic fan | a manual layout needs a way back | `F:triage_pad_test#resetting the placements returns the wheel to the automatic fan` |
| PAD-13 | Per-button advance | A pad with mixed advance flags | WHEN a pad is serialized and read back, THE SYSTEM SHALL preserve each button's advance flag | the flow belongs to the button, not one global switch | `F:triage_pad_test#a pad preserves per-button advance flags through its JSON` |
| PAD-14 | Legacy advance | A pad saved before per-button advance | WHEN a legacy pad is read, THE SYSTEM SHALL take the old global auto-advance value for every button, and an explicit list SHALL win over that default | upgrading must not change the flow | `F:triage_pad_test#a legacy pad takes the global auto-advance value for every button`; `F:triage_pad_test#an explicit advance list wins over the legacy default` |
| PAD-15 | Advance resize | A pad with mixed advance flags and a changed ring | WHEN the wheel shape changes, THE SYSTEM SHALL keep each surviving slot's advance flag | a resize must not reset a button's flow | `F:triage_pad_test#resizing keeps each button's advance flag in its ring` |
| PAD-16 | Next need | A pad whose only stay flag is on an empty slot | WHEN the wheel decides whether to offer Next, THE SYSTEM SHALL only consider bound buttons | an empty slot is a place to bind, not an action | `F:triage_pad_test#only a bound stay button asks for Next` |

## Wheel geometry

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| FAN-1 | Ring density | A ring holding 2 to 6 buttons | WHEN the fan is laid out, THE SYSTEM SHALL space every pair of neighbours in a ring by at least one button diameter plus one gap | four to six buttons used to be stacked on one radius | `F:triage_fan_test#ring radii keep the buttons of a ring apart` |
| FAN-2 | Ring separation | A wheel with three rings | WHEN the rings are stacked, THE SYSTEM SHALL keep them at least one diameter plus one gap apart | an outer ring must never sit on the inner one | `F:triage_fan_test#rings are spaced so they cannot overlap` |
| FAN-3 | Uniform fit | A layout wider than the screen can offer | WHEN the fan does not fit, THE SYSTEM SHALL scale every radius and the button diameter together instead of clamping one button inward | a per-button clamp is exactly what makes buttons collide | `F:triage_fan_test#a fan fitted to a small screen shrinks the buttons instead of overlapping them` |
| FAN-4 | Quarter turn | The arc span setting | WHEN the span is set, THE SYSTEM SHALL keep it between 60 and 90 degrees | the fan must stay clear of the controls below the hub | `F:triage_pad_test#the layout clamps values that would break the wheel` |
| FAN-5 | Automatic default | A slot with no manual placement | WHEN a slot has no manual placement, THE SYSTEM SHALL use the automatic fan position | the initial wheel is still the automatic fan | `F:triage_fan_test#a slot without a manual placement keeps its automatic position` |
| FAN-6 | Manual position | A slot with a valid manual placement | WHEN a placement is valid, THE SYSTEM SHALL draw the button at its stored angle and radius | the user's placement is the layout | `F:triage_fan_test#a manual placement is applied at its angle and radius` |
| FAN-7 | Placement fallback | A stored placement on top of another button | WHEN a stored placement would overlap, THE SYSTEM SHALL keep the automatic slot instead | an old placement must not make the wheel overlap | `F:triage_fan_test#a stored placement that would overlap falls back to the automatic slot` |
| FAN-8 | Manual no overlap | A wheel mixing manual and automatic slots | WHEN every slot is resolved, THE SYSTEM SHALL keep every pair at least one diameter plus one gap apart | the manual layer must preserve the automatic guarantee | `F:triage_fan_test#manual placements and the automatic slots never overlap` |
| FAN-9 | Placement sector | A placement outside the current fan angle | WHEN a placement is resolved, THE SYSTEM SHALL clamp it inside the arc | a stored angle may outlive a smaller span | `F:triage_fan_test#a manual placement outside the fan is clamped to the sector` |
| FAN-10 | Placement radius | A placement beyond the safe radius | WHEN a placement is resolved, THE SYSTEM SHALL clamp it to the safe radius | a stored radius may outlive a smaller screen | `F:triage_fan_test#a manual placement beyond the safe radius is clamped` |
| FAN-11 | Drag sector | A drag outside the fan | WHEN the user drags outside the sector, THE SYSTEM SHALL clamp the button to the arc and radius bounds | the finger may leave the fan | `F:triage_slot_drag_test#a drag candidate is clamped to the fan sector` |
| FAN-12 | Drag hub clearance | A drag onto the hub | WHEN the drag target is inside the hub clearance, THE SYSTEM SHALL push it to the inner radius | the button must stay outside the hub and its side actions | `F:triage_slot_drag_test#a drag candidate inside the hub is pushed to the inner radius` |
| FAN-13 | Drag push | A drag onto a neighbour | WHEN the drag target would overlap, THE SYSTEM SHALL push it clear | the user can slide around a neighbour | `F:triage_slot_drag_test#a drag candidate that would overlap is pushed out` |
| FAN-14 | Drag reject | A drag with no clear position | WHEN the pushed target still overlaps, THE SYSTEM SHALL reject it and keep the last valid position | a drag must never create an overlap | `F:triage_slot_drag_test#a drag candidate that still overlaps after pushing is rejected` |

## Session and undo

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SES-1 | LIFO | Two applied steps | WHEN the user undoes, THE SYSTEM SHALL take the newest applied step first | older inverses assume the newer ones are still applied | `F:triage_session_test#undo takes the newest step first` |
| SES-2 | Window limit | Three steps and a limit of two | WHEN the history exceeds the window, THE SYSTEM SHALL drop the oldest step | the window is the promise, not an unbounded log | `F:triage_session_test#the undo window keeps only the configured number of steps` |
| SES-3 | Keep and skip | The session controls | WHEN the user keeps or skips, THE SYSTEM SHALL count it and SHALL NOT add an undo step | no file changed, so there is nothing to take back | `F:triage_session_test#keep and skip advance the counters without adding an undo step` |
| SES-4 | Undone history | A step marked undone | WHEN a step is undone, THE SYSTEM SHALL remove it from the undo stack and SHALL keep it in the history | the user must still see what happened | `F:triage_session_test#an undone step leaves the undo stack but stays in the history` |
| SES-5 | Blocked undo | A newer step without a change on top of an undoable one | WHEN the newest applied step has no inverse, THE SYSTEM SHALL disable undo | reaching past it would leave the file states disagreeing | `F:triage_session_test#a newer step without a change blocks undo` |
| SES-6 | No-op counting | A preset whose target state already holds | WHEN a preset changes nothing, THE SYSTEM SHALL count it and SHALL NOT add a history row | the user still made a decision | `F:triage_session_test#a no-op preset is counted but adds no history` |
| SES-7 | Pad snapshot | A running session whose pad is resized | WHEN a session runs, THE SYSTEM SHALL keep the pad snapshot it started with | the user may edit the next pad while triaging | `F:triage_session_test#the pad snapshot survives a slot count change` |
| SES-8 | Journal write | Every applied step | WHEN a step is applied, THE SYSTEM SHALL write the journal | leaving the viewer must not lose the undo | `F:triage_session_test#an applied step is written to the journal` |
| SES-9 | Undo plan | The user picks an older row | WHEN the user undoes to a step, THE SYSTEM SHALL walk the newer applied steps first and take each one back in turn | strict LIFO, several steps at a time | `F:triage_session_test#the undo plan walks from the newest step down to the chosen one` |
| SES-10 | Plan block | A step without an inverse between the target and the newest | WHEN the plan reaches a step without an inverse, THE SYSTEM SHALL stop before it | skipping it would undo against a file a newer action already changed | `F:triage_session_test#the undo plan stops before a step without an inverse` |
| SES-11 | Forget | A step whose inverse can no longer run | WHEN the user forgets it, THE SYSTEM SHALL stop it from blocking older steps and SHALL keep the row visible | a persistent journal must not jam forever | `F:triage_session_test#a forgotten step stops blocking older steps` |
| SES-12 | Step round trip | A stored step | WHEN a step is written and read back, THE SYSTEM SHALL preserve its chain, inverse plan, URIs and status | the next session undoes from the stored plan | `F:triage_session_test#a step round-trips through its JSON` |
| SES-13 | Journal read ordering | A session starting while the previous save is still flushing | WHEN the journal is read, THE SYSTEM SHALL wait for the queued write first | the fire-and-forget save can otherwise be overwritten by the stale list it replaced | `F:triage_history_service_test#a read waits for the snapshot the previous session queued` |
| UND-1 | Source move inverse | A move of a user's file | WHEN a source is moved, THE SYSTEM SHALL remember its folder so undo can move it back | the file is the user's, not an output | `F:batch_entry_actions_test#a source move is undone by moving it back` |
| UND-2 | Copy inverse | A copy action | WHEN a copy is made, THE SYSTEM SHALL remember the copy for removal | the original is untouched; removing the copy restores the previous state | `F:batch_entry_actions_test#a copy is undone by deleting the copy` |
| UND-3 | Output move inverse | A produced output that is then moved | WHEN a processed output is moved, THE SYSTEM SHALL remember the final file for removal, not a move back to the results folder | the output is ours to delete | `F:batch_entry_actions_test#a produced output that is then moved is undone by deleting the final file` |
| UND-4 | No directory | A source without a known directory | WHEN a move has no source directory, THE SYSTEM SHALL record the step without an inverse | guessing a folder would undo to the wrong place | `F:batch_entry_actions_test#a move without a source directory has no inverse` |

## Batch action stages

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| ACT-1 | Dart actions | A chain with move, copy, tag, rating and trash | WHEN an action is not pixel work, THE SYSTEM SHALL classify it as placement, metadata or trash | the native pipeline can only do pixel tools | `F:batch_action_test#file and metadata actions run in Dart, pixel tools stay native` |
| ACT-2 | Native filter | A chain mixing rotate with move and tag | WHEN a job is built, THE SYSTEM SHALL send only pixel tools to the native registry | an unknown native id fails the item | `F:batch_action_test#never sends a Dart action to the native tool registry` |
| ACT-3 | Default buckets | The triage seed rows | WHEN a fresh install opens the wheel, THE SYSTEM SHALL seed move presets `sample move 1`, `sample move 2` and `sample move 3` under `Pictures/aves_batch_results/sample move 1..3` | the manual wheel must be usable before configuration, and the labels must say what the buckets do | `F:batch_result_store_test#seeds the three defaults and the three triage buckets once in one global list`; `F:batch_result_store_test#upgrades an untouched triage seed to the sample move label and folder` |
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
| RUN-5 | Stay button | A button with advance off | WHEN the user applies a preset from a button that stays and the entry remains, THE SYSTEM SHALL stay on the entry and show Next | some users want to inspect the result | `M` |
| RUN-6 | Fan orientation | The hub dragged across the lower half | WHEN the hub moves, THE SYSTEM SHALL keep the fan oriented toward the screen centre, above the session controls and inside the safe area | the thumb arc must stay usable and never overlap the controls | `M` |
| RUN-7 | Missing preset | A slot bound to a deleted preset | WHEN the preset is gone, THE SYSTEM SHALL show the slot as unavailable and not run it | a dangling id must not crash or apply a wrong chain | `M` |
| RUN-8 | Controls row | The hub at either side | WHEN the hub is on the right half, THE SYSTEM SHALL put settings, history and exit in a row below it toward the centre, mirror the row on the left half, and add Next nearest the hub when at least one bound button stays | the controls must be reachable by the same thumb as the presets | `M` |
| RUN-9 | Side actions | The wheel at rest | WHEN the wheel is shown, THE SYSTEM SHALL keep undo on the hub's left and keep on its right, open or closed, instead of a bottom pill | the two most frequent decisions should sit under the thumb | `M` |
| RUN-10 | Fan clearance | The side actions | WHEN the fan is laid out, THE SYSTEM SHALL start it outside the hub's side actions | a preset button must never cover undo or keep | `M` |
| RUN-11 | Long-press drag | A preset button | WHEN the user long-presses a preset button, THE SYSTEM SHALL move it with the finger and SHALL NOT open settings | the long press is the placement gesture; settings has its own button | `M` |
| RUN-12 | Placement persistence | A moved button, then a restart | WHEN the user moves a button and restarts the app, THE SYSTEM SHALL keep its placement | the layout is configuration, not session state | `M` |
| RUN-13 | Next after a decision | A stay button, then Next | WHEN the user presses Next after a decision on the current entry, THE SYSTEM SHALL advance and SHALL NOT count the entry as skipped | the entry was already sorted, so the summary must not call it skipped | `M` |
| RUN-14 | Keep advances | The keep button | WHEN the user taps Keep, THE SYSTEM SHALL count the entry as reviewed and advance | keep is the reviewed-and-continue decision | `M` |

## Viewer and settings UI

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| UI-1 | Entry point | The viewer menu | WHEN Triage is chosen, THE SYSTEM SHALL show the floating wheel and hide the normal bottom action row | the wheel is the only surface during a session | `M` |
| UI-2 | Exit | A session with decisions | WHEN the user exits, THE SYSTEM SHALL confirm and then close the wheel, keeping the journal | the applied actions and their undo stay available | `M` |
| UI-3 | History | The history sheet | WHEN the history opens, THE SYSTEM SHALL list the steps newest first and offer undo-to-here on every applied row the plan can reach | strict LIFO, made visible and multi-step | `M` |
| UI-4 | Non-undoable warning | A step whose inverse failed to build | WHEN a step cannot be undone, THE SYSTEM SHALL show a warning, offer to forget it and suggest a copy or a move | the user must not assume every step is reversible | `-:history/feedback interaction, no host fixture` |
| UI-5 | Last pad | Deleting the only pad | WHEN the user tries to delete the last pad, THE SYSTEM SHALL refuse | the viewer needs at least one pad | `-:settings page interaction, no host fixture` |
| UI-6 | Preset binding | The pad page | WHEN the user opens a slot's dropdown, THE SYSTEM SHALL let them bind another preset, open the preset editor or start a new preset without leaving the page | the chain editor is owned by Batch; binding stays one level deep | `-:widget interaction, no host fixture` |
| UI-7 | Hub drag | A drag that ends near a side | WHEN the hub is released near a side, THE SYSTEM SHALL snap horizontally and save the position, and SHALL keep it in the lower half | the wheel must stay reachable for the thumb | `M` |
| UI-8 | Edit pad first level | The wheel's settings button | WHEN the user taps settings, THE SYSTEM SHALL open the pad page directly, with the session settings below one divider | the pad was buried behind a settings list | `-:navigation, device` |
| UI-9 | Drag on the wheel | A long-pressed preset button | WHEN the user drags and releases, THE SYSTEM SHALL save the placement and draw the button at its resolved position | the wheel is the placement surface | `M` |
| UI-10 | Reset positions | The pad page | WHEN the user resets the positions, THE SYSTEM SHALL clear every placement | a manual layout needs a way back | `F:triage_pad_test#resetting the placements returns the wheel to the automatic fan`; `M` |
| UI-11 | Button advance toggle | The pad page | WHEN the user toggles a slot's advance setting, THE SYSTEM SHALL save it with the pad and show the state on the row | the setting belongs to the button and must be visible before a session | `M` |
| UI-12 | Stay marker | The wheel | WHEN a bound button stays, THE SYSTEM SHALL mark it and explain the stay in its tooltip | the user must see which buttons stop the flow | `M` |

## Safety

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| SAFE-1 | Read-only | A read-only, browse-only or locked range | WHEN the viewer action is not writable, THE SYSTEM SHALL hide Triage | the existing viewer guard already defines writability | `-:delegate visibility, device` |
| SAFE-2 | Bin gate | A disabled bin | WHEN the bin is disabled, THE SYSTEM SHALL not offer the bin action | a fast wheel must not become permanent deletion | `-:settings gate, device` |
| SAFE-3 | No automatic AI | A session with no suggestions | WHEN the session runs, THE SYSTEM SHALL only apply the preset the user tapped | AI suggestions are a later, separate decision | `-:by design; the slice has no AI` |
| SAFE-4 | Stack guard | A stack card | WHEN the entry is a stack of several files, THE SYSTEM SHALL not offer Triage | a move would only touch the representative | `-:delegate visibility, device` |
| SAFE-5 | No permanent delete | Any preset | WHEN the user sorts, THE SYSTEM SHALL not expose permanent deletion; only a copy or a produced output is removed by undo | the wheel must always leave the originals recoverable | `-:by design; trash is the only destructive action` |

## Persistence

| ID | Case | Evidence | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- | --- |
| PER-1 | No journal persistence | A restart after a session | ~~WHEN the app restarts, THE SYSTEM SHALL drop the undo journal~~ — superseded by PER-3 (`0008`) | a persisted inverse cannot be verified against files changed by other apps; the verification is now done at undo time | `-:superseded by PER-3; the journal survives a restart` |
| PER-2 | Pad persistence | A saved pad | WHEN the app restarts, THE SYSTEM SHALL still list the pad and its hub position | pads and layout are configuration, not session state | `-:AppMeta read, needs a database fixture` |
| PER-3 | Journal persistence | A journal written in one session | WHEN a new session starts, THE SYSTEM SHALL reload the stored steps, pruning them to the undo limit | the undo must survive leaving the viewer and a restart | `F:triage_session_test#the journal keeps only the configured number of steps` |
