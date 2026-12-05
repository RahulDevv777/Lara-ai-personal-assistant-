# Handoff — 2026-12-05, about 02:45 (final state of the night)

Read after `CLAUDE.md`, then `ROADMAP.md` (WHERE WE STOPPED).

## Where we are
- **Installed app: 5 Dec 02:25.** The code of 4 Dec 19:30, plus the long-conversation tidy-up and focus mode.
  241 LaraMac and 287 LaraCore tests, 3 passes by `scripts/install.sh`.
- **M4 focus mode: accepted.** The owner confirmed the timer and nudges, the sterner lines, and adding distractions by
  voice (BUG-54 fixed). Not verified: website detection in Chrome (Safari was).
- **Long-conversation tidy-up:** restored; passed the owner's second try.
- **M4.11 background agents:** complete and accepted. M4.12 talk over her: accepted.
- **5 Dec 03:31: the main-bubble fix (BUG-44) is back and installed** (first step of M5); the owner confirmed the bubble shows.
- M5 order the owner agreed: bubble fix, point and circle, drawn cards, orb looks and voices, MCP, live call mode last.
- **Mic and Right Shift are locked.** `scripts/check-mic-lock.sh` ok. Any change needs the owner's OK.

- **Skill files: installed 5 Dec 03:08 and accepted by the owner** (checklist M13). 243 LaraMac, 298 LaraCore tests.
  The tidy-up and focus mode are in this build too. BUG-55 (talk-back cuts in short): owner chose to leave it.
  BUG-56 (log keeps shortcut steps): needs OK.

- **Point and circle, one ring: installed 5 Dec 10:59 and accepted by the owner** (second screen not reported) (spec `2026-12-05-point-ring-design.md`,
  checklist M14). 254 LaraMac and 298 LaraCore tests.

- **Drawn cards (table, bars, timeline, parts, simple maths): installed; table, timeline, parts and sums drawn on the owner's Mac (5 Dec)**, bars not yet (BUG-57 part 2) (spec
  `2026-12-05-drawn-cards-design.md`, checklist M15). 254 LaraMac and 308 LaraCore tests.

## GitHub
- `main` is up to date (bubble fix, pointing ring and cards pushed 5 Dec). Local history before each push was combined into one commit; the originals stay in local
  `backup/*` branches. Never push those.
- GitHub still has an old `mic-locked-v1` tag (2 Dec), so a fresh copy would fail the lock check. The owner chose on
  5 Dec not to push any tag. Do not push the local tag: it sits on old local commits and would upload them.
- Push only when asked, after `scripts/check-public.py`.

## Next
- Roadmap: **M5, show and talk**. Say in plain words what it does and get a yes before building.

## Open, only with the owner's OK
- BUG-47 (watching): in a noisy room ordinary listening can run to 30 s. At mic input 21 a quiet voice may not count.
- BUG-53: "Open Finder" fails (owner: not now).
- BUG-51: finding the maker's document (an "Open document" button was offered).
- BUG-52, BUG-49, BUG-43: see `BUGS.md`.
- BUG-42 (watching): a temporary local log of heard words is ON by the owner's choice; it stays on this Mac, never in
  the repo; remove when BUG-42 closes.
- Not yet seen on the Mac: Stop on a question, the 10-minute no, a long file in parts, more than 20 files, the
  organizer or maker on a real folder.

## Working with the owner
- Non-technical; judges by what Lara does. Short replies: what changed, what to do now, click by click.
- Every new build shows a Mac password box: say beforehand "type your Mac password, click **Always Allow**".
- No subagents unless asked. Stop after two failed fixes. Tell them new findings before fixing.
- Their messages are often dictated: if one is unclear, check the log before building anything.

## Testing the real mics (BUG-46)
Fake mics passed while a real room failed. Before installing a mic change, drive the real mics from a temporary,
never-committed switch in `LaraApp.swift` in a `scripts/build-app.sh release` build; log counts and levels only. Open
it only if the build succeeded (otherwise a second Lara starts). Remove the switch and `build/Lara.app` afterwards.

## Left on this Mac
- `~/Desktop/Sample` and `~/Desktop/Trip`: made-up practice folders for the organizer and maker; may be deleted.
- `~/Desktop/handoff.md`, `bug.md`, `cloud.md`: written by Lara herself, not accurate. The owner may delete them.
- `~/Documents/Lara Agents`: folder 1 is Claude's test, the rest the owner's own runs. Leave unless asked.
