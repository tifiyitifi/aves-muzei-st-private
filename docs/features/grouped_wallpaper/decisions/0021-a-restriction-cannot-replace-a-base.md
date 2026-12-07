# 0021 — A restriction cannot replace a base

Date: 2026-12-08

Refines `0011`.

## Context

`0011` made the wallpaper base fail closed: a group with no source shows an
empty placeholder with a zero count instead of the whole library. The media set
honoured that only when the pool resolved to `null`, which happens when it has no
rules at all.

A pool that keeps a restriction (or a supplement) but no source resolves to that
restriction alone. So a group whose base was cleared — or whose source was parked
— still resolved to every photo the restriction kept: the card counted them, the
page previewed them, browsing showed them and the engine baked and set them as
the wallpaper. The empty-group path, which keeps the current picture and reports
the no-op, never ran.

## Decision

- The wallpaper resolves a group through one function,
  `wallpaperGroupResultFilter`: `null` for group 0, the internal deny-all filter
  when the pool has no active source, and the pool's own resolution otherwise.
- Restrictions and supplements never stand in for a missing base. They only
  narrow or widen what a source already allows, so a pool without one has no
  material at all.
- Every consumer reads that one function: the engine count and pick, the media
  set, the group card, the result preview and the browsing overlay. A source-less
  group therefore shows zero everywhere, and the engine takes the existing
  empty-group path (record the group, keep the frame on screen, report once).
- The browsing strip that blames the gallery range is suppressed when the group's
  own filter matches nothing: offering 「ignore the gallery range」 there would
  reveal nothing and teach the wrong cause.
- Group 0 keeps its meaning: no wallpaper range, so browsing is narrowed by the
  gallery range alone.

## Alternatives rejected

- **Fail closed inside `VisibleRange.resolveOwn`.** The gallery treats a pool with
  restrictions and no source as a legitimate narrowing, and `0011` keeps the
  gallery's own 「Unrestricted」 sentinel. The rule is wallpaper-only, so it stays
  in the wallpaper slice.
- **Drop the restriction rules when the base is empty.** The pool is edited by
  hand and by the pin sheet; deleting rules to make a count zero would lose what
  the user stored and could not be undone by re-pinning the base.
- **Let the engine keep baking and only show zero in the UI.** The wallpaper is
  the surface that matters most: a group with no material must not set a photo,
  which is exactly what the zero count already triggers.

## Consequences

- An empty group never sets a wallpaper photo, even when it still stores
  restrictions or supplements.
- Browsing under a source-less group is empty rather than partially filtered,
  which is what the card and the result preview already claimed.
- `POOL-2` and `POOL-6` split the register: `POOL-2` covers the placeholder tile,
  `POOL-6` the resolution that follows from it.
