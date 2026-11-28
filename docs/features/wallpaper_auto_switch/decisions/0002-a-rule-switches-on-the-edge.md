# 0002 — A rule switches on the edge, not on every evaluation

Date: 2026-11-28

## Context

Evaluations happen at many moments: app resume, a network change, a clock
boundary, the wallpaper becoming visible. If a matching rule re-applied on every
evaluation, a manual 「next group」 from the notification would be undone seconds
later, and every resume would re-bake the same frame.

## Decision

The service stores the id of the rule whose edge was consumed. A matched rule is
applied only when its id differs from that value (or when the caller forces an
evaluation). When no rule matches, the value is cleared, so the same rule switches
again the next time it starts matching.

Forced evaluations are the user's explicit actions: turning the master switch on,
saving or enabling a rule, and the page's 「Apply now」.

## Alternatives rejected

- **Re-assert while matched.** Simple, but the user's own group choice is
  periodically overwritten with no way to keep it.
- **Time-based debounce.** "Do not switch twice within N minutes" lets a rule fire
  in the middle of a window, which is not a trigger.

## Consequences

- A manual pick survives while the rule keeps matching; it is only replaced when
  another rule starts matching or no rule matches and the first rule re-enters.
- If the wallpaper's own state is lost, the trigger does not restore it; the OEM
  restore flow owns that case.
- `rules.md` EDGE-1 … EDGE-5 hold the behaviour.
