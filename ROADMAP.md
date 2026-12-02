# Lara — roadmap (M0 to M6)

Design source: `docs/superpowers/specs/2026-12-02-lara-assistant-design.md` §6.
Read with `docs/PRD.md` (how Lara must behave) and `BUGS.md` (what broke, and the never-again rules).

---

## ▶ WHERE WE STOPPED (2026-12-02, about 11:30 PM)

- **Current milestone: M2 (hands) — being re-checked on the owner's Mac.**
- Installed on the Mac: commit `6f8f762` (same app code as `b883ad0`, new signature). Mic locked as git tag `mic-locked-v1`.
- Last evidence: Lara was used by voice at 11:19 PM and 11:23 PM. "Look at the screen" **failed** both times:
  *Screen Recording permission is off* (the reinstall reset it, BUG-02).
- Not yet done: the M2 voice tests (`docs/verification/m2.md`).

### Next steps, in order
1. Owner turns Screen Recording and Accessibility back on for Lara (steps in `docs/verification/m2.md`).
2. Owner says the M2 test commands; results go in that file.
3. BUG-02: certificate "Lara Dev" added with the owner's OK; builds sign with it. **Installed 2026-12-02 23:35** (`6f8f762`).
   At the next install the owner grants permissions once more; check R6 and M9.
4. Fix only what failed in M2, one bug at a time.
5. M2 all pass and the owner says yes → start checking M3.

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

## M2 — Hands — 🔶 NOW: being re-checked

Read any app's window, click by visible words, fill fields, menus, scroll, keys, type; risky clicks ask.
Built and tested in code. There is no record that it was ever checked on the owner's Mac.
Done when: every line in `docs/verification/m2.md` passes and the owner says so.

## M3 — Work — ⏸ Built, not checked on the Mac (waits for M2)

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
