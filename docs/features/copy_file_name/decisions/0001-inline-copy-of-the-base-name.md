# Inline copy of the base name

Status: accepted.

## Context

The info page already shows the file name in its title row, and the overflow
menu offers "Copy to clipboard" for the entry URI. Adding a second overflow item
would be two taps away from the value the user is reading. The title value is
`bestTitle`, which can be an XMP title rather than a file name, so copying that
displayed string is not always what "copy file name" means.

## Decision

Place a copy icon inline with the title value, and copy
`fileNameWithoutExtension` — the base name, without the extension.

## Why

- An inline action sits next to the value it acts on, so the user does not have
  to guess which string an app-bar or menu action would copy.
- One tap; no menu traversal.
- The base name matches the title row in the common case (no XMP title) and
  matches the existing batch `Copy name` tool, so behaviour stays consistent
  across the app.
- Dropping the extension keeps the clipboard payload the same kind of text the
  batch tool produces.

## Consequences

- When the entry carries an XMP title, the displayed value differs from the
  copied name; the tooltip says "Copy file name" to make the target explicit.
- Entries with no path have no button.
- The custom span builder replaces the default long-value truncation for this
  row; title values are short.

## Alternatives rejected

- Top app bar icon: discoverable but decontextualized — the page has many
  values (title, URI, path) and an icon there does not say which one is copied.
- Overflow-menu item: two taps and visually far from the value.
- Copying the displayed title: not the file name when XMP metadata supplies a
  title.
- Copying the full name with extension: differs from the batch tool and from
  what the row usually displays.
