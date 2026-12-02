# 0037 — A filename band is one tool pair across four edges

Status: accepted

Supersedes [0033](0033-a-footer-band-reads-blank-label-blank.md) on the outer
blank margin: a label may start at the image edge when it carries glyph gaps.
Refines [0015](0015-footer-removal-is-per-image-detection.md): detection is still
per image, now per selected edge too.

## Context

The add and remove tools were bottom-only in practice. The add tool had an
`atTop` switch, the remove tool had `bottom`/`top`/`both`, and both user-facing
names said "footer", which is false once the band can sit on any side. The two
tools are a pair: every edge and orientation the add tool can create must be one
the remove tool can measure.

A real file showed why the outer margin cannot be a requirement. An earlier
crop had consumed the white padding below the label and left the text flush with
the bottom edge, while the blank line between the text and the picture was still
there. The detector answered "no band" only because of the missing outer
padding. A text block with glyph gaps is still text when it starts at row zero.

## Decision

The band tool pair works on four edges. The add tool stores `edge`
(top/bottom/left/right) and `rotation`; top/bottom are horizontal, left/right
rotate the label 90 degrees, counterclockwise by default on the left and
clockwise on the right. The thickness is relative to the body along the edge
normal (height for top/bottom, width for left/right), and the label may use the
full edge length (94% of the width or height).

The remove tool stores a set of `edges`. Top/bottom scan rows, left/right scan
columns; the same blank/ink/label rules apply on either axis. Every selected edge
is measured on the original bitmap and the result is cropped once, so a corner
is not measured twice. A fixed percentage is the inverse of the add tool on
either axis.

The outer padding is optional. A label flush with the edge is accepted when its
line carries at least two glyph runs; a solid block flush with the edge is not.
The rest of the text signature (centred, under 96% of the line, under the label
line height, a blank line before the picture) is unchanged.

## Consequences

- The user-facing names become "Add filename band" / "Remove filename band";
  the action ids (`decorate.footer`, `decorate.footer.trim`) stay, so stored
  profiles keep working.
- Old settings still parse: `atTop`, a single `edge` (`bottom`/`top`/`both`) and
  `bandHeightPercent` map to the new edge set and thickness.
- An app-added side band is rotated text; the transposed one-dimensional scan
  handles exactly that shape. A horizontal caption on the left/right from
  another app is not the add tool's output and may still be skipped; arbitrary
  orientation needs a two-dimensional detector, which is a separate change.
- A solid picture block that happens to sit at the edge is still rejected by the
  glyph-run and solid-run rules.
- A flush label with a single glyph is rejected as ambiguous; the add tool always
  leaves padding, so this is the safe side of the trade-off.
