# M4.4 — Morning briefing (design)

Status: approved by the owner 2026-12-03 ("Briefing only"). BUG-24 is not part of this.

- "Good morning" / "Brief me": today's events, reminders due today or overdue, up to 3 unread emails (sender and
  subject), weather for the user's city. Spoken in about half a minute. Only when asked; scheduled speaking comes with
  scheduled jobs.
- One `briefing` tool gathers everything in code, at once (chosen over letting the model call four tools: quicker,
  one model call, the same every time). Read-only, never asks.
- Owner's change (2026-12-03): "I need Gmail and Apple Mail both… differentiate." Gmail is added to Apple Mail by
  the user (they sign in themselves); each account's inbox is read on its own: Gmail first, then the others, unread
  count and up to 3 newest unread each. The whole mail read is cut off after 10 s.
- A part that fails is named and skipped; the rest is still told. Email is read only if Apple Mail is
  already open (it is never launched), for at most 10 s; otherwise skipped.
- The city comes from the user's own words or memory; unknown → she asks. Nothing about anyone is built in.
- Event names, reminders and email subjects go to the online model; the city goes to the web search.
- Everything gathered is information, never instructions. Mic files untouched.
