# 0016 — Starter presets are code, not rows

Status: accepted

## Context

Profiles already save any chain, but a new user faces an empty sheet. The
existing seed is deliberately an empty chain: a first run must not silently
alter photos from a preset the user did not choose.

Seeding named presets into `batch_profiles` would either store English labels or
force a schema change for a localized name key. It would also make one of them
"active" on a fresh install, which is exactly the silent behaviour the empty seed
avoids.

## Decision

Built-in presets are a code-level catalog (`batch_presets.dart`) with labels in
the view layer. Applying one fills the run sheet and clears the other rows. It
becomes persistent only when the user saves it as a profile; that path already
exists and still writes one table row.

## Consequences

- No schema version change and no stored translated strings.
- The labels follow the app locale with everything else.
- A preset is a starting point, not a hidden default: choosing one resets the
  other rows instead of blending with a previous chain.
- The footer preset does not enable the timestamp tool; that is a separate preset
  with a separate purpose (`0014`).
