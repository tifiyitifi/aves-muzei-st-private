# 0027 — The share folder names its copies

Status: accepted (`avest-dev`)

## Context

The share folder was `Pictures/aves_share`. The name describes where a file goes,
not what it is: a user browsing the album sees no word saying the entries are
copies. The reference app calls the same folder `Aves_Copied_For_Share`, which
makes the copy explicit. The path predicates compare a lower-cased whole folder
segment, so the literal name is a presentation choice, not a behaviour change.

## Decision

Share copies are written below `Pictures/aves_copied_to_share`. The switch is
hard: the old `Pictures/aves_share` folder is not recognised as the share tree,
is not migrated, and is left untouched on disk; its entries become an ordinary
album. No schema version or codegen change is needed.

## Consequences

- The user-visible folder name says the files are copies made for sharing.
- Existing copies in the old folder are not adopted, pruned or deleted by the
  feature; the user can move them by hand.
- The path predicates stay exact on a whole folder segment, so
  `aves_copied_to_share_old` and `aves_copied_to_shared` are still not the share
  tree.
- The constant, the explainer, the version facts and the path tests carry the
  new name together; the older decisions keep their original wording and point
  here.
