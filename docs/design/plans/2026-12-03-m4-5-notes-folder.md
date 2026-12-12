# M4.5 Notes folder — plan

Spec: docs/design/specs/2026-12-03-notes-folder-design.md. One task.

- `Sources/AlmostHumanCore/Notes/Notebook.swift`: `Notebook(home:)`, `prepare()`, `ruleLines()`, `tool()` (`notebook`: add,
  search, read, list).
- `PathRules`: no writes into `Documents/Almost Human Notes/raw` or its `RULES.md`.
- `AgentBrain(…, notebook:)` adds the rule lines to the state block and drops them from history; `Learner` learns
  nothing from note requests; `MacTools.all` gets the tool; Apple `notes` description says "only Apple Notes".
- Tests first: `Tests/AlmostHumanCoreTests/NotebookTests.swift`.

Review focus: a title that escapes the folder; a link pointing outside; writing rules through another tool; secrets
in raw; a huge file.
