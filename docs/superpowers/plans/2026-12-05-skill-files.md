# Skill files Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Inline; no subagents (CLAUDE.md).

**Goal:** Longer ways of doing things, as text files the owner can read, edit and add.

**Spec:** `docs/superpowers/specs/2026-12-05-skill-files-design.md`

**Architecture:** `LaraCore/Skills/SkillFolder.swift` (files only) and `Skills.swift` (rules as a `MemoryStore`
extension, plus the `skill` tool). `AgentBrain` matches a run request in code and asks about a new or changed file.

## Global Constraints
- No change to the locked mic or Right Shift files. `scripts/check-mic-lock.sh` ok without override.
- Names: two words or more, up to 60 characters, no control words. File up to 4000 characters; 50 skills.
- Symlinks and hidden files are not skills. Shortcuts win over a skill with the same words.
- Tests use temporary folders and placeholder text. Skill text never goes into the log.

## Review Focus
1. A skill file planted or edited by anything else → asked before its first use; "no" runs nothing.
2. A web page asks her to save a skill → refused (not the owner's words).
3. Appending to a changed file by voice → it stays unapproved.
4. A skill that sends → the send asks first.
5. "Don't run X", "run X tomorrow", a one-word file name → an ordinary request.

### Task 1: Folder and rules
**Produces:** `public struct SkillFolder { init(_ dir: URL); static maxLength = 4000, maxSkills = 50;
names() -> [String]; text(_ name) -> String?; write(_ name, _ text) throws; trash(_ name) throws -> Bool }`;
`MemoryStore.skillAsked(turn:in:) throws -> SkillUse?` where
`public enum SkillUse { case ready(name, steps), needsYes(name, steps), unusable(line) }`;
`approveSkill(_ name, _ steps, turn)`; `saveSkill(name:steps:adding:turn:in:) throws`; `forgetSkill(name:turn:in:) throws -> Bool`.
- [ ] Failing tests (`Tests/LaraCoreTests/SkillTests.swift`): the Review Focus, run phrasings, refusals.
- [ ] Implement; `swift test --filter Skill`.

### Task 2: Tool, brain, wiring
**Produces:** `SkillTools.make(_ store, _ folder) -> ToolSpec` (save, add, list, forget; forget asks as delete);
`AgentBrain.setSkills(_ folder: SkillFolder, confirm:)`; state line starting `skill `, dropped from history;
skill turns teach nothing (`isShortcut` covers them; `KnowHow.never` has `skill`).
- [ ] Failing tests (`Tests/LaraMacTests/SkillRunTests.swift`) with the scripted client: ready → steps in state;
  needsYes + no → no model call; yes → steps, and not asked again.
- [ ] Implement; wire in `AppModel` with `~/Documents/Lara Skills` and the same confirmer.
- [ ] Checklist **M13 Skills**; `scripts/install.sh` after telling the owner; docs; commit. No push.
