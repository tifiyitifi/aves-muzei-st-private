# Sorting mode — spec

Requirements as EARS sentences. One observable behaviour per sentence.

## Starting and stopping

- WHEN the user chooses Sorting mode from the viewer menu, THE SYSTEM SHALL show the default pad above the viewer and keep the current entry visible.
- WHEN the viewer has no collection (for example a viewer opened from a result page), THE SYSTEM SHALL not start a session and SHALL explain that a gallery view is required.
- WHEN the user exits the session, THE SYSTEM SHALL keep every applied action and SHALL end the undo window.
- WHEN the user exits with at least one decision, THE SYSTEM SHALL ask for confirmation before ending the window.

## Applying a button

- WHEN the user taps a configured button, THE SYSTEM SHALL apply that button's action to the entry currently shown.
- WHEN the action succeeds and the entry remains in the current collection, THE SYSTEM SHALL advance to the next entry.
- WHEN the action removes the entry from the current collection, THE SYSTEM SHALL let the viewer's move notification advance and SHALL NOT advance a second time.
- WHEN the action fails, THE SYSTEM SHALL keep the current entry and SHALL report the failure.
- WHEN the entry is already in the requested state, THE SYSTEM SHALL count the action and advance without adding an undo step.
- WHEN the user taps Skip, THE SYSTEM SHALL advance without changing the entry.
- WHEN the user taps Keep, THE SYSTEM SHALL count the entry as reviewed and advance without changing the entry.
- WHEN an action needs storage permission, THE SYSTEM SHALL use the same permission and conflict handling as the normal viewer move.

## Actions

- WHEN the button moves the entry, THE SYSTEM SHALL move the file to the configured folder and SHALL remember the source folder as the inverse.
- WHEN the button adds or removes a tag, THE SYSTEM SHALL write the new tag set and SHALL remember the previous set as the inverse.
- WHEN the button sets a rating, THE SYSTEM SHALL write the rating and SHALL remember the previous rating as the inverse.
- WHEN the button changes the favourite state, THE SYSTEM SHALL write the new state and SHALL remember the previous state as the inverse.
- WHEN the button moves the entry to the bin, THE SYSTEM SHALL move it to the bin and SHALL remember the source folder as the inverse.
- WHEN the bin is disabled, THE SYSTEM SHALL not offer the bin action in the pad editor.
- WHEN a tag, rating or bin action is unavailable for the entry, THE SYSTEM SHALL fail the step instead of advancing.

## Undo and history

- WHEN the user undoes, THE SYSTEM SHALL take back the newest applied step first.
- WHEN the newest applied step has no inverse, THE SYSTEM SHALL disable undo instead of reaching past it.
- WHEN an undo succeeds, THE SYSTEM SHALL mark that step undone and SHALL keep it visible in the history.
- WHEN an undo fails, THE SYSTEM SHALL keep the step applied and SHALL report the failure.
- WHEN the number of steps exceeds the configured limit, THE SYSTEM SHALL drop the oldest step.
- WHEN the user opens the history, THE SYSTEM SHALL list the applied file steps newest first with their entry, action, time and status.

## Pads

- WHEN the first session starts without a pad, THE SYSTEM SHALL seed one with Keep, Favourite and a five-star rating button.
- WHEN the user saves a pad, THE SYSTEM SHALL make it available to the next session.
- WHEN a session is running, THE SYSTEM SHALL keep the pad snapshot it started with.
- WHEN a pad has no button, THE SYSTEM SHALL still show the pad header and a way to configure it.
- WHEN the user deletes the last pad, THE SYSTEM SHALL refuse and keep at least one pad.
- WHEN a new pad is saved, THE SYSTEM SHALL make it the default if no default exists.

## Safety

- WHEN the viewer action is not writable, THE SYSTEM SHALL hide Sorting mode.
- WHEN the visible range locks move or edit, THE SYSTEM SHALL hide Sorting mode.
- WHEN the entry is in the bin, THE SYSTEM SHALL not offer Sorting mode for it.
- WHEN the entry is a stack of several files, THE SYSTEM SHALL not offer Sorting mode in the manual version, because a move would touch only the representative.
