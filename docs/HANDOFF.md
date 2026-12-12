# Handoff — 2026-12-10, about 19:00

Read after `CLAUDE.md`, then `ROADMAP.md`. Then read `BUGS.md` (append on every fix, never delete).
Owner: non-technical. Short replies: what changed, what to do now, click by click. Messages are often dictated: when
unclear, **check the log first** (see "Reading the log" below). The owner wants Almost Human to be a "super AI assistant" and
expects you to work out the details yourself.

## Latest (10 Dec, evening): Watches v2, part 1
- Design `docs/design/specs/2026-12-10-watches-v2-design.md` (owner approved, with their later changes at the end).
  Plan `docs/design/plans/2026-12-10-watches-v2.md`. Commits `cb70075`..HEAD on local `main`, not pushed.
- What it does: kind of request from the owner's meaning (`mode` once/every/when/new); channel only as asked (`tell`
  call/mac/both, default mac; rows from before keep `call`); any timing (seconds to hours, fastest 5 s, default 5 min;
  watch beat now every 5 s); "keep going?" from the 2nd report (call: in code via `WatchAsk`; Mac:
  `WatchAsk.macQuestion`, answered through the `watch` tool `answer`, 10-min default); missed calls counted only when it
  rang (`CallOutcome.missed`; `notPlaced` isn't), 3 in a row pause; sign-in ladder (`SignInLadder`: open page in front
  + ask → 1 min → ask again → 1 min → call → missed → pause that watch only; `signing_in`/`done` tool actions; "go"
  marks a look right after "done"). Phone call cap 60/hour (runaway guard only).
- Known limit: on the Mac a bare "stop"/"that's enough" only stops her talking (locked listener) — answer "keep going"
  or "stop watching".
- **Part 2 (not started, owner wants it next):** read signed-in Safari pages and apps (WhatsApp) in the background
  without taking the screen; one ladder of ways to check (public page → background Safari tab → screen), telling the
  owner once only when every way failed.

## Where we are (10 Dec)
- **Installed: 10 Dec 18:58**, commit `a452709` on local `main`. 269 AlmostHumanMac + 405 AlmostHumanCore tests pass.
- **Today's feature: Watches**, meaning "keep an eye on X and call me". Built, installed and **seen working by the owner**:
  - Mail watch rang the iPhone and read the whole mail ("ok it working", "Yes, clear").
  - Web watch: Bitcoin crossed $48,300 at 18:56; Almost Human called and the owner picked up and talked.
- Design: `docs/design/specs/2026-12-10-watches-design.md`. Plan: `docs/design/plans/2026-12-10-watches.md`.
- Nothing is pushed since `171703b` (19 local commits). Push only when the owner says "push it", after `scripts/check-public.py`.
- Install: `MIC_CHANGE_APPROVED=1 scripts/install.sh` (runs all tests, builds, installs, restarts Almost Human, and ends any call).
  Phone helper: `scripts/install-phone.sh`.

