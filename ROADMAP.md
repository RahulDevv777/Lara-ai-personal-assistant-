# Lara — roadmap (M0 to M6)

Design source: `docs/superpowers/specs/2026-12-02-lara-assistant-design.md` §6.
Read with `docs/PRD.md` (how Lara must behave) and `BUGS.md` (what broke, and the never-again rules).

---

## ▶ WHERE WE STOPPED (2026-12-04)

- **Start with `docs/HANDOFF.md`.**
- **M4 focus mode: built, sterner lines added and accepted by the owner 5 Dec** (checklist M12; Chrome sites not
  verified). After it: skills as files.
- **5 Dec: the owner asked for the long-conversation tidy-up back.** Restored and installed over the 19:30 code.
  Second, longer try passed (owner's report, 5 Dec ~01:02). Next in M4: focus mode, skills as files.
  Open from the try: BUG-53 (opening Finder). The main-bubble fix is still not in the app.
- **5 Dec: mic and Right Shift locked on the installed version.** Open: BUG-47 (delay, watching), BUG-44 (main
  bubble can be 0 by 0). See the summary at the end of `BUGS.md` and "Mic, delay, Right Shift" in `CLAUDE.md`.
- **Pushed history (5 Dec):** the work since the last push went to GitHub as one commit, the owner's quoted words
  replaced by descriptions. Commit numbers cited in these notes are on the owner's Mac (`backup/pre-push-2026-12-05`).
- **5 Dec ~00:25: the owner had the app taken back to 4 Dec 19:30** (code of 6bb9b21). The tidy-up below and the
  main-bubble fix (da0f9f7) are not in the app. Installed 00:28; owner: reported that it works. BUG-44 (main bubble) and BUG-47 are open.
- **M4 long-conversation tidy-up: built, waiting for the owner's try** (approach A, design approved). Plan:
  `docs/superpowers/plans/2026-12-04-conversation-tidy.md`. Focus mode comes after (needs the owner's own words on
  what it should do).
- **M4.11 step 2, part 2 (maker): ✅ accepted by the owner (2026-12-04, about 19:29). M4.11 background agents is
  complete.** NEXT in the order below: focus mode and long-conversation tidy-up (explain and get a yes first).
  Open: BUG-51 (finding the finished document).
  Plan: `docs/superpowers/plans/2026-12-04-maker.md`.
- **M4.11 step 2, part 3 (organizer) with part 1: ✅ accepted by the owner (2026-12-04, about 19:06; No and Yes both
  tried).** Plan: `docs/superpowers/plans/2026-12-04-organizer.md`. The maker followed (above).
- **M4.11 step 2, part 1 (Yes/No questions from an agent): built and tested in code, not installed** (owner: agreed to start). No agent asks yet; the owner tries it with the organizer. Plan:
  `docs/superpowers/plans/2026-12-04-agent-questions.md`. The organizer was built next (below), before the maker.
- **M4.12 talking over her, research answers spoken back: ✅ accepted by the owner (2026-12-04, about 16:55).**
  `mic-locked-v1` now marks this version. Record: docs/verification/m4.md.
- **M4.11 background agents, step 1 (researcher): ✅ accepted with it** (BUG-45 closed). The corner panel (BUG-44) is
  fixed and was measured in the installed app.
- **NEXT, in a new session (the owner: agreed to move on): M4.11 step 2** — ask-backs, then maker and
  organizer. Design and plan: `docs/superpowers/{specs,plans}/2026-12-04-background-agents*`. Say in plain words what
  step 2 will do, and get their yes, before building.
- Open, not asked for: BUG-43 (needs OK), BUG-47 (watching), BUG-49 (Lara's own notes on the Desktop).
- **M4.10 screen helper: all three steps accepted by the owner (2026-12-04).** "Take over …" now or at a set time;
  the owner's own timed run is in the log (set 12:51, ran 12:55). Not yet seen on the Mac: the ten-minute skip, Right
  Shift during a warning, list and cancel by voice. BUG-39: one command now starts or schedules, both seen working on the Mac (13:37, 13:52). BUG-42 watching; a temporary local log of heard words is on. BUG-40 fixed for restarts (a new build asks once). BUG-37, 38, 41 fixed. Record: docs/verification/m4.md. Not pushed.
- **M4.1 (told facts): accepted by the owner.**
- **Learning stays (owner: "it has to remember on its own"); improved and installed** (`Memory/Habits.swift`; design
  §0b). BUG-18, BUG-19, BUG-21 changed, not yet seen in real use. The owner wants no more test sheets for it:
  check `memory.sqlite` and the log at the start of the next session. BUG-20 open.
- BUG-16 fix installed 01:00; no new crash report since. Mic locked as git tag `mic-locked-v1`.
- GitHub `RahulDevv777/Lara-ai-personal-assistant-` is **public**: no real names, numbers or keys in new files.
  Everything up to scheduled messages (with the 5-second pause) pushed 2026-12-03; push only when the owner asks.

### Next steps, in order
1. **M4.3 lists and reminders: accepted by the owner.** Open from the log: BUG-23, BUG-24 (owner chose briefing first).
2. **M4.4 morning briefing (Gmail and Apple Mail apart): accepted by the owner.** 
3. **M4.5 notes folder: accepted by the owner.** A plain "make a note" stays in the Lara folder.
   **M4.6 pending notes and the 9 pm spoken reminder: accepted by the owner** (spoken reminder confirmed in the log
   14:22). Not yet seen on the Mac: ticking one note of several, and stopping the reminder with Right Shift.
   BUG-26 (extra Apple reminder) fixed and accepted. BUG-25 open.
   **M4.7 taught shortcuts (a send during one asks first): accepted by the owner.** A send through a shortcut
   after a "yes" has not been seen on the Mac (tests only).
   BUG-29 (voice cut off) fixed and accepted.
   **M4.8 shortcuts she learns herself: accepted by the owner.** Not yet seen on the Mac: a task run with a hint,
   so no speed gain is claimed. BUG-30 (minor) open.
   **M4.9 scheduled jobs: accepted by the owner** (`docs/verification/m4.md`). BUG-32 fixed and accepted. BUG-31
   fixed, installed 21:09, watching. BUG-33 closed (owner: no fix).
   **Scheduled messages: accepted by the owner** (sent on the Mac 22:43; `docs/verification/m4.md`). BUG-34 fixed and
   accepted. Unseen: the second ask and 30 s close (BUG-35). BUG-36 watching.
   Owner disliked keeping still for WhatsApp: 5-second pause with a warning installed 22:52, accepted.
   Then: background helpers (own design) → focus mode and long-conversation tidy-up → skills as files.
   Then M5, M6.
4. Check learning from real use at the start of the next session (BUG-18, 19, 21).

### Open source readiness (owner's goal, 2026-12-03; not started)
Missing today: a README, a licence, a one-command install that works on someone else's Mac (the build needs the
local "Lara Dev" certificate, and `install.sh` needs the mic lock tag), first-run setup for their own model keys,
and a way to add their own plugins; dashboards that show a new user how everything works (owner: later).
`AudioPlayerTests` needs a working audio output, so automatic builds without one (M6) must allow for it.
Final audit before publishing to the world: files and history (old commits still hold earlier personal examples and
the author email).

### Files involved
| Area | Files | May change? |
|---|---|---|
| Mic and listening | `Sources/LaraMac/Session/TurnCoordinator.swift`, `Sources/LaraMac/Audio/`, `Sources/LaraMac/Hotkey/` | **No — locked** |
| M2 hands | `Sources/LaraMac/Hands/` (`HandsTools`, `StepRunner`, `MacDriver`, `UITree`, `TextMatch`) | Yes, for a proven M2 bug |
| Look and open | `Sources/LaraMac/Screen/ScreenTools.swift` | Yes, for a proven bug |
| What asks first | `Sources/LaraCore/Safety/` | Only if the owner changes a rule |
| App and cards | `Sources/Lara/` | Yes, for a proven bug |

### Why the mic bug took so long (2026-12-02, from the git history)
- The mic code was changed again and again between 8:35 PM and 11:09 PM
  (`5cc29b4`, `73069d2`, `034b357`, `13a417e`, `1b522b4`, `f4eddde`, `ffdbad8`, `8d7bc80`),
  instead of going back early to the last version the owner was happy with.
- Fixes were made without first reproducing the fault on the owner's Mac.
- A feature nobody asked for ("listen while working") made the mic flicker and cut jobs off.
- A second fault (the ears loading from Documents and going online) was mixed into the same symptom,
  and its fix sat uninstalled because one test failed.
- Every reinstall reset macOS permissions, so each version behaved differently.
- Which change finally broke it was **never proven**. Going back to the 5:24 PM version is what settled it.

---

## M0 — Core and contract — ✅ Done

Tools, the safety gate, free NVIDIA models with backups, the step-by-step agent, personality, `lara-cli`.
Record: `docs/verification/m0.md`.

## M1 — Body: voice and screen — ✅ Done (owner accepted the locked mic, 2026-12-02)

Right Shift, listening, spoken answers, orb, `open`, `look`, permission screen.
"Hey Lara" and typed questions were not separately re-checked. `look` needs Screen Recording turned on.
Record: `docs/verification/m1.md`.

## M2 — Hands — ✅ Done (owner accepted, 2026-12-02; BUG-13, BUG-14 open)

Read any app's window, click by visible words, fill fields, menus, scroll, keys, type; risky clicks ask.
Built and tested in code. Checked on the owner's Mac 2026-12-02: `docs/verification/m2.md`.

## M3 — Work — ✅ Done (owner accepted, 2026-12-03; BUG-16 open)

Files, shell, web, Calendar, Reminders, Contacts, Notes, Mail, Messages, WhatsApp, Slack; only email asks.
Done when: the "reply to Priya" scenario works and WhatsApp/Slack sends are checked.
Record: `docs/verification/m3.md`.

## M4 — Memory and doing things on her own — 🔶 NOW: background agents accepted; next focus mode and tidy-up

Remembers facts and forgets on request; lists, reminders with snooze, morning briefing; second-brain notes;
scheduled jobs and background helpers; skills; focus mode.

## M5 — Show and talk — ⬜ Not started

Point and circle on screen; drawn cards; live call mode; other voices; orb looks; MCP connections.

## M6 — Release — ⬜ Not started

README, docs, MIT licence, automatic builds, stable signing notes, full scenario tests, contributor guide.

## Later

Memory shared between the owner's Macs; Windows and Linux.
