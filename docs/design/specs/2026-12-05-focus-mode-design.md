# Focus mode — design (M4)

Status: **approved by the owner 2026-12-05.** Source: `2026-12-02-almost-human-assistant-design.md` ("focus mode with a distraction
list"). The owner chose the behaviour and approach B (2026-12-05) and asked that it bring no new bugs.

## Intent
For a set time, Almost Human reminds the user when they drift to something they listed as a distraction. She only reminds.

## Behaviour
- Start: "focus for 25 minutes" (no time given: 25; 1 to 240). Stop: "stop focus". Also "end focus".
- List: "add <names> to my distractions", "remove <name> from my distractions", "what are my distractions". An empty
  list at start: she says how to add one, and focus does not start.
- A listed app or website in front for 10 s: one line ("That's on your list. Back to work?"). Still there: again after
  3 minutes. Leaving and coming back counts as a new drift (10 s again, never within 1 minute of the last line).
- End: one line with time up, the number of drifts, then held news follows by its usual path.
- Not doing: closing or blocking anything, screenshots, a record of what was opened, a new setting screen, a new voice
  or mic behaviour. Quitting Almost Human ends focus. After sleep past the end: one end line only.

## Approaches
| | How she sees a website | Trade-off |
|---|---|---|
| A | Front window title | Simplest; misses sites, reacts to articles that mention them |
| **B, chosen** | Address in a known browser, read by Accessibility; title if unreadable | Better; each browser must be checked on the Mac |
| C | Ask the browser (Automation permission) | Most exact; a new permission prompt per browser |
| Dropped | Screenshots judged by a model | Sends the screen out |

## How
- **Commands** are read in code, whole utterance only, before any model: in the one intercept, after `helperReply`
  returns nil. "Focus the Safari window", "turn on do not disturb" and anything with extra words go on as before.
  No wording may be a control word or start a take over.
- **Pure logic** in `AlmostHumanCore` (matching, 10 s stay, 3 min repeat, counts, end), with the clock passed in.
- **Looking** in a new `AlmostHumanMac` file, on the existing 5 s tick, only while focus is on: front app name; for known
  browsers the page address, off the main thread with a 0.5 s Accessibility limit. Password apps: nothing but the name
  is read. Skipped while a take over runs, while a scheduled message uses the screen, and while Almost Human is in front.
- **Speaking** adds no new mic-on moment: put away → said the way the evening reminder is (no mic); on screen,
  listening and nobody mid-sentence → the way a research result is told today (mic already on); otherwise the next tick.
  Lines never contain her name.
- **Held until the end:** background agents' news and finished-job lines. **Not held:** the evening reminder,
  scheduled messages and their warnings, timed take overs, anything the user asks. Held news is delayed, never repeated.
- **Storage:** the distraction list in `focus.json` in Almost Human's folder on the Mac. Focus itself is memory only.
- **Log:** "focus started / nudge / ended" and counts. Never names, titles or addresses. Tests use placeholders.

## Against new bugs
- No locked file changes (mic, Right Shift); `scripts/check-mic-lock.sh` must say ok without any override.
- With focus off, no new code runs on the tick. A failed read means silence, not a guess.
- Tests for the logic and the commands, including phrases that must not start it. App wiring has no test target:
  release checklist steps, and M1, M1a, M1b, M4, M5 again after install.
- First build task: show on the Mac that an address can be read in the owner's browser. If not, say so before going on.

## Left to the builder
Exact wording of lines and the accepted ways of saying the commands; which browsers are in the known list.

## Done when
Tests pass three runs; on the owner's Mac: a 2-minute focus, a listed app and a listed website each draw one line,
nothing for other pages, "stop focus" ends it, Right Shift and listening behave as before.

## Change: commanding lines (approved by the owner 2026-12-05, after the first try)
- Owner's choice: the "Commander" style, getting much stricter each time. Others offered: movie drama, strict boss.
- Each nudge said in one focus is one step stricter (five steps, then it stays at the last). A new focus starts at the
  first. Timing is unchanged (10 s stay, 3 min repeat, 60 s apart).
- The end and "stop focus" give a verdict that is harder from three slips.
- Unasked lines stay under 60 characters (no talk-over mic) and never contain her name. Voice unchanged.
- Fixes BUG-54: "add <names> as a/my distraction(s)" is accepted; a leading "then", "and" or "now" is ignored.
