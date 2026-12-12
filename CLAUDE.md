# Almost Human — rules for every session

Almost Human is a macOS voice assistant (Swift 6, SPM). The owner is non-technical and judges only what Almost Human does
on their Mac. Regressions are the worst possible outcome.

## Start of every session
1. Read, in this order: `docs/HANDOFF.md`, `ROADMAP.md` (WHERE WE STOPPED), `BUGS.md` (NEVER AGAIN rules first), `docs/PRD.md`,
   `docs/RELEASE_CHECKLIST.md`, and the current milestone's file in `docs/verification/`.
2. Run `git status`, `git log --oneline -5` and `scripts/check-mic-lock.sh`.
3. Tell the owner in a few lines: current milestone, where we stopped, next step. Then wait or do the task.
4. Do NOT read the whole repo or old chats. Use `grep` and targeted reads.

## THE MIC IS LOCKED
- Locked: `Sources/AlmostHumanMac/Session/TurnCoordinator.swift`, `Sources/AlmostHumanMac/Audio/`, `Sources/AlmostHumanMac/Hotkey/`
  (git tag `mic-locked-v1`; first accepted 2026-12-02, moved 2026-12-04 when the owner accepted talking over her.
  The earlier version is tag `mic-locked-v1-before-talk-over`. Locked again by the owner 2026-12-05 on the same files,
  the installed version.)
- Don't edit, refactor or "improve" them. Its known quirks (BUGS.md BUG-01) stay unless the owner asks.
- A change needs the owner's clear OK on the new behaviour, in words, first. Only then:
  `MIC_CHANGE_APPROVED=1 scripts/install.sh`, and move the tag only after they say the new one is good.
- Never set `MIC_CHANGE_APPROVED` or move the tag without that OK.
- A mic change is also run against the real mics before install (BUG-46): fakes passed while the real room failed.
- **Right Shift is locked too** (owner, 2026-12-05): `Hotkey/`, the coordinator's `toggle()`, and the line in
  `Sources/AlmostHuman/AppModel.swift` that connects the tap to it and the line that starts the watch.
  `scripts/check-mic-lock.sh` checks these. It does not check `AppModel.wakeUp`: don't change that without the OK either.
- Never push `backup/*` branches or `local-*` tags: they hold history with the owner's own words.

## Mic, delay, Right Shift: check the Mac before the code (added 2026-12-05, BUGS.md summary of that night)
When the report is a dead mic, slow answers or a dead Right Shift, in this order, and tell the owner what you see:
1. `scripts/check-mic-lock.sh`. If it says ok, going back to another version with the same files changes nothing.
2. Input volume: `osascript -e 'input volume of (get volume settings)'`. On the owner's Mac listening was slow at 50
   and quick at 21 (BUG-47). Offer the slider in System Settings → Sound → Input first.
3. Recording lengths, read at once (these log lines vanish within hours): `/usr/bin/log show --info --last 10m
   --predicate 'subsystem == "ai.almosthuman.app"'`, lines `Decoding 0.00s - N`. 30.00 means she never heard silence.
4. Her bubble: list Almost Human's on-screen windows (`CGWindowListCopyWindowInfo`). Since the notch (2026-12-11) a quick
   turn shows only the notch pill (layer 26, top centre, y 0); the orb (layer 25) comes down for the board, cards,
   questions, notices and errors, or when the pill is clicked. Settings, Voice, "Where she shows" can set Orb only. Width and height 0 means she is on but
   unseen, and a tap then closes her (BUG-44, open). Since 2026-12-11 the ordinary mic uses Apple's voice cleanup and stays open while she waits (no restart every 8 s); the pill appears when her ears are open (at most 2 s).
5. Right Shift: ask for two taps and watch that window go off and on.
Code changes to the locked files still need the owner's OK in words.

## Roadmap
- Work only on the current milestone in `ROADMAP.md`. Don't start the next until the owner says this one is OK.
- Update "WHERE WE STOPPED" before ending a session.

