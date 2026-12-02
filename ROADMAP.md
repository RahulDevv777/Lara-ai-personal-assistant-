# Lara — roadmap (M0 to M6)

What gets built, in order. Taken from the design (`docs/superpowers/specs/2026-12-02-lara-assistant-design.md` §6).
Read with `docs/PRD.md` (how Lara must behave) and `BUGS.md` (what is broken).

Status words: **Done** (built and checked), **Built, not working on the Mac**, **Built, not checked on the Mac**, **Not started**.

**Rule: nothing new gets built while M1 (the mic) is broken.** Fix the mic first, then go on.

---

## M0 — Core and contract — Done (2026-12-02)

The brain with no voice or screen:
- How tools are described and run, the list of tools, the safety gate (what asks first, what is blocked).
- Free NVIDIA models first, backups when one is busy or rate-limited, local model only when asked.
- The step-by-step agent that calls tools, with time limits.
- Lara's personality.
- `lara-cli` to chat with the brain from Terminal.

Finished when: all scenario tests pass with no internet. Record: `docs/verification/m0.md`.

## M1 — Body: voice and screen — Built, NOT working on the Mac (BUG-01)

- Tap Right Shift → Lara appears and the mic dot comes on.
- She listens (WhisperKit, on the Mac), the dot goes off while she works, she answers out loud (Kokoro, on the Mac),
  then the dot comes back on. She keeps going until Right Shift is tapped again.
- "Hey Lara" wake phrase, typing a question, the orb on screen.
- `open` (apps, files, folders, links) and `look` (see the screen).
- Permission setup screen.

Finished when: tap Right Shift, ask about the screen, hear the answer in Kokoro — ten times in a row
(`docs/RELEASE_CHECKLIST.md` M1–M5). Record: `docs/verification/m1.md`.

**Now:** the owner reports the mic is still broken (2026-12-02, night). The mic code was put back to the
5:24 PM version (the last saved version before 6:30 PM, when it worked for him). Next session: reproduce with
the Mac's logs before changing anything (CLAUDE.md "Before any fix").

## M2 — Hands — Done (2026-12-02)

- Read any app's window, click by visible words, fill fields, pick from menus, scroll, press keys, type.
- Check the right app is in front before acting; risky clicks ask; confirmation cards.

Finished when: fill a form and click a button in a real app, checked.

## M3 — Work — Built, not checked on the Mac

- Files: write new files, search, move to Trash (overwrite and delete ask).
- Shell commands with an allow-list (risky ones ask, secrets blocked).
- Web search and reading pages.
- Calendar, Reminders, Contacts, Notes, Mail, Messages.
- Sending: iMessage/SMS, WhatsApp, Slack send without asking; only email asks first (owner rule).

Finished when: the "reply to Priya" scenario works, and WhatsApp/Slack sends are checked on the Mac
(`RELEASE_CHECKLIST.md` M8). Record: `docs/verification/m3.md`.

## M4 — Memory and doing things on her own — Not started

- Remembers facts about the owner; forgets when asked. Shortens long conversations.
- Lists (today / later), reminders with snooze, morning briefing.
- Second-brain notes folder.
- Scheduled jobs and background helpers (maker, researcher, organizer, operator) with a progress corner.
- Skills: use, save, install, and learn from a long request.
- Focus mode with a distraction list.

## M5 — Show and talk — Not started

- Point at and circle things on screen; step-by-step trails for "how do I…".
- Drawn cards beside the window: flow, table, bars, timeline, map, maths.
- Live call mode; other voice options.
- Different looks for the orb, each with its own voice.
- Connections to outside apps and services (MCP).

## M6 — Release — Not started

- README, docs, MIT licence, automatic builds, signing notes (one stable signature — BUG-02),
  full scenario test suite, guide for contributors.

## Later (not in v1)

- Memory shared between the owner's Macs through a folder he picks.
- Windows and Linux.
