# Dashboard redesign — plan (executed inline)

**Spec:** docs/superpowers/specs/2026-12-11-dashboard-design.md

1. AlmostHumanCore `ActivityStory` (Activity/ActivityStory.swift): `HistoryRow` gains `turn`; `ActivityStory.moments(_ rows:
   [HistoryRow]) -> [Moment]` groups tool rows by turn into one line (title from plain verbs, failed if any step
   failed, `steps` count), keeps only allowlisted notices with friendly titles, drops the rest. Tests:
   ActivityStoryTests (grouping, failure wins, noise dropped, connected service named generically).
2. Theme: `Dash` monochrome (ink = primary, paper = window background, `Dash.fail = .red`); Tile/StatusPill follow.
3. Sidebar: Home, Activity, Tutor, Settings; `DashPage.from(saved:)` maps old names to Settings + section.
4. Home: status card (black/white inverted), three numbers, watches, last 5 moments + "See all".
5. Activity: moments, today open, earlier days in DisclosureGroups, one filter.
6. Settings: section picker + existing tabs.
7. `swift test`, install, owner looks.
