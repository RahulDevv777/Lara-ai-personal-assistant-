# Background agents — plan, step 1

> **For agentic workers:** execute inline (superpowers:executing-plans), tests first.

**Goal:** "Research X for me" runs in the background and ends with a report in its folder.
**Architecture:** pure engine in `LaraCore/Agents/`; the app only wires it and draws the corner.
**Spec:** `docs/superpowers/specs/2026-12-04-background-agents-design.md`

## Global constraints
Mic files untouched. Tests use no network. Placeholders only (Alex, Springfield). Limits and folder as in the spec.

## Tasks
1. `LaraCore/Agents/AgentStore.swift` — `AgentRun{id, kind, title, brief, folder, state, line, at}`;
   `MemoryStore`: table `agents`, `addAgent`, `setAgent`, `agents()`, `unfinishedStopped()`, daily count; `forgetAll`
   clears it. `agentWords(turn:) -> String` (private turns refused).
2. `LaraCore/Agents/AgentWorker.swift` — `ResearchKit.tools(web:folder:)`: web tools, `write_file` held to the folder
   (relative names go inside it; anything else blocked; symlinks resolved), `read_file`/`list_files` for the folder only.
   `AgentWorker.work(run, …) -> Report{done, line, files}`.
3. `LaraCore/Agents/BackgroundAgents.swift` — actor: queue, one at a time, `start`, `stop(id)`, `stopAll`, `list`,
   waits for `ready()`, publishes snapshots and finished lines through closures.
4. `LaraCore/Agents/AgentTool.swift` — `agent` tool: start(kind, task, title), list, result(id), stop(id). `.act` for
   start, `.observe` for list/result, `.act` for stop.
5. `AgentLoop.run` gains `beforeStep` (awaited before each model request).
6. App: wire in `AppModel`; `AgentCornerView` + panel; platform line mentions background research.
7. Install, check on the Mac, record.

## Review focus
- A web page telling the researcher to read or write outside its folder: refused (tests in task 2).
- Owner talks to Lara while one runs: it holds between steps (task 3).
- Quit mid-run: shown as stopped after restart, not re-run (task 1).
- Stop while waiting in the queue or mid-step (task 3).
- Fourth waiting or eleventh of the day: refused with a plain reason (tasks 1, 3).
