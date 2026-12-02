# Lara — roadmap (M0 to M6)

Design source: `docs/superpowers/specs/2026-12-02-lara-assistant-design.md` §6.
Read with `docs/PRD.md` (how Lara must behave) and `BUGS.md` (what broke, and the never-again rules).

---

## ▶ WHERE WE STOPPED (2026-12-03, about 12:45 AM)

- **Current milestone: M3 (work).** Owner reports everything works except WhatsApp (#10, BUG-15).
- BUG-15 fixed and installed 00:41 (`eaf1999`); owner re-tests #10. M3 is done only after that and the owner's OK.
- BUG-14 fixed. BUG-13: owner accepted, no fix. Mic locked as git tag `mic-locked-v1`.
- GitHub: `RahulDevv777/Lara-ai-personal-assistant-`, **public** by the owner's choice. `main` and tag `mic-locked-v1`
  pushed 2026-12-03; older milestone branches not pushed. Push only Lara there.

### Next steps, in order
0. Owner decides on BUG-16 (crash on a keyboard shortcut; recommended before M4).
1. Owner re-tests M3 #10 with a person saved in Contacts, and checks no group got it.
2. Done: pushed to GitHub. The repository is public: keep real names, numbers and keys out of new files.
3. M3 OK from the owner → M4.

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

## M3 — Work — 🔶 NOW: built, being checked on the Mac

Files, shell, web, Calendar, Reminders, Contacts, Notes, Mail, Messages, WhatsApp, Slack; only email asks.
Done when: the "reply to Priya" scenario works and WhatsApp/Slack sends are checked.
Record: `docs/verification/m3.md`.

## M4 — Memory and doing things on her own — ⬜ Not started

Remembers facts and forgets on request; lists, reminders with snooze, morning briefing; second-brain notes;
scheduled jobs and background helpers; skills; focus mode.

## M5 — Show and talk — ⬜ Not started

Point and circle on screen; drawn cards; live call mode; other voices; orb looks; MCP connections.

## M6 — Release — ⬜ Not started

README, docs, MIT licence, automatic builds, stable signing notes, full scenario tests, contributor guide.

## Later

Memory shared between the owner's Macs; Windows and Linux.
