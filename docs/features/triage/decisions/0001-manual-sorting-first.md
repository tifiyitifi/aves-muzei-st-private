# 0001 — Manual sorting first, AI suggestions later

Status: accepted (2026-11-27)

## Context

The user asked whether ReFra's on-device CLIP classification should run a first
pass before the manual sorting mode. ReFra's categories use CLIP image/text
embeddings with a fixed cosine threshold (0.20 by default) and broad,
comma-joined prompts; they are a retrieval ranking, not a personal classifier.
Its categories do not move files, so a wrong category is harmless. A wrong
move, tag or rating is not.

## Decision

Ship the manual pad first. The manual version has no model, no download and no
automatic action. A later AI layer may rank the queue or highlight a button, but
it never moves a file without an explicit tap.

## Consequences

- The feature is useful on its own and works offline with zero extra bytes.
- The manual decisions become the labelled examples a later exemplar-based
  suggestion layer would need.
- The reverse order would have shipped a destructive guess before the undo
  surface existed.
