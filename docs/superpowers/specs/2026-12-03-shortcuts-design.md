# M4.7 — Taught shortcuts (short design)

Status: **waiting for the owner's OK** and one choice (§5). Owner chose "both, taught first" (2026-12-03).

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
- A shortcut fires only when the whole request **is** the phrase, ignoring case, punctuation and words like "hey Lara",
  "can you", "please", "now". Anything extra ("start my day at nine tomorrow") is an ordinary request.
- Only the matching shortcut is sent with that request, marked as the user's own steps and a guide; it is not kept in
  the conversation history.
- Kept in `memory.sqlite` on the user's Mac. Nothing in the repository; examples there are made up.

## 4. Approaches
- **Own words, followed by the model; phrase matched in code** — chosen. Works when screens change; a bit slower.
- Recording tool calls and replaying them — fast, but breaks when anything moves, and already refused by the owner.
- Only a remembered fact, left to the model — no code match, so it would fire unreliably or unasked.

## 5. Shortcuts that send a message (the owner decides)
Email, delete and pay ask first whatever is chosen.
- (a) Allowed; sends as messages do today, without asking. Anyone near the mic saying the phrase sends it. **My pick.**
- (b) Allowed, but a send started by a shortcut asks first. A new "ask" rule; only on the owner's word.
- (c) Shortcuts can't send messages.

## 6. Not included
Shortcuts she learns herself (next step, own design and OK); skills installed or shared as files (later);
schedules; any change to the mic.

## 7. Done means
Tests for saving, replacing, forgetting, matching and near-misses, planted text refused, private text refused; then
the owner's check on the Mac.
