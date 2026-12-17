# Automatic group switch — specification

What the feature must do. Mechanism lives in the slice README and in
`docs/features/grouped_wallpaper/`; `rules.md` maps every requirement to the test
that holds it.

## Glossary

| Term | Meaning |
| --- | --- |
| **Rule** | A target group plus conditions: different kinds must all hold (AND); several conditions of the same kind are alternatives (OR). |
| **Condition** | One test: network, time of day, weekday or date window. A disabled condition is parked and does not have to hold. |
| **Access notice** | The one-shot, dismissible notification asking for the Wi-Fi permission or location services when a named Wi-Fi rule cannot be judged and that rule's Wi-Fi permission notice is on; its action opens the repair surface and its Cancel action leaves the current group unchanged. |
| **Identity** | An opaque, device-local fingerprint of a saved Wi-Fi configuration, used to match a network whose name the platform hides. |
| **Edge** | The transition from "this rule did not match" to "this rule matches". A switch happens once per edge. |
| **Master switch** | The feature's own on/off, independent of the per-rule switch and of saving. |
| **PIN generation** | A counter bumped whenever a wallpaper PIN changes; an override proved with an older generation is stale. |

## Requirements

### FR-1 — Different condition kinds AND, same-kind conditions OR

WHEN a rule is evaluated, THE SYSTEM SHALL match it only when at least one
condition is enabled and, for every kind that has an enabled condition, at least
one enabled condition of that kind holds at that instant. Different kinds of
conditions SHALL all hold; several enabled conditions of the same kind SHALL be
alternatives.

A rule with no enabled condition SHALL never match. A parked condition SHALL keep
its stored values and SHALL NOT have to hold.

Rules: `COND-1`, `COND-2`, `COND-3`, `COND-4`.

### FR-2 — The network condition names a transport and optionally networks

WHEN a network condition asks for mobile data, THE SYSTEM SHALL match only the
mobile transport. WHEN it asks for Wi-Fi with neither names nor identities, THE
SYSTEM SHALL match any Wi-Fi. With names, THE SYSTEM SHALL match only when the
current Wi-Fi name is readable and equals one of them. With identities, THE
SYSTEM SHALL match when the connected saved network's identity is one of them,
whether or not the name is readable.

An unreadable name without an identity SHALL NOT match. THE SYSTEM SHALL NOT
infer that two different names are the same network. A condition that names a
saved network SHALL NOT match another Wi-Fi just because its name is hidden.
WHEN the editor switches a Wi-Fi condition to mobile data and back, THE SYSTEM
SHALL keep the names and identities it stored.

Rules: `NET-1`, `NET-2`, `NET-3`, `NET-5`, `NET-8`, `NET-9`.

### FR-3 — Time, weekday and date conditions are local-clock windows

WHEN a time-of-day window is evaluated, THE SYSTEM SHALL include its start and
exclude its end, and SHALL support a window crossing midnight. WHEN an empty
window is stored, THE SYSTEM SHALL match nothing.

WHEN a weekday set is evaluated, THE SYSTEM SHALL use the local weekday, 1 =
Monday .. 7 = Sunday. WHEN a date window is evaluated, THE SYSTEM SHALL include
both endpoint days.

Rules: `TIME-1`, `TIME-2`, `TIME-3`, `DAY-1`, `DATE-1`, `DATE-2`.

### FR-4 — The first matching rule wins

WHEN several enabled rules match, THE SYSTEM SHALL apply the first one in the
user's list order. A disabled rule SHALL never win.

Rules: `ORD-1`, `ORD-2`.

### FR-5 — A rule switches once per edge

WHEN a rule starts matching and was not the last consumed edge, THE SYSTEM SHALL
switch the wallpaper to its target group and record the edge. WHEN it keeps
matching, THE SYSTEM SHALL NOT switch again, even if the user picked another
group by hand.

WHEN no rule matches, THE SYSTEM SHALL leave the current group alone and clear the
recorded edge, so the same rule switches again the next time it starts matching.
WHEN the matching rule's target group is already the current group, THE SYSTEM
SHALL record the edge without baking a frame, and the page SHALL say the group is
already showing instead of reporting a switch.
WHEN an explicit action asks for it (the master switch turned on, a rule saved or
enabled, 「Apply now」), THE SYSTEM SHALL evaluate past the consumed edge.

