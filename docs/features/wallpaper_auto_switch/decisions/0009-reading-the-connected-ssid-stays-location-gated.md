# 0009 — Reading the connected SSID stays location-gated on every release

Date: 2026-12-04

Corrects the permission facts in [0001](0001-a-wifi-network-is-identified-by-its-name-only.md)
and [0008](0008-a-hidden-network-is-matched-by-a-device-local-identity.md).

## Context

Decisions 0001 and 0008 assumed Android 13's `NEARBY_WIFI_DEVICES` replaced the
location requirement for the connected network's name, and the feature therefore
declared `ACCESS_FINE_LOCATION` only up to API 32, requested only the nearby
permission from API 33, and treated location services as irrelevant there.

That is not how the platform behaves. On Android 13, 14 and 15, the Wi-Fi module
unredacts `WifiInfo` only after the caller passes the same access check as scan
results — `WifiPermissionsUtil.enforceCanAccessScanResults`: location mode on,
`ACCESS_FINE_LOCATION` granted with its app-op allowed, and the Wi-Fi scan app-op
allowed. `NEARBY_WIFI_DEVICES` is not consulted by that check. Both
`WifiManager.getConnectionInfo()` and the `WifiInfo` carried by
`ConnectivityManager`'s `NetworkCapabilities` are redacted the same way, so the
SSID becomes `<unknown ssid>` and `networkId` becomes `-1`.

A device report confirmed it: Android 15 (SDK 35), `NEARBY_WIFI_DEVICES` granted,
`ACCESS_FINE_LOCATION` absent from the package, location services off, connected
to a visible network, and every read returned `ssid=null`, `networkId=-1`. The
name and the hidden-network identity were both unreadable; 「Use current Wi-Fi」
captured nothing and the editor had no action to fix it.

## Decision

The connected Wi-Fi name and the saved-network identity **require precise
location and location services on every Android release**. The app:

- declares `ACCESS_FINE_LOCATION` without a maximum SDK version, together with
  `ACCESS_COARSE_LOCATION` (Android 12+ asks for them together);
- keeps `NEARBY_WIFI_DEVICES` (`neverForLocation`) declared and requested from
  API 33, because some OEM builds additionally gate Wi-Fi information on it;
- reads the system location switch on every release and offers to open the
  location settings when it is off;
- explains, in a dialog before the system prompt, why the permission is needed,
  what is read (the Wi-Fi name and identity only) and what stops working without
  it. The limitation is also an entry in the in-app Known issues list.

A denied or approximate location, or location services off, leaves the stored
rules intact and only makes SSID and hidden-network conditions fail closed;
「Any Wi-Fi」, mobile data, time, weekday and date conditions keep working.

## Alternatives rejected

- **`NEARBY_WIFI_DEVICES` alone (the previous implementation).** The platform
  does not consult it when unredacting `WifiInfo`, so the read always fails on
  Android 13+ unless location is also granted.
- **Deriving the network from an IP subnet, the gateway or ARP.** Not unique or
  not readable; 0001 already rejected the subnet for the same reason.
- **Matching on BSSID.** It needs the same location access and is redacted to
  `02:00:00:00:00:00`, which would make every redacted network match.
- **A transport-only fallback (any Wi-Fi).** It would switch on a stranger's
  network, which is the guess the feature refuses to make.

## Consequences

- A user who refuses precise location, or keeps location services off, cannot use
  SSID or hidden-network conditions. The UI says so and offers the one action
  that fixes it; the rules stay saved and resume when access is restored.
- The identity fingerprint (`networkId`) needs the same access as the name; a
  hidden-network capture is only offered when the identity is actually exposed.
- The reason is user-visible: the request dialog and Known issue 10 state what is
  read, what it is used for and the exact functional limitation.
- `ACCESS_FINE_LOCATION` in the play flavor is a user-visible permission that may
  need a Play policy declaration; only the `custom` flavor is maintained in this
  fork.
