# Album location — rule register

One row per case the feature has to get right. Coverage tokens are defined in
`docs/README.md`; `scripts/check-album-location-rules.ps1` resolves every `F:`
token.

## Parent folder

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| LOC-1 | Default parent | WHEN no folder is picked, THE SYSTEM SHALL place the album in `Pictures` of the selected volume | upstream behaviour must not move | `F:album_location_test#the default parent is the Pictures folder of the selected volume` |
| LOC-2 | Album directory | WHEN the parent and name are known, THE SYSTEM SHALL join them into the album directory | the dialog answers one path | `F:album_location_test#an album directory is the parent folder joined with the album name` |
| LOC-3 | Picked folder split | WHEN a folder is picked, THE SYSTEM SHALL split it into its storage volume and relative folder | the volume picker and the folder must agree | `F:album_location_test#a picked directory is split into its volume and relative folder`; `F:album_location_test#a picked directory on the removable volume keeps that volume` |
| LOC-4 | Missing trailing separator | WHEN the picked path has no trailing separator, THE SYSTEM SHALL still split it | platform replies differ by version | `F:album_location_test#a picked directory without a trailing separator is accepted` |
| LOC-5 | Volume root | WHEN the volume root is picked, THE SYSTEM SHALL keep it as the volume with no relative folder | root is a valid parent on older Android | `F:album_location_test#a picked volume root is the volume with no relative folder` |
| LOC-6 | Outside volumes | WHEN the picked path belongs to no known volume, THE SYSTEM SHALL reject it | an unaddressable folder cannot be an album | `F:album_location_test#a picked directory outside the known volumes has no album location` |

## Writability

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| LOC-7 | File access | WHEN the folder is writable through `file`, THE SYSTEM SHALL accept it | direct file access needs no grant | `F:album_location_policy_test#file access alone can host a new album` |
| LOC-8 | SAF grant | WHEN the folder is writable through `saf`, THE SYSTEM SHALL accept it | SAF is the only write path outside the standard directories | `F:album_location_policy_test#a SAF grant alone can host a new album` |
| LOC-9 | MediaStore only | WHEN only `mediaStore` insertion is available, THE SYSTEM SHALL refuse the folder | `Download` accepts insertion but the move plan cannot target it | `F:album_location_policy_test#MediaStore insertion alone cannot host a new album` |
| LOC-10 | No API | WHEN no insertion API is available, THE SYSTEM SHALL refuse the folder | a restricted folder would receive nothing | `F:album_location_policy_test#a folder with no insertion API cannot host a new album` |

## Picker and dialog

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| LOC-11 | Picker missing | WHEN the system file picker is unavailable, THE SYSTEM SHALL warn and keep the parent | the folder cannot be chosen without it | `M` |
| LOC-12 | Picker is the grant | WHEN a folder is picked, THE SYSTEM SHALL reuse that grant for creation and later moves | one gesture, one permission | `M` |
| LOC-13 | Restricted pick | WHEN the picked folder is restricted, THE SYSTEM SHALL explain and keep the parent | refuse instead of creating an unusable album | `-:the refusal is a warning dialog; the decision it carries is covered by LOC-9 and LOC-10` |
| LOC-14 | Volume switch | WHEN another volume is selected, THE SYSTEM SHALL reset the parent to `Pictures` on it | the folder must belong to the selected volume | `-:the reset lives in the dialog's radio handler (see testing.md)` |
| LOC-15 | All callers | WHEN any caller opens the dialog, THE SYSTEM SHALL get the same location behaviour | the entry points share one dialog | `-:both callers only await the dialog; no per-caller code exists` |
| LOC-16 | Unlistable folder | WHEN the album folder cannot be listed with `dart:io`, THE SYSTEM SHALL keep the user's spelling | a SAF-only folder cannot be enumerated | `-:the guard is a catch around Directory.listSync in the dialog (see testing.md)` |
| LOC-17 | Default unchanged | WHEN the parent stays `Pictures`, THE SYSTEM SHALL request no additional permission | the existing flow must not gain a prompt | `M` |