## Before any fix
- Reproduce it first. Collect evidence, don't guess:
  - Activity log: `sqlite3 ~/Library/Application\ Support/Almost Human/activity.sqlite "select … from events order by id desc limit 50"` (failures carry `why`).
  - macOS log: `/usr/bin/log show --last 10m --predicate 'process == "Almost Human"'` (plain `log` is a zsh builtin).
  - Mic on/off: `setPlayState (Started|Stopped) +Input`. Permissions: `subsystem == "com.apple.TCC"`.
  - Ears loaded: `Loaded models in` (subsystem `ai.almosthuman.app`).
- State the cause with the evidence before writing code. Change only what it needs.

## After any fix
- Add a regression test that fails on the old code and passes on the new, or a step in the checklist.
- Don't rewrite a test to make it pass unless the owner changed that behaviour; say so if you do.
- Update `BUGS.md` (only add; never delete history). Mark FIXED only after the owner is satisfied.
- Commit, with the Co-Authored-By line the session gives.

## After every version update (owner's rule, 2026-12-02)
- Update `CLAUDE.md` (if a rule changed), `ROADMAP.md` (WHERE WE STOPPED), `BUGS.md` and the milestone's
  verification file, in the same session as the update.
- Check the new version for new faults before calling it good: all tests, crash reports
  (`~/Library/Logs/DiagnosticReports`), failures in the activity log, the permission log (R6), and every
  BUGS.md "Verify" step that applies. Compare with the log even when the owner reports a pass.
- No bug already in `BUGS.md` may come back. A new finding is added there and told to the owner before any fix.

## Install
- Only with `scripts/install.sh` (mic lock, then all tests 3×). Run `docs/RELEASE_CHECKLIST.md`.
- Warn the owner first: until BUG-02 is fixed an install resets macOS permissions.
- Never say it works until the owner's Mac checks passed or they confirmed it.

## Safety, signing, files
- Only email sends, delete, pay/buy, overwrite and risky commands ask. Password apps and secret files are never touched.
- One bundle ID (`ai.almosthuman.app`). Aim: one stable signing identity (BUG-02); ask before touching the keychain.
- Models live in `~/Library/Application Support/Almost Human/`. Keys stay in the Keychain; never print, paste or type them.
- Memory is `memory.sqlite` there. Private things are refused in code (`AlmostHumanCore/Memory/MemoryFilter.swift`), and a fact
  must come from the owner's own words. Never weaken either. The GitHub repo is public: placeholder data only.

## Open source: no one's personal data, ever (owner's rule, 2026-12-03)
- Almost Human is an open-source tool: anyone should be able to download it, install it with one command, and use it with
  their own keys, memory, settings and plugins. Build every change for that person, not only for the owner.
- Nothing the owner (or any user) has fed Almost Human goes into the repository or GitHub: memory, activity log, chats,
  contacts, names, numbers, emails, places, habits, song or search requests, keys. Not in code, tests, docs, bug
  notes, commit messages or tool descriptions. Use made-up placeholders (Alex, Springfield, +91 98765 01234).
- When recording evidence from their logs or memory, describe it; don't copy the values.
- Nothing about one person is built into the app: name, region, folders, accounts and certificates come from the
  user's own Mac or settings.
- Before every push, check the outgoing text against the local records for names, numbers, emails and places.

## Pushing a version to GitHub (owner's rule, 2026-12-03)
- Development happens on the owner's Mac with their real use and data. Never delete or reset their memory, log, keys
  or settings to clean up: only what goes to GitHub is cleaned.
- When a version (M4, M5, …) has passed its tests, and the owner asks to push: swap anything personal for
  placeholders, run `scripts/check-public.py` (must say ok, or each line explained to the owner), then push.
- Almost Human is not being handed out yet. Before it is published to the world: one full audit of files **and history**
  (old commits, author email), plus the open-source readiness list in `ROADMAP.md`. Remind the owner then.

## When stuck
- After 2 failed fix attempts on one bug, STOP. Report evidence, what's ruled out, and the option to go back.

## Talking to the owner
- Short replies: what I changed / what I updated / what to do now (click by click). No jargon.

## Commands
- Tests: `swift test` · Brain without voice: `.build/debug/almost-human-cli run "<ask>"` · Ears timing: `.build/debug/almost-human-cli ears`
