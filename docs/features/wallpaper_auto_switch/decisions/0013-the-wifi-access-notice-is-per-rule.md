# 0013 — The Wi-Fi access notice is per rule, and useless prompts are suppressed

Superseded by: [0014](0014-the-wifi-access-notice-asks-once-per-wifi-connection.md) for how often the notice may ask and what Cancel suppresses; the per-rule switch and the manual location explanation stand.

Date: 2026-12-17

## Context

Decision 0012 made a blocked named Wi-Fi rule ask through an ongoing notice.
Every such rule raised it, even when:
- the rule's other kinds already failed (a rule for evening time at noon), so it
  could not match regardless of Wi-Fi; or
- a same-kind alternative such as 「Any Wi-Fi」 already held, so the rule was
  judgeable without the hidden name.

The user also wanted a rule that deliberately accepts the location limitation to
stop prompting: per-rule switch off means the rule fails silently, while other
rules can keep their reminder. Finally, the explanation of why Android ties the
connected Wi-Fi name to location services, and the fact that the app cannot turn
location services off itself, needed a place in the editor.

## Decision

- Every rule carries `wifiAccessNotice` (default `true`, omitted when true in
  JSON so legacy rules read as on). The rule editor shows the switch only when
  an enabled condition names Wi-Fi networks or identities.
- The blocked predicate is shared by the page banner and the native notice. A
  rule counts as blocked only when it is enabled, has required conditions, its
  notice is on, it has a named Wi-Fi condition, every other required kind holds,
  and no network condition holds.
- With the switch off the rule still fails closed: no switch, no edge consumed,
  and no notice or repair banner from that rule. Another notifying blocked rule
  keeps the notice; turning the switch off clears a notice only that rule needed.
- The condition help dialog, the permission rationale and Known issue 10 state:
  - Android treats the connected Wi-Fi name and saved-network identity as
    location-sensitive, and reveals them only with precise location and location
    services on (nearby Wi-Fi devices does not replace this on Android 13+);
  - Aves reads only the Wi-Fi information, never location coordinates;
  - Aves cannot turn location services off; the user must turn it off manually
    in Quick Settings or system settings, after which named Wi-Fi rules fail
    closed (silently when the rule's notice is off).
- No post-switch "turn location off" reminder is added: it would be another
  notification the user did not ask for.

## Alternatives rejected

- **A global notice switch only.** It cannot match a user who wants one rule
  silent and another loud; the per-rule bit already lives in the rule JSON.
- **Making silent rules fall back to any Wi-Fi.** Rejected for the same reason as
  decision 0012: it loses the network specificity the rule was created for.
- **Trying to toggle system location automatically.** Android exposes no public
  API for a normal app to do that; only the user can switch location services.

## Consequences

- `NOTICE-1` is narrowed to otherwise-eligible rules; `NOTICE-3` registers the
  per-rule silence and legacy default; `PERM-8` registers the explanation.
- No database schema change: the flag is part of the rule's AppMeta JSON.
- The notice remains one fixed notification; Cancel keeps its per-cause
  suppression from decision 0012.
