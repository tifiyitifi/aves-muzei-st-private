# Saving a preset binds it per entry point

Status: accepted.

> Superseded by
> [0049](0049-one-editor-and-saving-does-not-rebind.md): the per-entry save
> policy is removed. A new preset binds, an update never rebinds, and Use is the
> explicit switch.

## Context

The pool is global, but each entry point owns a binding. Saving a new preset
bound it to the entry point that opened the editor; editing an existing row did
not. That was fine while batch and share had their own radio lists. The grouped
wallpaper settings row is different: its editor became its only picker, so
"edit a row, save it" also has to be able to "use this row". Making the rule
uniform would either surprise the batch/share lists or leave the grouped entry
unable to switch.

## Decision

Saving consults a per-entry policy, `batch.presetSaveBinding.<role>`:

| Value | Effect | Default |
| --- | --- | --- |
| `never` | Saving never changes the binding | — |
| `newOnly` | Only a newly created row is bound | `batch`, `share`, `triage` |
| `always` | Every save binds the row | `groupedWallpaper` |

The three policies are exposed in Batch settings, under Profiles. Switching a row
in the editor never binds; the explicit `Use this preset` action binds the
selected row regardless of the policy. Triage is not shown: the pad assigns rows
to slots, not to a `BatchProfileKind` binding.

## Why

- The defaults preserve the old behaviour for the two shortcuts that already had
  a picker, while fixing the grouped row that did not.
- A single on/off switch cannot distinguish "new only" from "always"; that
  distinction is the actual current behaviour.
- A `never` role still needs a manual escape hatch; Use is that hatch, and it is
  also useful for a user who wants every switch to be explicit.

## Consequences

- `BatchSettings` caches one enum per role, in `appMeta`, next to the bindings.
- The editor reads the policy on save and binds the saved row when the policy
  says so; the old "new binds" rule becomes `newOnly`.
- The grouped wallpaper editor binds on an edit by default, so saving from its
  settings row changes what the pad runs.
- The batch and share settings pages keep their radio lists; their editor save
  does not change the binding unless the user chooses `always`.

## Alternatives rejected

- One global switch: `newOnly` would have to become either on or off, changing
  the batch/share behaviour for every user.
- Rely on the radio lists for every role: the grouped wallpaper row has no list
  after the picker dialog is removed.
- Skip the setting and hardcode grouped = always: it fixes the reported case but
  leaves a user who wants explicit Use with no way to turn the automatic bind
  off.
