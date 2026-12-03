# 0038 — The tool-owned albums are pinned by default

Status: accepted

## Context

Three folders belong to the fork's tools rather than to the user: batch
results, copy & share output and the copy-first editor's staging tree. They are
already classified as app albums, so the album page files them under Apps,
below the user's folders.

The album page already has a pin list: the user can pin any album to the top.
The results folder used to be pinned once, after its first run, because the
folder did not exist before that (`0006`). The other two were never pinned.

Pinning each tool folder by hand is a one-time setup the user has to discover.
The tools' own albums are exactly the folders the user opens to see what a tool
produced, so they should be visible at a glance on a fresh install.

## Decision

The pin list falls back to the three tool albums while no pin list is stored.
A stored list is authoritative, so a pin or an unpin always wins and the
defaults are not resurrected.

The first write on top of the defaults records its provenance in a settings
flag. The results folder's one-time auto-pin consults that flag: it only pins a
list written before the defaults, so it cannot re-add a folder the user removed
from the default set before the first run.

The defaults are not a migration: an existing install with a stored pin list
keeps that list untouched.

## Consequences

- A fresh install finds the results, share and staging albums in the pinned
  section of the album page, even before the tools have written anything.
- Pinning and unpinning behave as before; the fallback applies only while the
  key is absent (`CLS-8`, `CLS-9`).
- The results auto-pin keeps its old behaviour for lists written before the
  defaults and never overrules a removal from the defaults (`CLS-6`).
- A paged source lists these albums only once the scanner indexes their files;
  the fallback is a pin, not a synthetic album. That limitation is accepted:
  the folders of interest already hold output in normal use.
- `0006` still describes the one-time pin for pre-default lists; this record
  narrows when it fires.
