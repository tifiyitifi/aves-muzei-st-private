# 0003 — No matching rule leaves the current group alone

Date: 2026-11-28

## Context

A rule list could be read as a schedule: every moment belongs to some rule, and
leaving the office Wi-Fi should return to a default group. It could also be read
as a set of triggers: a rule acts when it fires, and nothing else happens.

## Decision

Triggers. When no enabled rule matches, the current group stays exactly as it is
and only the edge memory is cleared. There is no fallback group.

The user's own choice is the best default; silently moving them to a group they
did not ask for at an unplanned moment is the complaint this feature would
otherwise generate.

## Alternatives rejected

- **A global fallback group.** Every user would need to choose one, and a rule
  that stops matching at 23:00 would change the wallpaper while the phone is on
  the nightstand.
- **Treating group 0 as the fallback.** Group 0 means "the grouped wallpaper is
  off", not "show everything".

## Consequences

- A user who wants two groups to alternate must make the second rule's conditions
  the complement of the first (for example two time windows).
- `tasks.md` keeps an optional fallback as a possible follow-up, not a bug.
- `rules.md` EDGE-3 holds the behaviour.
