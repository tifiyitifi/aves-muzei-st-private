# Decision records

Append-only. A decision keeps its text when it is reversed; it gains a
`Superseded by` line and the new record explains why.

| Record | Decision |
| --- | --- |
| [0001](0001-a-wifi-network-is-identified-by-its-name-only.md) | A Wi-Fi network is identified by its SSID name only; a rename is a new network |
| [0002](0002-a-rule-switches-on-the-edge.md) | A rule switches on the "not matching → matching" edge, not on every evaluation |
| [0003](0003-no-match-leaves-the-current-group.md) | No matching rule leaves the current group alone; there is no fallback group |
| [0004](0004-the-clock-boundary-is-best-effort.md) | The clock boundary is best effort; visibility, resume and network changes are the guarantee |
| [0005](0005-an-override-stores-a-pin-generation.md) | An override stores a PIN generation, never the PIN, and moves the lock with the switch |
| [0006](0006-rules-live-in-appmeta.md) | Rules live in AppMeta JSON, not in a new table |
| [0007](0007-a-denied-wifi-permission-is-repaired-in-place.md) | A denied Wi-Fi permission is repaired in the condition editor, with the app settings as the permanent-denial path |
| [0008](0008-a-hidden-network-is-matched-by-a-device-local-identity.md) | A hidden network is matched by a device-local identity, not by its name or by 「Any Wi-Fi」 |
| [0009](0009-reading-the-connected-ssid-stays-location-gated.md) | The connected SSID and identity need precise location and location services on every release, not only before Android 13 |
| [0010](0010-an-automatic-switch-bypasses-a-clean-page-draft.md) | An automatic switch persists the current group through a clean page draft, and a refused bake does not consume the edge |
| [0011](0011-same-kind-conditions-or-different-kinds-and.md) | Same-kind conditions are alternatives (OR), different kinds are AND |
| [0012](0012-a-blocked-wifi-rule-asks-through-an-ongoing-notice.md) | A blocked named Wi-Fi rule asks through an ongoing notice; no fingerprint or any-Wi-Fi fallback. Superseded by [0014](0014-the-wifi-access-notice-asks-once-per-wifi-connection.md) for the ongoing notice and Cancel suppression |
| [0013](0013-the-wifi-access-notice-is-per-rule.md) | The Wi-Fi access notice is per rule, only for otherwise-eligible rules; silent rules fail closed; location turn-off stays manual. Superseded by [0014](0014-the-wifi-access-notice-asks-once-per-wifi-connection.md) for the notice frequency and Cancel semantics |
| [0014](0014-the-wifi-access-notice-asks-once-per-wifi-connection.md) | The Wi-Fi access notice asks once per Wi-Fi connection and is dismissible; only the observed end of the connection re-arms it |
