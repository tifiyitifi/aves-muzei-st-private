# 0009 — A wallpaper all-images pin is a source

Date: 2026-11-25

## Context

`isVisibleRangeSourceScope` classifies albums and paths as sources and every
other positive filter as a restriction. A wallpaper user who pins the whole-library
image filter therefore got an AND restriction: `images AND images` narrows
nothing, so the group still had no base and failed closed. Forcing the supplement
role would be worse, because a supplement ORs everything back and bypasses the
group's restrictions.

The wallpaper pool removed its implicit 「All images」 tile in
`grouped_wallpaper/0011`, so pinning that filter is now the only way to make a
group use every image.

## Decision

- When the target range has `VisibleRangeScope.wallpaper` and the pin holds
  exactly `MimeFilter.image`, `_pinToRange` writes a single `source` rule and
  skips the generic split, even when a role was forced.
- Gallery ranges keep the generic split unchanged: pinning the image filter there
  still writes a restriction.
- The wallpaper page labels such a source 「All images」 rather than the MIME
  filter's short label.

## Alternatives rejected

- **Add `MimeFilter` to `isVisibleRangeSourceScope`.** It would change gallery
  pins too, where the image filter is genuinely a narrowing condition.
- **Let the user pick the source role manually.** The pin sheet already offers
  roles, but a role that silently has no effect is a trap; the wallpaper meaning
  of this filter is unambiguous.

## Consequences

- A group that should use every image needs one explicit pin.
- The base header counts the pinned image source like any other source.
