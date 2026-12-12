# Scheduled messages — design

Status: approved by the owner 2026-12-03 ("Build with WhatsApp": option (b)).

## Intent
The owner (2026-12-03): sending a message at a set time may be added as a feature. Today a job never sends, because
nobody is there to approve it. This is a separate, narrow thing: one message, approved in advance, sent unchanged.

## Approaches
- **Approve once when it is set up; send unchanged at the time (chosen).** Works when the owner is away. A sent
  message can't be taken back.
- Ask at the time. Safer, but nothing is sent unless the owner is there, which defeats the point.
- Announce and send after a pause unless stopped. Sends when away anyway, and adds a rush when present.

## Design
- Channels: iMessage, SMS, email, and (the owner's choice, below) WhatsApp to one named person, never a group.
  No Slack in this first version (builder's call).
- A timed send must reach this tool: `reminders` and `schedule` say so, `schedule`'s send refusal names it, and it
  is among the tools still allowed after a refused `schedule` add (BUG-32's hold), with a test.
- Setting up: the person is looked up then, to one exact number or address; unknown or several matches: not set up,
  she asks. The text must be the owner's own words. She reads back person, number or address, channel, exact text
  and when ("once" or "every day"), written as `SendTools.shown` does so it can't be dressed up, and asks yes or no. It always asks, whatever Settings say. No yes: nothing saved.
- At the time: code sends the stored text to the stored number. No model takes part; nothing is reworded.
- She sends only while the Mac is awake and Almost Human is open. Up to 10 minutes late is sent; later is not sent
  (10 minutes is the builder's call).
- Never retried: a one-time message is removed before sending; a failed or unsure send is reported, not repeated.
- Afterwards she says what happened (sent, or not sent and why), as job results are said. A missed one is said too.
- "What messages are scheduled?" lists them; "cancel the message to Alex" removes one. "Forget everything" clears
  them. At most 5 at a time (builder's call). Passwords, keys and the like are refused as in memory.
- A job (`schedule`) still never sends. The log keeps the number of the scheduled message and what happened, never
  its text or the recipient.

## WhatsApp: the owner decides
She sends it by driving the app on screen, unlike the other three.
- (a) Leave it out of the first version.
- (b) Include it, sent only while the screen is unlocked and nothing has been typed for about a minute; otherwise not
  sent, and the owner is told (builder's recommendation). Screen-lock and idle checks are new code. The owner starting
  to type while she is sending remains a risk.

## Not included
Slack, group chats, attachments, text written by Almost Human at send time, sending while the Mac sleeps.

## Done means
"Every day at 6, send my mom a message saying hi" leads to setup (or "who is mom?"), never a reminder. Tests for: no yes means nothing saved; stored text and number are what is sent; late, locked, busy-keyboard and failed sends are
not sent or retried; groups refused; jobs still can't send. Then the owner's check on the Mac with their own number.

## Added while building (builder's calls)
- Someone not in Contacts can be scheduled when the owner says the number; a saved name must own the number.
- A request that reads as a timed send also makes an immediate send ask ("… right now?") for that request and the next
  two. "Text Alex see you later" counts, so it asks too: a wrongly timed send can't be taken back.
- Limit: a refusal during setup may leave the person's name (not the message) in the log.

## Changes after the owner's check (BUG-34, BUG-35; builder's calls)
- Every check is made before the question. A number with no saved contact behind it must have been said by the owner.
- The question is shorter ("… Yes or no?"); aloud the whole number is read digit by digit.
- If the answer isn't clear she asks once more, waits 30 s for the card, then treats it as no. Only whole answers
  such as "yes" or "no" count.

## Change asked by the owner (2026-12-03, approved "ok"): no keeping still while waiting
- A WhatsApp waits for a 5-second pause in keys, clicks and scrolling (was: 60 s of none, else not sent). It stays
  saved while it waits. Locked screen counts as not free.
- When free she says "Sending your WhatsApp now. Hands off for about ten seconds, please.", waits 2 s, and sends only
  if the hands are still off and she is still put away; otherwise she waits for a pause at least a minute later and
  says "Sending now." Limit: typing started after that point is not re-checked before Return.
- Still not free ten minutes after its time: not sent, and said. iMessage, SMS and email never wait.
