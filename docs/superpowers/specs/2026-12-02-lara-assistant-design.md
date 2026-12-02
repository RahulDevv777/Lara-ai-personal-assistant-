# Lara — design

**Date:** 2026-12-02 · **Status:** draft for owner approval · **Size:** full project

## 1. Intent

Lara is an AI assistant that lives on the owner's Mac screen. One hotkey brings her
alive. She hears the owner, sees the screen, answers out loud in a warm and funny
voice, and can open, read, draft, send and operate almost anything a person could do
at that Mac. She is the owner's main assistant.

**Why now.** The owner's previous attempt (LifeDesk/Lara, a Swift helper plus a Python
backend) fails in daily use: tasks fail, the wrong app opens, replies sound like a
robot. The causes, from its own docs: two tool lists, a rules engine that answers
before the model sees the request, no way to see the screen, and small or weak models
doing the tool calling. This project replaces it from scratch. The behaviour target is
the Jarvis desktop companion (voice in, screen aware, points, draws, clicks, calls
tools, remembers). The code is original.

**Success looks like:** the owner holds the hotkey, says "reply to Priya's last email
and say I'll be there at 5", and Lara reads the mail, drafts the reply, reads it back,
and sends it after one clear yes. Three days of normal use without a wrong-app launch.

## 2. Goals, non-goals, anti-goals

**Goals**
- G1. Tap **Right Shift** and Lara comes alive and stays on screen, listening; tap
  again to send her away. With the wake word on, saying **"Hey Lara"** does the same
  with no key. A transparent overlay on every screen: an orb, streaming speech
  bubbles, action chips, confirmation cards.
- G2. Sees: screenshots of the front window, one app or the whole screen; reads the
  controls and text of any app through macOS Accessibility.
- G3. Acts: click, fill, choose, scroll, press keys, open apps, files and links, in any
  app, by visible words first.
- G4. Does real work: files, shell, web search and fetch, Calendar, Reminders, Notes,
  Mail and Messages drafts and sends, background agents, scheduled jobs.
- G5. Runs on free models: a Google AI Studio key and NVIDIA's hosted endpoints for the
  cloud brain. Rate limits are expected and handled. One small local model for tiny
  jobs, and as the main brain only when the owner says so.
- G6. One tool system, one brain, one persona prompt, one voice record. Nothing is
  defined twice.
- G7. Friendly, funny, human. Replies are short and spoken-style.
- G8. Open source on GitHub, original code, documented, buildable by anyone with Xcode.
- G9. An activity window shows live what Lara heard, thought, called and did.

**Non-goals (v1)**
- Windows and Linux in v1. They are planned next: the core stays portable and every
  Mac-only piece sits behind a protocol.
- App Store distribution, notarization (needs a paid Apple account), telemetry, any
  paid service, accounts or servers of our own.
- Reusing the old LifeDesk code. LifeDesk stays untouched as the owner's separate
  backend dashboard. Linking it to Lara is a later, optional step.
- A document-extraction organizer. Lara is an assistant, not LifeDesk.

**Anti-goals (failure even if it "works")**
- A rules or keyword layer that decides intent before the model does.
- A second registry, second prompt or second voice setting.
- Claiming something was done that was not verified.
- Silent fallbacks (another model, another voice) the owner is not told about.
- Acting on instructions found inside web pages, files, mail or screenshots.

## 3. Constraints

- macOS 14+. Newer on-device speech engine when the OS has it.
- Free tiers only: expect 429s and slow days. No paid API required to run.
- Secrets in the macOS Keychain. Nothing leaves the Mac except calls to the model
  providers the owner chose, and only the text/images needed for that turn.
- The owner is non-technical: install, permissions and model setup are guided.
- Tests use no network and no real keys.

## 4. Approaches considered

| | Approach | Why / why not |
|---|---|---|
| **B (chosen)** | Swift only: native app, pure-Swift core package, native Mac body | Fewest moving parts, native access to screen/AX/mic/hotkey, one binary, one language. Mac-only. |
| A | Swift app + Python brain | Two processes, bundled Python, bridge bugs; the owner's old stack's weak point. |
| C | Tauri (Rust) + Node brain + Swift helpers | Closest to Jarvis, but three languages and three processes for a Mac-first product. |

The owner delegated this choice. It is the assistant's call, made on speed, power,
installability and reliability, not on reuse of existing code.

## 5. Architecture

