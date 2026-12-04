# Background agents, step 2 part 3: organizer — plan

> Execute inline (superpowers:executing-plans), tests first.

**Goal:** "Have an agent organize my <folder>": it proposes moves, moves only after the owner's Yes click.
**Spec:** `docs/superpowers/specs/2026-12-04-background-agents-design.md`; rules the owner approved 2026-12-04:
named folder only, into folders inside it; nothing moved before Yes; never delete or write over; no web; at most 20
moves a question; names, types and dates only; a list of what moved from where.

## Global constraints
Mic files untouched. Tests use no network. Placeholders only. File names never go to the activity log.

## Choices (the builder's calls)
- Built before the maker, so the Yes button gets its first real use.
- The folder: under home, named in the owner's own words; not home itself, Library, hidden, a link, an app or
  package, a code project (.git), or Lara's own folders.
- Only plain files directly in it move (no folders, links, hidden, secret or half-downloaded files), into one
  subfolder level. A batch with one bad move is refused whole, so the question is always exact.
- "Ask first" can't be switched off for these moves.
- Moves use an exclusive rename, so nothing is ever replaced.
- The ending line is written by code from what really moved.
- Known limit: the AI model Lara already uses (online) sees the file names. Tell the owner.

## Tasks
1. `LaraCore/Agents/Organizer.swift`: `folder(_:words:home:) throws -> String`;
   `tools(folder:record:home:moved:) -> [ToolSpec]` (`look_folder`, `move_files`). Tests.
2. `AgentWorker.work`: kind "organizer" gets those tools, its own brief, no ask-off, and a code-written ending. Tests.
3. `AgentStore.addAgent(…, folder:)` sets `AgentRun.target`; `BackgroundAgents.start(…, folder:)`; `AgentTool`
   kind organizer + `folder`; `AgentNews`, platform line, corner wording. Tests.
4. Install, record; the owner tries it on a folder of copies.
