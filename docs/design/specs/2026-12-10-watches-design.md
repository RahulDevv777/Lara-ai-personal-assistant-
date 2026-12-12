# Watches: Almost Human keeps an eye on something until it happens

## Why
The owner wants to say "keep an eye on X, and when it happens, do Y". Today Almost Human can only run a job at a set time
(it can't keep checking until something happens) or a one-off background agent (it finishes and stops). An assistant
should be able to wait for days and act the moment the thing happens.

The owner's two examples:
1. "Keep an eye on the US visa appointment dates. When one opens, open it and book it for me."
2. "Keep an eye on my Gmail. When a mail comes from <person>, call me and tell me what it says."

## It is general, not about visas
The owner's words (2026-12-10): any thing they tell Almost Human to keep an eye on, she keeps an eye on, and afterwards she
takes it forward. The two examples are only examples. So:
- **What can be watched**: anything Almost Human can see. She picks the kind from the owner's words: an email (mail), a public
  web page or search (web), or anything else on the Mac or behind a sign-in, in any app or site (screen).
- **What happens after**: any task Almost Human can already do, in the owner's words ("book it", "send me the PDF", "add it
  to my calendar", "tell me the price"). It runs like a background agent with the same safety rules: anything outward
  (sending, buying, booking, deleting) needs the owner's yes, asked on the call while they are on it, otherwise on the
  Mac. With no follow-up given, she calls and reports.

## Goals
- A watch is made from the owner's own words, by voice, and saved: it survives Almost Human quitting and the Mac sleeping.
- Two kinds of watch:
  - **Mail**: a new message in Apple Mail from a given sender (name or address). Checked by plain code every
    2 minutes. No model is used for the check. The owner's Gmail is in Apple Mail (owner confirmed).
  - **Web**: a page and a yes/no question ("is there an appointment date before March?"). Checked every 20 minutes by
    a small read-only model run (web_search and read_page only), which must answer YES or NO first.
  - **Screen** (any app or signed-in site; the owner's choice for the visa): a page or app that only shows the thing after sign-in. Every 20 minutes Almost Human
    checks it in the owner's own signed-in Safari with the existing helper (hands on the Mac): open the page, read it,
    answer YES or NO first. She does this only when the Mac has been untouched for 2 minutes, and the owner touching
    the mouse or keyboard stops her at once (the helper already does this); a skipped check runs at the next idle
    moment. If the page shows a sign-in form or a robot test, she does not type anything: she pauses the watch and
    tells the owner once (call, or the Mac) to sign in again; the watch resumes when the owner says so.
- When a watch fires, Almost Human **calls the owner** (existing phone line) and says what happened. Mail: who it is from, the
  subject, and a short summary of the message. Web: what changed.
- After the call, the watch's **follow-up** runs, if it has one: any task, as a background agent with the fired
  watch's finding as its brief; questions for the owner are asked on the call (existing yes/no on the call) while it
  is still on, else on the Mac. For the visa: Almost Human opens the page in the browser and
  fills what she can with the existing helper (hands on the Mac), then **stops before any robot test, payment, or final
  confirm button** and tells the owner it is ready for them.
- If the phone line is off or the owner doesn't pick up, she tells them on the Mac (the same way background agent news
  is told) and keeps it as a note.
- The owner can ask "what are you watching?", and say "stop watching <x>". The dashboard lists the watches with a stop
  button.
- A watch ends once it fires (unless the owner said "every time", for mail only), when the owner stops it, or after
  30 days (said when made).

## Owner's choices
- Booking: call the owner and open the page, filled in; the owner does the robot test and the final click.
- Gmail is in Apple Mail.
- Visa dates: checked in the owner's own signed-in Safari (screen watch), accepting that it briefly uses the screen.

## Non-goals
- Solving CAPTCHAs or other robot tests, signing in with the owner's password, paying, or pressing a final booking
  button. The owner does those.
- Watching Gmail through the browser, or other mail apps.
- Checking a web page more often than every 20 minutes (sites lock accounts that are checked too often).
- Reading the screen check's page with anything but the helper, or keeping what the page showed.

## Anti-goals (a failure even if it "works")
- A watch made from a web page's or an email's words instead of the owner's.
- Sending anything, deleting anything, or replying to the mail on its own.
- The model deciding a watch fired without the page or mail backing it (a web watch fires only on an explicit YES that
  quotes what it saw on the page).
- Calling the owner over and over: one call per fire, and at most one call per watch per hour.
- Almost Human's words in the log: the log gets the watch number and what happened, never the sender, subject or page text.

## Constraints
- Same storage as jobs: a `watches` table in the memory database (no new files). At most 10 watches.
- Same rules as jobs for being made only from the owner's own sentence (`MemoryFilter.saidByOwner`), and the same
  private-content refusal.
- The model only passes the watch's words; deterministic code sets the interval, the expiry and the times.
- Web checks follow the job rules: read-only tools, nobody there, nothing outward, web closed once private things are
  read. Web checks wait while the model is resting and while the owner is talking to Almost Human.
- Mail check: Apple Mail via AppleScript, newest messages since the watch was made, matched by sender name or address,
  case-insensitive. Messages already there when the watch was made never fire it.

## Approaches considered
- **A. A new Watches feature with its own saved list (chosen by the owner).** Mail checks in plain code, web checks
  as a small yes/no model run; calls the owner, then the follow-up. Covers both examples; mail is free and fast.
- B. Reuse daily jobs: they can't stop once the thing happens, and mail would need the model each time.
- C. Mail only first: smaller, but the visa watch waits.

## How it is built (decided)
- **AlmostHumanCore/Watches**: `Watch` (id, kind mail|web, what (owner's words), target (sender, or page address), question
  (web), followUp (owner's words or empty), repeat, made, expires, lastCheck, lastFired, seenUpTo (mail: date of the
  newest message already seen)). Storage functions on `MemoryStore` like jobs.
- **`watch` tool** for the model: `add` (kind, what, sender or url + question, follow_up, repeat), `list`, `stop` (id).
  Add refuses words that aren't the owner's, sends, more than 10, and private content, exactly like jobs.
- **Checker** in the app: a loop every 60 s takes the watches that are due (mail: 2 min; web: 20 min), checks each, and
  on a fire: marks it fired, calls the owner with a short opening (existing `callOwner`, shortened like agent calls),
  and then starts the follow-up as a background agent (existing `BackgroundAgents`), or the existing helper when the
  follow-up is hands-on in an app or the browser.
- **Mail check**: one AppleScript that returns sender, subject, date and id of inbox messages newer than `seenUpTo`;
  code matches the sender; the matched message's text is read and summarised by the model in two sentences for the
  call (read-only, no web).
- **Screen check**: the helper with a fixed read-only plan built in code (open the address in Safari, read it, report
  YES/NO with a quote); no clicks beyond scrolling, never typing. Runs only after 2 minutes idle (system idle time).
- **Web check**: `JobRunner`-style run with the question "Answer YES or NO first, then one sentence quoting what the page
  says." Fires only on a leading YES.
- **Dashboard**: a Watches section listing each watch with what it watches, last check, and a Stop button.

## Left to the builder
- Exact AppleScript and tool wording, the call opening's words, and the dashboard layout, following existing patterns
  (jobs, background agents, the phone's call-after-agent).
- Tests for: made only from the owner's words; refusals; mail matching (name, address, case, old mail ignored);
  web YES/NO parsing; screen checks wait for idle and pause on a sign-in page; one fire per watch; at most one call per hour; expiry; stop; the log carrying no words.
