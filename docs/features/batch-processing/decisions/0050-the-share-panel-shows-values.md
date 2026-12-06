# 0050 — The share panel shows values, not just tool names

Status: accepted (`avest-dev`)

## Context

The confirmation panel for copy & share and wallpaper copy listed only the tool
titles of the bound chain ("Resize · Convert"). The editor's values (long edge,
format, quality, band edge, tag...) were invisible until the user opened the
editor, so the panel could not answer "what will this do to my photo?".

## Decision

Each enabled action is one row with its icon, title and the labelled values the
editor would show, from one shared `batchActionDetails` helper. The panel stays
a summary: the rows are not editable, and the Edit button opens the shared
editor. The target and cleanup rows open the settings page of the sink this
entry runs into (share or wallpaper), never the other entry's page.

## Consequences

- The panel and the editor read the same action model, so a new tool must add
  its detail lines in one place.
- The grouped wallpaper entry reads the wallpaper sink's policy and preset
  list, not the share one.
- The action rows are read-only; the only edit path is the editor.

## Alternatives rejected

- Open the editor from the panel and drop the summary: the user would lose the
  quick confirmation they currently get.
- Keep the one-line title summary: it cannot show a quality or a band edge.
