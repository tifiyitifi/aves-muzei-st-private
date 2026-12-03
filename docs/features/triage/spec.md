# Triage — spec

Requirements as EARS sentences. One observable behaviour per sentence.

## Starting and stopping

- WHEN the user chooses Triage from the viewer menu, THE SYSTEM SHALL show the floating wheel for the current collection and keep the current entry visible.
- WHEN the viewer has no collection (for example a viewer opened from a result page), THE SYSTEM SHALL not start a session and SHALL explain that a gallery view is required.
- WHEN the user exits the session, THE SYSTEM SHALL keep every applied action and SHALL keep the undo journal for the next session.
- WHEN the user exits with at least one decision, THE SYSTEM SHALL ask for confirmation before closing the wheel.

## The wheel

- WHEN the session starts, THE SYSTEM SHALL show a draggable hub at the pad's saved position, inside the lower half of the screen.
- WHEN the wheel is shown, THE SYSTEM SHALL put undo on the hub's left and keep on its right, and SHALL keep both visible whether the fan is open or closed.
- WHEN the user taps the hub, THE SYSTEM SHALL expand or collapse the preset buttons along an arc toward the screen centre, above the session controls and outside the hub's side actions.
- WHEN the pad has several rings, THE SYSTEM SHALL use each ring's own button count and place each ring at a larger radius.
- WHEN two preset buttons would be closer than one diameter plus one gap, THE SYSTEM SHALL increase the ring radius or shrink the whole fan instead of letting them overlap.
- WHEN the fan does not fit the safe area, THE SYSTEM SHALL scale every radius and the button diameter together and SHALL keep every button on screen.
- WHEN the hub is on the right half, THE SYSTEM SHALL put the settings, history and exit buttons in a row below it toward the centre, and SHALL mirror the row when the hub is on the left half.
- WHEN at least one bound button stays on the entry, THE SYSTEM SHALL add Next to that row nearest the hub.
- WHEN the user long-presses a preset button, THE SYSTEM SHALL start moving that button instead of opening settings.
- WHEN the user drags a preset button, THE SYSTEM SHALL clamp it to the fan sector and to the safe radius.
- WHEN the dragged button would overlap another button, THE SYSTEM SHALL push it clear or keep the last valid position.
- WHEN the user releases a moved button, THE SYSTEM SHALL save its placement to the pad.
- WHEN a slot has no saved placement, THE SYSTEM SHALL use the automatic fan position for that slot.
- WHEN a saved placement no longer fits after a layout or screen change, THE SYSTEM SHALL fall back to the automatic slot.
- WHEN the user resets the positions, THE SYSTEM SHALL clear every saved placement.
- WHEN the user taps settings, THE SYSTEM SHALL open the pad page directly.
- WHEN the user taps history, THE SYSTEM SHALL open the undo journal.
- WHEN a slot has no preset, THE SYSTEM SHALL show an empty slot instead of a button; an empty slot can be tapped to open the pad page.
- WHEN a preset was deleted, THE SYSTEM SHALL show the slot as unavailable and SHALL not run it.

## Applying a preset

- WHEN the user taps a preset button, THE SYSTEM SHALL apply that preset's enabled action chain to the entry currently shown.
- WHEN the chain has no pixel action, THE SYSTEM SHALL apply the file and metadata actions directly to the source, without copying it into the results folder first.
- WHEN the chain has pixel actions, THE SYSTEM SHALL run one native batch job and SHALL apply the file and metadata actions to the produced file.
- WHEN a button whose advance is on succeeds, THE SYSTEM SHALL advance to the next entry.
- WHEN a button whose advance is off succeeds and the entry stays in the collection, THE SYSTEM SHALL stay on the entry and SHALL offer Next.
- WHEN the action removes the entry from the current collection, THE SYSTEM SHALL let the viewer's move notification advance and SHALL NOT advance a second time; a stay setting SHALL NOT keep an entry that is no longer in the collection.
- WHEN the action fails, THE SYSTEM SHALL keep the current entry and SHALL report the failure.
- WHEN the entry is already in the requested state, THE SYSTEM SHALL count the preset and SHALL advance only when that button's advance is on, without adding an undo step.
- WHEN the user taps Next after a decision on the current entry, THE SYSTEM SHALL advance and SHALL NOT count the entry as skipped.
- WHEN the user taps Next without a decision on the current entry, THE SYSTEM SHALL advance and count the entry as skipped.
- WHEN the user taps Keep, THE SYSTEM SHALL count the entry as reviewed and SHALL advance.
- WHEN an action needs storage permission, THE SYSTEM SHALL use the same permission and conflict handling as the normal viewer move.

