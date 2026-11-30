# 0033 — A footer band reads blank, label, blank

Status: accepted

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

- a blank row is at most 5% off the band colour and always extends the band;
- an ink run is a label line while it is no taller than `maxLabelLinePercent`
  of the height (default 12%, action setting, never below 5%);
- a run taller than that, or a single row over 60% ink, is the picture and ends
  the band at the run's first row;
- a row over 60% ink inside an open label run makes the detection answer "no
  band" rather than guess;
- several label lines separated by blank rows are one label, and their bounds
  are unioned;
- the label must be followed by a blank row inside the band.

## Consequences

- A long, dense, multi-line label is removed whole; a plain white edge is still
  not a footer.
- A band the scan cannot close behind its label is skipped, not half-cropped.
- The worst case is a false negative on a footer whose text line is taller than
  the setting, which is why the value is user-adjustable.
- `0015` still owns per-image detection; this record refines how the label is
  read.
