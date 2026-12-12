# Almost Human Dashboard — roadmap (6 Dec 2026)

**What it is:** one Mac window inside Almost Human where the owner sees and controls everything she keeps: what she did, what she
remembers, her connections, models, voice, safety, jobs. Almost Human still lives in the background; the window opens from her
menu-bar icon (and by voice: "open the dashboard"). It replaces the small Settings window.

**Why a native window, not a website (my call):** Almost Human is a Mac app that already reads her own data directly; a website would
need a server, a login and a second copy of the data. Native = nothing new to run, nothing leaves the Mac, installs with
`scripts/install.sh` tonight. A web view can be added later if wanted.

## Design (from the UI/UX skill, checked against a Mac app)
- Sidebar (7 items) + content area. Native look, light and dark, system font; the orb's own colours as the one accent.
- Rules we follow: text contrast 4.5:1, every icon button has a label, keyboard reachable, 44 pt click targets, no
  colour-only meaning (status = icon + word), calm 200 ms motion that respects Reduce Motion, dense but readable tables.
- Plain words for a non-technical owner. Nothing destructive without an ask (same safety rules as the rest of Almost Human).
- The skill's website colour/landing results don't fit a Mac app and are not used; its accessibility, density and
  navigation rules are.

## Pages
| Page | Shows | Source |
|---|---|---|
| Home | Is she listening, mic/permissions status, today's count of requests, last 5 things she did, anything waiting for a yes | activity log, config |
| Activity | Timeline of requests and tools used (names and status only, never contents), filter by day | `activity.sqlite` |
| Memory | Facts she holds, notes, shortcuts, skills; search; delete one | memory store, notes folder, skill folder |
| Jobs & Agents | Scheduled jobs, background helpers, their last result; cancel one | jobs/agents stores |
| Connections | Existing page, moved in unchanged | `ConnectionsTab` |
| Brains & Voice | Models, keys, routing, voice, look, speed | existing Brains/Voice tabs |
| Safety & You | What asks first, permissions, your name and details | existing tabs, `SafetySettings` |

## Slices (each ends installed and checked)
1. **Tonight — shell and Home (~2–3 h).** Dashboard window, sidebar, Home, Activity, and the existing five Settings tabs
   moved in as pages (no behaviour change). Menu-bar "Open Dashboard". Tests for the data readers; real window drawn
   and checked in a scratch run; install.
2. **Next — Memory and Jobs & Agents.** Read-only first, then delete/edit with a confirm.
3. **Then — polish.** Small charts (requests per day, tools used), empty states, dark-mode pass, accessibility pass.

## Not in this plan
Live call mode (dropped), a website/remote access, sharing data between Macs, anything that sends data out.

## Risks and rules
- Mic and Right Shift code is locked: the dashboard doesn't touch it (`scripts/check-mic-lock.sh` runs on install).
- The log is read-only here; activity text is names/status only.
- The old Settings window stays until the dashboard has every page, so nothing is lost if tonight's slice is cut short.
- "Deploy tonight" = installed on this Mac, not pushed to GitHub, until you say so.