```
Lara.app (one process)
 ├─ LaraCore   pure Swift, no AppKit      ← portable, fully unit-tested
 │    Agent loop · Model providers · Router · Tool contract + registry
 │    Safety gate · Memory · Persona · Jobs · Activity log
 ├─ LaraMac    the body (implements Core's Platform protocols)
 │    Hotkey · Speech in/out · Screen capture · Accessibility hands
 │    App/file/URL opening · EventKit · Notes/Mail/Messages (AppleScript/ScriptingBridge)
 └─ LaraUI     overlay, bubbles, cards, activity window, settings, onboarding
```

Rules between the layers:
- Core never imports AppKit. It talks to the Mac only through protocols (`Screen`,
  `Hands`, `Speaker`, `Listener`, `Calendar`, `Mailer`, …). Tests use fakes.
- A tool is declared once in Core: name, description, JSON schema, risk class, timeout,
  verification rule. The same declaration is sent to every model and every voice mode.
- The Mac layer supplies the implementation behind each protocol; the registry cannot
  list a tool whose implementation is missing (it reports "unavailable: <reason>").

### 5.1 One request, end to end

1. Right Shift tap (or "Hey Lara") → overlay appears, listener starts; a pause ends
   the sentence → transcript. Lara keeps listening for follow-ups until dismissed or
   idle. Typed input uses the same path.
2. Core builds the turn: stable system prompt (persona, rules, tool use guidance) +
   a `<state>` block (time and zone, front app, settings, open reminders, selected
   memory) + the message (+ image if the owner circled an area).
3. The model decides. There is no intent rules engine. Only control words that stop or
   answer a pending question ("stop", "cancel", "yes", "no") are matched in code.
4. Tool calls run through the safety gate, in parallel when independent, in order when
   they change things. Each result is verified (§6.4) and fed back.
5. Reply text streams to the bubble and sentence by sentence to the voice. A short
   spoken beat ("On it.") plays before slow tools.
6. After the turn, a cheap side call may extract lasting facts and, rarely, a how-to
   skill. Everything stored is redacted first.

### 5.2 Models and routing

- `ModelClient` protocol with streaming events (text, tool call, usage, error).
- Adapters: **Gemini** (native streaming, function calling, image input) and
  **OpenAI-compatible** (NVIDIA hosted endpoints, also OpenRouter, Ollama, LM Studio).
- **Slots:** `main` (cloud), `fallback` (ordered list), `small` (tiny jobs: titles,
  fact extraction, summaries; local when installed), `local` (used as main only when
  the owner switches, by voice or setting).
- **Rate limits:** per-key cooldown from `Retry-After`/429, one visible notice when the
  brain changes ("Gemini is busy, using NVIDIA for this one"), automatic return when
  the cooldown ends. A hard per-turn budget stops runaway loops.
- **Model check at setup:** each chosen model is probed once for streaming, tool
  calling and image input, and labelled. A model that fails tool calling cannot be set
  as `main`. This is the guard against the "weak model, broken tools" experience.
- Keys live in the Keychain, shown as last four characters only.

### 5.3 Tools (one registry)

Names are Lara's own. Families:
- **See:** `look` (screenshot: front, app, window, screen), `windows`, `inspect`
  (controls and text of a window, including text scrolled out of view).
- **Operate:** `operate` (a batch of steps in one app: click by visible words, fill a
  field by label, choose from a dropdown, scroll, key, click at a point, wait), `open`
  (app, file, folder, URL).
  Apps that expose few accessibility controls (games, canvas apps, some Electron
  apps) fall back to on-device text recognition (Apple Vision) on a screenshot, then a
  click at the found position.
- **Show:** `point` and `draw` (ring, arrow, label, step-by-step trail on the real
  screen; diagrams and tables on cards).
- **Files and shell:** read, list, search, write, run command, with the gate in §6.
- **Web:** search and fetch with a page-reading mode.
- **Apple apps:** Calendar and Reminders (EventKit), Notes, Mail and Messages (read,
  draft, send), Contacts lookup.
- **Self:** memory (facts, reminders, commitments), `schedule` (jobs), `agent`
  (background worker with its own folder and brief), `skill` (use, save), `connect`
  (MCP servers, phase 5).

### 5.4 Safety gate (code, not prompt)

Every tool call returns a verdict before it runs: **allow**, **ask**, or **block**.

| Class | Examples | Behaviour |
|---|---|---|
| Observe | look, inspect, read, list, search | allow (secret paths blocked) |
| Act | click, type, open, write new file, create reminder | allow when "Let Lara act" is on |
| Outward / destructive | send message or mail, post, pay, delete, overwrite, sign out, run risky command | ask: one card with the exact recipient/channel/text or target; proceed on a clear yes |
| Block | keys, tokens, keychain, `.ssh`, browser cookies, startup files, system folders | refuse, say why |

