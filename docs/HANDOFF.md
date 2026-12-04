# Handoff — 2026-12-04, about 19:35 (the owner stopped for today)

Read after `CLAUDE.md`, then `ROADMAP.md` (WHERE WE STOPPED).

## Where we are
- **5 Dec ~01:39: focus mode built and installed.** The owner's first try passed (about 02:05, their report). Then, at
  their wish, commanding lines that get sterner and the BUG-54 wording fix: installed 02:12; the owner confirmed she gets much sterner.
- **5 Dec: tidy-up restored and passed the owner's second try.** New: BUG-53 (opening Finder), needs OK.
- **At the next push the owner asks for:** GitHub's `mic-locked-v1` tag is old (2 Dec), so a fresh copy would fail
  the lock. Updating it is a forced tag push of that one tag: ask first. Never `git push --tags` (`local-*` tags hold
  the owner's own words).
- **5 Dec, later:** pushed to GitHub as one commit. Then the mic and Right Shift lock was renewed on the installed
  version; summary of that night's bugs at the end of `BUGS.md`.
- **5 Dec ~00:25, newer than the rest of this file:** the owner had the app taken back to 4 Dec 19:30 (code of
  6bb9b21). Tidy-up (767c627) and main-bubble fix (da0f9f7) are in git, not in the app. See BUGS.md BUG-44, BUG-47.
- **M4.11 background agents is complete and accepted:** researcher, Yes/No questions, organizer, maker. M4.12 (talk
  over her) accepted earlier the same day.
- Installed app = the accepted version (installed about 19:14). 234 LaraMac and 273 LaraCore tests passed.
- Mic untouched; `scripts/check-mic-lock.sh` ok; tag `mic-locked-v1` as before. Any mic change needs the owner's OK.
- All committed locally, **nothing pushed**. The repo is public: push only when asked, run `scripts/check-public.py`
  first (it flagged some lines earlier the same day that need confirming).
- Records: `docs/verification/m4.md`; plans `docs/superpowers/plans/2026-12-04-{agent-questions,organizer,maker}.md`.

## Since the owner came back
- Long-conversation tidy-up built and installed about 19:42 (240 LaraMac, 273 LaraCore tests); waiting for the
  owner's try: a distinctive first request, 5 or 6 tool-using ones, then "What did I ask you about at the start?".
  Check in the log that they passed 40 messages and that answers aren't slower. BUG-52 found (needs OK).

## Next
1. Offered, not answered with a yes: an **"Open document"** button on a finished maker's card (BUG-51).
2. Then the roadmap: **focus mode and long-conversation tidy-up** (needs its own design). Say in plain words what it
   does and get a yes before building.

## Open, only with the owner's OK
- BUG-51: the owner couldn't find the maker's document.
- BUG-43: "Forget everything" keeps waiting take overs.
- BUG-47 (watching): in a noisy room ordinary listening can run to 30 s.
- BUG-42 (watching): a temporary local log of heard words is ON by the owner's choice; it stays on this Mac, never in
  the repo; remove when BUG-42 closes.
- BUG-49: Lara, listening while the owner talks about the project, writes her own notes to the Desktop.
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
