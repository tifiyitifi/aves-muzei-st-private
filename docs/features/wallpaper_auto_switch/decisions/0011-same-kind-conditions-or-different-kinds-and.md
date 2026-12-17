# 0011 — Same-kind conditions are alternatives, different kinds are AND

Date: 2026-12-17

## Context

FR-1 treated every enabled condition as AND-ed. A user configured a Wi-Fi rule
by adding two network conditions, one for `CMCC-zAne` and one for `CMCC-nVen`,
expecting the group to switch on either home network. The rule required both
networks at the same time and could never match, even with the permission and
location services on. The same problem applied to two time windows, two weekday
sets and two date ranges.

A single network condition already stores a list of SSIDs and identities as
alternatives, but the editor also allows adding another condition of the same
kind; a flat "every condition must hold" hint gave no way to see the mistake.

## Decision

- Enabled conditions of the **same kind** are alternatives (OR): one matching
  network, time window, weekday set or date range satisfies that kind.
- Conditions of **different kinds** still all have to hold (AND): e.g. a network
  alternative AND a time alternative.
- Disabled conditions remain parked and do not participate; a rule with no
  enabled condition never matches, as before.
- The stored JSON and rule model do not change; existing multi-condition rules
  are reinterpreted under the OR rule.
- The editor hint and rule summary explain the semantic: alternatives of one
  kind are joined with the name separator, kinds with ` + `.

## Alternatives rejected

- **Merging duplicate network conditions in the editor.** It fixes only the
  network case, leaves time/weekday/date confusing, and changes stored rules; the
  OR-by-kind rule covers all four kinds and keeps the editor simple.
- **Making every condition OR when a rule has several kinds.** That would make
  "Wi-Fi AND 18:00–23:00" trigger on Wi-Fi at noon, and lose the core time/date
  constraint.

## Consequences

- The user's two Wi-Fi conditions become alternatives without editing them.
- `COND-1` is now "different kinds AND" and `COND-4` registers same-kind OR;
  tests cover network, time, weekday and date alternatives and cross-kind AND.
- `COND-2`/`COND-3` remain unchanged for empty and parked conditions.
