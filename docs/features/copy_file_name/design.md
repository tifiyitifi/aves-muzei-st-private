# Copy file name — design

## Span wiring

`InfoRowGroup` renders the info rows as one `SelectableText.rich`. Its
`spanBuilders` map lets a key replace the default value rendering; the owner row
already uses this to prepend an app icon.

`buildCopyFileNameSpan(entry)` returns an `InfoValueSpanBuilder` for the title
key. It emits:

1. the original value in a Bidi isolate (`Unicode.FSI`/`Unicode.PDI`), so RTL
   layout is unchanged from the default renderer;
2. a `WidgetSpan` holding `CopyFileNameButton`.

The custom builder replaces the default long-value truncation. Title values are
short file names, so this is not a regression in practice; a future row with
very long values would need the truncation moved into the shared renderer.

## Copy path

`CopyFileNameButton` reads `entry.fileNameWithoutExtension` from the entry's
path. It calls `AppService.copyToClipboard(text:, label:)` — the same seam the
rest of the app uses — which becomes a plain-text `ClipData` on Android. The
button hides itself when the name is absent, and re-checks before copying so a
stale widget cannot write an empty clip.

Feedback uses `FeedbackMixin.showFeedback`, so the result is visible even when
the info page is scrolled away and matches every other copy action in the app.
No new dependency is introduced.

## Invariants

- The extension is never part of the copied text.
- The button never writes an empty or null clip.
- The copy happens on tap, not on long press or scroll.