## How watches work
- **Three kinds:** `mail` (Apple Mail, by sender), `web` (a page read by a background job), `screen` (a signed-in page
  read in the owner's Safari when the Mac is idle).
- **Code:**
  - `Sources/AlmostHumanCore/Watches/Watches.swift`: `Watch`, `addWatch`, `WatchCheck` (`decide`, `unreadable`, `summary`),
    `MailMatch` (spoken and misheard addresses), `WatchTools` (the `watch` tool for the brain).
  - Storage: the `watches` table in `MemoryStore`. Columns added by migration: `onlynew`, `lastseen`, `every`.
  - Checker: `AppModel.checkWatches`, on its own beat (`tick % 4 == 2`) in its own Task. Busy flags are `watchBusy`
    (mail and screen) and `pageBusy` (web). The watch that has waited longest goes first.
  - Web checks: `runCheck` has a 280 s job budget and is raced against 300 s with `within`/`OnceBox`. The prompt is `pageAsk`.
  - Answers go to `pageAnswered`, then `watchFired`. The call is retried for up to 2 minutes while the phone line comes up.
  - Mail: `Sources/AlmostHumanMac/Apple/MailWatch.swift`. `forReading` splits the mail into clean pieces of 180 characters or
    fewer, drops quoted replies, and says "a link" instead of URLs.
  - Phone: `PhoneBridge.callOwner(opening:reading:)`. The opening is made before dialling. The opening and the reading
    **cannot be cut**, because speakerphone echo was cutting them off.
  - Type box: `Sources/AlmostHumanCore/TypeBox/TypeBox.swift` and `Sources/AlmostHuman/TypeBoxModel.swift`. A small box by the orb
    lets the owner type an exact email address. Typed text counts as the owner's words.
- **Rules:**
  - Each sender gets one mail watch, and watching it again replaces the old one.
  - A page gets one watch **per question**, so "BTC below 48,000" and "BTC above 48,300" are two watches.
  - Page watches default to **only new things** (`onlyNew`). The first look remembers a SEEN list and says
    "Right now: …" to the owner. Later looks call only when something new appears, then **keep watching**.
  - Yes/no page watches ("call me when X") ring once and stop.
  - How often: mail every 2 min, web every 20 min (or `every_minutes`, at least 5), screen at least every 20 min.
  - Repeating watches call at most once per 10 min (`callGap`); a mail that arrives in between is told on the Mac.
  - A blocked page (Cloudflare 403, "security check", "nothing visible") moves the watch to `screen` (Safari) and the
    owner is told once.
- **Privacy:** the activity log keeps watch ids and counts only, never words, senders or page text. The phone helper's
  `calls.log` keeps states and times only.

## The owner's live watches (memory.sqlite, 10 Dec 19:00)
| id | kind | what | notes |
|---|---|---|---|
| 1 | mail | Prakadishwaran | repeats |
| 2 | screen | US J1 visa appointment slots | **paused**; the owner must sign in, then resume |
| 6 | mail | cribs.com | useless (no real sender); owner told to say "stop watching cribs.com" |
| 9, 10, 11 | mail | three Gmail senders | repeat |
| 14 | web | anthropic.com/news, new models or announcements | only-new |
| 17 | web | gold price | only-new, every 5 min; may call often (owner warned) |
| 18 | screen | US visa news (travel.state.gov, blocked) | moved to Safari today |
| 19 | web | Bitcoin below $48,000 | yes-mode, restored by hand today |
(16, Bitcoin above $48,300, fired and ended.)

## Reading the log
- Almost Human data folder: `~/Library/Application Support/Almost Human/`.
  - `activity.sqlite`, table `events (at, data)`. Look for watch events with `data like '%"watch":%'` and phone events
    with `data like '%phone:%'`.
  - `memory.sqlite`, table `watches`.
- Phone helper logs: `$(getconf DARWIN_USER_TEMP_DIR)almost-human-phone/calls.log` (call steps) and `levels.log`.
- `almost-human-cli` cannot read Keychain keys, so test the brain through the app.

## Open items and things noticed
- **Video heard as a command (not fixed):** a video playing near the Mac was taken as a request. Almost Human looked up a
  contact and opened the type box. Ask the owner before changing the listening.
- **Gold watch:** it may call up to every 10 minutes. The owner may want "only if it moves more than 1%", which is not
  built (only-new compares the list).
- **Free brain:** the owner asked about free strong models. Researched: Gemini AI Studio free tier is the best;
  Groq is fast with daily limits; OpenRouter `:free` allows about 50 a day. Offered to help add a Gemini key; no answer yet.
- **Temporary "timing" note** in `AppModel` `stateChanged` (`helperNote("timing …")`, about line 916). Keep it until
  the owner says to remove it.
- **Do not move the `mic-locked-v1` tag** until the owner says "it's good". Do not change the Mac mic volume without approval.
- Ideas not built: a watch on any app's screen, change thresholds (percent), a daily summary of all watches.

## Hard rules (unchanged)
- Never enter the owner's passwords or credentials, and never solve CAPTCHAs.
- Almost Human never pays, never presses final booking buttons, and never sends, deletes or replies on her own.
- Keys stay in the Keychain. The repo is public: use made-up names in tests and docs.
- Commit messages end with `Co-Authored-By: Claude Sonnet 5.5 <noreply@anthropic.com>`.


## Earlier state (5–9 Dec)
- **Installed app: 5 Dec 02:25.** The code of 4 Dec 19:30, plus the long-conversation tidy-up and focus mode.
  241 AlmostHumanMac and 287 AlmostHumanCore tests, 3 passes by `scripts/install.sh`.
- **M4 focus mode: accepted.** The owner confirmed the timer and nudges, the sterner lines, and adding distractions by
  voice (BUG-54 fixed). Not verified: website detection in Chrome (Safari was).
- **Long-conversation tidy-up:** restored; passed the owner's second try.
- **M4.11 background agents:** complete and accepted. M4.12 talk over her: accepted.
- **5 Dec 03:31: the main-bubble fix (BUG-44) is back and installed** (first step of M5); the owner confirmed the bubble shows.
- M5 order the owner agreed: bubble fix, point and circle, drawn cards, orb looks and voices, MCP, live call mode last.
- **Mic and Right Shift are locked.** `scripts/check-mic-lock.sh` ok. Any change needs the owner's OK.

- **Skill files: installed 5 Dec 03:08 and accepted by the owner** (checklist M13). 243 AlmostHumanMac, 298 AlmostHumanCore tests.
  The tidy-up and focus mode are in this build too. BUG-55 (talk-back cuts in short): owner chose to leave it.
  BUG-56 (log keeps shortcut steps): needs OK.

- **Point and circle, one ring: installed 5 Dec 10:59 and accepted by the owner** (second screen not reported) (spec `2026-12-05-point-ring-design.md`,
  checklist M14). 254 AlmostHumanMac and 298 AlmostHumanCore tests.

- **Drawn cards (table, bars, timeline, parts, simple maths): installed; table, timeline, parts and sums drawn on the owner's Mac (5 Dec)**, bars not yet (BUG-57 part 2) (spec
  `2026-12-05-drawn-cards-design.md`, checklist M15). 254 AlmostHumanMac and 308 AlmostHumanCore tests.

