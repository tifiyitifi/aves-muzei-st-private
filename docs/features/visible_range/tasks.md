# Visible range — open work

No open correctness work. The items below are follow-ups found while writing the
register, in priority order.

| Item | Why | Rule |
| --- | --- | --- |
| Device pass over the page and the group editor | the layout, the draft prompt and the bar placement only meet their real surroundings on a device | `PAGE-1`, `GRP-6`, `NAV-6` |
| Host widget test for the group editor's draft/discard path | the controller save and the pure layout are covered; the page's close prompt is only exercised manually | `GRP-6` |
| Replace the `debugPrint` in `VisibleRangeFilterCodec.decode` with the fork logger | the fork's logging rule asks new code to use `lib/features/logging/`; a corrupt row is worth a channel log | `C5` (recurrences) |
| Host test for the trash exemption in `VisibleRangeGate.apply` | the exemption is documented but only exercised on a device | `GAT-4` |
| Host test for a page re-publishing an equal overlay | the token rule is covered; the equal-value path is asserted only through the notifier test | `GAT-6`, `GAT-10` |
| Decide whether the lock should block a bulk delete that mixes in-range and out-of-range entries | today the action is allowed or refused as a whole | `LCK-5`, `LCK-6` |
| Host test for the membership helper's PIN prompt and undo | the picker, the controller write and the sheet are covered; the app-bar helper only runs against a real dialog | `SET-6`, `SET-7`, `SET-10` |
| Full-screen member editor for a large collection | the app-bar flow reuses the existing selection; curating hundreds of photos deserves its own paged grid | `SET-12` |
| Remove through a target picker | today removal is contextual to the browsed collection; deleting from a collection the user is not looking at needs a safe target list | `SET-7` |
| Carry a stable identity for persistent collections | catalog ids survive a rescan but not delete-and-re-add; a URI/contentId fallback would keep the collection whole | `SET-2` |
| Move very large explicit sets to a membership table | the first release inlines ids into `e.id IN (...)`; a large permanent collection deserves an indexed subquery | `SET-4` |
| Device pass over the range shortcut dialog and the native pin/update | the launch state machine and the payload parsing are covered on the host; the launcher pin sheet, the icon update and the one-time PIN gate only exist on a device | `SC-23`, `SC-24`, `SC-25` |
| Host widget test for the range shortcut dialog | the policy values and the authorization predicate are pure; the dialog's submit and cover-keep path are only exercised manually | `SC-24`, `SC-25` |
| Disable a deleted group's pinned shortcut | deleting a group leaves the icon; the launch is safe but the launcher still shows it | `SC-19` |
| Verify that a switchable launch matches a pinned shortcut | the payload is accepted from an explicit intent too; the lock is casual, so this is only needed if the threat model changes | `SC-16` |

Not planned: a password or biometric lock. The lock is documented as casual
protection inside Aves (`0004`).
