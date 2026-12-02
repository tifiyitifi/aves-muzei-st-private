# 0015 — Footer removal is per-image detection

Status: accepted

## Context

Batch batches are large and mixed: some photos carry a filename footer, some do
not, and the band can be at the top or the bottom, in any background colour. A
single guessed height would either leave part of the band or eat real pixels.

A footer leaves a very specific pattern: background, a centred label, background,
then the picture. That pattern can be measured from each image on its own.

## Decision

`decorate.footer.trim` detects the band image by image by default. It scans
inward from the chosen edge, reads the band colour from the outermost rows, and
requires a centred text signature before it crops. A plain white border, a
letterbox or a white wall therefore answers "no footer" instead of being cropped.
The detection tolerance is a setting, because a footer that was uploaded and
saved again has softer edges. A manual height remains available; its percentage
has the same meaning as the footer's band height, so adding and removing a footer
are inverses.

## Consequences

- A photo without a detected band is skipped, not written again unchanged and not
  reported as a failure (`RUN-17`).
- The band colour is not assumed to be white; a dark or coloured footer works.
- A solid band with centred text from another app is treated as a footer too;
  the tool's name is about the shape, not the origin.
- A picture that is pure white up to the label may lose a few extra white rows.
  The content is unchanged, and the alternative (guessing) is worse.
- Detection has no host-side `Bitmap` dependency; `FooterBandDetector` is tested
  on row buffers.

Refined by [0033](0033-a-footer-band-reads-blank-label-blank.md): the label may
span several lines, and the band must be closed by a blank row behind it.

Refined by [0037](0037-a-filename-band-is-one-tool-pair-across-four-edges.md):
the band may be on any edge, and the outer padding is optional when the label
carries glyph gaps.
