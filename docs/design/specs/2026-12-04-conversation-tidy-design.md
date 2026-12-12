# Long-conversation tidy-up — design (M4, "session compaction")

Source: `2026-12-02-almost-human-assistant-design.md` §5.8, §5.10. The owner chose approach A (2026-12-04).

## Intent
In a long session Almost Human should still know what was asked earlier.

## Today (`AlmostHumanMac/Session/AgentBrain.swift`)
History is the newest 40 messages, cut at an owner message; older ones are dropped. Every tool call and result
counts, so one fiddly request can take half. If the newest request alone passes 40 messages, `trimmed` returns
nothing and the whole conversation is lost (found by reading the code; not seen in the log).

## Approaches
| | Approach | Trade-off |
|---|---|---|
| **A, chosen** | Old exchanges shrink, in code, to the owner's words and Almost Human's answer | Nothing invented, no extra AI call; details from tools are gone |
| B | An AI-written summary of the old part | Denser; can be wrong, uses more of the free allowance |
| C | Raise the limit | Bigger, slower requests; still drops |

## How
- **Recent:** the newest whole requests that fit in 40 messages stay as they are today.
- **Older:** each becomes two messages: the owner's words (without the `<state>` block, up to 300 characters) and
  her answer (up to 500). Tool calls, tool results and pictures are dropped. No answer: marked as unanswered.
- **Limit (builder's call):** the newest 30 older exchanges are kept; beyond that the oldest go.
- A newest request too big to keep whole is slimmed the same way, never lost.
- Slimmed once, it is not cut again. Memory only: nothing new on disk; quitting clears it, as today.

## Not doing
No summaries by AI, no saving across restarts, no new setting, no change to what she remembers as facts, no mic change.

## Done when
Tests show an early request surviving a long run of tool-heavy ones, and the owner, after a long session, asks what
they asked at the start and she knows.
