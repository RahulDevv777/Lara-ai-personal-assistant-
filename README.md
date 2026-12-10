<div align="center">

# Lara

**A voice assistant that lives on your Mac.**
Tap **Right Shift**, say what you need, and Lara does it, then tells you out loud.

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-111?logo=apple&logoColor=white)
![Swift 6](https://img.shields.io/badge/Swift-6-F05138?logo=swift&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-blue)
![No telemetry](https://img.shields.io/badge/telemetry-none-2ea44f)

[Download](../../releases/latest) · [Website](website/index.html) · [Demo video](docs/media/lara-demo.mp4) · [Build from source](#build-from-source) · [Report a bug](../../issues)

</div>

<p align="center">
  <img src="docs/media/hero.png" alt="Lara, the orb that lives on your Mac" width="860">
</p>

<p align="center"><a href="docs/media/lara-demo.mp4"><b>▶ Watch the 24-second demo</b></a></p>

---

## What she does

| | |
|---|---|
| **Talk, don't type** | Tap Right Shift or say "Hi Lara". Cut in any time while she speaks. |
| **Use your apps** | Music, Messages, Calendar, Reminders, Mail, Safari and more. |
| **See and point** | Reads your screen and circles what you ask about. |
| **Work in the background** | Research, tidy a folder, draft a document. She asks before anything risky. |
| **Keep an eye on things** | "Keep an eye on my mail from Priya and call me", or a web page, or a signed-in site. She checks for days, calls you when it happens, and takes it forward. |
| **Call you** | Optional: she rings your phone to tell you a result and talk it through. |
| **Any brain** | Use Google AI Studio, NVIDIA, or any OpenAI-style service with your own key. |
| **Three looks** | Calm, Commander and Butler, each with its own voice. |

<p align="center">
  <img src="docs/media/abilities.png" alt="What Lara does: see and point, messages, calendar, focus mode" width="760">
</p>

## Three looks

<p align="center">
  <img src="docs/media/looks.png" alt="Lara, Commander and Butler looks" width="760">
</p>

## Private and safe by design

- Her voice and your speech recognition run **on your Mac**.
- She **asks before** sending, deleting or changing anything of yours.
- Your keys live in the **Mac Keychain**, never in files or in this repo.
- **No telemetry.** No accounts. Nothing phones home.

## Install

1. Download `Lara.zip` from the [latest release](../../releases/latest) and unzip it.
2. Drag **Lara** into Applications.
3. The first time, right-click it and choose **Open** (it is not Apple-signed yet).
4. Allow the permissions macOS asks for: Microphone, Speech Recognition, and the apps you want her to use.
5. Open **Settings > Brains** and paste a key from Google AI Studio, NVIDIA, or another provider.

**Requirements:** macOS 14 or later, Apple Silicon recommended, a microphone.

## Build from source

```bash
git clone https://github.com/RahulDevv777/Lara-ai-personal-assistant-.git
cd Lara-ai-personal-assistant-
swift test
scripts/build-app.sh release
open build/Lara.app
```

Needs the Swift 6 toolchain (Xcode 16 or later).

## Project layout

| Folder | What is in it |
|---|---|
| `Sources/LaraCore` | The brain: memory, safety rules, tools, model clients (no UI) |
| `Sources/LaraMac` | Mac integrations: speech, calendar, contacts, messages, phone line |
| `Sources/Lara` | The app: orb, dashboard, menu bar |
| `phone-helper` | Optional phone engine, a separate program (AGPL v3) |
| `Tests` | Unit tests for all of the above |
| `website` | The project site (plain HTML, CSS and JS) |
| `docs` | Product notes, design specs, release checklist |

## Phone calls (optional)

Lara can ring your phone over a free internet phone line. It is off by default and needs the separate helper in
`phone-helper/`, which contains Linphone and is licensed AGPL v3. Lara itself does not include or link it. Install it
with `scripts/install-phone.sh`.

## Contributing

Read `CLAUDE.md` and `docs/HANDOFF.md` first. Use made-up names and numbers in tests and docs, never real ones, and run
`scripts/check-public.py` before you push.

## Licence

Lara is released under the [MIT licence](LICENSE). The libraries and models it uses keep their own licences; see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
