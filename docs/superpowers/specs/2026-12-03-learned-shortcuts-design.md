# M4.8 — Shortcuts she learns herself (short design)

Status: **approved by the owner 2026-12-03** ("Yes, build it").

## 1. Intent
Tasks done often should take fewer wrong turns. After the same kind of task has worked several times, she keeps a
short note of **how** it worked and reads it next time.

## 2. Already decided (memory design §0, §3, §5) — unchanged
Only a hint, as text. Code never replays stored steps. A hint whose step fails is dropped. It forms after 3 repeats.
Typed or filled text is never kept. Messages teach no know-how beyond what is allowed there. The safety gate and
result checks are unchanged. Speed is hoped for, not promised: we measure it.

## 3. New mechanics
- **Built in code, no extra model call.** From the tool calls that ended ok, in order (failed tries are left out).
  Tool results, screens, pages and files are never read.
- **Kept:** tool names, app names, the kind of action, short words clicked, website address without anything after
  "?". **Never:** typed or filled text, searches in addresses, commands, file paths. Words that repeat the user's own
  request are replaced by "<their words>". Everything also passes the private-things filter.
- **Only from** a completed request with at least 2 calls that worked. **Never from** one that sent a message or email,
  asked yes/no (delete, risky click), used memory, notes or shortcuts, or was private.
- **Counted** with the same "alike wording" rule as habits; kept after the third time. At most 50; dropped after
  30 days unused.
- **Used:** one hint at most, only with an alike request, never with a taught shortcut; not kept in the conversation
  history.
- **Controls:** "What did you learn today?" lists it; "Forget how you …" removes it; "Forget everything" clears it;
  "Stop learning" stops both recording and using hints.

## 4. Approaches
- **Outline built by code from calls that worked** — chosen: cheap, and nothing from pages or messages gets in.
- A side model writing a how-to in prose — richer, but costs free-model calls and could copy private or planted text.
- Replaying recorded steps — refused earlier by the owner.

## 5. Limits, plainly
A clicked word can be a name or something a web page wrote; it stays on this Mac, is short, and is only a guide.
The note is rough, so some tasks will not get faster.

## 6. Done means
Tests: typed text and address searches never kept; failed calls left out; sending turns teach nothing; hint only for
an alike request; gone after its step fails; never in history; none on a shortcut turn. On the Mac: one harmless task
asked four times in slightly different words, first and fourth compared from the log (time and number of calls).

## Added at review (2026-12-03)
- The log notes "know-how ready / used / dropped" with the request number only, never words or steps.
- "Tell me …" counts as an ordinary request here; telling someone else is still a message and teaches nothing.
