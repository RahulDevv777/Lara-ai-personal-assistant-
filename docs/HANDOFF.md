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

- **Looks with voices (Calm, Commander, Butler): installed 5 Dec 23:30 and accepted by the owner** (spec
  `2026-12-05-looks-voices-design.md`, checklist M16). 257 LaraMac and 315 LaraCore tests.

- **Connections (MCP) stage 1: installed 6 Dec 08:30 and accepted by the owner** (spec `2026-12-06-mcp-connections-design.md`,
  checklist M17). Hugging Face only. 258 LaraMac and 342 LaraCore tests. The first install try was refused by timing tests during
  a stall of the whole test run (cause not found; `verification/m5.md`). Browser sign-in and other services each need
  their own yes.

- **Connections stage 1b: Airtable, Supabase, Intercom, installed 6 Dec, waiting for the owner's try** (checklist M18). Key needed for each.
  258 LaraMac and 346 LaraCore tests. Sentry is in the browser sign-in group.

- **Connections "Your own" (any MCP address): built 6 Dec, install pending** (checklist M19). Browser sign-in (OAuth) is not built.

- **Connections browser sign-in (Netlify, Dropbox, Sentry, Canva, Cloudflare, Notion, Vercel): built 6 Dec** (checklist M20),
  not yet tried live. Jira (needs email+token), Slack, Google Drive, Asana, Zapier, Home Assistant still open.

- **More sign-in apps (Jira/Confluence; Asana, Google Drive, Slack with the owner's own app): installed 6 Dec** (checklist M21), not tried live.

- **Dashboard (Mac window), installed 7 Dec** (PRD `docs/PRD-dashboard.md`, roadmap `docs/design/specs/2026-12-06-dashboard-roadmap.md`).
  Pages: Home, Activity, Brains, Voice, Connections, You, Permissions (Memory, Jobs, charts still to do). Opens first when Lara is
  launched; the menu-bar logo gives a menu (Open Dashboard, Talk, Settings…, Quit); the old Settings window no longer opens
  (a restored empty "Lara Settings" window is closed at launch). Right Shift is unchanged (locked). Waiting for the owner's try.

- **New orb with eyes, mouse following, expressions, cap and tie (M22): second (smoother) version installed 7 Dec, waiting for the owner's try.** Files: `LaraCore/Orb/OrbAnimator.swift`, `Lara/OrbView.swift`.

- **Overlay (7 Dec):** the orb alone; click her and three small glass ovals (Voice, Settings, Put away) and a type bar slide out to the left;
  they close on a second click or after 5 s outside the 5 cm range. The window keeps one fixed width (a size change flickered);
  an empty strip beside the orb lets clicks through while closed. Installed, waiting for the owner's try. Ears drop sound notes
  like *Soul music* (owner OK'd the unlock; local lock tag moved).
- **Website (`website/`, 7 Dec): built, not published.** Plain HTML/CSS/JS, no build step; run `python3 -m http.server` inside it. Live orb
  (`orb.js`, a port of the app's painter), a ten-scene illustrated demo film (`film.js`), abilities as mini-scenes, a centred
  How it works and Looks, safety, download and setup guide. Second pass 7 Dec: cooler minimal hero, one grid, trimmed copy,
  floating bar only on the first two screens. The demos are illustrations, not recordings. The Download
  button points to the GitHub releases page, which has no release yet: a signed or at least zipped Lara.app must be uploaded there.
- **Orb aura and dots (7 Dec, installed, owner's try pending):** the aura is soft swirling "gas" wisps (additive blend); while she
  speaks or thinks the seven floating dots glide into one straight row under the orb, stay round, bob with her voice
  (speaking) or sway slowly (thinking). Same in the app (`Sources/Lara/OrbView.swift`, `OrbAnimator` springs `dots`, `speak`, `energy`)
  and on the website (`website/orb.js`). Test: `theLittleDotsGatherIntoARowWhileSheSpeaksOrThinks`. 262 LaraMac and 373 LaraCore tests.
- **Website and clean room (9 Dec):** new minimal hero ("cool wow" style). GitHub history is one clean commit; no other
  project, tool or personal trace; no remote tags. Hero commits are local until the owner says push.
- **Phone calls (9 Dec, installed; owner says it works):** the page is Dashboard, Phone (not the old Settings window). Lara can ring the owner's iPhone and talk, and the owner can
  ring her. Free internet phone line (Linphone/SIP), not a real phone number. Spec: `docs/design/specs/2026-12-09-phone-calls-design.md`.
  - The call engine is a **separate program**, `phone-helper/` (own AGPL licence, `LICENSE`); Lara never links to it. It
    speaks one JSON line per command/event on stdin/stdout. Install once with `scripts/install-phone.sh` (downloads the
    SDK with `phone-helper/fetch-sdk.sh`, builds, copies to `~/Library/Application Support/Lara/phone`). `scripts/install.sh` is unchanged.
  - Lara side, new files only: `Sources/LaraCore/Phone/PhoneProtocol.swift` (messages, `PhoneSettings`),
    `Sources/LaraMac/Phone/` (`PhoneBridge` turn by turn, `PhoneLine`/`HelperProcess`, `PhoneAudio`, `PhoneTool` = `call_me`),
    `Sources/Lara/PhoneModel.swift` and `PhoneTab.swift` (Settings, Phone). Tiny edits: `LaraConfig.phone`, `AppModel`
    (create the model, `confirmer.phoneAsk`, the tool in `rebuildBrain`), `SettingsView` (one tab). **Off by default**; with it off nothing starts.
  - Calls never use the Mac speaker or mic. Only the owner's own line is called or answered. 10 minutes max, 6 outgoing
    calls an hour, none while a Mac turn runs. Yes/no questions during a call are asked on the phone.
  - Not yet seen by the owner inside Lara: a real call with the brain answering; the phone-side silence detection was
    tuned in the helper test only (`phone-helper/try-call.py`). Known limits: turn by turn with a pause of a few seconds,
    no cutting in; the Mac must be on and awake; free Linphone service is shared and for personal use.
  - Helper findings: the recorder labels its file with a placeholder rate, so the true rate (48 kHz) is worked out from
    the time; Linphone prints its own log on stdout, so JSON goes to a private copy of stdout.

## GitHub
- GitHub `main` has everything up to looks and the Hugging Face connection (pushed 6 Dec). Local history before each push was combined into one commit; the originals stay in local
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

## Public repo rule
- The repo is public. Tests and docs use made-up placeholders only (Alex, Priya, +91 98765 01234, example.com). Run
  `scripts/check-public.py` before every push; its "name" lines for plain words (bug, handoff, skill…) are false alarms,
  phone, email, memory or key lines are not.
- Commits carry the author's git email. Use a GitHub no-reply address for new commits if that should stay private.
