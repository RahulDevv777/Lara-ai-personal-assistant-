# M4, first part — Memory (design)

Status: **approved by the owner 2026-12-03, with the changes below.** M4.1 is being built.

## 0. Owner's changes at approval (2026-12-03)

- Shortcuts must not make her "clumsy" or let her stop "computing and telling the answer": know-how is only a hint.
  At most a few hints per request, as text. Stored steps are never replayed by code. A hint whose step fails is
  dropped. The safety gate and result checks are unchanged.
- "Not only just the emails or address … anything, the frequently, the things I do, it learns upon it": M4.2/M4.3 also
  count repeated requests (owner's words and tool names only). A pattern becomes a hint after it repeats (3 times, my
  suggestion), appears in "What did you learn today?" and can be forgotten.
- "I want you to take care of this" (facts sent online, filter misses, other voices, extra model calls): M4.1 makes no
  extra model calls; only a capped list of facts is sent; a told fact must match the owner's own words of that
  request; M4.2 caps and skips side calls.

## 0b. Owner's request, 2026-12-03 ("it has to remember on its own")

- A told fact may use the owner's words of this request **and the two before it** (never private or message ones).
- Similar wordings count as one habit.
- The side call now runs for requests where the owner speaks about themselves (my, I, we, an email, a long number),
  not every third request. Still after the answer, no tools, 40 a day, skipped while the model is resting.
- "Stop learning" / "start learning" are done in code.

## 1. Intent

Owner (2026-12-03): remember what they ask her to, and also pick things up herself, "so next time it can perform way
faster, knowing what I ask". She may keep what "any other real person also can listen and store". She may not keep
private things: "a password or an ENV file", "a photo", or "a chat in the WhatsApp I have sent". She can remember
"the Gmails" and "the task that are the commands I gave it".

## 2. What is saved

| Kind | Example | Where it comes from |
|---|---|---|
| Told facts | "Remember that I like filter coffee" | The owner asks |
| Learned facts | They mention their manager's name while asking for something | The owner's own words only |
| Task know-how | "Play songs" → opens the YouTube search address, clicks the first result | A request that worked |

"Gmails" is read as **email addresses** the owner says or uses, with whose they are. Not the text of emails.
(My reading; the owner corrects it if wrong.)

## 3. What is never saved (enforced in code, not only asked of the model)

- Passwords, keys, tokens, backup or one-time codes, `.env` and other secret files, anything from password apps.
- Card, bank and government ID numbers (my addition). Phone numbers and email addresses **are** allowed.
- Photos, screenshots, and anything read from the screen, a file, a web page, an email or a chat.
- The text of any message or email sent or received (WhatsApp, iMessage, SMS, Slack, Mail).

How:
1. The learning step is given **only the owner's words and the names of the tools used**. Never tool results, pictures
   or file contents. This also stops a web page or message from planting a "memory".
2. A request that sent or drafted a message or email teaches **no facts** (the message is inside the owner's words).
   Know-how keeps only the channel and recipient name.
3. Every item passes a code filter before it is stored (key-shaped tokens, secret file names, card numbers that pass
   the Luhn check, words like password/PIN/OTP/CVV/account/IFSC/Aadhaar/PAN/passport next to a value). A hit is dropped; if the owner asked, she says she doesn't keep that.
4. Know-how never keeps typed or filled text.

**Limit, stated plainly:** a filter can miss a private thing said aloud in unusual words, and the mic can hear other
people. "Forget that" removes it.

## 4. Owner controls (by voice or typing)

- "What do you remember about me?" · "What did you learn today?"
- "Forget that" / "Forget my coffee preference" → removed.
- "Forget everything" → asks yes first.
- "Stop learning on your own" / "Start learning again". Told facts still work while learning is off.
- A changed fact replaces the old one.

## 5. Behaviour

- Facts live in `~/Library/Application Support/Almost Human/memory.sqlite`, never in the repository.
- The facts relevant to a request go with it to the online model.
- Learning runs **after** she has answered, on the small side-job model. It never delays or changes the answer; if the
  model is busy or fails, nothing is learned. It uses extra free-model calls, which could meet a rate limit sooner.
- Learned facts are saved silently (no extra speech).
- Know-how is a hint only. The safety gate and result checks apply as before; if the hint fails she works it out.
  Speed-up is expected for repeated tasks, not promised: we time one before and after.

## 6. Approaches considered

- **Only when told.** Safest and simplest; she never gets faster on her own.
- **Learn from the whole conversation, model told to skip private things.** Learns the most; private data would reach
  memory whenever the model slipped (as with BUG-15, an instruction alone did not hold).
- **Told, plus learning from the owner's words only, with code filters** — chosen. The owner picked "only when told"
  plus learning with restrictions; this is how the restrictions are made to hold. Cost: she learns less, because she
  never learns from what is on screen.

## 7. Order of building (each installed and checked on the Mac before the next)

1. **M4.1 Told facts:** remember, list, replace, forget; facts used in answers.
2. **M4.2 Learning on her own:** with the rules in §3, and the stop/start control.
3. **M4.3 Task know-how.** (Moved later on 2026-12-03; M4.3 is now lists and reminders.)

## 8. Not changed, not included

- The locked mic files. The safety gate's rules. Existing tools and how they behave.
- Reminders and lists, briefing, notes folder, skills, background jobs, conversation compaction: later M4 parts.
- No new window or settings page (my call).

## 9. Done means

Tests for every "never saved" line (each must be refused or dropped), for forget/replace, and for learning getting no
tool results; then the owner's check on the Mac, recorded in `docs/verification/m4.md`. All older tests and BUGS.md
checks still pass.

## 10. Left to the builder

Table layout, how relevant facts are picked, exact wording of the learning instruction.
