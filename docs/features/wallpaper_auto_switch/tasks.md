# Automatic group switch — tasks

Open work, linked to requirements.

- **Export/import** (FR-11 follow-up). Rules reference a stored group id, and an
  imported group gets a fresh id. `GroupedWallpaperTransfer` needs to export the
  rules with a positional group reference and remap it on import; the PIN
  authorization must not travel. Until then the transfer omits the rules, and a
  restore leaves them pointing at the old ids.
- **Exact-instant option** (FR-9). Offer an optional exact alarm for users who
  want the minute, behind the system's special access, without making it the
  default.
- **Re-assert switch** (FR-5). An optional per-rule 「keep this group while the
  rule matches」 for users who want the rule to win over a manual pick.
- **Holiday calendar** (FR-3). 「Workdays」 currently means Monday–Friday; public
  holidays are not modelled.
- **Last result history** (FR-8). The list shows the live block reason; a small
  "recent evaluations" record would answer "why did it not switch last night"
  after the conditions already changed.
- **Group 0 as a target** (FR-1). A rule can only target a real group; adding
  「no group」 would let a trigger turn the grouped wallpaper off, which needs its
  own confirmation flow.
- **Identity on redacting devices** (FR-14 follow-up). If a device still returns no
  `wifiIdentity` with the permission granted, the only remaining path is the
  location permission on Android 13+, which is a privacy decision of its own.
  Revisit with a decision record before widening the permission model.
