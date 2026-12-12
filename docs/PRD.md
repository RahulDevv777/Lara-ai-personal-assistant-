# Almost Human — Product Requirements (PRD)

Owner: the person who uses Almost Human every day. Non-technical. Judges Almost Human only by how she behaves on their Mac.
This file says **what Almost Human must do and how it must feel**.
Where we are and what comes next: `ROADMAP.md`. What broke before and must not break again: `BUGS.md`.

## 1. What Almost Human is

A voice assistant that lives on the Mac. Tap **Right Shift** once and she is awake and listening. Talk to her
as many times as you like. She does what you ask on the Mac and answers out loud. Tap **Right Shift** again
and she turns off.

## 2. The mic — LOCKED (owner accepted, 2026-12-02)

The owner chose the 5:24 PM listening version and called it exactly the version they need.
It is saved as git tag **`mic-locked-v1`**. Nobody changes it without the owner's clear OK.

Since 2026-12-04 the locked version also includes talking over her (owner accepted): during longer answers a second,
echo-cancelled mic is on, so the dot shows while she speaks. A setting turns that off.

1. Right Shift → orb appears, mic on (orange dot at the top of the screen).
2. Owner speaks. Short pauses don't cut them off.
3. They stop → mic off (dot goes away). That is how they know she heard them.
4. The ears (WhisperKit, on the Mac) turn speech into text.
5. The brain decides what to do and runs the tools.
6. She speaks the answer (Kokoro voice, on the Mac).
7. Mic back on. Back to step 2, any number of times.
8. Right Shift → off.

Known quirks of this version (listed in BUGS.md BUG-01; leave them unless the owner asks for a fix):
- After about 8 seconds of silence the dot may blink once while the mic restarts.
- At a yes/no question, if she doesn't catch a clear yes or no, she waits for a click on the card.
- In a rare failure, her error message can turn the mic back on after Right Shift.

## 3. Brain and models

- Brain: free cloud models (NVIDIA; Google later). A local model only when the owner asks.
- Ears and voice run on the Mac. Their files live in `~/Library/Application Support/Almost Human/`, downloaded once.
- The first start after an install can take about 3 minutes while the ears get ready (seen: 177 s).

## 4. What she can do

| Area | Examples | Milestone |
|---|---|---|
| Talk | Right Shift, speak, spoken answer | M1 |
| See and open | look at the screen, open apps, files, folders, links | M1 |
| Work apps | list windows, read a window, click by words, fill fields, menus, scroll, keys, type | M2 |
| Work | files, shell, web, calendar, reminders, contacts, notes, mail, messages, WhatsApp, Slack | M3 |
| Memory, helpers, drawing, release | see ROADMAP.md | M4–M6 |

## 5. Owner rules (safety)

- Typing, searching, pressing Return or buttons, and sending by iMessage, SMS, WhatsApp or Slack: **just do it**.
- **Ask first:** sending email, deleting, paying or buying, overwriting a file, risky shell commands.
- **Never:** password apps, `.env` files, passwords, keys, backup codes. Keys are never printed or pasted.
- She may open any other folder.

## 6. How it must feel

- Right Shift → listening in under a second (after the ears are ready).
- Works on the 1st, 5th and 50th request in a row.
- Every request ends with a spoken answer, even if it is "I couldn't do that, because…".
- No endless "thinking". No request over 90 seconds without an answer.
- Permissions granted once and kept after updates (**not true yet** — BUG-02).
- What worked yesterday works today.

## 7. Done means

A feature is done only when the owner has tried it on their Mac and said it works, and the result is written
in `docs/verification/`. Passing tests alone is not done.

## 8. Not in scope for now

Windows/Linux, talking over her while she thinks or works, Gemini voices, MCP connections.

Talking over her **while she speaks** moved into scope on 2026-12-04 (owner; design
`design/specs/2026-12-04-talk-over-design.md`). §2 describes the ordinary mic, which is unchanged; a second,
echo-cancelled mic is on only while she speaks, and a setting turns it off.
