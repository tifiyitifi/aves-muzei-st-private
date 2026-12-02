# Album location — testing

## Host coverage

| File | Covers |
| --- | --- |
| `test/features/album_location/album_location_test.dart` | the default `Pictures` parent, the album directory join, picked-path splitting (primary/removable, missing separator, volume root), rejection outside the volumes |
| `test/features/album_location/album_location_policy_test.dart` | `file`/`saf` accepted, `mediaStore`-only and empty refused |

The tests call `setUpAllServices()` for the POSIX `p.Context` the model uses; no
platform channel is reached.

## Device checks

These need the real file picker, the MediaStore or layout:

| Check | Steps |
| --- | --- |
| Picker grant | Android 11+: create an album in a non-standard folder; grant the folder; create it and move a photo in without a second prompt |
| Grant survives | Reboot or force-stop the app, then move another photo into that album; no prompt |
| Restricted folder | Try to pick `Download` or `Android`; the picker does not offer it, and a restricted reply is explained instead of creating the album |
| SD card | Pick a folder on the removable volume; the volume radios follow the picked volume |
| Cancel | Cancel the picker; the parent keeps its previous value and no album is created |
| No picker | On a build without a system file picker, the missing-picker warning is shown |
| Default unchanged | Create an album without touching the folder row; it lands in `Pictures` and no permission prompt appears |
| Volume switch | Pick a custom folder, then select the other volume; the parent resets to `Pictures` on that volume |

## Debt

- The dialog's radio handler and parent picker are layout and platform calls;
  LOC-14 and LOC-16 are recorded as unfalsified on the host.
- A provider that cannot be mapped to a path (cloud storage) is indistinguishable
  from a cancelled pick in the current channel result.

## Discipline

- A model change starts in `album_location_test.dart`; a policy change starts in
  `album_location_policy_test.dart`.
- The workspace privacy gate applies: no device path or album name in a doc.
