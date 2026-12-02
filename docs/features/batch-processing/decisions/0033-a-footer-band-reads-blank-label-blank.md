# 0033 — A footer band reads blank, label, blank

Status: accepted

Superseded by: `0037` on the outer blank margin; the label may start at the image
edge when it carries glyph gaps. The inner blank line and the label-line rules
still apply.

## Context

`0015` detects a footer band from the edge and requires a centred text
signature. The first detector accepted a label row only while at most 30% of it
differed from the band colour. A long file name covers 40–50% of its row, so the
scan stopped at the first body row; the sparse tips of the glyphs nearer the
edge still satisfied the signature, and the detector cropped only the blank
margin below the text.

A label can also wrap to several lines. A scan that closes the label at the
first blank gap would treat the second line as the picture and leave it behind:
the same half-crop, one line later.

## Decision

The band is read as blank rows, a centred label, then blank rows before the
picture:

- a blank row is at most 0.5% off the band colour and always extends the band;
  the floor stays low so a short label on a wide photo is not read as blank;
- an ink run is a label line while it is no taller than `maxLabelLinePercent`
  of the height (default 10%, action setting, 5%..40%);
- a run taller than that, or a single row over 60% ink, is the picture and ends
  the band at the run's first row;
- a row over 60% ink inside an open label run makes the detection answer "no
  band" rather than guess;
- a single contiguous ink run wider than 30% of the row is a solid block, not a
  line of text, and also makes the detection answer "no band";
- several label lines separated by blank rows are one label, and their bounds
  are unioned;
- the label must start after at least one blank row at the edge, and must be
  followed by a blank row inside the band.

## Consequences

- A long, dense, multi-line label is removed whole; a short label on a wide
  photo still works, and a plain white edge is still not a footer.
- A band the scan cannot close behind its label is skipped, not half-cropped.
- A solid centred block is skipped instead of being cropped as text.
- The worst case is a false negative on a footer whose text line is taller than
  the setting, which is why the value is user-adjustable.
- `0015` still owns per-image detection; this record refines how the label is
  read.
