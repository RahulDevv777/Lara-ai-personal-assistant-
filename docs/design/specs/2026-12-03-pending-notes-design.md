# M4.6 — Pending notes and the evening reminder (design)

Status: approved by the owner 2026-12-03 ("Yes, 9 pm spoken"). A plain "make a note" stays in the Almost Human Notes folder.

- "Note down: …" saves a pending line with a tick box (`- [ ]`). "Note for information: …" saves without one.
- "What's pending?" reads unfinished lines from all notes. "I've done …" / "mark … done" ticks one (`- [x]` and the
  date); "all of those are done" ticks all. Several equally good matches → she asks which. Nothing is deleted.
- Every day at 9 pm (changeable or off by voice) she says aloud what is pending. Nothing pending → silent. Only while
  Almost Human is hidden and quiet; if the Mac was asleep or Almost Human closed, the first quiet minute later that evening.
- "Good morning" also mentions pending notes. Notes saved before this have no tick box and stay as they are.
- Pending lines are spoken aloud; anyone nearby hears them. Mic files untouched.

## Added at review (2026-12-03)

- Waking her (Right Shift, "Hey Almost Human", the menu) while she says the reminder stops it **before** the mic opens, so
  she can't take a note she is reading aloud for a request. Done in the app layer; the locked mic files are unchanged.
- The reminder waits only for her ears and voice to be ready, not for other status messages (wake-word permission).
- Until notes have been used once (marker: `evening.json`), nothing in Documents is opened unasked.
- "All of those are done" reads back what was ticked.
