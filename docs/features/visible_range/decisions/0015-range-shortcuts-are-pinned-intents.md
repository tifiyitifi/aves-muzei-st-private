# 0015 — A range shortcut is a pinned intent with a one-time authorization

Date: 2026-11-28

## Context

The fork has visibility groups and a global lock, but a group can only be opened
from Aves itself. A home-screen shortcut that opens the app through one group
would make the lock useful as a quick "open only this" entry point: the user
taps the range they want and the app cannot drift outside it.

Android pinned shortcuts already persist an intent, a label and an icon. The
existing collection shortcut support proves the pin path, but it starts a new
random id per pin, carries only filters, and cannot be read back.

## Decision

- A range shortcut stores its configuration in the **pinned intent**, not in a
  database row. The payload is an opaque JSON string owned by Dart
  (`RangeShortcutSpec`); the native side only pins, updates and lists it.
- One group owns one stable id, `aves_range_<groupId>`, so re-creating the same
  group updates the pinned entry instead of stacking duplicates. The editor
  re-reads the label and policy from the platform.
- The payload carries the group, the open behavior (`lock`, `toggle`, `accept`),
  the lock preset and the existing-lock policy (`switchToThis`, `keep`). A
  missing, corrupt or unknown-version payload is ignored, never guessed.
- The lock is the existing global visible-range lock. While it is on, the
  pointer is frozen and every entry point keeps browsing the locked group. A
  normal launch therefore needs no separate check; the persisted lock already
  keeps it inside the range.
- Launch planning is a pure state machine (`planRangeShortcutLaunch`) applied
  through the controller. It runs in `HomePage` before the collection resolves,
  so the first load never flashes the previous range.
- A shortcut may only move or remove an existing lock when its policy is
  switchable. Such a shortcut asks for the visible-range PIN **once when it is
  configured**; later launches are already authorized and never prompt. That is
  a configuration gate, not a security boundary, consistent with `0004`.
- `accept` never switches an existing lock, even when the stored existing-lock
  policy says switch. It is the absolute "do not reveal content outside the
  lock" choice.
- The feature is Android-only and needs the pinned-shortcut API (Android 8+).
  Nothing is shown off Android or when the launcher cannot pin.
- Group 0 and temporary groups are not targets: neither is a stable home-screen
  identity.
- No schema change or migration is needed.

## Consequences

- Deleting a group leaves a stale shortcut. The launch ignores it and the app
  opens normally; the user removes the pinned icon as any other shortcut. The
  alternative (disabling the shortcut) needs a group-deletion hook and a native
  write for every deleted group.
- Renaming a group does not rename the shortcut: the label is user-owned after
  creation. The editor keeps the pinned label when it re-opens.
- A switch-capable shortcut can be launched by an explicit intent carrying the
  same extras. The lock is casual protection inside Aves; the PIN gate is a UI
  precaution, not a signature. If the threat model changes, a pinned-intent
  verification or a signed payload can be added without changing the payload
  shape.
- The edit path needs the pinned shortcuts to be readable. A launcher that
  reports none still pins a new shortcut, but the editor cannot pre-fill or
  update it; this is the same launcher-support boundary as the collection
  shortcut.

## Alternatives rejected

- **A `range_shortcut` table.** It duplicates data Android already persists,
  needs a schema bump and a migration, and the launcher icon can drift from the
  row. The pinned intent is the one source of truth.
- **A random id per pin.** The app could not find its own shortcut to update,
  and a group would collect duplicates.
- **A PIN prompt on every launch.** It defeats the point of a one-tap entry and
  contradicts the requirement that an authorized entry switches without asking.
- **Letting a shortcut switch a lock without any PIN gate.** Configuring the
  switch is the moment to ask once; an unauthorized shortcut would let a casual
  stranger move the range.
- **Making `accept` follow the existing-lock policy.** The behavior exists to
  keep the locked range; letting the policy switch it would make the third
  choice indistinguishable from the first.
