# 0008 — A hidden network is matched by a device-local identity

Date: 2026-11-30

## Context

Decision 0001 matches a Wi-Fi condition on the SSID name and lets a hidden or
unreadable name fail closed: 「Any Wi-Fi」 was the only fallback. That fallback is
too coarse for the case this feature exists for. A phone can be connected to a
hidden network and to a visible one at different times, and 「Any Wi-Fi」 would
switch the wallpaper on the visible one too. Two hidden networks cannot be told
apart at all.

The platform does know the network: the phone associates through a saved
configuration, which has a small integer id. A hidden network is not in the scan
results, which is why `WifiInfo.getSSID()` reports `<unknown ssid>`, but the
connected configuration still has that id.

The id cannot be stored as-is. Rules live in AppMeta, and `data_extraction_rules`
includes the database in cloud backup and device transfer, so a rule restored to
another phone would carry an id that names an unrelated network there (ids are
tiny and start over). A restored rule could then switch the wallpaper on a
stranger's Wi-Fi, which is exactly the guess this feature refuses to make.

## Decision

A Wi-Fi condition can store **identities**, each an opaque fingerprint:

```
SHA-256(ANDROID_ID + ":" + networkId), first 16 hex digits
```

computed natively, so the raw id never reaches Dart or the database. The salt is
device-scoped, so a rule restored on another device never matches. The condition
matches when the readable name is in its names **or** the connected identity is in
its identities. A condition that stores only identities is not a wildcard: it
matches the saved networks it names, nothing else.

The editor offers 「Use this network」 when the connected name is hidden and the
identity is exposed, and asks for a label because the name cannot be shown. Two
hidden networks therefore stay distinct in the list and in the rule summary.

When the platform exposes no identity (permission, platform redaction), the
condition keeps working on names and fails closed on hidden ones; the editor says
so instead of offering an action that cannot work.

## Alternatives rejected

- **「Any Wi-Fi」 as the hidden-network fallback (the old advice).** Matches every
  Wi-Fi, and cannot distinguish two hidden networks. It is a different rule, not
  the same rule with less information.
- **A 「match hidden names」 toggle.** Better than any Wi-Fi, but it still cannot
  tell two hidden networks apart, which is the case that motivated this record.
- **Store the raw `networkId`.** Portable rules would name the wrong network after
  a restore, and the id itself is a device fact with no meaning elsewhere.
- **BSSID.** Roaming and mesh change it, and with `neverForLocation` Android
  redacts it to `02:00:00:00:00:00`, which would make every redacted network match
  every other one.
- **IP subnet.** Many unrelated networks share `192.168.1.x`, so it would switch
  on a stranger's Wi-Fi.

## Consequences

- The identity is read through this feature's own channel
  (`deckers.thibault/aves/wallpaper_auto_switch`, method `wifiIdentity`),
  registered in both the app engine and the headless refill engine. Missing the
  second registration would make hidden-network rules fire only while the app is
  open.
- The identity needs the same location-sensitive access as the name. On Android
  13+ that is `NEARBY_WIFI_DEVICES` (`neverForLocation`); if a device still returns
  no identity, the editor says so and the rule fails closed. Widening the
  permission model is a separate decision, not an implicit consequence of this one.
  *Corrected by [0009](0009-reading-the-connected-ssid-stays-location-gated.md):
  the identity is unredacted by precise location plus location services on every
  release; `NEARBY_WIFI_DEVICES` alone does not expose it.*
- Forgetting and re-adding a network creates a new configuration, so the stored
  identity stops matching; the user captures the network again. A network-settings
  reset has the same effect, and could theoretically reuse an id; the salt keeps
  that from crossing devices.
- 0001 keeps its text and gains `Superseded by 0008` for the hidden-network case;
  the name-only rule for readable networks is unchanged.
