# PRD — Almost Human Dashboard (a Mac app, not a website)

Owner: product owner (non-technical). Status: draft for approval, 6 Dec 2026. Roadmap: `docs/design/specs/2026-12-06-dashboard-roadmap.md`.

## 1. Summary
A clean, minimalist, high-end Mac window for Almost Human. Click her logo in the menu bar and it opens; click the logo again (or
press Esc) and it closes. It shows everything she keeps and does, and lets the owner change every setting, in one place.
Almost Human keeps working in the background whether it is open or not.

## 2. Problem
Today her settings are a small tabbed window, and nothing shows what she has done, remembers or is waiting on. The owner
can't see "what is she doing and why" without asking her or reading logs.

## 3. Goals
1. One calm place to **see** (what she did, remembers, is running) and **control** (models, voice, connections, safety).
2. Opens in under 300 ms from the logo; never blocks her listening.
3. A non-technical owner can find any setting in two clicks, with plain words.
4. Looks quiet and expensive: lots of space, one accent colour, nothing decorative.

## 4. Non-goals
Website or remote access; accounts or login; sending data anywhere; live call mode; changing the locked mic and Right Shift
code; editing the data by hand-typed SQL.

## 5. Users and key moments
Owner only. "Did she do that?" → Home / Activity. "What does she know about me?" → Memory. "Connect Airtable" → Connections.
"Make her quieter" → Voice. "Why did she ask me first?" → Safety.

## 6. Experience
**Open/close:** click the menu-bar logo toggles the dashboard (opens in front, remembers its last page and size). Closing
never quits Almost Human. Also: voice "open the dashboard".
**Layout:** left sidebar of 7 items (icon + word); content on the right; a thin top bar with the page title and one search.
```
 ┌───────────────────────────────────────────────┐
 │ ◉ Almost Human            Home                🔍      │
 │ ─────────────┬─────────────────────────────── │
 │ ▢ Home       │  Good evening.                  │
 │   Activity   │  Listening · Mic ok · 3 waiting │
 │   Memory     │  ┌────────┐┌────────┐┌────────┐ │
 │   Jobs       │  │ 42     ││ 7      ││ 3      │ │
 │   Connections│  │requests││tools   ││connect.│ │
 │   Brains+Voice│ └────────┘└────────┘└────────┘ │
 │   Safety     │  Recent                         │
 └──────────────┴─────────────────────────────────┘
```
**Pages:** Home · Activity · Memory · Jobs & Agents · Connections · Brains & Voice · Safety & You (details in the roadmap).

## 7. Design language (UI/UX rules applied to a Mac app)
- **Minimal:** one accent (the orb's colour), neutral greys, generous space (16/24/32 pt scale), 12 pt rounded cards, hairline
  borders instead of shadows, no gradients except the logo.
- **Type:** system font (SF); 3 sizes + 1 mono for numbers; body ≥ 13 pt, line height ~1.4.
- **Light and dark** both first-class; follows the Mac.
- **Accessibility:** contrast ≥ 4.5:1, full keyboard use, VoiceOver labels on every control, 44 pt targets on buttons,
  status never by colour alone (icon + word), Reduce Motion respected.
- **Motion:** 150–250 ms fades and slides only; no bouncing.
- **Words:** plain, short, no jargon ("She asked you first" not "outward gate").
- **States:** every page has loading, empty ("Nothing yet") and error states.

## 8. Requirements
| # | Requirement | Slice |
|---|---|---|
| R1 | Menu-bar logo click toggles the window; Esc closes; remembers page and size | 1 |
| R2 | Sidebar with 7 pages, keyboard shortcuts ⌘1–⌘7 | 1 |
| R3 | Home: listening/mic/permission status, today's counts, last 5 actions, items waiting for a yes | 1 |
| R4 | Activity: timeline by day, filter, tool names and status only (never contents or arguments) | 1 |
| R5 | Existing Brains, Voice, You, Connections, Permissions move in as pages, behaviour unchanged | 1 |
| R6 | Memory: facts, notes, shortcuts, skills; search; delete one with a confirm | 2 |
| R7 | Jobs & Agents: list, last result, cancel one with a confirm | 2 |
| R8 | Small charts (requests per day, tools used), dark-mode and accessibility pass | 3 |

## 9. Safety and privacy
Reads her own local data only; nothing leaves the Mac. The log is read-only; no arguments or message text are shown. Every
delete asks first. The old Settings window stays until every page exists.

## 10. Success (owner's own test)
Opens from the logo in one click and closes the same way; every setting that was in Settings is in the dashboard; Home
answers "what did she just do?" at a glance; nothing about listening or Right Shift changed.

## 11. Build and release
Native SwiftUI in `Sources/AlmostHuman/Dashboard/`; data readers in AlmostHumanCore with tests; installed with `scripts/install.sh`
(mic lock check, tests three times). Checked first in a scratch window, then on the Mac; added to the release checklist
as M22. Not pushed to GitHub until the owner says so.

## 12. Open questions (my calls, change any)
- Accent colour: the orb's current colour. - Tonight's cut: slice 1 only. - Name in the sidebar: "Almost Human".
