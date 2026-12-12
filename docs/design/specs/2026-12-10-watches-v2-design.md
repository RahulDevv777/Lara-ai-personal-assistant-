# Watches, version 2: act like a person keeping an eye on it

Builds on `2026-12-10-watches-design.md`. Approved in words by the owner on 2026-12-10 ("yes").

## Why
The owner (2026-12-10): "keep an eye on X" must work for anything, anywhere (a site, their signed-in Safari, WhatsApp,
any app), and Almost Human must behave like a human assistant: understand what kind of request it is, use the channel they
asked for, check often, ask whether to keep going, and get past problems herself instead of needing a fix for each case.
Their examples: Anthropic news ("any new models, playground or IDE, call me"), a RedBus bus tracked in signed-in
Safari ("call me when it's near my hometown"), gold ("if anything changes in 5 minutes, call me"), Bitcoin.

## What the owner asked for (their rules)
1. **Channel, only what was asked.** "…call me" → a call only, nothing said on the Mac. "…tell me", or nothing said →
   said on the Mac only. "call me and tell me" → both. Almost Human reads the meaning, not exact words.
2. **What kind of request:**
   | Owner says | Mode | Behaviour |
   |---|---|---|
   | "after 5 minutes tell me the Bitcoin price" | `once` | one check after the delay, report, the watch ends; no question |
   | "every 5 minutes tell me the Bitcoin price" | `every` | report the status at every check |
   | "call me if Bitcoin goes below 46,000" | `when` | check every 5 min, report only once it is true |
   | "call me for any new AI model news" / "if the gold price changes" | `new` | check every 5 min, report only what is new or changed |
   Mail watches behave like `new`.
3. **Timing.** No time given: first check right away, then every 5 minutes. A time given is used (not under 5 min for
   pages; mail stays every 2 min).
4. **"Keep going?"** The first report says where things stand. From the second report on (and on every report of a
   `when` watch) Almost Human ends with "Is that enough, or should I keep checking?" and does what they answer.
5. **Missed calls** (my proposal, accepted): when a call was asked for and not picked up, nothing is said on the Mac;
   a quiet line goes on the Dashboard. After 3 missed calls in a row the watch pauses.
6. **Sign-in, access or robot check needed:** Almost Human opens the page in front, in Safari, and says "please sign in here,
   then I'll take it from there". No response on the Mac for 1 minute → she says it again. Another minute → she calls.
   No answer → the watch pauses ("pass the work", read as pause), the page stays open, a note goes on the Dashboard.
   Once they've signed in she carries on by herself: "Thanks, I've got it from here." (This rule overrides rule 1:
   it is Mac first, then the phone, by the owner's own wording.)
7. **Universal, self-fixing.** One way of checking fails → she tries the next (public page → their Safari tab → the
   screen). Only when every way fails does she tell them, once, in plain words.
8. **Background reading** of signed-in Safari pages and apps (WhatsApp…) without taking over the screen.

## Two parts
- **Part 1 (now):** rules 1–6. Small, built on today's watches.
- **Part 2 (next, after the owner tries part 1):** rules 7–8. Bigger; needs its own check of how Safari and apps can be
  read in the background on the owner's Mac.

## Goals (part 1)
- The `watch` tool takes `mode` (once, every, when, new), `tell` (call, mac, both; default mac), `every_minutes`
  (default 5) and `after_minutes` (once). The model only fills these from the owner's words; code sets the times.
- Pages (web and screen) are checked every 5 minutes by default. Screen checks still need the Mac idle (until part 2).
- Reports go only to the channel(s) asked for.
- Calls ask "Is that enough, or should I keep checking?" and act on the answer on the call; on the Mac the same
  question is asked and the owner's spoken answer ("keep going" / "that's enough") goes to the watch.
- `when` watches ring again only after the condition has been false in between (no call every 5 min while Bitcoin
  simply stays below 46,000).
- Missed calls: Dashboard line; 3 in a row pause the watch.
- Sign-in escalation as in rule 6.

## Non-goals
- Typing passwords, signing in for them, solving robot checks, paying, booking, sending or deleting on her own.
- Part 2 items.
- Changing the mic, Right Shift or `AppModel.wakeUp` (locked).

## Anti-goals
- Both a call and a Mac announcement when only one was asked for (except the sign-in escalation the owner asked for).
- A watch that rings every 5 minutes forever with nobody answering.
- A watch or its channel decided by a page's or a mail's words.
- Watch words, senders or page text in the activity log or the repo.

## Approaches
- **A. Extend today's watches (chosen).** Add mode, channel and the question; keep storage, checker and phone.
  Smallest change, everything already seen working stays.
- B. A new general "standing task" engine replacing watches: more universal on paper, but throws away what the owner
  has seen working today and repeats its bugs.
- C. Leave it to the model each time (it decides when to call and ask): fails the rule that code owns times, channels
  and calls, and can't be tested.

## How it is built (part 1)
- **Migration:** existing rows keep working: `tell` 'call', `armed` 1 (watch 19, Bitcoin below, must still ring),
  counters 0, `mode` mapped from `onlynew`. Tested on an old-schema database.