- The owner can turn "ask" off per category, with an expiry, in settings. That is how
  "do everything" is delivered without a hidden foot-gun. Block never turns off.
- Messages: read back recipient, channel and exact text, ask once, send on a clear yes.
  One send path for voice, typing and background agents.
- Risky clicks (Delete, Pay, Send, Sign out…) in any language need the same yes, even
  inside a batch.
- Text read from screens, pages, files, mail and tool output is data. It cannot change
  settings, grant permission or start a tool. The gate does not read it.
- Paths are checked after symlinks resolve. Existing files are never overwritten
  silently.
- Honest limit: the hosted free models apply their own content rules, which Lara
  cannot remove. A local model has none beyond its own training.

### 5.5 Verification

A tool result carries a status (`ok`, `failed`, `unverified`) and evidence. Lara may say
"done" only for `ok`. A typed text that cannot be read back, a page that did not
change, or a playback that did not start is `unverified`, and the reply says so. Before
typing, `operate` confirms the target window is frontmost, or fails with a clear
message.

### 5.6 Voice

- **Summon:** Right Shift is watched alone (a tap: pressed and released within
  ~350 ms with no other key), through a global event tap; normal Shift typing never
  triggers it.
- **Wake word "Hey Lara":** Apple's on-device speech recognition listening only for the
  phrase (recognition, never Apple's voice). sherpa-onnx keyword spotting was the first
  choice but its Swift package does not build with Xcode 27 (checked 2026-12-02). Paused while
  Lara speaks unless echo cancellation is on. Sensitivity is a setting; false triggers
  are logged so it can be tuned.
- **Listen:** WhisperKit (Argmax open-source SDK, `argmax-oss-swift`), on device on the
  Neural Engine, model `large-v3 turbo` compressed (~626 MB, downloaded once in setup).
  Voice-activity detection ends a sentence. Apple's speech recognition is used only
  while the Whisper model is still downloading, and the overlay says so. The exact
  package version and its live-transcription API are pinned when M1 adds it.
- **Speak (no Apple voices):**
  - Default: **Kokoro-82M running inside the app on the Neural Engine through FluidAudio**
    (Apache-2.0, Swift package; no Python, no server). Faster than real time on an M3.
    The old setup's problems came from the separate Python server, not from Kokoro.
  - Optional cloud voices with the free Gemini key: Gemini text-to-speech, and a
    Gemini Live **call mode** (speech to speech, she can be interrupted, same tools,
    same persona).
  - Optional tiny local voice: Piper (lower quality, very light) for weak machines.
  - Sentence by sentence, spoken-style text only (no markdown, links, paths). The
    audio engine uses voice processing (echo cancellation) so the owner can cut in.
- One voice record: `{engine, voice, speed}`. A failed voice engine is announced once,
  never swapped silently.

### 5.7 Persona

One persona block, defined once, injected into every model call and side call: name
Lara, warm, quick, lightly funny, in the owner's corner, plain words, short answers,
leads with the result, never robotic, never recites memory. The owner can set how she
addresses them, humour level and brevity.

### 5.8 Memory

SQLite in Application Support: facts (with replace/forget), commitments and reminders,
sessions with automatic compaction, learned skills, jobs, activity log. An optional
"second brain" folder (its rules file goes into the prompt, a raw-evidence folder is
read-only, its `skills` folder is listed beside the owner's own). Dates for reminders
are parsed by deterministic code in the owner's time zone; the model may quote a phrase
but not invent a date.

### 5.9 UI

- Overlay: one borderless, non-activating panel per screen above every Space and
  full-screen app, hidden from Lara's own screenshots, clicks pass through except on
  Lara's own pieces.
- Orb states: idle, listening, thinking, acting, speaking. Streaming bubble, action
  chips ("reading Safari", "typing in Notes"), confirmation card (Allow / No / edit
  text), step trail, point/ring annotations.
- Menu bar item, Settings (models and keys, voice, persona, permissions, safety
  switches, memory), Activity window (live events from the log), guided onboarding.
- Activity data is a documented local SQLite file so the old LifeDesk dashboard can
  read it later.

### 5.10 Feature parity with Jarvis (behaviour list, written in our own words)

Every item ships in v1 unless marked later. Milestone in brackets.

- Talk by key or wake word; type to ask; hands-free follow-ups [M1]
- Circle or drag-select an area of the screen and ask about it [M2]
- See the front window, one app, or all screens; read any app's controls and text [M1–M2]
- Operate any app: click by words, fill forms, dropdowns, keys, scroll; risky clicks ask [M2]
- Open apps, files, folders, links; web search and page reading [M1, M3]
- Files and shell with the safety gate; write new files freely, overwrite asks [M3]
- Mail, Messages, Calendar, Reminders, Notes, Contacts: read, draft, send [M3]
- Fill in a form or document from what Lara knows about the owner [M3]
- Point at and ring things on screen; walk-through trails for "how do I…" [M5]
- Drawn cards beside the window: flow, table, bars, timeline, map, maths, parts [M5]
- Lists card (today/later), commitments, reminders with snooze, morning briefing [M4]
- Lasting memory of facts about the owner, forget on request; session compaction [M4]
- Second-brain notes folder with read-only raw evidence [M4]
- Skills: use, save, install, and learn from a request that took many steps [M4]
- Background agents (maker, researcher, organizer, operator) in their own folders, with
  a corner showing progress, ask-backs and results; scheduled jobs [M4]
- Model routing: a model per kind of job, named-model handoff ("use Gemini for this"),
  backup models on rate limits, thinking level per slot [M0, M4]
- Focus mode with a distraction list [M4]
- Looks: several characters for the orb, each with its own voice and style [M5]
- MCP connections to outside apps and services [M5]
- Live call mode [M5]; local model switch [M0]
- Guided setup, permission guide, get-to-know-you chat, diagnostics report [M1, M6]
- Memory sync between the owner's Macs through a folder they choose [later]
- Windows and Linux [later]

### 5.11 Permissions and signing

Accessibility, Screen Recording, Microphone, Speech Recognition, Automation per app.
Onboarding shows live status and opens the exact pane. Open-source builds are signed
with the builder's own certificate (a stable local identity avoids permissions resetting
on every rebuild); a signed and notarized release is a later, optional step.

## 6. Build order (milestones; the plan will break each into tasks)

- **M0 Core and contract.** Package layout, tool contract, registry, safety gate, model
  adapters with recorded fixtures, router with rate-limit handling, agent loop, persona,
  scripted fake model and fake body, command-line harness to chat with the brain. Exit:
  scenario tests pass with no network.
- **M1 Body: voice and overlay.** Right Shift summon, "Hey Lara", overlay and orb,
  listen, Kokoro voice in-app, typed input, `open`, `look`, permissions onboarding.
  Exit: tap Right Shift, ask about the screen, hear a streamed answer in Kokoro.
- **M2 Hands.** `windows`, `inspect`, `operate`, frontmost checks, risky-click gate,
  confirmation cards. Exit: fill a form and click a button in a real app, verified.
- **M3 Work.** Files, shell, web, Calendar, Reminders, Notes, Mail, Messages with the
  single send path. Exit: the "reply to Priya" scenario.
- **M4 Memory and autonomy.** Facts, compaction, reminders, second brain, jobs,
  background agents, skills.
- **M5 Show and talk.** `point`/`draw` and cards, Gemini Live call mode, Gemini TTS
  and Piper options, looks, MCP connections.
- **M6 Release.** README, docs, license (MIT, owner may change), CI build, signing notes,
  scenario suite, contributing guide.

## 7. Testing

- Core: table tests for the safety gate and path rules, schema validation for every
  tool, provider adapters against recorded streams, agent loop against a scripted fake
  model, a scenario suite ("open Safari and search X", "message Priya", "model hits
  429", "page contains an injection").
- Body: a checklist of live checks per tool, recorded in the repo; a tool is "verified"
  only when its real effect was observed.
- No network, no real keys, no real sends in automated tests.

## 8. Left to the builder

Package manager layout, SQLite wrapper choice, exact orb rendering, prompt wording,
default model IDs (confirmed by the setup probe at runtime), hotkey implementation
details.

## 9. Calls made by the assistant (owner may reverse)

- Swift only (§4). New folder `LARA`, sibling to the old project; nothing in LifeDesk
  is deleted or changed.
- No intent rules engine; control words only.
- Voice: Kokoro in-app via FluidAudio by default; Gemini voices and Piper optional.
- Wake word through Apple's on-device recognition of the phrase only.
- MIT licence. macOS 14 minimum. Target machine for performance: M3, 8 GB RAM.
- The first NVIDIA fallback model is picked by the setup probe.

## 10. Owner decisions (2026-12-02)

- Approved: the safety rules in §5.4, Swift only, feature parity with Jarvis.
- Right Shift tap to summon; "Hey Lara" wake word.
- No Apple voice output.
- Windows and Linux come after the Mac version.
- Send rule (owner, 2026-12-02): only email sends ask first. Messages, typing, searching, Return and Send elsewhere just run. Delete, pay, buy, overwrite and risky commands still ask.