- **Looks with voices (Calm, Commander, Butler): installed 5 Dec 23:30 and accepted by the owner** (spec
  `2026-12-05-looks-voices-design.md`, checklist M16). 257 AlmostHumanMac and 315 AlmostHumanCore tests.

- **Connections (MCP) stage 1: installed 6 Dec 08:30 and accepted by the owner** (spec `2026-12-06-mcp-connections-design.md`,
  checklist M17). Hugging Face only. 258 AlmostHumanMac and 342 AlmostHumanCore tests. The first install try was refused by timing tests during
  a stall of the whole test run (cause not found; `verification/m5.md`). Browser sign-in and other services each need
  their own yes.

- **Connections stage 1b: Airtable, Supabase, Intercom, installed 6 Dec, waiting for the owner's try** (checklist M18). Key needed for each.
  258 AlmostHumanMac and 346 AlmostHumanCore tests. Sentry is in the browser sign-in group.

- **Connections "Your own" (any MCP address): built 6 Dec, install pending** (checklist M19). Browser sign-in (OAuth) is not built.

- **Connections browser sign-in (Netlify, Dropbox, Sentry, Canva, Cloudflare, Notion, Vercel): built 6 Dec** (checklist M20),
  not yet tried live. Jira (needs email+token), Slack, Google Drive, Asana, Zapier, Home Assistant still open.

