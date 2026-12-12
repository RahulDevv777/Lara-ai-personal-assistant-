# Dashboard: black and white, calm, like an app (owner-approved 2026-12-11)

**Why:** the owner finds the dashboard cluttered and the Activity page "odd, continuously logging". They want it
arranged properly, black and white, and handed the design to me ("you are a senior UI/UX developer").

**Goals:** monochrome look (white/black, flips in dark mode; red only for failures); 9 sidebar pages → 4 (Home,
Activity, Tutor, Settings); Home = one status card, three numbers, watches, last 5 things + "See all"; Activity = one
line per request, today first, earlier days folded, one filter "Only what didn't work".
**Non-goals:** no change to what Almost Human does; no new settings.
**Anti-goals:** never show what the owner said in Activity (privacy rule of the log); no busy colour.

**Approaches considered:** (a) restyle only — keeps 9 pages, still cluttered; (b) regroup + restyle (picked by
owner); (c) full rebuild with new navigation framework — risk, no gain.

**Decided:** as above. **My calls:** Activity lines come from the actions' names (the log never keeps the owner's
words), e.g. "Opened something, then worked in it"; background notes (watch checks, timing notes) are hidden, a few
that matter (a watch fired, she called you, the evening reminder) show as their own line. Settings: one page, a
section picker across the top (Brain · Voice · Connections · Phone · You · Permissions) over the existing tabs.
Old page names saved by `dashboard.page` map to Settings sections; ⌘1–4 for the four pages.
