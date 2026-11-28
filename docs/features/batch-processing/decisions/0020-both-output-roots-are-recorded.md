# 0020 — Both output roots are recorded

> The share root's name is superseded by
> [0027](0027-the-share-folder-names-its-copies.md): it is now
> `Pictures/aves_copied_to_share`.
>
> The share banner's replace decision is superseded by
> [0031](0031-the-share-banner-never-replaces-the-original.md): a share copy stays
> move-back-only in the banner.

## Context

Copy & share originally left `batch_results` empty: its copies were temporary and
the share album was the only surface. Recording them now matters because the same
engine writes both roots and the user asked for either output to be backfillable.
With no row, a share copy had no thumbnail, no record and no replace/move-back
entry; the only way back was to browse the folder.

## Decision

`BatchResultsService.record` accepts both feature-owned roots:

- `Pictures/aves_batch_results` keeps its existing lifecycle;
- `Pictures/aves_share` now records too, with its dated name and no supersede
  pass.

A row's path distinguishes the two lifecycles. `BatchResult.isShareCopyResult`
derives it; no schema column is added. Supersede only considers rows under the
same root, so a share run never parks a batch result (and the reverse). Retention
still deletes only expired share copies; the next prune drops their rows.

The results page resolves a thumbnail from the app's entry table first and asks
the platform when the scanner has not imported the fresh copy yet. The album
banner appears in either output folder and lists only the rows directly below
that folder.

## Consequences

- Share copies are actionable with replace and move-back, like batch results.
- The results page and both banners must scope by folder; a global pending list
  would offer actions on files the user cannot see.
- No schema migration and no new column: the path is the discriminator.
