# Sorting mode — spec

Requirements as EARS sentences. One observable behaviour per sentence.

## Starting and stopping

- WHEN the user chooses Sorting mode from the viewer menu, THE SYSTEM SHALL show the floating wheel for the current collection and keep the current entry visible.
- WHEN the viewer has no collection (for example a viewer opened from a result page), THE SYSTEM SHALL not start a session and SHALL explain that a gallery view is required.
- WHEN the user exits the session, THE SYSTEM SHALL keep every applied action and SHALL end the undo window.
- WHEN the user exits with at least one decision, THE SYSTEM SHALL ask for confirmation before ending the window.

## The wheel

- WHEN the session starts, THE SYSTEM SHALL show a draggable hub at the pad's saved position, snapped to a corner when dragged near one.
- WHEN the user taps the hub, THE SYSTEM SHALL expand or collapse the preset buttons along a half arc oriented toward the screen centre.
- WHEN the pad has more than one ring, THE SYSTEM SHALL place each ring at a larger radius and keep every button inside the safe area.
- WHEN a slot has no preset, THE SYSTEM SHALL show an empty slot instead of a button; an empty slot can be tapped to open the settings.
- WHEN a preset was deleted, THE SYSTEM SHALL show the slot as unavailable and SHALL not run it.
- WHEN the window is too narrow for an outer ring, THE SYSTEM SHALL clamp that ring's radius instead of drawing the button off screen.

## Applying a preset

- WHEN the user taps a preset button, THE SYSTEM SHALL apply that preset's enabled action chain to the entry currently shown.
- WHEN the chain has no pixel action, THE SYSTEM SHALL apply the file and metadata actions directly to the source, without copying it into the results folder first.
- WHEN the chain has pixel actions, THE SYSTEM SHALL run one native batch job and SHALL apply the file and metadata actions to the produced file.
- WHEN the action succeeds and auto-advance is on, THE SYSTEM SHALL advance to the next entry.
- WHEN auto-advance is off, THE SYSTEM SHALL stay on the entry and SHALL offer Next.
- WHEN the action removes the entry from the current collection, THE SYSTEM SHALL let the viewer's move notification advance and SHALL NOT advance a second time.
- WHEN the action fails, THE SYSTEM SHALL keep the current entry and SHALL report the failure.
- WHEN the entry is already in the requested state, THE SYSTEM SHALL count the preset and advance without adding an undo step.
- WHEN the user taps Next, THE SYSTEM SHALL advance and count the entry as skipped.
- WHEN the user taps Keep, THE SYSTEM SHALL count the entry as reviewed and SHALL advance only when auto-advance is on.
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

- WHEN the user undoes, THE SYSTEM SHALL take back the newest applied step first.
- WHEN the newest applied step has no inverse, THE SYSTEM SHALL disable undo instead of reaching past it.
- WHEN an undo succeeds, THE SYSTEM SHALL mark that step undone and SHALL keep it visible in the history.
- WHEN an undo fails, THE SYSTEM SHALL keep the step applied and SHALL report the failure.
- WHEN the number of steps exceeds the configured limit, THE SYSTEM SHALL drop the oldest step.
- WHEN the user opens the history, THE SYSTEM SHALL list the applied preset steps newest first with their preset, entry, time and status.
- WHEN the newest applied step cannot be undone, THE SYSTEM SHALL show a warning in the history and SHALL suggest a copy or a move.

## Pads

- WHEN the first session starts without a pad, THE SYSTEM SHALL seed one ring of three move buckets (`1`, `2`, `3`) under the batch results folder.
- WHEN the user saves a pad, THE SYSTEM SHALL make it available to the next session.
- WHEN a session is running, THE SYSTEM SHALL keep the pad snapshot it started with.
- WHEN a pad has no preset, THE SYSTEM SHALL still show the wheel and a way to configure it.
- WHEN the user deletes the last pad, THE SYSTEM SHALL refuse and keep at least one pad.
- WHEN a new pad is saved, THE SYSTEM SHALL make it the default if no default exists.
- WHEN the user changes the ring or slot count, THE SYSTEM SHALL keep the presets already bound to the remaining slots.
- WHEN the user drags the hub, THE SYSTEM SHALL save its position to the pad.

## Safety

- WHEN the viewer action is not writable, THE SYSTEM SHALL hide Sorting mode.
- WHEN the visible range locks move or edit, THE SYSTEM SHALL hide Sorting mode.
- WHEN the entry is in the bin, THE SYSTEM SHALL not offer Sorting mode for it.
- WHEN the entry is a stack of several files, THE SYSTEM SHALL not offer Sorting mode in the manual version, because a move would touch only the representative.
- WHEN the user asks to delete, THE SYSTEM SHALL not offer permanent deletion; the bin action is the only destructive one.
