# Lara — rules for every session

Lara is a macOS voice assistant (Swift 6, SPM). The owner is non-technical and judges only what Lara does
on his Mac. Regressions are the worst possible outcome.

## Start of every session
1. Read `docs/PRD.md` (what Lara must do and feel like) and `BUGS.md` (every bug, cause, fix, check).
2. Do NOT read the whole repo. Use `git log --oneline`, `grep`, and targeted reads. Use a subagent for broad exploration.
3. Check `git status` for uncommitted work before changing anything.

## Before any fix
- Reproduce it first. Collect evidence, don't guess:
  - Activity log: `sqlite3 ~/Library/Application\ Support/Lara/activity.sqlite "select … from events order by id desc limit 50"` (failures carry `why`).
  - macOS log: `/usr/bin/log show --last 10m --predicate 'process == "Lara"'` — use `/usr/bin/log`; plain `log` is a zsh builtin and prints nothing.
  - Mic on/off: grep the macOS log for `setPlayState (Started|Stopped) +Input`. Permissions: `subsystem == "com.apple.TCC"`.
  - Speech model load: grep for `Loaded models in` (subsystem `ai.lara.app`).
- If the evidence is missing, add logging, reproduce, then read it.
- State the root cause with the evidence (log lines, timestamps) before writing code.
- Change only what the root cause needs. No new behaviour the owner didn't ask for (BUGS.md BUG-04).
- Never change how the mic turns on/off without the owner agreeing to the behaviour first (PRD §2).

## After any fix
- Add a regression test that fails on the old code and passes on the new (show both runs).
  If it can't be automated, add a manual step to `docs/RELEASE_CHECKLIST.md`.
- Don't rewrite an existing test to make it pass unless the owner changed that behaviour; say so if you do.
- Update `BUGS.md` (symptom, root cause, fix, how to verify) in the same commit.
- Commit. End commit messages with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Before every release (install)
- Run `docs/RELEASE_CHECKLIST.md` in full and verify every BUGS.md item.
- Install only with `scripts/install.sh` (runs all tests 3× and refuses on any failure).
- Never tell the owner it works until the checklist's on-Mac checks passed or he confirmed them.

## Signing, bundle, files
- One stable signing identity and one bundle ID (`ai.lara.app`). Never ship ad-hoc signed builds:
  ad-hoc signing makes macOS reset every permission on each install (BUG-02).
- Model files live in `~/Library/Application Support/Lara/` (Whisper under `huggingface/`).
  Never in Documents/Desktop, never deleted on rebuild, never re-downloaded at launch (BUG-03).
- Keys stay in the Keychain (`ai.lara.keys`). Never print, paste or type them.

## When stuck
- After 2 failed fix attempts on the same bug, STOP. Report what you learned (evidence, ruled-out causes,
  next experiment) to the owner instead of trying a third fix.

## Talking to the owner
- Short replies in three parts: what I changed / what I updated / what to do now (click-by-click).
- No jargon, no milestone names. Be honest about what is not verified on his Mac.

## Useful commands
- Tests: `swift test` · Install: `scripts/install.sh` · Brain without voice: `.build/debug/lara-cli run "<ask>"`
- Time the ears: `.build/debug/lara-cli ears`
