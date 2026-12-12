# Background agents — design (M4.11)

Source: `2026-12-02-almost-human-assistant-design.md` §2 G4, §5.3 ("`agent`: background worker with its own folder and
brief"), §5.4, and the feature list ("maker, researcher, organizer, operator in their own folders, with a corner
showing progress, ask-backs and results"). The owner asked to build the paper plan, for any user (2026-12-04).

## Intent
Hand Almost Human a longer piece of work, keep using the Mac, and get the result later.

## Called "background agents" in the code
"Helper" already means take over (`Helper`, `helpers` table, "what did the helper do"), so nothing new uses it.

## Choices (the builder's calls)
- **One entry point:** an `agent` tool the model calls (start, list, result, stop). No code that reads the words
  first. Agents don't get this tool, so an agent can't start another.
- **Operator is the take over** that already exists. A background agent works while the owner uses the Mac, so it
  gets no screen, mouse, keyboard, app opening or shell.
- **Brief:** written from the owner's own words (this request and the two before it). The model's wording is used
  only when it is made of those words. Nothing else from the conversation or memory goes in.
- **Folder:** `~/Documents/Almost Human Agents/<number> <title>/` with `BRIEF.md` and `RESULT.md`, written by code. An agent
  writes only inside its own folder.
- **One at a time**, up to 3 waiting, 10 a day. It waits while the owner is talking to Almost Human or the main model is
  resting, and has its own router, so its rate limits don't rest the owner's model.
- **Limits:** 30 model steps, 50 tool calls, 20 minutes of budget, hard stop at 30.
- **Honest result:** the spoken line and the corner list the files really in the folder. A stopped or failed run
  says so. After a restart, unfinished runs are marked stopped and never re-run.
- **Records:** `agents` table in memory.sqlite (cleared by "forget everything"). The activity log gets the number
  and what happened, never the brief or result.
- **Corner:** its own small panel, top right, hidden from screenshots: who is working, on what step, Stop, Open
  folder, close. Finished results are also spoken when she is quiet.

## Steps (each needs the owner's try before the next)
1. Engine, `agent` tool, **researcher** (web search, read pages, write its report), corner, spoken result.
2. **Ask-backs** (a question from an agent waits in the corner; yes/no by click, never by the model), then
   **maker** (reads the owner's files; web closes once it has read private things) and **organizer** (looks through
   folders, proposes moves, moves only after a yes; never overwrites).

## Approaches considered
| | Approach | Trade-off |
|---|---|---|
| **Chosen** | The same `AgentLoop`, registry and gate, with a narrowed tool list per kind (as jobs and take over do) | One tool system and persona (G6); small |
| B | A separate process per agent | Survives a crash of Almost Human; second binary, second safety path |
| C | Reuse scheduled jobs "run now" | No folder, no progress, 90 s limit, no writing |

## Anti-goals
Silent sends; an agent changing anything outside its folder; "done" without a file or a plain reason; the owner's
requests slowing down or failing because an agent is running.
