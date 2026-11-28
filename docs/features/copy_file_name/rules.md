# Copy file name — rule register

One row per case the feature has to get right. Coverage tokens are defined in
`docs/README.md`; `scripts/check-copy-file-name-rules.ps1` resolves every `F:`
token.

## Copy

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| CFN-1 | Base name | WHEN the user taps the copy button, THE SYSTEM SHALL put the file name without its extension on the clipboard | the user asked for the name, not the file type suffix | `F:copy_file_name_button_test#copies the base name of the file` |
| CFN-2 | Success | WHEN the clipboard accepts the name, THE SYSTEM SHALL show a success message | a silent one-tap action leaves the user unsure it worked | `F:copy_file_name_button_test#shows a success message after the clipboard accepts the name` |
| CFN-3 | Failure | WHEN the clipboard refuses the name, THE SYSTEM SHALL show a failure message | a failed copy must not look like a successful one | `F:copy_file_name_button_test#shows a failure message when the clipboard refuses the name` |

## Guards

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| CFN-4 | No file name | WHEN the entry has no known file name, THE SYSTEM SHALL render no copy button and leave the clipboard untouched | an empty clip would erase what the user copied before | `F:copy_file_name_button_test#does not copy when the entry has no file name` |

## Placement

| ID | Case | Behaviour | Why | Coverage |
| --- | --- | --- | --- | --- |
| CFN-5 | RTL layout | WHEN the title row is rendered in an RTL locale, THE SYSTEM SHALL keep the value's Bidi isolate around the text | a custom span builder replaces the default renderer, which would otherwise drop the isolate | `-:Bidi isolates are layout-only; verified by reading the span builder, not by a host test` |
