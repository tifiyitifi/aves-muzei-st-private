# 0010 — The wheel's settings button opens the pad page

Status: accepted (2026-11-28)

## Context

The first implementation nested the pad behind Settings → Pads → Edit pad. The
wheel's own menu opened the list, then the pad, then a bottom sheet per slot:
three taps to change one button, and the pad the session actually runs was not
the page the wheel opened.

## Decision

`TriagePadEditorPage` is the wheel's first-level settings surface and the
app-settings pad page. It holds:

- above a divider, the pad draft — name, ring counts, arc, size and one inline
  preset dropdown per slot — saved with the Save button;
- below the divider, the session settings that rarely change and apply
  immediately (auto-advance, undo history limit).

The app settings list still exists to manage several pads (create, default,
delete); it opens the same page for a pad. A slot's dropdown lists every preset,
offers "new preset" and opens the batch preset editor for the bound chain, so
binding and composing stay one level from the wheel.

## Consequences

- The divider is a contract, not decoration: above needs Save, below is instant.
- The wheel reloads the default pad and its presets when the page closes.
- Chain composition stays in the batch editor; the pad page never duplicates it.
