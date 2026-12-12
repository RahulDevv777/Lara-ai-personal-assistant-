# M4.7 Taught shortcuts — plan
Spec: `docs/design/specs/2026-12-03-shortcuts-design.md`. Native execution, tests first. Mic files untouched.

1. `AlmostHumanCore/Memory/Shortcuts.swift` (on `MemoryStore`): `saveShortcut(phrase:steps:turn:)`, `shortcuts()`,
   `forgetShortcut(_:)`, `shortcut(for:)`, `shortcutLines(turn:)`, `sendsMustAsk(turn:)`; `ShortcutTools.make(store)`
   (tool `shortcut`: save, list, forget). `forgetAll` clears them. Tests: `ShortcutTests`.
2. `ToolSpec.sends: (JSONValue) -> String?` (the question, if the call can send); set by `send_message` and `operate`.
   `AgentLoop.run(..., sendsAsk:)`: an allowed call with a question asks first. Tests: `ShortcutTests`, `SendToolsTests`,
   `HandsToolsTests`.
3. `AgentBrain` adds the matching shortcut's line to `<state>`, drops it from history, passes `sendsAsk`.
   `Learner` learns nothing from a shortcut command. `AppModel` registers the tool. Tests: `AgentBrainTests`.
4. Review, `scripts/install.sh`, checks, records.

Review focus: a planted phrase; a near-miss phrase; a follow-up send slipping past the ask; a shortcut with private
text; ordinary sends still not asking.
