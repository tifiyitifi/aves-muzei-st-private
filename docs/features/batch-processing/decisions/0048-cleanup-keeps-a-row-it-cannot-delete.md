# 0048 — Cleanup keeps a row it cannot delete

Status: accepted (`avest-dev`)

## Context

Cleanup used to delete a result row together with its file, and the
missing-file pass deleted a row whose file had disappeared. That lost the
history and let a row's absence hide why a file was gone. It also counted every
row toward the sink's capacity, including rows whose file had already been
moved, replaced or cleaned, so a long-lived sink could evict fresh results
because of dead records. A same-named replacement was worse: the row still
pointed at the old file's URI, and a delete there could remove content the user
never recorded.

## Decision

A row is the record of one file, and it is valid only while the file still
matches it:

- identity is the result URI/path plus the recorded size and modification time
  (`resultModifiedAt`); a legacy row without a time is checked by size;
- a missing file, a same-named replacement, a move or a successful cleanup marks
  the row invalid instead of deleting it;
- only valid, pending, non-album rows count toward the sink's age and capacity;
- invalid rows stay as history, with a count and a "clear unmatched records"
  action in the sink settings;
- cleanup never deletes a file whose row does not match it, and a failed delete
  keeps both.

## Consequences

- Schema v27 adds `resultModifiedAt`, `outputKind` and `valid` to
  `batch_results`.
- The results page lists valid rows; the sink settings show valid and invalid
  counts.
- 300 valid + 10000 invalid rows against a capacity of 500 triggers nothing.
- A file edited in place with the same size and time would still match; the
  hash cost is not worth it for a record that only gates deletion.

## Alternatives rejected

- Delete rows on cleanup (the old behaviour): no history, and no way to explain
  a missing file.
- Count invalid rows toward capacity: dead records would evict live results.
- Fingerprint by hash: every result would be read twice, for a collision that
  needs an exact size and millisecond match.
