# Drawn cards Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Inline; no subagents (CLAUDE.md).

**Spec:** `docs/superpowers/specs/2026-12-05-drawn-cards-design.md` (approved 2026-12-05).

**Architecture:** `LaraCore/Cards/Card.swift` (parsing, limits, sums, the `card` tool; pure) and
`Lara/CardPanel.swift` (the window and drawing). The tool takes `kind` and `content` (lines, cells split by `|`).

## Global Constraints
- No change to the locked mic or Right Shift files. `scripts/check-mic-lock.sh` ok without override.
- The log gets the kind and how it went; `content` never, in any shape.
- Limits: table 5×10; bars 10, none negative; timeline 12; parts 10; maths 8; cell 60 characters.

## Review Focus
1. Hostile or silly sums (deep brackets, ÷0, huge numbers, letters) → refused, never a crash.
2. "+ 10%" → refused rather than a surprising answer.
3. All-zero bars or parts → no divide by zero.
4. Content sent as a list instead of text → refused and still not logged.
5. A card never takes the keyboard from the app in front.

### Task 1: Rules and tool (`Tests/LaraCoreTests/CardTests.swift`)
- [ ] Failing tests, then `Card.swift`; `swift test --filter Card`.
### Task 2: Window and wiring
- [ ] `CardPanel.swift`; AppModel adds the tool, closes the card on a new request and when hidden.
- [ ] Scratchpad program draws all five on the real screen. Checklist M15; tests three times; commit; ask to install.
