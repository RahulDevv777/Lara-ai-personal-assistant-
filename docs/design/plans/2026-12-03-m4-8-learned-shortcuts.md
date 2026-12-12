# M4.8 Self-learned shortcuts — plan
Spec: `docs/design/specs/2026-12-03-learned-shortcuts-design.md`. Native execution, tests first. Mic files untouched.

1. `AlmostHumanCore/Memory/KnowHow.swift`: `KnowHow.recipe(from:words:) -> String?` (pure filter) and on `MemoryStore`:
   `finishKnowHow(turn:words:messages:completed:asked:)`, `knowHowLines(turn:)`, `knowHow()`, `forgetKnowHow(_:)`.
2. `TurnOutcome.asked` set by `AgentLoop`. `AgentBrain` adds the line, drops it from history, reports the turn.
3. `MemoryTools`: list, learned_today and forget cover the notes; `forgetAll` clears them.
4. Review, install, checks, records.

Review focus: typed text or a search leaking into a note; a send or yes/no turn teaching; a bad hint staying; a hint
on a shortcut turn; "forget" not sticking.
