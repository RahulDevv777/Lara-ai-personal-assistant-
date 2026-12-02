# Lara — Product Requirements (PRD)

Owner: the person who uses Lara every day. Non-technical. Judges Lara only by how she behaves on his Mac.
This file is the source of truth for **what Lara must do and how it must feel**. Code, plans and tests serve it.

## 1. What Lara is

A voice assistant that lives on the Mac. Tap **Right Shift** once and she is alive and listening.
Talk to her as many times as you like, for as long as you like. She does what you ask on the Mac (open apps,
click, type, search, files, calendar, reminders, notes, messages) and answers out loud. Tap **Right Shift**
again and she is completely off.

## 2. The flow (one request)

1. **Right Shift** → overlay + orb appear, **mic turns on** (macOS orange mic dot visible).
2. Owner speaks, as long as he wants. Pauses inside a sentence don't cut him off.
3. He stops talking → **mic turns off** (orange dot disappears). This is how the owner knows she heard him.
4. **WhisperKit** (on the Mac, offline) turns his speech into text.
5. The brain (see §3) decides what to do and runs the tools (apps, files, web, messages…).
6. Lara **speaks the answer** in the Kokoro voice (on the Mac).
7. **Mic turns back on** → she listens for the next request. Back to step 2. Any number of times.
8. **Right Shift** at any moment → everything stops at once: mic, speech, the running job. Nothing restarts.

What runs where:
- Ears (WhisperKit) and voice (Kokoro) run **on the Mac**, offline.
- Brain: free cloud models (NVIDIA; Google later) by the owner's decision of 2026-12-02; a local model when the owner asks.
- Model files live in `~/Library/Application Support/Lara/` and are downloaded **once**, ever.

## 3. How it must feel to the owner

- **Instant**: Right Shift → listening in under 1 second. Answer starts within a few seconds for simple asks.
- **Readable**: the orange mic dot is ON only while she is waiting for him, OFF while she works and talks.
  If it blinks while he is silent, or stays on while she works, something is wrong.
- **Reliable**: works on the 1st, 5th and 50th request in a row. Never "stuck thinking". Never silent.
  Every request ends with a spoken answer, even if the answer is "I couldn't do that, here's why".
- **Never asks again**: macOS permissions (Microphone, Accessibility, Screen Recording, Speech, Calendars…)
  are granted **once** and survive every update. Requires one stable signing identity.
- **Never re-downloads**: speech models are on disk once; launches never go to the internet for them.
- **No regressions**: what worked in the last version works in the next. A new version is only installed when
  every item in `BUGS.md` still passes (`docs/RELEASE_CHECKLIST.md`).
- **Does what he says**: typing, searching, pressing buttons and sending messages (iMessage, SMS, WhatsApp,
  Slack) happen without asking. Only **email sends**, deleting, paying/buying, overwriting files and risky shell
  commands ask first. Password apps, `.env` files, keys and passwords are never touched.
- **Newest command wins**: if he says something new while she asks yes/no, she drops the old job and does the new one.

## 4. Success criteria (all must hold on the owner's Mac)

1. Right Shift → mic dot on within 1 s, every time, including right after launch (shows "getting ready" if not).
2. 10 requests in a row by voice, each answered out loud, mic dot off-while-working / on-while-listening each time.
3. Silence for 60 s while listening: mic dot stays on, steady, no blinking; then a request is heard in full.
4. Right Shift during listening, thinking or speaking → all stops within 1 s, mic dot off, nothing restarts.
5. Install a new version → **no** permission prompts, **no** model download, first request works.
6. No request runs longer than 90 s without a spoken answer.
7. `docs/RELEASE_CHECKLIST.md` passes in full.

## 5. Must never break (each has an entry in BUGS.md)

- Right Shift on / off (hotkey) — BUG-01.
- Mic on while waiting, off while working, back on after the answer; never restarted while he is silent — BUG-01.
- Ears load from the Application Support folder, offline — BUG-03.
- Permissions survive updates (stable signing) — BUG-02.
- No endless "thinking" loops; every request ends with an answer — BUG-05.
- Safety rules above (email asks; secrets never read) — BUG-08, BUG-09.

## 6. Out of scope for now

Windows/Linux, barge-in (talking over her while she speaks), Gemini voices, MCP connections (later milestones).
