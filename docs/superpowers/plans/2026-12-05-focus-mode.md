# Focus Mode Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans (or subagent-driven-development). Checkboxes track steps.

**Goal:** For a set time, Lara reminds the user when they drift to a listed distraction.

**Architecture:** Pure logic in `LaraCore/Focus/`, one Accessibility reader in `LaraMac/Focus/`, a few lines of wiring
in `AppModel`. It runs on the existing 5 s tick and the existing intercept.

**Tech Stack:** Swift 6, SPM, Swift Testing, AppKit, Accessibility.

**Spec:** `docs/superpowers/specs/2026-12-05-focus-mode-design.md`

## Global Constraints
- No change to `TurnCoordinator.swift`, `Audio/`, `Hotkey/`, or the two Right Shift lines in `AppModel`.
  `scripts/check-mic-lock.sh` says ok; never `MIC_CHANGE_APPROVED`.
- Focus off: no new code runs on the tick.
- Defaults: 25 min (1–240); stay 10 s; repeat 180 s; at least 60 s between lines.
- Spoken lines are under 60 characters (so `tell` opens no talk-over mic) and never contain her name.
- Log: "focus started" / "focus nudge" / "focus ended" and counts only. Tests use `videos.example` style placeholders.
- Install only with `scripts/install.sh`.

## Review Focus
1. Ordinary requests with "focus" ("focus the Safari window") → not taken by focus.
2. The Mac sleeps past the end → one end line, no nudges.
3. A line that can't be said now (thinking, mid-sentence, idle) → said later, once.
4. A scheduled message or timed take over during focus → runs and speaks as today.
5. A take over that leaves a listed site in front → no nudge until the user leaves and returns.

---

### Task 1: Read the front page, proven on the Mac

**Files:** Create `Sources/LaraCore/Focus/FocusFront.swift`, `Sources/LaraMac/Focus/FrontPage.swift`

**Interfaces — Produces:** `public struct FocusFront: Equatable, Sendable { app: String; isBrowser: Bool; host: String?; title: String? }`;
`FrontPage.read() async -> FocusFront?` (nil when Lara is in front or nothing is).

- [ ] Implement: front app from `NSWorkspace`; password apps (`HandsTools.blocksApp`) name only; known browsers by bundle
  ID (Safari, Chrome, Edge, Brave, Arc, Firefox); window title and the `AXURL` of the first `AXWebArea`, searched off
  the main thread, 0.5 s element timeout, at most 400 elements. Only the host is kept.
- [ ] Temporary, never committed: a launch check in the app that every 5 s for 2 minutes logs only
  `browser yes/no, host read yes/no, title read yes/no`. `scripts/install.sh`, then `open -a Safari https://example.com`
  (and the owner's browser if different), read the log, remove the check.
- [ ] Expected: host read yes. If no: stop and tell the owner before Task 2.
- [ ] Commit.

### Task 2: Commands

**Files:** Create `Sources/LaraCore/Focus/FocusRequest.swift`; Test `Tests/LaraCoreTests/FocusTests.swift`,
`Tests/LaraMacTests/FocusWordsTests.swift`

**Interfaces — Produces:** `public enum FocusRequest: Equatable, Sendable { case start(minutes: Int), stop, add([String]), remove(String), list; public static func read(_ words: String) -> FocusRequest? }`

- [ ] Failing tests: "focus for 25 minutes" and "Hey Lara, focus for twenty minutes." → start; "start focus mode" →
  start(25); "focus for an hour" → start(60); "stop focus", "End focus mode." → stop; "add Videos and Chat App to my
  distractions" → add(["Videos","Chat App"]); "remove videos from my distractions"; "what are my distractions" → list.
  nil for: "focus the Safari window", "turn on do not disturb", "focus for 25 minutes and send a message to Alex",
  "don't stop focus", "what is focus mode", "focus for 900 minutes".
- [ ] In `LaraMacTests`: for each accepted phrase `ControlWord.detect(_, awaitingAnswer: false) == nil` and
  `HelperRequest.read(...) == nil`.
- [ ] Implement with whole-utterance patterns. Run `swift test --filter Focus`. Commit.

### Task 3: Session, list, replies

**Files:** Create `Sources/LaraCore/Focus/FocusSession.swift`, `Sources/LaraCore/Focus/FocusMode.swift`; extend the test file.

**Interfaces — Produces:**
`public enum FocusEvent: Equatable, Sendable { case nudge, ended(drifts: Int) }`
`FocusSession.init(minutes: Int, list: [String], now: Date)`; `mutating look(_ front: FocusFront?, now: Date) -> FocusEvent?`
(keeps returning a due event until `mutating said(_ event: FocusEvent, now: Date)`); `mutating forgive(_ front: FocusFront?)`.
`public struct FocusMode { init(file: URL); var active: Bool; mutating handle(_ r: FocusRequest, now: Date) -> String; look/said/forgive as above; static line(_ e: FocusEvent) -> String }`. The list is JSON in `focus.json`.

- [ ] Failing tests with a passed-in clock: nudge not before 10 s, once due; unsaid nudge stays due; after `said`,
  next at +180 s; leave and return → 10 s stay and 60 s gap; drifts counted once per drift; past end → only `.ended`,
  and after `said` the session is over; host `m.videos.example` and entry "videos" match, `notvideos.example` doesn't;
  app name match ignoring case; title used only for a browser with no host, whole word; nil front → no event;
  forgiven page silent until left. `handle(.start)` with empty list starts nothing and says how to add; list survives
  a new `FocusMode` on the same file; a broken file reads as empty and is not overwritten by reading.
- [ ] Every line from `line(_:)` and `handle` that is spoken unasked: under 60 characters, no "Lara".
- [ ] Implement, run, commit.

### Task 4: Wiring, checklist, install

**Files:** Modify `Sources/Lara/AppModel.swift`, `docs/RELEASE_CHECKLIST.md`, `ROADMAP.md`, `BUGS.md`, `docs/HANDOFF.md`, `docs/verification/m4.md`

- [ ] Intercept: `helperReply` first, unchanged; if nil, `focusReply(words)` (nil unless `FocusRequest.read` matches).
- [ ] `messageMoment`: `if focus.active { await focusMoment() }`; during a take over, `forgive` the front page.
  `focusSay`: hidden → `sayUnprompted`; listening → `coordinator.tell`; anything else → false. `said` only on true.
- [ ] Held: the agent-news `tell` gains `!focus.active`; lines from `runDueJob` go to `heldJobNews` while active and
  move to `jobNews` after the end or "stop focus". `sendDueMessage`, evening reminder, timed take overs untouched.
- [ ] Checklist **M12 Focus**: add a distraction; 2-minute focus; listed app and listed site each one line; other pages
  silent; works both put away and listening; "stop focus"; log holds no names.
- [ ] `swift test`, `scripts/check-mic-lock.sh`, `scripts/install.sh`; then running, no crash report, M1, M1a, M1b, M4,
  M5, M12 (owner's part marked as theirs). Docs, commit. No push.
