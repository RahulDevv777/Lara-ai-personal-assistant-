# Background agents, step 2 part 1: Yes/No questions — plan

> Execute inline (superpowers:executing-plans), tests first.

**Goal:** a background agent that needs a yes waits in the corner; only the owner's click answers it.
**Spec:** `docs/superpowers/specs/2026-12-04-background-agents-design.md` (Steps, 2)

## Global constraints
Mic files untouched. Tests use no network. Placeholders only. The question and answer never go to the activity log:
only the agent's number and "asked" / "said yes" / "said no" / "no answer".

## Found while planning
The researcher never needs a yes, so nothing asks until the organizer exists. **Not installed on its own**; the owner
tries it together with the organizer.

## Choices (the builder's calls)
- An unanswered question is a **no** after 10 minutes. Stop, quit and cancel are also a no.
- Time spent waiting for the answer is not counted in the agent's 20-minute budget (the 30-minute hard stop stays).
- A click answers only the question it was shown for (each has its own number).
- A click Lara makes herself does not count. Keyboard and scripted presses don't either: a real mouse click only.
- The question is shown whole, and its agent is never pushed off the corner's four cards.
- No new spoken notice (not asked for).

## Tasks
1. `LaraCore/Agents/BackgroundAgents.swift`: `Item.question: Question?` (`id: Int`, `text: String`);
   `ask(_ agent: Int64, _ text: String) async -> Bool`; `answer(_ agent: Int64, question: Int, yes: Bool)`;
   `stop` resolves a waiting question as no; `World.patience: Duration` (default 600 s);
   `static corner(_ items:, atMost:) -> [Item]`.
   Tests: yes and no reach the asker; a stale click is ignored; stop / cancel / patience give no; asking for an agent
   that isn't working gives no; notes carry no words; the asking card stays in the corner.
2. `LaraCore/Agent/AgentLoop.swift`: `LoopLimits.answerTimeCounts` (default true, so Lara's own turns don't change).
   `LaraCore/Agents/AgentWorker.swift`: `work(…, ask:)` (default: no); the worker's limits don't count answer time.
   Tests: the answer time is left out only when asked to; the worker's confirmer is `ask`.
3. `LaraMac/Hands/OwnerClick.swift`: `isOwners(isMouseUp:sourcePID:ownPID:) -> Bool`. Tests.
4. `Sources/Lara/AppModel.swift`, `AgentCornerView.swift`: pass `ask` into the worker; Yes/No buttons.

## Later (part 2 and 3)
Maker, organizer. The organizer is the first to ask: its Yes is this click.