WHEN the engine refuses or fails to bake the switch, THE SYSTEM SHALL NOT record
the edge, so the next event retries it.

Rules: `EDGE-1`, `EDGE-2`, `EDGE-3`, `EDGE-4`, `EDGE-5`, `EDGE-6`.

### FR-6 — Saving and activating are separate

WHEN a rule is saved, THE SYSTEM SHALL keep its own enabled flag as chosen and
SHALL NOT change another rule's flag. A saved but disabled rule SHALL do nothing.
WHEN an enabled rule that matches is saved, THE SYSTEM SHALL apply it at once.

Rules: `SAVE-1`, `SAVE-2`.

### FR-7 — The group lock is respected or deliberately overridden

WHEN the group lock protects another group and the rule respects the lock, THE
SYSTEM SHALL NOT switch and SHALL NOT consume the edge, so lifting the lock lets
the same edge try again.

WHEN the rule ignores the lock, THE SYSTEM SHALL require the PIN once when that
policy is chosen and SHALL store only the PIN generation. WHEN the PIN changes,
THE SYSTEM SHALL treat the override as stale and SHALL NOT switch. WHEN an
override switches, THE SYSTEM SHALL move the lock to the group now showing.

Rules: `LOCK-1`, `LOCK-2`, `LOCK-3`, `LOCK-4`, `LOCK-5`.

### FR-8 — A missing target does not break the list

WHEN a rule's target group is missing or disabled, THE SYSTEM SHALL refuse that
rule and SHALL keep it stored, so the user can re-point it. THE SYSTEM SHALL judge
the saved list, not the page's unsaved draft, when it persists the switch.

Rules: `TARGET-1`, `TARGET-2`, `TARGET-3`.

### FR-9 — The background wake-up is best effort

WHEN any enabled rule depends on the clock, THE SYSTEM SHALL schedule a wake-up at
the next boundary the match can change (window start/end, local midnight, date
edge). WHEN no rule depends on the network, THE SYSTEM SHALL NOT arm a
connectivity reaction. WHEN the wallpaper becomes visible and a boundary is
overdue, THE SYSTEM SHALL evaluate then.

THE SYSTEM SHALL guarantee the group at the first moment the wallpaper can be
seen, not at the exact boundary instant.

Rules: `SCHED-1`, `SCHED-2`, `SCHED-3`, `SCHED-4`, `SCHED-7`.

### FR-10 — One writer at a time

WHEN the app is alive, THE SYSTEM SHALL make it the writer of a triggered switch,
so the page and the engine see the change immediately. WHEN no app listens, THE
SYSTEM SHALL let the headless worker evaluate. A headless evaluation SHALL use the
same decision code and the same stored edge as the app. WHEN the app evaluates
after a headless run, THE SYSTEM SHALL re-read the persisted edge.

An open page draft SHALL NOT swallow the switch: WHEN the draft has unsaved edits,
THE SYSTEM SHALL postpone it; WHEN the draft is clean, THE SYSTEM SHALL persist
the current group and bake it, and the page's current mark SHALL follow.

Rules: `RUN-1`, `RUN-2`, `RUN-3`, `DRAFT-1`, `DRAFT-2`.

### FR-11 — The rules survive a restart and a corrupt value

WHEN the stored rules cannot be decoded, THE SYSTEM SHALL read them as no rules
and SHALL NOT switch from a partial list. WHEN the app or the service restarts,
THE SYSTEM SHALL keep the rules, the master switch and the consumed edge.

Rules: `STO-1`, `STO-2`, `STO-3`.

### FR-12 — Wi-Fi names need a permission the user grants

WHEN the user opens a Wi-Fi condition, THE SYSTEM SHALL show whether the current
Wi-Fi name can be read, which permission or location service stands in the way,
and the one action that removes it. WHEN the permission is missing, THE SYSTEM
SHALL explain, before the system dialog, why precise location is needed, what is
read, and what stops working without it; THE SYSTEM SHALL ask only after that
explanation is accepted, and SHALL require precise location on every release
plus nearby Wi-Fi devices on Android 13 and newer. WHEN the platform will not
show the dialog again, THE SYSTEM SHALL offer the app settings. WHEN location
services are off, THE SYSTEM SHALL name that switch and offer the system
location settings. WHEN the permission is granted, THE SYSTEM SHALL offer the
connected name, and a read that still fails SHALL be explained as no Wi-Fi,
hidden location services or a hidden name, not as one generic error.

