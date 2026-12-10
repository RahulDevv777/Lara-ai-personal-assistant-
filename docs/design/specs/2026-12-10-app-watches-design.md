# App watches (watches part 2) — short design

The owner (2026-12-10) handed this to Claude: "you claude test it take over".

- Intent: "keep an eye on" works for things shown in Mac apps (a new WhatsApp or Messages message from someone,
  something in Slack), like a person glancing at the app now and then, without taking over the screen.
- Approaches considered: (a) read the app's window through Accessibility in the background — works even when the
  window is minimized (checked on the owner's Mac with WhatsApp); (b) screenshots — need the window on screen;
  (c) per-app data files or APIs — one fix per app, against the owner's "universal" rule. Chosen: (a).
- How: a new watch kind `app` (target: the app's name, which the owner must have said). Each check reads the window's
  text and asks the same once/every/when/new question as page watches. Same timing, channels, Right Shift, stop,
  and trouble rules. If the app has no window, she says once to leave it open (the Dock is fine) and keeps trying.
- Never: opening, clicking, typing in or sending from the app. Apps blocked for her hands stay blocked.
- Signed-in Safari pages (the other half of part 2) were already done: background Safari tab.
