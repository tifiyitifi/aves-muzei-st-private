# 0017 — A run with no pixel work copies the bytes

Status: accepted

## Context

A chain whose only tool is the timestamp must still write a file. Running it
through decode and encode would re-compress every photo for no visible change,
which is slow and lossy; calling it a copy would be misleading.

A format change or any pixel tool legitimately needs the encoder, so this is only
about the no-op chain.

## Decision

When the only tool is the timestamp and the output format is kept, copy the
source bytes into a new MediaStore row with `saveImageStreaming`. Skip the EXIF
copy, because the bytes already carry it. Apply the timestamp tool afterwards. If
the provider or the source name makes a byte copy impossible, fall back to the
normal stream or bitmap bake instead of failing the item. An explicit convert
tool turns this path off, even when it says "keep": a chosen quality needs the
encoder.

## Consequences

- "Copy with fresh dates" is lossless and fast (`RUN-16`).
- The extension comes from the source name, not from an encoder key, so a GIF or
  TIFF copy keeps its own type.
- A provider that rejects the streaming insert still finishes the item through
  the existing path.
- The result row is still recorded exactly like any other result.
