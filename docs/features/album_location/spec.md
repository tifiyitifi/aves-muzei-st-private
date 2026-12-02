# Album location — requirements

## Parent folder

- WHEN the user creates a stored album without choosing a folder, THE SYSTEM
  SHALL place it in `Pictures` of the selected storage volume.
- WHEN the user picks a parent folder through the system file picker, THE SYSTEM
  SHALL create the album inside that folder.
- WHEN the system file picker is unavailable, THE SYSTEM SHALL warn and keep the
  current parent folder.
- WHEN the picked folder cannot be mapped to a known storage volume, THE SYSTEM
  SHALL keep the current parent folder.
- WHEN the picked folder cannot be written by this app through file access or
  SAF, THE SYSTEM SHALL refuse it and explain the system restriction.
- WHEN the user selects another storage volume, THE SYSTEM SHALL reset the
  parent folder to `Pictures` on that volume.
- WHEN the user confirms, THE SYSTEM SHALL create the album in the shown parent
  folder and return its path to the caller.

## Access

- WHEN the user picks a folder, THE SYSTEM SHALL rely on the picker result as the
  persisted storage access grant.
- WHEN the album is created through a picked folder, THE SYSTEM SHALL NOT prompt
  again to create the album or to move entries into it.
- WHEN the album folder cannot be listed through `dart:io`, THE SYSTEM SHALL keep
  the user's spelling instead of failing.

## Compatibility

- WHEN a caller opens the album creation dialog, THE SYSTEM SHALL apply the same
  location behaviour, without per-caller code.
- WHEN the parent folder is the default, THE SYSTEM SHALL behave exactly as
  before and request no additional permission.