## Presets and actions

- WHEN the wheel shows a slot, THE SYSTEM SHALL run the batch preset bound to that slot, not a private copy of its chain.
- WHEN a preset's chain contains a move, THE SYSTEM SHALL move the file to the configured album and SHALL remember the source folder as the inverse.
- WHEN a preset's chain contains a copy, THE SYSTEM SHALL copy the file and SHALL remember the copy as removable.
- WHEN a preset's chain contains a tag, rating or favourite action, THE SYSTEM SHALL write the new value and SHALL remember the previous value as the inverse.
- WHEN a preset's chain contains a bin action, THE SYSTEM SHALL move the source to the bin and SHALL remember the source folder as the inverse.
- WHEN the bin is disabled, THE SYSTEM SHALL not offer the bin action and SHALL grey a preset that contains it.
- WHEN a preset contains a move to the folder the file is already in, THE SYSTEM SHALL skip that move and SHALL still apply the rest of the chain.

## Undo and history

- WHEN a step is applied, THE SYSTEM SHALL write it to the journal and SHALL keep it after the session ends.
- WHEN a session starts, THE SYSTEM SHALL reload the journal and SHALL keep at most the configured number of newest steps.
- WHEN a session reloads the journal while the previous session is still writing it, THE SYSTEM SHALL wait for the queued write before reading.
- WHEN the user undoes, THE SYSTEM SHALL take back the newest applied step first.
- WHEN the user chooses undo-to-here on an older row, THE SYSTEM SHALL take back every applied step newer than it first, in order, and then that row.
- WHEN a step in the walk has no inverse, THE SYSTEM SHALL stop before it instead of skipping it.
- WHEN an undo fails, THE SYSTEM SHALL keep the step applied and SHALL report the failure.
- WHEN an undo succeeds, THE SYSTEM SHALL mark that step undone and SHALL keep it visible in the history.
- WHEN a step can no longer be undone, THE SYSTEM SHALL offer to forget it, SHALL keep its history row and SHALL stop it from blocking older steps.
- WHEN the user opens the history, THE SYSTEM SHALL list the steps newest first with their preset, entry, time and status.
- WHEN the newest applied step cannot be undone, THE SYSTEM SHALL show a warning in the history and SHALL suggest a copy or a move.

## Pads

- WHEN the first session starts without a pad, THE SYSTEM SHALL seed one ring of three move buckets (`sample move 1`, `sample move 2`, `sample move 3`) under the batch results folder.
- WHEN the user saves a pad, THE SYSTEM SHALL make it available to the next session.
- WHEN a session is running, THE SYSTEM SHALL keep the pad snapshot it started with.
- WHEN the user changes a button's advance setting, THE SYSTEM SHALL save it with that pad slot, not with the batch preset.
- WHEN the user saves a pad, THE SYSTEM SHALL keep each button's advance setting with its slot.
- WHEN the user resizes the wheel, THE SYSTEM SHALL keep the advance setting of every surviving slot.
- WHEN the user opens a slot's dropdown, THE SYSTEM SHALL let them bind another preset, start a new preset or open the bound preset's chain without leaving the page.
- WHEN the user changes one ring's button count, THE SYSTEM SHALL keep the bindings of every other ring in place.
- WHEN a pad has no preset, THE SYSTEM SHALL still show the wheel and a way to configure it.
- WHEN the user deletes the last pad, THE SYSTEM SHALL refuse and keep at least one pad.
- WHEN a new pad is saved, THE SYSTEM SHALL make it the default if no default exists.
- WHEN the user drags the hub, THE SYSTEM SHALL save its position to the pad.

## Safety

- WHEN the viewer action is not writable, THE SYSTEM SHALL hide Triage.
- WHEN the visible range locks move or edit, THE SYSTEM SHALL hide Triage.
- WHEN the entry is in the bin, THE SYSTEM SHALL not offer Triage for it.
- WHEN the entry is a stack of several files, THE SYSTEM SHALL not offer Triage in the manual version, because a move would touch only the representative.
- WHEN the user asks to delete, THE SYSTEM SHALL not offer permanent deletion; the bin action is the only destructive one.
