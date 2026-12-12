# Long-conversation tidy-up — plan

> Execute inline, tests first. Spec: `docs/design/specs/2026-12-04-conversation-tidy-design.md` (approved).

Mic files untouched; no network in tests; placeholders only.

## Task 1: `AlmostHumanMac/Session/AgentBrain.swift`
- `static func slimmed(_ dropped: [ChatMessage]) -> [ChatMessage]`: per request, `.user(words ≤300)` and
  `.assistant(answer ≤500)`; no `<state>`, calls, results or pictures; unanswered is marked.
- `static func tidied(older:recent:max:keep:) -> (older, recent)`: `trimmed` (unchanged) decides what stays whole;
  what it drops is slimmed onto `older`; the newest `keep` (30) exchanges stay.
- `reply` sends `older + history`; `forget` clears both.
- Tests: an early request survives many tool-heavy ones; an oversized newest request is not lost; the 30 limit; the
  next model request really carries it; `forget` clears it.
