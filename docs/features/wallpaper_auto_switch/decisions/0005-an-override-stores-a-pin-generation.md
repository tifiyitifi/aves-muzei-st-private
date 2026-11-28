# 0005 — An override stores a PIN generation, never the PIN

Date: 2026-11-28

## Context

A rule may ignore the group lock, because a background switch cannot ask for the
PIN at the moment it runs. The authorization therefore has to be proved once, at
the time the policy is chosen, and remembered.

Storing the PIN (or its hash) in the rule would put a four-digit secret into the
database, which is weaker than the encrypted preferences the PIN lives in. A
four-digit hash is brute-forced in milliseconds.

## Decision

`WallpaperLockService` keeps a **PIN generation** counter in AppMeta. Choosing
「Ignore the lock」 proves the current PIN through the existing prompt and stores
the generation in the rule. Evaluation compares the stored generation with the
current one:

- equal: the override is authorized;
- different: the rule is stale and behaves like 「Respect the lock」.

Changing a PIN bumps the generation, so every standing authorization lapses and
the user proves the new PIN the next time they edit the rule.

When an authorized override does switch, the lock is **moved to the new group**:
leaving it on the previous group would grey the bar's group buttons while the
group it protects is not on screen.

## Alternatives rejected

- **Store the PIN hash.** Leaks a brute-forceable secret into a plain table.
- **Unlock the group on override.** A one-time switch would silently disable the
  protection the user set.
- **Keep the lock on the previous group.** Produces a state no page can explain.

## Consequences

- `WallpaperLockService.changePin` now bumps the generation; the value is
  device-local and is not part of settings import/export.
- `rules.md` LOCK-1 … LOCK-5 and `docs/features/wallpaper/rules.md` LCK-7 hold the
  behaviour.
