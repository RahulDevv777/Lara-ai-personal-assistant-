# Lara

A voice assistant for your Mac. Tap **Right Shift**, say "Hi Lara", and ask. She listens, thinks, and does it: open apps,
play music, send messages (after you say yes), plan your day, read your screen, research, set focus timers, remember
what you tell her.

She lives as a small orb on your desktop and a menu-bar icon. Everything private stays on your Mac.

## What she can do
- **See and point:** reads your screen and circles what you ask about.
- **Use your apps:** Music, Messages, Calendar, Reminders, Mail, Safari and more.
- **Work in the background:** research, tidy a folder, draft a document, ask you before anything risky.
- **Look and voice:** three looks (Calm, Commander, Butler), each with its own voice.
- **Connections:** optional links to outside services you sign in to yourself.

## Safety
- She asks before sending, deleting or changing anything of yours.
- Your keys and sign-ins are kept in the Mac Keychain, never in this repo.
- No telemetry.

## Requirements
- macOS 14 or later.
- Swift 6 toolchain (Xcode 16 or later) to build from source.
- A microphone. macOS will ask for the permissions she needs (Microphone, Speech Recognition, Calendars, Reminders,
  Contacts, Automation) the first time each is used.

## Build and run
```bash
git clone https://github.com/RahulDevv777/Lara-ai-personal-assistant-.git
cd Lara-ai-personal-assistant-
swift test
scripts/build-app.sh release
open build/Lara.app
```
The app is not Apple-signed yet: the first time, right-click it and choose **Open**.

## Project layout
- `Sources/LaraCore` – the brain: orb animation, memory, safety rules, tools (no UI).
- `Sources/LaraMac` – Mac integrations: speech, calendar, contacts, messages.
- `Sources/Lara` – the app: orb, dashboard, menu bar.
- `Tests` – unit tests for all of the above.
- `website` – the project website (plain HTML, CSS and JS; run `python3 -m http.server` inside it).
- `docs` – product notes, design specs and the release checklist.

## Phone calls (optional)
Lara can ring your phone and talk, over a free internet phone line. It is off by default and needs a separate helper
program in `phone-helper/`, which contains Linphone and is licensed AGPL v3 (see `phone-helper/LICENSE`). Lara itself does
not include or link it; the rest of the project keeps its own licence. Install the helper with `scripts/install-phone.sh`.

## Contributing
Read `CLAUDE.md` and `docs/HANDOFF.md` first. Use made-up names and numbers in tests and docs, never real ones, and run
`scripts/check-public.py` before you push.