- **Storage:** new columns on `watches`: `mode` TEXT (default '' = old behaviour mapped: onlynew → new, else when),
  `tell` TEXT (default 'call' for existing rows, so today's live watches keep calling), `after` REAL (once delay),
  `reports` INTEGER (count), `missed` INTEGER (calls missed in a row), `armed` INTEGER (when: may ring), `asking` REAL
  (time a keep-going question was put on the Mac, 0 none), `why` TEXT (pause reason: signin, missed, asked).
- **Interval:** mail 120 s; web and screen `every` or 300 s (screen min 300). `once`: next check = made + after.
- **Deciding a report** (`WatchCheck`, pure and tested): once → report status and end; every → report status each
  check; when → report when YES and armed, then disarm; re-arm on NO; new → as today (NEW and the list changed).
- **The question** (`WatchAsk`, pure and tested): asked from the second report on, and on every `when` report; never
  for `once`. Answers: keep words (keep, continue, go on, yes, carry on, look again) → keep; stop words (enough,
  stop, no, cancel, leave it, that's fine) → stop; unclear → asked once more; silence → the default: `every`/`new`/mail
  keep, `when` stops.
- **Call result:** today `callOwner` returns true when the call is only *queued*; whether the owner picked up (or the
  queued call was dropped) never reaches the checker. The call gets a result reported back: `picked up` (with the
  keep/stop answer, if asked) or `missed`. The watch checker counts missed calls from this.
- **The question on the call:** in code, not the brain, like `askYesNo`: after the opening and reading the bridge
  speaks the question and reads the answer with fixed keep/stop words (`WatchAsk`); unclear → once more; then she says
  "Okay, I'll keep checking every 5 minutes." / "Okay, I've stopped watching that." and the normal call goes on.
- **Channel in code:** a call-only watch never adds Mac news, even when the call fails (today `watchFired` does).
- **Mac:** the report is said (or written, while she is on screen) with the question; the watch records `asking`. The
  `watch` tool gets `answer` (keep true/false, id optional = the one being asked); the tool description tells the
  model to use it for "keep going" / "that's enough" right after a report. No answer in 10 minutes → the default.
- **Sign-in escalation** (screen check answered SIGN-IN, or a follow-up met a sign-in): open the page in Safari in
  front, say the ask on the Mac (always, whatever `tell`); a timer in the checker: Mac idle ≥ 60 s since the ask →
  say it again; idle ≥ 60 s more → call with the same ask; call missed → pause (`why` signin) and a Dashboard line. The
  ladder starts only once: a later SIGN-IN while it runs does not reopen Safari, restart timers or call again (keyed on
  `why`/`asking`); when the call step and a re-check fall due together, the re-check goes first. The watch is not paused while waiting: once the Mac has been idle 2 minutes the screen check reads the page again; if it
  is readable she says "Thanks, I've got it from here" (on the channel asked) and carries on. "Done" / "resume" by the
  owner also resumes.
- **Phone limits:** outgoing calls per hour 6 → 12; repeating watches' call gap 10 min → 5 min (the owner's
  "keep going?" answer is what keeps them coming).
- **Dashboard:** each watch shows mode, channel, every, and the quiet lines (missed call, paused for sign-in).

## My calls (owner may correct)
- Existing live watches keep calling (`tell` = call) so nothing they rely on goes quiet.
- With `tell` = call, the first look of a `when`/`new`/mail watch ("nothing yet") doesn't ring; it goes on the
  Dashboard. `once` and `every` first looks are reports and do ring.
- `when` re-arming, the 10-minute Mac answer window, the 12 calls/hour cap.

## Left to the builder
- Exact wording of lines, tool description text, Dashboard layout, following existing patterns.
- Tests: mode/channel parsing and defaults; intervals; once ends; every asks from the 2nd report; when arms/disarms;
  keep/stop/unclear/silence answers per mode; missed calls pause after 3; channel never both unless asked; sign-in
  escalation steps and timings (with a fake clock and idle time); migration keeps old watches calling; the log carries
  no words.

## Part 2 (outline, to be designed with the owner before building)
- Read a signed-in Safari page in a background tab (Safari's own page text via Apple Events), without bringing it forward.
- Read app windows (WhatsApp, others) through the accessibility tree without focusing them, where the app allows.
- One ladder per check: public page → background Safari tab → screen helper; a failure moves down the ladder; three
  failures of every way → one plain message to the owner, the watch paused.

## Owner's confirmation (2026-12-10, after reading the summary)
- No changes; my five calls accepted ("pass the work" = pause; live watches keep calling; 12 calls an hour; 10-minute
  Mac answer window with the per-kind default; sign-in asks on the Mac first, then calls).
- Sign-in: "responding" means the owner answers Almost Human ("yes, I'm doing it") or signs in. When they've signed in and tell
  her, she continues the work. If the ladder ends with no answer, only that one job is paused with a Dashboard note;
  every other watch, call and check carries on as usual.

## Owner's change (2026-12-10, before install)
- How often is the owner's to say: "check gold every 1 minute" checks every minute (no 5-minute floor; 1 minute is the
  least). No time said: 5 minutes. The call limit becomes only a runaway guard (60 an hour), not a rule on their watches.
- Owner (2026-12-10): the examples are only examples; any request fits one of the kinds, and any time works: seconds,
  minutes, hours. The watch beat runs every 5 s (fastest look); a page check that takes longer runs again as soon as it
  is done, and she says so when the watch is made.
- Owner (2026-12-10, after the first try): nothing may need a fix per case. Built in general: setup never refuses over
  small details (no yes/no question needed, a made-up follow-up is dropped, their last five sentences count); any failed
  check, for any reason, tries another way 30 s later (web search), then a page moves to their Safari, then the owner is
  told once the way they asked to hear, then she keeps trying quietly; "keep going?" at most every 10 minutes per watch.
