# Almost Human on your phone (draft for approval, 9 Dec 2026)

**Wish:** Almost Human can call the owner's cell phone, talk, and answer questions; free.

## The honest limit
A real phone call to a cell number goes through a phone company, and that is never free forever. So two paths:
1. **Free, forever: "Call Almost Human" over the internet.** Looks and feels like a call, but it is a page on the phone (added to the
   Home Screen), not the phone's dialer. Works on mobile data or Wi-Fi, anywhere.
2. **Real phone call (optional, later): through a calling service** (for example Twilio). Free only while a trial credit lasts
   (roughly a few cents a minute afterwards), calls only to numbers the owner has verified, and a trial message plays first.
   Rules for numbers in some countries (India included) need checking before this is promised.

## What gets built (path 1)
One new part in the Mac app, the **phone door**, plus a phone page. The Mac mic and Right Shift are not touched.

- **Phone door** (new files only, inside Almost Human): a small private server. The phone sends what the owner said (audio, turned
  into words by Almost Human's own speech-to-text, or typed); the door hands the words to the same brain as the type bar
  (`submitTyped`); the reply comes back as words and voice.
- **Phone page** (plain HTML/JS, served by the door): big "Talk" button, live captions, speaks the replies.
- **Private link, free:** Tailscale (free personal plan) joins the phone and the Mac in one private network. Nothing is open
  to the internet. A secret code is also required.
- **"Almost Human calls you":** a free push (ntfy app) says "Almost Human is calling", a tap opens the page. Almost Human can use it for finished jobs,
  reminders, "call me when the download ends", or when a background agent has a question.
- **Safety, same rules as at the Mac:** she asks before sending, deleting or changing anything, and waits for a spoken yes
  from the phone. A "Phone" switch in the dashboard is OFF by default and shows who is connected.

## Needs to be true
- The Mac is on, awake and Almost Human is open (a "keep awake while phone is on" option is part of the build).
- The phone has the Tailscale app and the ntfy app installed (both free).

## Order of work (each step installed and tried by the owner before the next)
1. **M23 Door + page, typing only.** Phone page talks to Almost Human by text. Tests, install, owner tries.
2. **M24 Voice.** Hold to talk, she answers aloud (her voice if it can be streamed, else the phone's voice).
3. **M25 "Almost Human calls you".** Push notification and the tool "call me".
4. **M26 (optional) Real phone number.** Only if the owner wants a normal call and accepts the trial limits.

## Not in scope
Calling anyone other than the owner. Answering calls for the owner. Running without the Mac.

## Chosen path (owner, 9 Dec): a free internet phone line (SIP) with the Linphone app
Almost Human gets her own free line (a sip.linphone.org address); the phone runs the Linphone app with the owner's own free line. Almost Human calls
the owner's address, the phone rings with an Answer button, and they talk. No cost, works anywhere. This replaces the page-and-push
plan above as the main path (the page stays as a fallback).

**How it fits Almost Human**
- Calling code: Linphone's SDK as a Swift package (macOS build; the one found on 9 Dec was a pre-release 5.4, so the newest
  stable build must be checked first). It is licensed AGPL v3 (licence file in the package, checked 9 Dec): see "Public release" below.
- Audio: the SDK's "use files" mode, so the call never touches the Mac's speaker or mic (the locked mic code stays untouched).
  The caller's voice is recorded to a file, turned into words by Almost Human's own speech-to-text, answered by the same brain as the
  type bar (`submitTyped`), and her reply is played into the call from a voice file. Expect a pause of a few seconds per turn
  at first; shorter later.
- Safety: same rules as at the Mac (asks before sending, deleting or changing; a spoken yes). Only the owner's address can be
  called or can call her. Passwords live in the Keychain, never in the repo. A "Phone" switch in the dashboard, OFF by default.
- Needs: Mac on and awake with Almost Human open; Linphone app on the phone; two free accounts (owner creates both, passwords stay with them).

**Known risks (not yet tested)**
- Whether the ring appears reliably when the phone is locked and the app closed depends on Linphone's push; reviews are mixed.
- Whether the current macOS SDK builds cleanly under Swift 6 in this package.
- Real-time two-way audio through files is turn by turn, not a live open line.

**Steps (each tried by the owner before the next)**
1. Spike outside Almost Human's code: build the SDK in a scratch package, register Almost Human's line, ring the owner's phone with a test tone.
2. M23 "Almost Human answers": the owner calls Almost Human; she greets, hears, answers by voice.
3. M24 "Almost Human calls you": jobs, reminders and the tool "call me" place the call.
4. M25 safety, Phone switch, onboarding page in the dashboard.

## Public release (what Linphone means for a public Almost Human)
- **Licence:** a Almost Human build that contains Linphone must itself be shared under AGPL v3 (source open, same licence, for anyone who
  gets the app or uses it over a network). The repo has no licence file yet; shipping Linphone means adding AGPL. The
  alternative is a paid commercial licence from the Linphone makers.
- **Nothing of the owner's ships:** each user creates their own free Linphone accounts and types the passwords into Almost Human
  (Keychain). No shared account, no server of ours.
- **Shared free service:** the free sip.linphone.org service is run by Linphone for personal use. A public product should let
  users pick any SIP provider, not depend on that one.
- **Fallback that avoids the licence:** a calling service used by plain web requests (the user brings their own account), or
  Telegram voice messages. Neither puts anyone else's code inside Almost Human.
- Phone stays an optional switch, off by default, so users who don't want it get the normal Almost Human.

## Spike result (9 Dec, owner's iPhone, screen on, Linphone open)
- Linphone macOS SDK 5.5.47 (novideo) builds and runs in a Swift 6 package (the wrapper target in Swift 5 mode); the core must be
  iterated by a 20 ms timer, `useFiles` mode keeps the call off the Mac's speaker and mic.
- Almost Human's line signed in, rang the owner's phone, the owner answered, Almost Human spoke a sentence in her own Kokoro voice (24 kHz WAV
  converted to 16 kHz mono) and the phone's voice was recorded to a file with real audio in it.
- "Not acceptable here" was fixed by setting media encryption to SRTP (not mandatory).
- Download tip: Linphone's server gives about 12 KB/s per connection; 24 parallel range requests with checksum checks fixed it.
- Still to test: phone locked, Linphone closed; then listening (speech to text) and answering through the brain.

## Build design (owner's rules, 9 Dec)
1. **Nothing existing may change.** Phone is new files plus a small, off-by-default hook. With the switch off Almost Human behaves exactly
   as today. Every old test must still pass, and `scripts/check-mic-lock.sh` must say ok. The locked mic code is never edited.
2. **Linphone stays outside Almost Human (licence).** The call engine is a separate program, `phone-helper/` (own folder, own AGPL
   licence file, built on its own). Almost Human never links to Linphone; it starts the helper only when the Phone switch is on and
   talks to it by lines of JSON over the helper's input and output. The helper is not inside Almost Human.app. If Linphone is ever
   replaced by a freely licensed engine (e.g. baresip, BSD), only the helper changes.
3. **Free engine later:** Almost Human's side only needs to place calls and answer while the Mac is on; Linphone's push only matters for
   the phone side, which stays the Linphone app. So a permissively licensed SIP engine can replace the helper's engine later.

**Helper protocol (one JSON object per line)**
- Almost Human to helper: `start` (user, domain; the password comes in the environment variable `ALMOSTHUMAN_PHONE_PASSWORD`, read from the
  Keychain by Almost Human), `call` (to), `answer`, `say` (wav path), `listen` (maxWaitMs, endSilenceMs), `hangup`, `quit`.
- Helper to Almost Human: `registered`, `state` (ringing, connected, ended + why), `incoming` (from), `spoke` (a `say` finished),
  `heard` (wav path, or none if nobody spoke), `error` (message).
- Listening: the helper watches the caller's level (`Call.playVolume`), records one utterance with `startRecording` /
  `stopRecording` and reports the file. Speech: `Call.player` plays Almost Human's WAV into the call.

**Almost Human side (new files only, `Sources/AlmostHumanMac/Phone/`)**
- `PhoneBridge`: starts and stops the helper, runs one call turn by turn: heard WAV, then Almost Human's own speech-to-text, then
  `AgentBrain.reply(to:image:onEvent:)` (the same brain as the type bar, memory included), then Kokoro WAV, then `say`.
- Replies are never spoken on the Mac. The phone turn does not use `TurnCoordinator`, so the Mac mic and speaker stay untouched.
- Questions that need a yes (sending, deleting, changing) are asked on the call and answered by voice, by a phone-only
  `Confirmer`; they never pop up on the Mac or wait for a click while the owner is away.
- Only the owner's own line may be called, and only it may call her. Limits: call length, no call while a Mac turn is running.
- Settings: a Phone switch (off by default), the two line names, password in the Keychain, status line.

**Steps (each tried by the owner)**
1. Helper alone: Almost Human's line calls, says a sentence, listens, writes what it heard to a file (owner on the real phone).
2. Bridge in Almost Human with a fake helper in tests; Almost Human listens and answers through the brain with the helper.
3. Settings switch, Keychain, onboarding page; "Almost Human calls you" tool and job/reminder calls; install and owner's try.