- **More sign-in apps (Jira/Confluence; Asana, Google Drive, Slack with the owner's own app): installed 6 Dec** (checklist M21), not tried live.

- **Dashboard (Mac window), installed 7 Dec** (PRD `docs/PRD-dashboard.md`, roadmap `docs/design/specs/2026-12-06-dashboard-roadmap.md`).
  Pages: Home, Activity, Brains, Voice, Connections, You, Permissions (Memory, Jobs, charts still to do). Opens first when Almost Human is
  launched; the menu-bar logo gives a menu (Open Dashboard, Talk, Settings…, Quit); the old Settings window no longer opens
  (a restored empty "Almost Human Settings" window is closed at launch). Right Shift is unchanged (locked). Waiting for the owner's try.

- **New orb with eyes, mouse following, expressions, cap and tie (M22): second (smoother) version installed 7 Dec, waiting for the owner's try.** Files: `AlmostHumanCore/Orb/OrbAnimator.swift`, `Almost Human/OrbView.swift`.

- **Overlay (7 Dec):** the orb alone; click her and three small glass ovals (Voice, Settings, Put away) and a type bar slide out to the left;
  they close on a second click or after 5 s outside the 5 cm range. The window keeps one fixed width (a size change flickered);
  an empty strip beside the orb lets clicks through while closed. Installed, waiting for the owner's try. Ears drop sound notes
  like *Soul music* (owner OK'd the unlock; local lock tag moved).
- **Website (`website/`, 7 Dec): built, not published.** Plain HTML/CSS/JS, no build step; run `python3 -m http.server` inside it. Live orb
  (`orb.js`, a port of the app's painter), a ten-scene illustrated demo film (`film.js`), abilities as mini-scenes, a centred
  How it works and Looks, safety, download and setup guide. Second pass 7 Dec: cooler minimal hero, one grid, trimmed copy,
  floating bar only on the first two screens. The demos are illustrations, not recordings. The Download
  button points to the GitHub releases page, which has no release yet: a signed or at least zipped Almost Human.app must be uploaded there.
- **Orb aura and dots (7 Dec, installed, owner's try pending):** the aura is soft swirling "gas" wisps (additive blend); while she
  speaks or thinks the seven floating dots glide into one straight row under the orb, stay round, bob with her voice
  (speaking) or sway slowly (thinking). Same in the app (`Sources/AlmostHuman/OrbView.swift`, `OrbAnimator` springs `dots`, `speak`, `energy`)
  and on the website (`website/orb.js`). Test: `theLittleDotsGatherIntoARowWhileSheSpeaksOrThinks`. 262 AlmostHumanMac and 373 AlmostHumanCore tests.
- **Website and clean room (9 Dec):** new minimal hero ("cool wow" style). GitHub history is one clean commit; no other
  project, tool or personal trace; no remote tags. Hero commits are local until the owner says push.
- **Phone calls (9 Dec, installed; owner says it works):** the page is Dashboard, Phone (not the old Settings window). Almost Human can ring the owner's iPhone and talk, and the owner can
  ring her. Free internet phone line (Linphone/SIP), not a real phone number. Spec: `docs/design/specs/2026-12-09-phone-calls-design.md`.
  - The call engine is a **separate program**, `phone-helper/` (own AGPL licence, `LICENSE`); Almost Human never links to it. It
    speaks one JSON line per command/event on stdin/stdout. Install once with `scripts/install-phone.sh` (downloads the
    SDK with `phone-helper/fetch-sdk.sh`, builds, copies to `~/Library/Application Support/Almost Human/phone`). `scripts/install.sh` is unchanged.
  - Almost Human side, new files only: `Sources/AlmostHumanCore/Phone/PhoneProtocol.swift` (messages, `PhoneSettings`),
    `Sources/AlmostHumanMac/Phone/` (`PhoneBridge` turn by turn, `PhoneLine`/`HelperProcess`, `PhoneAudio`, `PhoneTool` = `call_me`),
    `Sources/AlmostHuman/PhoneModel.swift` and `PhoneTab.swift` (Settings, Phone). Tiny edits: `AssistantConfig.phone`, `AppModel`
    (create the model, `confirmer.phoneAsk`, the tool in `rebuildBrain`), `SettingsView` (one tab). **Off by default**; with it off nothing starts.
  - Calls never use the Mac speaker or mic. Only the owner's own line is called or answered. 10 minutes max, 6 outgoing
    calls an hour, none while a Mac turn runs. Yes/no questions during a call are asked on the phone.
  - Not yet seen by the owner inside Almost Human: a real call with the brain answering; the phone-side silence detection was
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
- Non-technical; judges by what Almost Human does. Short replies: what changed, what to do now, click by click.
- Every new build shows a Mac password box: say beforehand "type your Mac password, click **Always Allow**".
- No subagents unless asked. Stop after two failed fixes. Tell them new findings before fixing.
- Their messages are often dictated: if one is unclear, check the log before building anything.

## Testing the real mics (BUG-46)
Fake mics passed while a real room failed. Before installing a mic change, drive the real mics from a temporary,
never-committed switch in `AssistantApp.swift` in a `scripts/build-app.sh release` build; log counts and levels only. Open
it only if the build succeeded (otherwise a second Almost Human starts). Remove the switch and `build/Almost Human.app` afterwards.

## Public repo rule
- The repo is public. Tests and docs use made-up placeholders only (Alex, Priya, +91 98765 01234, example.com). Run
  `scripts/check-public.py` before every push; its "name" lines for plain words (bug, handoff, skill…) are false alarms,
  phone, email, memory or key lines are not.
- Commits carry the author's git email. Use a GitHub no-reply address for new commits if that should stay private.

### 10 Dec, night — watches second fix (installed)
- Mac updates are one short sentence; only the newest waiting update per watch is kept, and it's dropped when the watch stops.
- Right Shift during an update pauses that watch ("resume watching X" brings it back). Not yet tried by the owner.
- Pages the quiet read can't get (and signed-in pages) are read in a background Safari tab (SafariTab.swift), reused, closed when the watch ends.
- Checked by Claude on the Mac: gold every 10 s → a report about every 18 s (check plus about 9 s of speaking); stopping a watch silenced it and closed its tab.

### 10 Dec, late night — owner confirmed
- Owner tried room talk being ignored, a gold watch with a video playing, and Right Shift then "stop watching gold": all worked.
- Also in this round: updates are said while Almost Human is open; stale updates are dropped; a stopped watch is never reported;
  web search falls back to a hidden Safari tab; spoken lines never repeat the request back.
- Still open (locked mic, needs the owner's OK in words): the first words are lost when the owner talks over her.
- Next: Part 2 (reading signed-in pages and apps like WhatsApp in the background) when the owner asks.

### 11 Dec, just after midnight — watches part 2
- App watches (kind `app`): any Mac app's window is read through Accessibility in the background, also when minimized,
  never opened or touched. Checked live with WhatsApp. Design: docs/design/specs/2026-12-10-app-watches-design.md.
- Still to try with the owner: "tell me when <someone> messages me on WhatsApp" with a real incoming message.

### 11 Dec — Ink phase 1 and 2
- Phase 1: the five cards are redrawn in Ink (InkCardView). The owner looked at them: OK.
- Phase 2: the `draw` tool and a pencil drawing board (SketchBoard), with 8 kinds (flow, cycle, tree, compare,
  sequence, roadmap, code, scene). Layout is in code (SketchLayout) and the pacing follows her voice (SketchPacing).
  Tutor mode works through the persona rule: draw a roadmap, then one topic at a time. The renders were checked offline
  with ImageRenderer.
- 11 Dec, afternoon: the board now has pages (drawings from one answer), follows her voice (SpeechQueue.clip +
  BoardSync), shows captions, scales to about 60% of the screen and can be captured. The Tutor page offers Caveman,
  Intermediate and Pro. Claude checked it on screen: a for-loop lesson (2 pages) and "how the internet works" (a scene)
  drew in step with her words. Next in the roadmap: Orb v2 (phase 3), then Swiggy ordering, then the website.
