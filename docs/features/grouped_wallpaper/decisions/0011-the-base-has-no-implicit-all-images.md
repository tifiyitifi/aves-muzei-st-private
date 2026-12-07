# 0011 — The base has no implicit 「all images」

Date: 2026-11-25

Refines `0007` of `visible_range`.

## Context

Both base sections used to open with a synthetic tile: 「Unrestricted」 on the
gallery and 「All images」 on the wallpaper pool. The wallpaper tile shared the
gallery's `base.unrestricted` id but carried `{MimeFilter.image}`, and an empty
base resolved to `null`, which `wallpaperMediaSetFilter` turned back into "all
images". So a group with no explicit source showed the whole library, and every
group got that choice for free. The bundled `all` group existed for the same
reason.

That is the wrong default for a privacy feature: an empty base should mean no
material, not everything. It also blurs what a base source is — the sentinel was
the *absence* of a source, not one a user added.

## Decision

- The wallpaper pool no longer synthesizes an 「All images」 tile. Its base lists
  only `source` rules the group actually stores.
- An empty base shows one placeholder carrying the internal deny-all filter
  (`SetOrFilter({})`), labelled 「No images」 with count 0. It is not selectable,
  not countable and not a condition.
- `wallpaperMediaSetFilter` fails closed: a null or unrestricted range resolves
  to deny-all instead of `MimeFilter.image`. The only way to get every image is
  to pin the image filter into a group's base, where it becomes an ordinary
  source with the familiar 「All images」 label.
- A whole-library image filter is filed as a `source` on a wallpaper group even
  though the generic pin split would call it a restriction; as an AND member it
  would narrow nothing, and as a supplement it would swallow the restrictions.
- The bundled `all` group is removed and the defaults version is bumped. The
  existing seeding already deletes dropped bundled groups and moves a current
  group that followed the old default to `pictures`, so no separate migration is
  needed. New groups start with an empty base.

## Alternatives rejected

- **Keep the tile but default it off.** "No source" still has to mean both
  "nothing" and "all images" depending on one flag, and the two states are
  indistinguishable in the stored rules.
- **Migrate every empty base to an explicit all-images source.** It preserves old
  behaviour but keeps seeding an implicit default into groups the user never
  configured, which is the thing being removed.
- **Represent all-images with a new filter type.** It would need codec and
  serialization changes for a value `MimeFilter.image` already expresses.

## Consequences

- An empty group resolves to zero images and takes the existing empty-group
  path: the picture on screen is kept.
- A user who wants every image pins it once into the groups that should have it.
- The gallery page keeps its own 「Unrestricted」 browsing sentinel; this
  decision is wallpaper-only.

Refined by `0021`: the fail-closed rule also covers a pool that still stores
restrictions or supplements, not only one with no rules at all.
