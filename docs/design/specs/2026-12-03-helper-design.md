# M4.10 — Screen helper (design)

Status: **approved by the owner 2026-12-03** (agreed to build it). The owner picked the approach first (chose the first option).
Told to the owner before approval: messages and email, sent now or at a set time, are unchanged; between setting up
a timed helper and its time the Mac is theirs to use.

## 1. Intent
The owner: asked for her to use the mouse and keyboard on their command. A longer task
done in their apps, either now or at a set time, with a warning so they take their hands off.

## 2. What it is
- **Now:** "Take over and …". She says "Taking your mouse and keyboard. Hands off until I say done." and starts.
- **At a time:** "At 6 pm, take over and …". She reads back the task, the apps and the time, and asks yes or no once.
  That question always asks; Settings can't switch it off.
- Either way the request ends there: she puts herself away (the normal dismiss), the mic stays closed, nothing of
  hers covers the app, and the helper runs on its own, outside the 90-second limit of a request.
- Ordinary requests stay as they are (they can already click and type, for up to 90 seconds).
- One helper at a time. Up to 5 minutes and 30 model steps (builder's numbers).
- It ends with one spoken line: done, or where it stopped and why. "What did the helper do?" repeats it.

## 3. Starting and stopping
- Made only from the owner's own words. A page, email or chat can't start or schedule one.
- At a set time: the Mac must be awake, unlocked, Almost Human open. She warns, waits for hands to be still, checks again,
  starts. No free moment within 10 minutes: skipped, and she says so. Never run late or twice. "In 3 minutes" and
  repeating days work as for jobs. At most 5 waiting, 10 runs a day. List and cancel by voice.
- **Stop:** tapping Right Shift, "Hey Almost Human", or touching the keyboard, mouse buttons or scroll. She stops within one
  click or one short burst of typing, not just between tasks. She doesn't restart or retry it by herself.
- While it runs, jobs, scheduled messages and anything she would say unprompted wait (a late message follows its
  existing 10-minute rule).

## 4. What it may do (held in code, not in the prompt)
- Only the apps the owner named, taken from their words by code. Checked at every step against the app really being
  worked (also when a click brings another app forward). No app named: she asks which.
- Open those apps, read their screen, click by visible words, fill fields, type, scroll; add to the Almost Human notes.
- Web addresses and files are opened only if the owner said them.
- **In a browser:** no Return or Enter, no typed line breaks, no typing into the address bar. This closes the easy
  way for a misleading page to get what's on screen sent to a website. Searching works only through a visible button
  or a link, so some web tasks will not be possible.
- **Refused, not asked:** anything that needs a yes today (delete, pay, send mail, overwrite, risky click); any step
  that may send a message (including Return in chat apps); clicks at a bare screen point; shortcuts that send,
  delete or quit (cmd+return, cmd+delete, cmd+q).
- **Never:** password apps, Terminal and other command windows, System Settings, Almost Human herself. In code editors it may
  read and scroll but not type (typing there can run commands).
- No shell, no files, no memory changes, no shortcuts, no sending tools. Remembered facts are not given to it.
- Messages at a set time stay with `scheduled_message`, unchanged.

## 5. Changes to approved rules
- M4.9 jobs keep their rule (never click or open apps). The helper is a separate thing with the rules above.
- This is the first time Almost Human works the screen with the owner not steering each request.

## 6. Limits, stated plainly
- Something written in a page, email or chat on screen could mislead it into a wrong click or wrong typing inside the
  allowed apps. §4 narrows the harm; it doesn't remove it. A web form button whose words she doesn't know as risky
  could still be clicked, sending what was typed into the form.
- Typing into the wrong place can change a document. Undo is the owner's.
- From the log so far, nearly 3 in 10 screen steps failed first time. Some tasks will stop part way.
- It takes as long as the model needs; no fixed number of seconds is promised.
- It uses the free models and can meet a rate limit.

## 7. Approaches
- **A helper that works it out as it goes, with guard rails** — chosen by the owner.
- Recorded routines replayed step by step — faster and more predictable, breaks when screens change, and reverses the
  earlier "saved steps are never replayed" rule.
- Read-and-note only — safest, but gives no mouse and keyboard control. A standup note could come later.

## 8. How it is built (outline)
- A runner beside `JobRunner`, reusing `AgentLoop` with its own limits and a restricted tool list. Normal requests'
  limits unchanged.
- Scheduling reuses the scheduled-message pattern (warn, wait for a pause, recheck).
- Stopping on Right Shift goes through `AppModel.wakeUp`. **No change to the locked mic, session or hotkey files.**
- **Proof first:** Almost Human's own clicks and typing must be told apart from the owner's (today's idle check likely counts
  both). Expected way: stamp her own events and watch for unstamped ones. If it can't be shown on the Mac, or it needs
  a new macOS permission, stop and tell the owner before building the rest.

## 9. Order (each installed and checked on the Mac before the next)
1. Proof of telling the owner's touch from hers.
2. Helper on command.
3. Helper at a set time.

## 10. Done means
Tests for every line of §3 and §4 with a fixed clock and fake screen; then the owner's check on the Mac, recorded in
`docs/verification/m4.md`. Older tests and BUGS.md checks still pass.

## 11. Left to the builder
Wording of lines, storage layout, the list of command and editor apps, how apps named in words are matched.
