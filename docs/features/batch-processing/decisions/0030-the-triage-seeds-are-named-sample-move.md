# 0030 — The triage seeds are named sample move

Status: accepted (`avest-dev`)

## Context

The sorting wheel seeded three move presets named `1`, `2` and `3`, moving into
`Pictures/aves_batch_results/1`, `/2` and `/3`. The numbers say nothing about
what the buttons do, and a user seeing only a number has to open the preset to
learn that it is a move bucket.

## Decision

The seeds are labelled `sample move 1`, `sample move 2` and `sample move 3`, and
their targets are `Pictures/aves_batch_results/sample move 1`, `.../sample move 2`
and `.../sample move 3`.

The label is localized by the view (`batchTriageSeedName`) and the row stores an
empty name, like the other seeds. The folder path is literal.

An untouched old seed (`id = triage-N`, name `N`, the old `.../N` target) is
upgraded on the next read. A seed the user renamed or retargeted is left alone.
Existing folders `.../1`, `.../2` and `.../3` and the files already moved into
them are not renamed or moved; only future moves use the new folders.

## Consequences

- The wheel and the batch pool show a label that says the buttons move files.
- Existing installs see the change without losing a customized bucket.
- Old files stay where the user last put them; the feature never performs a
  directory rename on the user's storage.
