# Lara bug log

Every bug found, what caused it, and the rule that stops it coming back.
Read this before changing anything. Add to it; never delete entries.

**Rules before every install**
1. Install only with `scripts/install.sh`: it runs every test three times (each fixed bug has a test) and refuses to install if one fails.
2. Every fix gets a test that fails on the old code first.
3. Mic behaviour (owner-approved 2026-12-02): one mic runs from Right Shift to Right Shift; while she thinks or speaks she ignores it (tests `micStaysOffWhileSheWorks`, `micPausedWhileSpeaking`, `noiseIsIgnoredAndSheKeepsListening`). Don't change this without the owner's OK.
4. Read the evidence first: Lara's activity log (`~/Library/Application Support/Lara/activity.sqlite`, failures carry `why`) and the macOS audio log (`/usr/bin/log`).

| # | Date | Bug (what the owner saw) | Root cause | Fix | Rule to keep |
|---|------|--------------------------|------------|-----|--------------|
| 1 | 2026-12-02 | Gemini keys rejected (401) | Keys starting "AQ." are a Google-side problem | Switched to NVIDIA | Probe a key before building on it |
| 2 | 2026-12-02 | sherpa-onnx wouldn't build | Duplicate module map in the package | FluidAudio (Kokoro) + Apple wake word | Build a dependency alone before adopting it |
| 3 | 2026-12-02 | Lara read a backup-codes file | Secret rules matched folders, not file names | PathRules block secret-looking names | Any new file tool goes through PathRules |
| 4 | 2026-12-02 | Lara kept talking after Stop | Speech queued from an old turn | turnID guard on speech | Every async callback checks it's still the current turn |
| 5 | 2026-12-02 | Voice choppy, sentences cut off | Tiny clips + short end-of-speech silence | Join clips up to 300 chars, endSilence 1.6 s | Don't shorten endSilence; test with long answers |
| 6 | 2026-12-02 | Stopped listening after 2–3 questions (first time) | Listener not restarted after a turn | Continuous listening loop | Test many turns in a row, not one |
| 7 | 2026-12-02 | Adaptive noise floor broke instant speech | Floor learned the owner's voice as noise | Reverted | Don't auto-tune the mic threshold |
| 8 | 2026-12-02 | Risky button checked by the model's words, not the real one | Risk judged before finding the control | Check risk on the matched control; Return/click-at ask first | Judge safety on what will really happen |
| 9 | 2026-12-02 | Password apps reachable as "front" | Name check only | Block by bundle id on the real app | Check the app actually found, every step |
| 10 | 2026-12-02 | A script emptied HandsTools.swift | Opened file for writing before reading it | Rewrote the file | Read first, then write; use Edit, not scripts |
| 11 | 2026-12-02 | **Stuck "thinking" forever after 2–3 questions** (Safari after Notes) | No time limit on a model answer, and each question sent bigger history (whole windows from `inspect`, 12k chars each) so the free model went silent (**guess, later disproved by measuring — see #12**) | 45 s silence limit, then try the backup model; old tool results cut to 600 chars in history | Every network wait has a deadline; history must not grow without bound |
| 12 | 2026-12-02 | **Still stuck after asking to play a song**; every task slow | (a) A yes/no question waited forever if Lara didn't catch the answer or the card wasn't seen; pressing Return in a YouTube search box always triggered a yes/no. (b) Lara searched by typing into boxes (many steps). Measured: the AI answers in 1–3 s per step, so the time was step count and waiting, not the AI | Unclear answer → asks once more → counts as **no**; Return after filling a *search* box doesn't ask; searches/plays open the search address directly; every question and answer is logged; `lara-cli run` reproduces asks with timings | Never wait on the owner without an end; measure before blaming the model (`lara-cli run`) |
| 13 | 2026-12-02 | Asked "Press return in Safari? It may send something" when playing a YouTube song | Return, click-at and Send asked everywhere; the search-box exception only worked when she used `fill` | **Owner's rule:** typing, searching, Return and Send never ask — **except in email** (Mail/Outlook apps, or a Gmail/Outlook web window). Delete, pay, buy, etc. still ask everywhere | Owner decides what asks; email is the only send that asks |

| 14 | 2026-12-02 | (review, before shipping) Shell commands could read keys or delete files without asking: globs (`~/.s*`), `bash -c`, `$(…)`, `xargs rm`, `cp` over files, `>>` into startup files | Deny-list over a full shell can't see what really runs | **Allow-list**: only known read-only commands run without asking (ls, df, grep, find, cat, ps, git status…); globs, `$`, redirects, `&`, anything else asks; secrets checked relative to the folder | Shell safety is an allow-list, never a deny-list |
| 15 | 2026-12-02 | (review) Shell/AppleScript could hang the turn: background jobs held the pipe, big output deadlocked osascript, timeout killed only the shell | Reading output after exit; blocking reads on Swift's shared threads; no process group | `Spawn`: own process group, output read as it comes on GCD threads, whole group killed on exit/timeout/stop | Never block a Swift async thread; kill the whole process group |
| 16 | 2026-12-02 | (review) An email with channel "email" would go out as an unasked iMessage; Messages script used `handle` (a Messages keyword); local pages reachable via `0x7f000001`, redirects, `.lan` | Lenient defaults; AppleScript name clash; string-prefix IP checks | Unknown channel sends nothing, any address/"email" = mail (asks); variable renamed (compiled to check); numeric IP + DNS + per-redirect checks | Unknown input fails closed; test AppleScript by compiling |

| 17 | 2026-12-02 | **Kept looping on the email job; "leave that, open Messages" ignored** | While a yes/no question was open, anything that wasn't yes/no was thrown away (counted as no); while working, the mic was off | Something else said during a question = no **and** becomes the next command. (The "listen while working" half was removed — it caused #20.) | Never throw away what the owner says; the newest command wins |
| 18 | 2026-12-02 | Asked "click a spot?" again and again after saying no | After a no, the model tried other ways, each asking again | After a no the turn ends: the model may only answer in words | One no ends the job |
| 19 | 2026-12-02 | Gmail: two new-message windows, fields not filled, clicking blind spots | Apple Mail has no account, so she clicked through Gmail by sight | `mail draft via gmail` opens one filled Gmail compose page; Mail errors now suggest it | Prefer an app's own link/API over clicking |

| 20 | 2026-12-02 | **Mic flicking on and off, phrases missed, Alibaba search cut off** (regression I caused in #17) | New "listen while working" turned the mic on/off between her sentences and every few seconds, and room noise was taken as a new command, cancelling the job | Feature removed. While she works she takes in nothing (the mic now stays running but is ignored — see #22); a new command is still taken during a yes/no question. Test `micStaysOffWhileSheWorks` | Mic behaviour changes need owner OK + a test; no new feature ships without the full test run (`scripts/install.sh`) |

| 21 | 2026-12-02 | **Mic still flicking on/off, phrases missed** (after #20) | While listening to silence she restarted the mic every 8 s (from the #6 fix); each restart left a deaf gap. Found in the macOS audio log (mic on/off at :44, :52, :00, :09, :17…) | Silence now just resets the counter on the same running mic; the mic starts once per listen. Tests `silenceDoesNotRestartTheMic`, `silenceKeepsListeningUntilRightShift` (hears speech after 2 s quiet) | Check the macOS audio log (`/usr/bin/log`, not zsh's `log`) before guessing; "keep listening" must never mean "restart the mic" |

| 22 | 2026-12-02 | Mic dot flicking with room noise; words missed | Every heard sound (even noise) switched the mic off to transcribe and on again | One mic per Right Shift session; while thinking/speaking sound is ignored, never switched off. Tests check the mic starts once and never stops on noise | "Listening continuously" = one steady mic |
| 23 | 2026-12-02 | Jobs looping without answering; long silent waits | No time limit per request; repeated failures retried; 45 s wait on a silent model | Stops after 3 failed steps or 90 s and says what's done; backup model after 20 s of real silence (any streamed progress counts — #28) | Every request ends with an answer |
| 24 | 2026-12-02 | Couldn't open "SHOPORA AI " (name ends in a space); harmless `ls … 2>/dev/null` asked; one-day calendar list failed; whole-home search refused | Trimmed spaces; redirect leftovers counted as commands; end date exclusive; old broad-search rule | Real names with spaces found (secrets still judged trimmed — M4); `/dev/null`/`2>&1` allowed; same-day ranges cover the day; home searchable | Owner: any folder except secrets |
| 25 | 2026-12-02 | (review) A mic that dies (headset switch, sleep) left her deaf, and a yes/no could hang forever | Nothing noticed that audio stopped | Watchdog restarts a mic that sends nothing for 1.5 s; questions end after 12 s | Every wait has an end — including the mic |
| 26 | 2026-12-02 | (review) WhatsApp/Slack could send to the wrong chat or report "sent" when it wasn't | Return pressed on a timer; Slack chat not checked | WhatsApp: Return only when the message is seen in that chat's box; "sent" only when the box empties. Slack: only if Slack is open, name must be in the search box (never a message box), and the opened chat's title must match | Check the screen before any send |
| 27 | 2026-12-02 | (review) Phone numbers could get the wrong country | Guessed from a small table; unknown regions left as bare digits | Unknown country → nothing sent, asks for the full number; trunk-0 and short codes handled | Never guess a recipient |
| 28 | 2026-12-02 | (review) Echo: her own last words could become a command/answer; Right Shift off could be undone by a failure message; stop messages spoke model instructions | No gap after speaking; no session check; raw tool text | First 0.4 s after she speaks ignored; off means off (no questions, no listening); plain stop messages listing what's done | Off means off |

## Open (not fixed yet)

- `look` (screenshots) fails every time in the installed app: Screen Recording permission resets after each rebuild because the app is signed ad-hoc. Fix: stable signing identity.
- Notes: "click New Note" by words sometimes misses; she then retries with slightly different words.
- Kokoro voice still sounds flat.
- Messages: a contact with several phones uses the first one; Mail "recent" order not checked live; marking a reminder done doesn't ask.
- With one mic open all session, Bluetooth headsets may switch to call mode (voice sounds like a phone call). Use the Mac speakers, or say if this bothers you.
- Slack and WhatsApp sending need a live check by the owner (Accessibility must read those apps).
- Interrupting her by voice while she works isn't possible yet (needs echo cancellation, planned with barge-in); tap Right Shift to stop her.
- Saying "stop" while she talks doesn't work (mic is off while speaking); use Right Shift.
