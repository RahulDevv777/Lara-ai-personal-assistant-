# M4.9 — Scheduled jobs (short design)

Status: **approved by the owner 2026-12-03** ("Yes, build it"). Owner chose "Scheduled jobs first" (2026-12-03). Background helpers: later,
own design.

## 1. Intent
Something Almost Human **does** at a time and says aloud: "Every weekday at 8, give me my briefing." "In 3 minutes, tell me
today's weather." A **reminder** ("remind me at 6 to drink water") stays an Apple reminder, not a job.

## 2. The rule: nobody is watching
A job may only look things up and read, and add to the Almost Human notes. It never sends, deletes, pays, clicks, opens apps,
runs commands, changes files, memory or shortcuts. Anything that would ask yes/no is refused, not asked. A job that
needs more says so and stops. Once a job has read private things (briefing, calendar, reminders, notes) it makes no
further web requests, so a web page can't lead it to carry them out. All held in code.

## 3. Making and managing
- Only from the user's own words; a page, email or chat can't plant a job. A job that is plainly a send is refused
  when made.
- Times are read by code (HH:MM; every day, weekdays, chosen days, once, or "in N minutes"), in the user's time zone.
- "What are my jobs?" · "Cancel the weather job." · "Forget everything" clears jobs too.
- At most 10 jobs and 20 runs a day. A one-off is removed after it runs.

## 4. Running
- Only while the Mac is awake and Almost Human is open. A missed run happens once if less than an hour late; otherwise it is
  skipped and mentioned the next time jobs are listed. Never a backlog.
- Apart from the conversation: nothing from a job counts as the user's words, is learned from, or enters the history.
- Spoken only while she is put away and quiet, one thing at a time (shared with the 9 pm reminder); Right Shift or
  "Hey Almost Human" stops her before the mic opens. Her own wake words are removed and long results cut short.
- The result is kept, so "what did the job say?" works.
- The log notes ran / blocked / skipped / missed with the job's number, never its words.

## 5. Approaches
- **A scheduler inside Almost Human**, like the evening reminder — chosen: same permissions and keys, nothing new installed.
- macOS background services — would run with Almost Human closed, but need their own permissions and could run unseen.
- Only Apple reminders or calendar alerts — they can alert, not do.

## 6. Limits
What she says is heard by anyone nearby. A job uses the free models, so it can meet a rate limit; it then says it
couldn't. The mic is not changed.

## 7. Done means
Tests for every rule in §2–§4 with a fixed clock; then the owner's check: a job a few minutes ahead, a repeating one
listed and cancelled, a send refused, and a reminder still made as a reminder.

## Changes after the owner's check (2026-12-03, BUG-32)
- A job the model reworded is saved as the owner's own sentence with the time removed (only if it said a time and
  shares a word with the model's version).
- After a refused `schedule` add, only `schedule` and `reminders` may run for the rest of that request.
- A job is given the remembered facts, as any request is. Limit: a hostile web page read during a job could try to
  get a fact into a web address, as in a normal request, but here nobody is watching.
