# 0007 — A denied Wi-Fi permission is repaired where the name is used

Date: 2026-11-29

## Context

The condition editor requested the permission and, on failure, showed one generic
line. Users reported seeing only a hint and no way forward. The platform makes
that state hard to read:

- Android's permission **status** never reports a permanent denial: it returns
  `denied` for "never asked", "denied once" and "denied with don't ask again".
  Only the result of a **request** says `permanentlyDenied`, and the next request
  then resolves immediately without a dialog.
- A granted permission is still not enough on Android 12 and older while location
  services are off, and a network that hides its SSID is never nameable.
- Sending the user to a separate permissions page would leave the network name
  and the reason out of sight.

## Decision

The Wi-Fi condition owns one status row that says what stands in the way and
offers the single action that can remove it:

- missing permission → 「Grant permission」 (requests in place);
- permanent denial → 「Open app settings」, because no dialog will appear again;
- granted but not on Wi-Fi → the row says to connect to Wi-Fi;
- granted, on Wi-Fi, location services off → the row names the location switch;
- granted, on Wi-Fi, still unreadable → the row says the name is hidden.

The row re-reads the permission and the name when the app resumes, so returning
from the system dialog or the settings page fills the name without reopening the
condition. The automatic-switch page's "cannot read the name" banner uses the same
gateway and the same action, then re-evaluates.

The editor never guesses a name and never marks a rule as matched on an unreadable
one; a denied permission leaves the saved rule intact.

## Alternatives rejected

- **Send the user to a dedicated permission page.** It separates the request from
  the name it is for, and the automatic-switch banner would still need its own
  action.
- **Open the settings automatically whenever the status looks denied.** Android's
  status cannot tell "never asked" from "permanent denial", so this would open the
  settings even on a first tap that should show the dialog.
- **Fall back to a location-derived place or a network prefix.** Wrong identity
  and a much larger privacy cost (see 0001).

## Consequences

- `services/wallpaper_wifi_access.dart` holds the permission/location/read state;
  the editor and the auto-switch banner share it.
- The generic error string is no longer shown; the specific reason is.
- `rules.md` PERM-1..PERM-5 and `testing.md` hold the behaviour and the device
  steps. No new permission, dependency or table is added.