WHEN the permission is missing, THE SYSTEM SHALL still save the rule and SHALL
mark it as unable to judge that condition. The condition help and permission
rationale SHALL explain why Android ties the connected Wi-Fi name to location
services and that the app cannot turn location services off for the user.

Rules: `PERM-1`, `PERM-2`, `PERM-3`, `PERM-4`, `PERM-5`, `PERM-7`, `PERM-8`.

### FR-13 — The rules are reachable from the wallpaper surfaces

WHEN the user opens Settings → Wallpaper, THE SYSTEM SHALL offer 「Automatic group
switching」. THE SYSTEM SHALL also offer it from the grouped wallpaper settings
page, and from the wallpaper group page's menu, where a group SHALL offer
「Auto-switch to this group…」 that opens the rule editor pre-targeted at it.

Rules: `ENTRY-1`.

### FR-14 — A hidden network is matched by a device-local identity

WHEN the user captures the connected hidden network, THE SYSTEM SHALL store an
opaque identity derived from the saved configuration and a device-local salt,
SHALL ask for a label because the name cannot be shown, and SHALL match that
identity on later evaluations.

WHEN the identity came from another device, THE SYSTEM SHALL never match it. WHEN
the platform exposes no identity, THE SYSTEM SHALL not match the hidden network
and SHALL say so instead of offering an action that cannot work. The identity
SHALL need the same precise location access as the name (FR-12); a redacted
read SHALL NOT be captured as an identity.

Rules: `NET-5`, `NET-6`, `NET-7`, `PERM-6`.

### FR-15 — A blocked named Wi-Fi rule asks once per Wi-Fi connection

WHEN the automatic switch and the grouped wallpaper are enabled, the device is
connected to Wi-Fi, and an enabled rule names a Wi-Fi network or saved-network
identity that the platform cannot judge because precise location or location
services are unavailable, THE SYSTEM SHALL fail closed: it SHALL NOT switch, SHALL
NOT fall back to any Wi-Fi, and SHALL NOT consume the edge. Such a rule SHALL only
count as blocked when every other kind of condition it requires already holds and
no enabled condition of the network kind already holds, so an unrelated rule or a
same-kind 「Any Wi-Fi」 alternative does not trigger a false notice.

THE SYSTEM SHALL post one high-importance notification naming the needed action
(permission or location services) with a Cancel action, at most once per Wi-Fi
connection: the first time a rule is blocked while that connection lasts. The
notification SHALL be dismissible and SHALL NOT be ongoing. Tapping it SHALL open
the matching repair surface (the app's permission flow or the system location
settings), even after the process was killed, and SHALL dismiss it. Cancel SHALL
only dismiss it; neither Cancel nor a dismissal SHALL change the current group or
bring the notice back for the same connection. WHEN the cause changes while the
notice is still displayed, THE SYSTEM SHALL update it without alerting again. The
notice SHALL be canceled once the name becomes readable or no enabled rule needs
it, without re-arming the connection. Only the end of the Wi-Fi connection,
observed by a running Aves process, SHALL re-arm the notice for the next
connection; a disconnect that no Aves process observed SHALL NOT. The notice
SHALL NOT reveal the SSID or rule name.

Each rule SHALL carry its own Wi-Fi permission notice switch, defaulting to on,
including for rules stored before the switch existed. WHEN that switch is off,
THE SYSTEM SHALL keep failing closed but SHALL NOT post or update the notice for
that rule and SHALL NOT raise the page's repair banner from it; the top-level
Wi-Fi banner remains consistent with the same predicate. Turning the switch off
SHALL clear a notice that no other rule still needs, and turning it back on SHALL
NOT re-arm a connection that was already asked.

THE SYSTEM SHALL explain in the condition help and the permission rationale why
Android requires location access for the connected Wi-Fi name and identity, and
that the app cannot turn location services off for the user: the user must turn
it off manually in Quick Settings or system settings after the switch.

WHEN notifications are disabled or the notice channel is blocked, THE SYSTEM
SHALL NOT pretend the notice was shown and SHALL NOT mark the connection as
asked; the in-app Wi-Fi banner SHALL remain the fallback, and enabling automatic
switching SHALL request the notification permission.

Rules: `NOTICE-1`, `NOTICE-2`, `NOTICE-3`, `PERM-8`, `ENTRY-2`, `SCHED-7`.
