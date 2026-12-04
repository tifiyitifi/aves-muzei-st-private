# 0001 — A Wi-Fi network is identified by its name only

Date: 2026-11-28

Superseded by: [0008](0008-a-hidden-network-is-matched-by-a-device-local-identity.md) for the hidden-network case; a readable network is still matched by its name.
The permission facts in Consequences are corrected by [0009](0009-reading-the-connected-ssid-stays-location-gated.md): precise location and location services are needed on every release.

## Context

The user asked whether a renamed Wi-Fi can be recognised as the same network.
Android exposes no application-visible stable identity for a network:

- **BSSID** is the access point's hardware address: it changes with a router, a
  mesh node or roaming, and reading it needs the same permission as the name.
- **networkId / configKey** is also derived from the SSID (plus the security
  type), and reading the saved-configuration list is restricted and deprecated.

The SSID is the only name-like value a normal app can read, and it is exactly what
the user changes when renaming a network.

## Decision

A Wi-Fi condition stores a **set of SSID names**, and matches when the connected
network's readable name is one of them. A rename is therefore a new network: the
user adds the new name (the old one may stay) or uses 「Any Wi-Fi」.

The editor offers 「Use current Wi-Fi」 so adding a name is one tap after the
permission is granted, and every condition can hold several names.

An unreadable name (permission missing, location services off on Android 12-,
hidden SSID, `<unknown ssid>`) never matches: the rule fails closed instead of
guessing.

## Alternatives rejected

- **Match on BSSID or a prefix.** Not stable, needs the same permission, and a
  replaced router silently breaks the rule anyway.
- **Match on the IP subnet** (`getWifiIP`, no permission). Works without a
  permission but identifies a range (`192.168.1.x`) that many unrelated networks
  share, so it would switch on a stranger's Wi-Fi.
- **Ask for location and derive a coarse place.** Out of scope, and a far larger
  privacy cost than the name.

## Consequences

- Android 13+ needs `NEARBY_WIFI_DEVICES` (`neverForLocation`); Android 12 and
  older need `ACCESS_FINE_LOCATION` with location services on. Both are declared
  in the manifest and requested only when a name is added or read.
- A hidden network cannot be named; 「Any Wi-Fi」 is the fallback.
- `rules.md` NET-2/NET-3 and PERM-1/PERM-2 hold the behaviour.
