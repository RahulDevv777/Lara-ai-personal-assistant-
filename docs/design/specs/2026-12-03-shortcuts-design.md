# M4.7 — Taught shortcuts (short design)

Status: **approved by the owner 2026-12-03**: both kinds, taught first; a shortcut that sends **asks first** (§5, b).

## 1. Intent
The things done often take fewer words. A shortcut stores **the user's own instruction** under a phrase; the model
carries it out afresh each time with the normal tools. **Stored steps are never replayed by code** (memory design §0),
and the safety gate and result checks are unchanged.

## 2. What the user can say
- "When I say *start my day*, open Calendar and read me the weather." → saved.
- "Start my day." → she does those things.
- "What are my shortcuts?" · "Change start my day to …" · "Forget the start my day shortcut."
- "Forget everything" (already asks yes first) clears shortcuts too.

## 3. Rules, held in code
- Saved only from the user's own words of this request (or the two before): a web page, email, chat or file can't
  plant one. Phrase and steps pass the private-things filter.
- A phrase has at least two words and is not a control word (yes, no, stop, cancel). The same phrase replaces the old
  one. At most 20 shortcuts, 300 characters of steps each.
- A shortcut fires only when the whole request **is** the phrase, ignoring case, punctuation and words like "hey Almost Human",
  "can you", "please", "now". Anything extra ("start my day at nine tomorrow") is an ordinary request.
- Only the matching shortcut is sent with that request, marked as the user's own steps and a guide; it is not kept in
  the conversation history.
- Kept in `memory.sqlite` on the user's Mac. Nothing in the repository; examples there are made up.

## 4. Approaches
- **Own words, followed by the model; phrase matched in code** — chosen. Works when screens change; a bit slower.
- Recording tool calls and replaying them — fast, but breaks when anything moves, and already refused by the owner.
- Only a remembered fact, left to the model — no code match, so it would fire unreliably or unasked.

## 5. Shortcuts that send a message (owner's rule, 2026-12-03: "Yes, ask first")
A send during a shortcut asks yes/no first, whatever the channel: `send_message`, and pressing Send or Return in a
chat app by hand. Held in code. If the shortcut's steps are about sending, this also holds for the two requests after
it (a "which Alex?" or "keep going" must not slip through), and when she reads a saved shortcut to run it. Email,
delete and pay ask as before. Messages outside shortcuts send without asking, as before.

## 6. Not included
Shortcuts she learns herself (next step, own design and OK); skills installed or shared as files (later);
schedules; any change to the mic.

## 7. Done means
Tests for saving, replacing, forgetting, matching and near-misses, planted text refused, private text refused; then
the owner's check on the Mac.

## Added at review (2026-12-03)
- The teaching turn of a sending shortcut also asks before any send.
- "If I say…", "When I tell you…" teach too; an existing shortcut can be changed in plain words ("change … to …").
- Saved shortcuts are not kept in the conversation history, so they can't be run later from it without asking.
- Using or teaching a shortcut teaches nothing else (no habit noted).
