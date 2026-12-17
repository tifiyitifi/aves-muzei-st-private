# 0014 — The Wi-Fi access notice asks once per Wi-Fi connection

Date: 2026-12-18

## Context

Decision 0012 made the notice asking for Wi-Fi access **ongoing**: it stayed in
the shade until the cause was fixed or the user pressed Cancel. In use that is
noise. A user who deliberately keeps location services off, or who turns it off
casually, does not want a resident bar repeating the same request; and a bar
that survives every evaluation also hides whether the app already asked.

The user asked for one reminder after switching to Wi-Fi instead. Per-rule
silence (0013) covers a user who accepts the limitation; this record covers how
often a rule that still wants access may speak. Two alternatives were
considered:

- **Re-arm on every blocked evaluation.** That is the old nagging behaviour with
  a shorter lifetime.
- **Re-arm whenever the master switch, the wallpaper or a rule's notice switch
  is turned back on.** That would ask several times inside one connection, which
  is exactly what "once per connection" rules out.

## Decision

- The notice is **one-shot per Wi-Fi connection**: it is posted at the first
  evaluation where an otherwise-eligible named Wi-Fi rule is blocked in that
  connection, and never again until the connection ends.
- It is **not ongoing**, can be swiped away, and is auto-canceled when tapped.
  The Cancel action stays, but it now only dismisses the notice.
- Dismissing, canceling, or refreshing the cause does **not** re-arm. Only the
  end of the Wi-Fi connection re-arms, and only when a live Aves process
  observes it (`WifiConnectionTracker` watches a Wi-Fi `NetworkRequest` and
  resets on `onLost`).
- A change of the master switch, the grouped wallpaper or a rule's notice
  switch only cancels the visible notice; it never re-arms.
- `blocked = false` cancels the visible notice but keeps the connection's
  marker, so a time window that closes and reopens in the same connection stays
  quiet.
- WHEN the cause changes (missing permission vs location services off) while
  the notice is still displayed, its content is updated silently
  (`setOnlyAlertOnce`), without a second alert.
- WHEN notifications are unavailable, the connection is not marked, so a grant
  later in the same connection can still ask once.
- The notice never reveals the SSID or the rule name, and the group is never
  changed by it.

## Limitations

A connection has no persisted identity while the Wi-Fi name is hidden, so it
cannot be recognized across process restarts. A disconnect that happens entirely
while no Aves process is alive is not observed and does not re-arm; a quick
reconnect merged by the 3-second settle behaves the same way. This is best
effort by design: the in-app Wi-Fi banner remains the reliable repair entry, and
the alternative (treating every `onAvailable` as a new connection) would notify
again after every process restart or wallpaper-engine recreation.

## Consequences

- `NOTICE-2` changes from "ongoing notice with cause dedupe" to "one-shot per
  connection"; `testing.md` step 16 is rewritten.
- The native prefs keep `notified` and `posted_cause`; the former
  `canceled_cause` is removed because a dismissal and the marker mean the same.
- `WifiConnectionTracker` is the only place that re-arms the notice.
