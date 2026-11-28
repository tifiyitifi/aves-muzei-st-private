# Copy file name — requirements

## Placement

- WHEN the info page renders its title row, THE SYSTEM SHALL place a copy button
  next to the title value.
- WHEN the row is rendered in an RTL locale, THE SYSTEM SHALL keep the button
  adjacent to the value and preserve the value's own text direction.

## Copy

- WHEN the user taps the copy button, THE SYSTEM SHALL put the entry's file name
  without its extension on the clipboard.
- WHEN the clipboard accepts the name, THE SYSTEM SHALL show a success message.
- WHEN the clipboard refuses the name, THE SYSTEM SHALL show a failure message.

## Guards

- WHEN the entry has no known file name, THE SYSTEM SHALL render no copy button.
- WHEN the entry has no known file name, THE SYSTEM SHALL leave the clipboard
  untouched.
