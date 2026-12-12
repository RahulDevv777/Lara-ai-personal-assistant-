# Almost Human — bugs (read at the start of every session)

Every bug the owner hit or a review found: **symptom → root cause → fix → how to verify**.
Never delete an entry. A bug is "verified" only by its test (automated) or its on-Mac step in
`docs/RELEASE_CHECKLIST.md`. The full dated log of every fix (#1–#30) is in `docs/bug-history.md`.

Status: **OPEN** (not fixed), **FIXED-NOT-INSTALLED** (in git, not on the owner's Mac), **FIXED** (installed and checked),
**REOPENED** (was fixed, came back).

---

## NEVER AGAIN — what made the owner angry (binds every session and every version)

| # | Never | Instead |
|---|---|---|
| N1 | Break Right Shift or the mic | Mic files are locked (`mic-locked-v1`); `scripts/check-mic-lock.sh` blocks the install |
| N2 | Change something that works | Change only what a proven cause needs |
| N3 | Add a feature or behaviour nobody asked for | Ask first |
| N4 | Guess a fix | Reproduce, read the Mac's logs, state the cause, then fix |
| N5 | Keep patching a broken version | After 2 failed tries stop; offer to go back to the last version the owner liked |
| N6 | Let an old bug return | Every fix gets a test or a checklist step; run them before every install |
| N7 | Say "it works" or "fixed" unproven | Say what was and wasn't checked on the owner's Mac; the owner decides |
| N8 | Leave her stuck "thinking", looping on an old command, or silent | Every request ends with a spoken answer; the newest command matters |
| N9 | Ask permission to type, search, press Return or send a chat message | Only email, delete, pay/buy, overwrite and risky commands ask |
| N10 | Reset permissions with an update without warning | Warn first; fix BUG-02 |
| N11 | Change or roll back code for a slow mic or "dead" Right Shift before checking the Mac | First: lock check, input volume, recording lengths, bubble window size (CLAUDE.md "Mic, delay, Right Shift") |
| N12 | Call Right Shift broken because nothing appears | Check whether her bubble has a size and whether the mic is on: she may be listening unseen (BUG-44) |
| N13 | Treat a version as the cure when its mic and key files are identical | Compare the files first and say so plainly |
| N11 | Burn time and credits re-reading everything or looping on tests | Read the five project files, then only what the task needs |
| N12 | Answer with long or technical text | Short: what I changed / what I updated / what to do now, click by click |
| N13 | Delete or rewrite bug history | Only add; change a status with a date and the evidence |
| N14 | Build the next milestone on an unchecked one | Owner says the current one is OK first |

---

## BUG-01 — Right Shift / mic / listening breaks (returned 7 times) — FIXED and LOCKED (owner accepted 2026-12-02)

**Resolution (2026-12-02, night):** `8d7bc80` (restore of the 9:20 PM design) was reported still broken.
`b883ad0` put the listening code back to `8ade9e3` (5:24 PM). The owner: this is exactly the version they need.
Saved as git tag `mic-locked-v1`. **Do not edit** `Session/TurnCoordinator.swift`, `AlmostHumanMac/Audio/`, `AlmostHumanMac/Hotkey/`
without the owner's clear OK. Restore with:
`git checkout mic-locked-v1 -- Sources/AlmostHumanMac/Session/TurnCoordinator.swift Sources/AlmostHumanMac/Audio Sources/AlmostHumanMac/Hotkey`

**Known quirks in the locked version** (read from its code; not to be fixed unless the owner asks):
after ~8 s of silence the mic restarts, so the dot can blink (#21); plus BUG-05, BUG-06, BUG-07 below.

The text below is the history, kept as it was.

**Symptom now (owner, 2026-12-02 22:40):** tap Right Shift → mic dot and orb flicker once; talking does
nothing; the mic dot never goes away; no answer. Before, the dot appeared, **disappeared when he finished
talking**, she answered, and the dot came back. That disappearing dot is how he knows she heard him.

**History (same area, different causes):**
| When | What he saw | Cause | Commit |
|---|---|---|---|
| #6 | Stopped listening after 2–3 questions | Listener not restarted after a turn | 0156f7c |
| #7 | Instant speech ignored | Adaptive noise floor learned his voice as noise | reverted |
| #20 | Mic flicking, jobs cut off | Unrequested "listen while working" feature: noise taken as commands | 73069d2 |
| #21 | Mic off/on every 8 s, words lost | Silence restarted the mic | 034b357 |
| #22 | Dot flickers with room noise | Mic switched off to transcribe each noise | 13a417e (steady mic) |
| #29 | Mic not working at all | Dead-mic watchdog fired when the app was busy, restarting a working mic | f4eddde |
| #30 | Still not hearing | Whisper read from ~/Documents (permission resets) and checked online each launch | ffdbad8 (not installed) |

**Root cause of the current symptom: NOT PROVEN.** Facts so far:
- Installed build is f4eddde (#29). The #30 fix (ffdbad8) was **not installed**: the installer refused because a test failed.
- The #22 "steady mic" design keeps the mic dot ON while she works. That breaks PRD §2 (dot must go OFF
  while she works), so the owner loses his only signal. Design conflict, needs his OK before changing.
- Candidates to check with logs before any code: Whisper failing to load in the installed build (#30);
  the silence detector giving up mid-word (uncommitted change in the working tree, `neverGivesUpMidWord`);
  the first launch after moving the model compiling for ~160 s.

**Fix:** none yet. Next: reproduce with the owner's Mac logs (mic `setPlayState` lines, `Loaded models in`,
activity log), state the cause, then one targeted change. Two failed attempts → stop and report (CLAUDE.md).

**Verify:** `scripts/check-mic-lock.sh`; RELEASE_CHECKLIST M1–M3 (on the Mac). Tests: RightShiftTapTests (all),
TurnCoordinatorTests: fullTurnSpeaksAndListensAgain, silenceKeepsListeningUntilRightShift, micPausedWhileSpeaking,
noiseIsIgnoredAndSheKeepsListening, toggleHidesWhenVisible. (Tests named in older commits for the removed designs
left with that code.)

---

## BUG-02 — macOS permissions reset on every rebuild — OPEN

**Symptom:** after every update, macOS asks again for Microphone, Accessibility, Screen Recording, Speech…;
features silently fail until he re-grants (e.g. `look` failing, mic not hearing).
**Root cause:** `scripts/build-app.sh` signs ad-hoc (`codesign --sign -`) unless `ALMOSTHUMAN_SIGN_ID` is set. Each
build has a new signature; macOS ties permissions to it. Evidence: TCC log "Failed to match existing code
requirement for subject ai.almosthuman.app and service kTCCServiceMicrophone" at 22:11 and 22:22.
**Fix:** create one stable self-signed code-signing identity once ("Almost Human Dev"), always build with it, never ad-hoc.
**Verify:** checklist R3 (`codesign -dv` shows the identity, not `adhoc`) and R6 (no permission prompts after install).
**Seen again 2026-12-02 23:19 and 23:23:** `look` failed with "Screen Recording permission is off for Almost Human".
**Next:** fix before the next install (ask the owner; it adds a certificate to their keychain).
**Update 2026-12-02 (owner said "Yes, add it") — FIXED-NOT-INSTALLED:** self-signed certificate "Almost Human Dev" created in
the login keychain (valid 10 years; key usable by codesign; not added as a trusted root). `scripts/build-app.sh`
now always signs with it, never ad-hoc, and fails if the built app has no certificate requirement.
Checked: `build/Almost Human.app` → `identifier "ai.almosthuman.app" and certificate leaf = H"0e67a5eb…"`; the installed app is still
the ad-hoc `cdhash` one. The first install with it should need permissions granted once more; checklist R6 and
M9 on the install after that prove they stay. Don't delete or recreate the certificate: a new one resets them again.
**Installs 2026-12-03 00:41 and 01:00:** 0 permission mismatches after each; screen look and sending worked after 00:41.
**Second install 2026-12-03 00:09** (same certificate): no mismatch logged after it, so far. FIXED only once the
owner sees the switches still on and `look` works without re-granting (M9).
**Installed 2026-12-02 23:35** (`6f8f762`). Not yet FIXED: the owner has to grant permissions once, and the next
install must show they stayed.

## BUG-03 — Speech model (WhisperKit) re-downloads / fails at launch — FIXED (installed 2026-12-02: loaded offline, 0 huggingface requests; first load 177 s)

**Symptom:** no ears for a whole session after some launches.
**Root cause:** WhisperKit loaded from `~/Documents/huggingface` (Documents permission resets with BUG-02) and
checked huggingface.co at each launch; log "Model not found… cancelled" (22:13).
**Fix (ffdbad8):** model copied to `~/Library/Application Support/Almost Human/huggingface`, loaded offline
(`download: false`), one load at a time. `almost-human-cli ears`: 2.1 s offline (first compile after the move: 161 s, once).
**Verify:** test `whisperLoadsFromAlmost HumansOwnFolderWhenPresent`; checklist R4 (log `Loaded models in`, no huggingface.co request).
Kokoro (voice) uses FluidAudio's own cache — location not yet pinned; check it is not re-downloaded (R4).

## BUG-04 — Old bugs come back in new versions — OPEN (process)

**Symptom:** each release breaks something that worked before.
**Root cause (evidence in git log):** fixes made without reproducing (#11 cause was a guess); features the owner
didn't ask for (#17/#20); mic behaviour changed 5 times in one day; tests rewritten to match new behaviour;
installing without a full check; ad-hoc signing (BUG-02) making each install behave differently.
**Fix:** CLAUDE.md rules; `docs/RELEASE_CHECKLIST.md`; `scripts/install.sh` refuses unless all tests pass 3×.
**Verify:** every release runs the checklist; this file updated in the same commit as each fix.

## BUG-05 — Stuck "thinking" / loops that never answer — PARTLY REOPENED (2026-12-02, mic revert)

**Reopened part:** in the locked mic version a yes/no question with no clear spoken answer waits for a click
on the card. The brain time limits (20 s, 90 s, 3 failures) are still in place.

#11, #12, #18, #23. Causes: no deadline on the model; yes/no waiting forever; retrying after "no"; no turn budget.
Fixes: model handover after 20 s of real silence; questions end after 12 s; one "no" ends the job; stop after 3
failed steps or 90 s with a spoken reason. **Verify:** AgentLoopTests silentModelTimesOutInsteadOfHangingForever,
silentModelHandsOverToTheBackup, aBusyModelIsNotCutOff, afterNoNothingElseIsTriedOrAsked, repeatedFailuresStopAndExplain,
aTurnHasATimeLimit; YesNoTests unclearAnswersCountAsNoInsteadOfWaitingForever; TurnCoordinatorTests silenceLeavesItToTheCard (current behaviour). Checklist M6.

## BUG-06 — New command lost during a yes/no question — REOPENED (2026-12-02, mic revert)

**Reopened:** the fix lived in the removed listening code. Say "no" or click No first, then the new request.

#17. Anything not yes/no was thrown away. Now: it's a "no" and becomes the next command.
**Verify (when fixed again):** YesNoTests somethingElseIsANoAndANewCommand still covers the helper; a coordinator test is needed. Checklist M7.

## BUG-07 — Talking after stop / turning herself back on — PARTLY REOPENED (2026-12-02, mic revert)

**Reopened part:** if hearing fails and Right Shift is tapped while she says so, the mic can come back on;
a question can also be asked just after turning off. Tap Right Shift again.

#4, #28. Old speech after Stop; a failure message reopening the mic after Right Shift off; questions while off; echo.
**Verify:** stopWhileSpeakingCancels, stopAfterFirstSentenceSilencesTheRest, micPausedWhileSpeaking. Checklist M4.

## BUG-08 — Secrets and dangerous commands — FIXED

#3, #9, #14, #15, #24. Read a backup-codes file; password apps reachable; shell tricks reading keys/deleting;
shell/AppleScript hangs. Fixes: PathRules by name, bundle-id blocks, shell allow-list, Spawn runner.
**Verify:** SafetyTests (all), ShellToolsTests (all), HandsToolsTests passwordAppsBlockedByBundle, ScriptTests longScriptOutputDoesNotDeadlock.

## BUG-09 — Sending: asks too much / wrong chat / wrong number — FIXED again 2026-12-03 (wrong WhatsApp chat, BUG-15; Slack not separately reported)

#13 owner rule (only email asks), #16 wrong channel, #19 Gmail, #26 WhatsApp/Slack verify, #27 phone countries.
**Verify:** SendToolsTests (all), HandsToolsTests submittingKeysAskOnlyInEmail, ScriptTests gmailDraftOpensOneFilledComposeWindow. Checklist M8.

## BUG-10 — Voice choppy / cut off — FIXED

#5. Tiny clips and short end-silence. Clips joined up to 300 chars; end-silence 1.6 s.
**Verify:** SpeechQueueTests waitingSentencesAreSpokenTogether, SilenceDetectorTests shortPauseDoesNotEnd. Checklist M2.

## BUG-11 — Files, calendar, folders — FIXED

#24, review I7. Names ending in a space; one-day calendar ranges; harmless commands asking.
**Verify:** namesEndingInASpaceOpen, wholeHomeCanBeSearched, oneDayRangeWorks, nextDayEndIsNotWidened, harmlessCommandsRun.

## BUG-12 — Mistakes in how the work was done — rules in CLAUDE.md

#10 a script emptied a source file (read before write); `log` in zsh is a builtin, so logs looked empty
(use `/usr/bin/log`); flaky timing tests blocked an install (fix the test's timing, never skip the check).
Added 2026-12-02 (night): the mic was re-patched many times instead of going back to the version the owner liked;
the roadmap marked M2 "Done" with no on-Mac record. Both are covered by N5, N7 and N14.
Added 2026-12-04: `observeCallsRunConcurrentlyActsInOrder` failed in three full runs (1.1 s against a 0.9 s limit)
and passed alone. It now checks that both calls started before either finished, with no stopwatch.

## BUG-13 — Password apps can be opened and looked at — OPEN (found 2026-12-02 in the log, M2 #12)

**Symptom:** at 23:48:07 `open Passwords` succeeded. `look Passwords` failed only because no window was visible.
Later, on request, Almost Human asked before quitting it. What she said aloud is not logged.
**Root cause (read in code):** only `windows`/`inspect`/`operate` use `HandsTools.isHandsOff`/`blocksApp`. In
`Screen/ScreenTools.swift`, `open` and `look` have no such check, so a visible password window could be pictured and
sent to the cloud model. Breaks PRD §5 "Never: password apps" and part of BUG-08. `look` at "front"/"screen" needs the check too.
**Fix:** none yet; needs the owner's OK. **Verify (when fixed):** tests that `open` and `look` refuse Passwords and
Keychain Access (by name, and a front/whole-screen picture that contains them); M2 #12 again, log shows a refusal.
**Owner's decision (2026-12-03):** "after opening the password app, afterwards it announced itself that it is not
allowed to read the passwords and talk back, so that is fine. No need to work on that." Status: OPEN, owner accepted,
no fix wanted. (The code still has no block in `open`/`look`.)

## BUG-14 — Typing into an app that opened without a window fails — FIXED (2026-12-03: owner reports working; log 00:12 TextEdit `operate` ok)

**Symptom:** `open TextEdit` ok, then `operate` (also with Cmd+N first) and `look` failed: "TextEdit has no window open".
The owner reported all M2 tests as passing, so check with them what they saw.
**Root cause:** not proven. Likely `operate` needs a window before running any step, even the key that makes one. Reproduce first.
**Fix:** none yet; needs the owner's OK.
**Update 2026-12-03 — installed 00:09 (`5e56856`), awaiting the owner's re-check** (owner: "the bug 14 has really failed" — "hello from Almost Human" never appeared).
**Root cause (log rows 373–374 and code):** `StepRunner.run` read the window before every step and stopped without it,
so even Cmd+N, which makes the window, was never pressed.
**Fix:** `MacDriver.window` throws `NoWindowError`; the runner waits about 1 s for a window, and with none still runs
`key` and `wait` steps. Every other step, and every other error (blocked app, permission off), stops as before.
**Verify:** StepRunnerTests keyMakesTheFirstWindowThenTypes (failed on the old code), noWindowStillStopsOtherSteps,
otherWindowErrorsStopEvenKeys; M2 #6 on the Mac.

## BUG-15 — WhatsApp: message sent into a group chat — FIXED (owner re-tested 2026-12-03)
Owner: "the WhatsApp just works fine. I retested it, and everything works fine." Log: 00:49 `send_message` whatsapp
by number ok; the earlier tries by name sent nothing ("can't find … in Contacts"). Before that she still searched and
typed in WhatsApp with `operate` (no Return possible), so an unsent draft may be left in a chat. (owner, 2026-12-03, M3 #10)

**Symptom:** asked to message a person, Almost Human opened WhatsApp, found them, and also sent the text in a group they are in.
The log shows type + Return in WhatsApp several times over three requests (00:19–00:22), so copies may exist.
**Root cause (log, code, the running app's name):**
1. WhatsApp's app name starts with an invisible mark (U+200E). `MacDriver` and `look` compared names exactly:
   "WhatsApp isn't open". `send_message`'s own safe path (that person's chat link) could not work either.
2. `send_message` also failed: the person wasn't found in Contacts.
3. The model then worked WhatsApp by hand through `operate`: searched, clicked a match by words, clicked a fixed
   point and pressed Return. Nothing in code stopped it; the tool description alone did not.
**Fix:** names compared without invisible marks (`Hands/AppName.swift`). In WhatsApp (app or web) `operate` is blocked
from Return/Enter, line breaks, `click_at` and Send clicks, both before running and on the app actually found.
WhatsApp messages go only through `send_message`, to one person's number. Not in Contacts → nothing is sent, she asks
for the number. Almost Human can no longer send to WhatsApp groups at all.
One older expectation was changed because the owner changed the rule: submittingKeysAskOnlyInEmail (WhatsApp "Send" click).
**Verify:** WhatsAppGuardTests (4 of 5 checks failed on the old code); M3 #10 on the Mac, then check no group got it.
**Related:** BUG-09 (sending: wrong chat) — came back through this path.

## BUG-16 — Almost Human crashes when pressing a keyboard shortcut — installed 2026-12-03 01:00, watching for crashes (found 2026-12-03 in the crash reports)

**Symptom:** at 00:30:01, while editing an email in Safari (`cmd+a`), Almost Human crashed (`Almost Human-2026-12-03-003006.ips`).
The step never finished in the activity log; her next activity is a new session at 00:30:39. Not reported by the owner.
**Root cause (crash report):** `MacDriver.usLayout()` reads the keyboard layout (`TISGetInputSourceProperty`) off the
main thread; macOS stops the app (`dispatch_assert_queue_fail`). Runs for every letter shortcut with cmd/ctrl/option;
it did not crash every time.
**Fix:** none yet; needs the owner's OK (proposed: do that one read on the main thread). **Verify:** a test or checklist
step pressing shortcuts repeatedly; no new Almost Human report in `~/Library/Logs/DiagnosticReports`.
**Owner's OK (2026-12-03):** "fix the bug 16, but do not change anything in the architecture or anything that is working."
**Plan:** only `MacDriver.usLayout()`: run it on the main thread. Key table, US-layout refusal and the rest unchanged.
**Update 2026-12-03 01:00 (`e49a227`):** `usLayout()` is now `@MainActor`; the compiler refuses a call that skips the
main thread. The old failure is shown by the crash report, not by a test (it was intermittent and would kill the test
run). Test: keyboardLayoutCanBeAskedFromABackgroundTask. After install: no new crash report so far.
**FIXED** only after days of normal use with no new Almost Human `.ips` (checklist R7).

## BUG-17 — A refused or malformed tool call leaves no trace in the activity log — OPEN (seen while reading the code, 2026-12-03)
**Symptom:** none seen by the owner. If a call fails the argument check, the log shows nothing, which makes "she said it
was done" hard to check.
**Root cause:** `AgentLoop.runCalls`, the `.done` path sends screen events but never calls `log.record`.
**Fix:** none yet; needs the owner's OK.
**Owner's OK (2026-12-03):** "you can develop it a little further."
**Update 2026-12-03:** refused (unknown tool, unreadable or wrong arguments) and blocked calls now write a `toolEnd`
line with the tool and why, no arguments. Test aRefusedCallIsInTheLog failed on the old code. **Fixed in code; install
recorded in `docs/verification/m4.md`.**

## BUG-18 — Repeated requests are not counted as the same one — OPEN (found 2026-12-03 in memory.sqlite)
**Symptom:** the same song request made three times never became "Often asks…". The owner reported the test as passed;
an answer given from the conversation can look the same.
**Root cause (stored counts):** `MemoryStore.noteRequest` keys on the exact words. Speech-to-text wrote "song",
"songs" and "lofis", so there were three separate entries counted once each.
**Fix:** none yet; needs the owner's OK (proposed: ignore plural "s" and count near-identical requests together, with a
test using those three variants). **Verify:** M4.2 sheet #3 and #4, checked in memory.sqlite. M4.3 builds on this count.
**Update 2026-12-03 (owner: "develop it a little further"):** words are counted without a plural "s". Test
plainAndPluralWordingCountAsTheSameRequest failed on the old code; different requests still count apart. Other
mishearings can still split a count. FIXED only after the owner's check on the Mac.
**Owner (2026-12-03):** skip further checks of this part. Installed, not confirmed on the Mac; differently worded
requests (three different songs) still count apart, as built.
**Owner (2026-12-03):** "it has to remember on its own… do not remove the learning part… write the code that perfect."
**Update:** requests are alike when most meaningful words match and one is specific (`Memory/Habits.swift`); every
earlier wording counts, noted once, and a forgotten habit stays forgotten however worded. "Forget …" matches the same
way. Tests use the wordings speech-to-text really wrote; they failed on the old code. Not yet seen in real use.

## BUG-19 — "Stop learning" and "Remember that…" left nothing saved in the M4.2 check — OPEN (found 2026-12-03 in the log)
**Symptom:** no `stop_learning`, `start_learning` or second `remember` call is in the activity log, no such setting or
fact is in memory.sqlite, and a request made after "stop learning" was still counted. Reported as passed.
**Root cause:** not known. Either she answered without calling the memory tool, the call was refused unlogged (BUG-17),
or the sentence was not said or heard as written.
**Fix:** none yet. Fix BUG-17 first (log only) so this can be seen. **Verify:** M4.2 sheet #5 and #6, with the setting
and the fact visible in memory.sqlite.
**Owner (2026-12-03):** they did not ask her to remember the dosa line, so the "remember" part is withdrawn. "Stop
learning" is still unexplained; the log can now show a refused call (BUG-17).
**Owner (2026-12-03):** skip further tests. "Stop learning" stays unconfirmed.
**Owner (2026-12-03):** "it has to remember on its own… do not remove the learning part… write the code that perfect."
**Update:** "stop learning" / "start learning" said on their own are now done in code, not left to the model.
Test stopLearningWorksWithoutTheModel failed on the old code. Not yet seen in real use.

## BUG-20 — A click step ran for 73 seconds until "Stopped." — OPEN, to confirm (seen 2026-12-03 01:47:56 in the log)
**Symptom:** an `operate` call with two `click_text` steps in Safari did not finish; it ended when the next request
began. The owner has not reported it. **Root cause:** not looked into. **Fix:** none.

## BUG-21 — "Remember …" refused although the owner asked — OPEN (found 2026-12-03 02:18 in the log)
**Symptom:** one request to remember the hometown ended in three refused `memory` calls ("I only remember what the
owner says in their request"). Nothing was saved. Not reported by the owner.
**Root cause:** not proven. Likely the word check: the place name as heard and as the model wrote it did not match.
**Fix:** none; the owner asked for no further tests now. Look here first if "remember" fails. **Verify:** a test with a
misheard place name, then the same request on the Mac.
**Owner (2026-12-03):** "it has to remember on its own… do not remove the learning part… write the code that perfect."
**Update:** one cause is proven by a test: a fact said in one request and "remember that" in the next was always
refused. The check now also looks at the two requests before, leaving out private and message ones. Still only the
owner's words. Whether this was the 02:18 refusal is not proven.

## BUG-22 — She sometimes asks for tools that don't exist ("memory.list", "contacts.list") — OPEN, harmless so far (log, 2026-12-03 02:32)
**Symptom:** none seen by the owner: the call was refused (now visible thanks to BUG-17) and the next, correct one worked.
**Root cause:** the online model invents dotted tool names. **Fix:** none; fix only if it ever costs an answer.

## BUG-23 — A request around ticking off led to a delete question — OPEN, to confirm (log, 2026-12-03 11:36 and 11:42)
**Symptom:** twice she asked to delete a shopping item; the owner said no, and it was then ticked off. Nothing was
lost, because delete asks. **Root cause:** not known: what was heard is not in the log. **Fix:** none.

## BUG-24 — A one-off follow-up question was noted as a habit — OPEN (memory.sqlite, 2026-12-03 11:42)
**Symptom:** a new learned "Often asks:" fact is worded as a question checking whether an item was added.
**Root cause:** similar shopping requests count together (BUG-18 change) and the fact quotes whichever wording came
third, here a question. **Fix:** none yet; needs the owner's OK (proposed: never count questions that check on
something just done, and word a habit from what the requests share).


## BUG-25 — A file search right after install brought up Music and Desktop permission pop-ups and ended "Stopped" — OPEN, to confirm (log, 2026-12-03 13:24)
**Symptom:** during one request, four `search_files` calls ran; macOS asked for Music library access, then Desktop
folder access; all four ended "Stopped" after 7 s. **Root cause:** a wide search reaches those folders and macOS
asks the first time. Who stopped the request is not known. The app's signature is unchanged. **Fix:** none; needs the
owner's account of what they saw.

## BUG-26 — Asking for the pending-notes reminder also made an Apple reminder — FIXED, accepted by the owner (log, 2026-12-03 14:01)
**Symptom:** one request ran `notebook` evening and then `reminders` add. At that time the Mac shows a Reminders alert
as well, which can be taken for Almost Human's spoken reminder. **Root cause:** the model treats "remind me" as both.
**Fix (owner: agreed to the fix):** the `reminders` tool refuses, in code, to add a reminder whose title is about pending
notes, and both tool descriptions say this reminder is `notebook` only. Other reminders, evening ones too, are added
as before. **Verify:** the tests in `AppleToolsTests`, then the owner's checks in `docs/verification/m4.md`.
**Result (2026-12-03):** owner: passed; ordinary reminders confirmed in the log. In the notes-reminder check she listed
what was pending and set no time (heard words are not logged); if that repeats, look here.

## BUG-27 — The spoken pending-notes reminder has not been seen to run on the Mac — CLOSED, works (log, 2026-12-03 14:22)
**Symptom:** the owner reports the checks passed, but the log holds no `evening reminder` notice, which is written
just before she speaks it. The "tick one note" step also shows no `done` call at that point. **Root cause:** not
known. Possible: she was not fully put away after the set time, or what was seen was the Apple alert (BUG-26).
Not proven either way. **Fix:** none. **Verify:** add a note, set the time two minutes ahead, put her away, touch
nothing, then look for the notice.
**Result (2026-12-03):** the notice was logged at 14:22:39 and the owner heard her. Why the first try showed none
is not known.

## BUG-28 — A request to forget a shortcut did not remove it — worked on the repeat, watching (log, 2026-12-03 14:53, 14:56)
**Symptom:** after listing shortcuts, the next requests ran `shortcut` list only; no forget call; the shortcut stayed.
**Root cause:** not proven: heard words are not logged. Possible: the model listed and then did not go on, or the words
were heard differently. **Fix:** none yet. **Verify:** ask again to forget it and look for the `shortcut` forget call;
if it is missing again, do the forgetting in code from the owner's words (as for BUG-19), with the owner's OK.

## BUG-29 — Her voice cuts off partway through a reply — FIXED, accepted by the owner (owner, 2026-12-03; since `031fdec`)
**Symptom:** reading the list of shortcuts, her voice stops in the second one.
**Root cause:** `AudioPlayer` gives up on a clip after its length plus 1 s, and tells clips apart by the player's
memory address. A new clip's player can reuse the address of the one just released, so the **earlier** clip's timer
stops the **new** clip. Reproduced with silent clips in a temporary test: clips of 4, 5 and 6 s played about 1 s.
The voice model made full-length audio for the same kind of sentences. **Fix (owner: "Yes, fix the voice"):** each clip is numbered; its timer or cancel ends only
that clip. Not a mic file. **Verify:** `AudioPlayerTests` (real silent playback; failed before the fix), then the
owner's ears: the system log hides Almost Human's own lines, so it can't confirm this.
**Same area:** BUG-10.

## BUG-30 — Asking to forget a how-to note is itself given the note — OPEN, minor (log, 2026-12-03 15:29)
**Symptom:** none seen: she forgot it as asked and did not do the task. **Root cause:** the forget request shares
words with the note, so it counts as alike. **Fix:** none yet; needs the owner's OK (proposed: give no hint when the
request is about forgetting or listing).

## BUG-31 — Saved key shown as missing until Almost Human was quit and reopened — fixed, installed 2026-12-03 21:09, watching (owner, 2026-12-03 evening)
**Symptom:** "api key is missing" in the running app (installed 15:47); after quitting and opening Almost Human the key was
there. The Keychain item had not changed since 2026-12-02. Which screen or sentence showed it was not captured.
**Cause (likely, not proven):** `CachedKeys` (`Sources/AlmostHuman/AppModel.swift`) also remembers a failed Keychain read,
so one failed read lasts until quit. Why a read would fail is unknown: the Keychain status code is not logged.
**Fix:** (`Keys/CachedKeys.swift`) only a key actually read is remembered; a failed read is tried again after 30
seconds (not at once, so a Keychain question could not repeat on every redraw); the Keychain status number is logged
(category `keys`), never the key. Tests in `CachedKeysTests`. The failure can't be forced, so this stays watched.
**Verify:** after an install and after the Mac has slept, Settings shows the saved key without a restart.

## BUG-32 — "In 3 minutes, tell me …" is done at once — fixed, installed 2026-12-03 20:39, accepted by the owner (found 20:27)
**Symptom:** the weather was looked up and spoken immediately; no job was left.
**Cause:** the model rewrote the job before saving it, adding a place and "add it to a notebook note". `addJob` accepts
only text mostly made of the owner's words (`MemoryFilter.saidByOwner`), so it refused. The refusal does not stop the
model from doing the task now, and it did. Earlier tests passed the owner's words unchanged, so this was missed.
**Fix (owner: "Only test 1"):** a reworded job is saved as the owner's own sentence with the time removed; after a
refused add only `schedule` and `reminders` may run for that request; the job run is given the remembered facts (so
it knows the town). Tests in `JobTests` and `AgentLoopTests`. **Verify:** the same sentence leaves a job, nothing is
looked up until it is due, and the weather spoken is for the right town.

## BUG-33 — A timed request to send a message becomes a one-off Apple reminder — closed, owner wants no fix (log, 2026-12-03 20:30)
**Symptom:** asked for a daily message at a set time, `reminders` add ran (one time only, next morning); nothing was
sent. The spec says such a job is refused. What she said aloud is not in the log.
**Cause:** the code refuses it only if `schedule` is called; the model chose `reminders` instead. The reminder was
made before any contact lookup, so a saved contact would not have changed it.
**Owner, 2026-12-03:** no fix needed. The scheduled-messages feature, installed 21:29, also closes `reminders` to a
timed send in code. Scheduled messaging may be added as a feature (ROADMAP, Later); it needs its
own design first.

## BUG-34 — She asks "yes or no?" for a scheduled message, then refuses after the yes — fixed, installed 2026-12-03 22:27, accepted by the owner (log, 2026-12-03 22:16)
**Symptom:** two times in one request: asked, answered yes, "Not scheduled: the message must be in the owner's own
words", then asked again.
**Cause:** the question is put from the call's arguments before `run` checks the owner's words (and the number's
owner, and the limit of 5). Which words she heard is not logged.
**Fix (owner: "Yes, fix both"):** `ToolSpec.precheck` runs every check before any question; a bare number must also
have been said by the owner. Tests in `AgentLoopTests`, `ScheduledSendTests`.

## BUG-35 — A spoken yes to the scheduled-message question is not taken; the card waits without end — fixed, installed 2026-12-03 22:27, yes taken, silent path unseen (owner and log, 2026-12-03 21:42, 21:44)
**Symptom:** the long question was read out; no clear answer was taken; the card stayed up (30 minutes once).
**Cause (partly):** `TurnCoordinator.ask` listens once after she finishes and leaves the card to decide; the card has no
time limit. The question takes about 16 s to read, and an answer given while she is still talking is not heard.
Whether the owner spoke then, or what was heard, is not logged. `TurnCoordinator` is mic-locked.
**Fix (owner: "Yes, fix both"):** shorter question; `OverlayConfirmer` asks once more, waits 30 s, then "no"
(scheduled-message questions only; other questions are unchanged). Locked mic files untouched.

## BUG-36 — A number spoken in answer to "which number?" doesn't get the message set up — watching: works said slowly (owner and log, 2026-12-03 22:34)
**Symptom:** during the retest no `scheduled_message` call was made for the one-time WhatsApp; two requests were
answered without any tool.
**Owner:** she asks which number; saying it is not taken, again and again.
**Log:** between 22:34 and 22:35 two requests reached the model and got words only; the other listening periods reached
no model (several ran the full 8 s idle time). **Cause:** not proven; words and sound level are not logged. Possible:
a pause over 1.6 s inside a long number ends the utterance, or the digits are heard wrongly. The listening code is
mic-locked.
**Owner, 22:45:** it worked once the number was said slowly. The cause is still not proven (fast digits being heard
wrongly fits). **Fix:** none; reopen if it happens with a slowly said number.

## BUG-37 — Typing a line in TextEdit: she types again and again, then asks to run a script — fixed, accepted by the owner (2026-12-04) (owner and log, 2026-12-03 23:39)
**Symptom:** during the helper step 1 test the owner reported a failure. Log: two requests ("type a line"; "type, wait,
type") each led to many `operate` calls reporting ok, repeated typing, clicks at bare points, `look`, then a question
asking to run an `osascript` command that writes the text (once answered no; once still unanswered when read).
**Owner:** the first time it typed "hello" once into an old TextEdit window that was already open; on later tries
nothing appeared, and command N didn't make a new document.
**Cause:** not proven. It fits the log that typing worked while a document window existed and failed after she had
closed it and quit TextEdit (turn 2), when a fresh start may show no document. Screen results are not logged. The
step 1 counter only counts and posts nothing. No fix yet; retest with a document made by hand.
**Retest (owner, 23:52):** with their own empty document open she pressed command N anyway (the sentence did not ask),
so there were two documents and it was unclear which she typed in.
**Owner (2026-12-04):** a spoken request to open a new TextEdit page and write a greeting opens TextEdit but doesn't type. Log (00:26,
00:28): `type` reported ok, then command N + type ok, a look, type again ok.
**Proven (code):** `StepRunner` reported `type` as ok without checking anything, so the model was told it worked, saw it
hadn't, and retried; the same false ok also let such a try be learned as know-how.
**Not proven:** why the words don't land (suspected: TextEdit shows no document or its Open window, or command N's new
document hasn't the cursor yet).
**Fix 1 (2026-12-04):** before typing she waits up to 1 s for a text field to have the cursor; after typing she reads it
back and says `unverified` when the words aren't there, naming the window and suggesting command N; after command N or T
she waits 0.7 s. Unverified results are already left out of know-how. Tests: `TypingTests.swift`.
**Cause, seen on screen (Claude, 2026-12-04, TextEdit freshly launched):** TextEdit opens on its iCloud **Open** window
(only a "New Document" button), with no document and no text area. Typed words had nowhere to go. Pressing New
Document gives an "Untitled" window with a text area.
**Fix 2 (2026-12-04):** if no text field has the cursor and the window is that Open window, she presses New Document
before typing. English names only.
**NEVER AGAIN:** an input step is only `ok` when its effect was read back.
**Owner (2026-12-04 00:53):** the first request typed; the next opened TextEdit, didn't type and asked to run a script.
Log: command A, then every `type` came back `unverified` with an empty text area (New Document had been pressed: fix 2
worked).
**Main cause, reproduced inside Almost Human (temporary launch check):** after command N the system's modifier state went from
none to Command held and stayed. `MacDriver.key` sent the key release still carrying the modifiers, and typed events
inherited them, so words acted as shortcuts. Before: all three typing steps after the shortcut left the page empty.
**Fix 3 (2026-12-04):** key releases, typed text, clicks and scrolls carry no modifiers. Same check after: state stays
clear and all three typing steps land. Tests: `HeldKeyTests.swift`.
**NEVER AGAIN:** every posted event sets its own flags; a release never carries modifiers.

## BUG-38 — Take over: apps picked from ordinary words; Return or Space could press a button — FIXED (2026-12-04, found in review, not by the owner)

**Cause (read in code):** any installed app name anywhere in the sentence was allowed ("find my notes in TextEdit"
allowed Find My and Notes; "settings" read as System Settings). Return, Enter and Space were free keys, so with a
button focused they pressed it without the risky-word check.
**Fix:** an app counts only when the words make it the place to work (starts the task, follows "in/open/using/to/with",
or joined to one that does); "settings" alias dropped. During a take over, Return, Enter and Space go only into a
text box. Tests: `ordinaryWordsDoNotNameApps`, `returnAndSpaceNeverPressAButton`.
**NEVER AGAIN:** a permission read from speech takes only what the words clearly ask for.

## BUG-39 — "Take over" ran as an ordinary request: no start line, no "you took over" — FIXED (2026-12-04); the owner's check of the ask-again line pending

**Owner:** the scrolling worked, but she never said she was taking the mouse and keyboard, nor that the owner took over.
**Evidence (log):** the owner's tries (about 02:19–02:25) have no "helper" notices; they ran as ordinary numbered turns.
The saved request wording for one has more words than "take over …" asks for.
**Cause (likely; the exact sentence isn't logged):** `HelperPlan.opening` matched only when the words began with
"take over". Small talk or an earlier sentence sent it to the model, which just scrolled. Both of Claude's earlier
runs skipped this entry (they called the helper reply directly).
**Fix:** "take over" counts at the start of any sentence, after small talk ("all right", "sure", "so", "I want you to" …),
also heard as "takeover" or "take-over". "Don't take over" and mid-sentence mentions don't start it. A miss now logs
"helper not recognised in a request" (no words). Tests: `takeOverStartsAfterSmallTalk`, `aMissedTakeOverIsNoticed`.
**Checked on the Mac:** through the same entry a spoken request uses, "All right. Take over, and …" started the helper.
**NEVER AGAIN:** test a spoken feature through the entry speech really takes.
**Owner (2026-12-04):** both lines were heard. Log: at 12:18:33 a first try still ran as an ordinary request ("not recognised",
wording not saved) and she scrolled without taking over; at 12:20:43 the start line played, the helper started and
at 12:20:47 it stopped. **Still open:** a request that mentions taking over but isn't recognised runs silently.
**Fix for the remaining miss (2026-12-04, owner: agreed to the fix):** a request that speaks of taking over and isn't a
clear take over now does nothing and says to ask again; "don't take over" gets the same answer. Messages, notes,
reminders and searches that only mention it go through as before, as do questions that name no app. A request left to
the model logs "helper take over mentioned, left to the model". Test: `anUnsureTakeOverDoesNothingAndAsksAgain`.
**Owner's decision (2026-12-04, replaces "ask again"):** one spoken command should be enough, and a scheduled one should run at its time after a warning. **Now:** one command is enough wherever "take over" sits ("open Safari and take over and …").
Still no start: "don't take over"; sentences about someone else ("Sam will take over", "the takeover"); messages,
notes, reminders, searches; no app named (she asks which). This is wanted behaviour, not a bug. Tests:
`oneCommandStartsHoweverItIsWorded`, `whatIsNotAnOrderDoesNotStart`.

## BUG-40 — A Keychain password box appears each time Almost Human starts, and she waits on it — FIXED for restarts (2026-12-04); a new build still asks once

**Evidence (system log):** `securityd` "displaying keychain prompt for /Applications/Almost Human.app" at launches (many on
2026-12-03 and 12-04), with "ACL partition mismatch". While it waits, the main thread sits in `SecItemCopyMatching`
(called from the first-run key check in `AssistantApp.swift`). With the owner away it waited for over an hour.
**Cause (likely):** the saved keys are tied to one build's code hash; the "Almost Human Dev" certificate has no team id.
**Wrong check:** install checks counted "Keychain read for" lines and reported 0; that never showed the box.
**Fix:** none yet; changing how keys are stored needs the owner's OK.
**Cause confirmed (2026-12-04, system log and the key's access list; no key read):** two things. (1) The key's list of
allowed apps remembers Almost Human by each build's code hash (no team id), so every new build is asked once. (2) The box was
nearly always answered "Allow", which grants one read and remembers nothing, so plain restarts asked again too.
**Fixed in code:** the startup key check no longer runs on the main thread, so Right Shift and timers keep working
while a box waits; two readers of one key share one read. Tests: `theLaunchCheckLeavesTheMainThreadFree`,
`twoAskersOpenOnlyOneBox`. The Keychain item and how keys are stored are unchanged.
**Check from now on:** count `securityd` "displaying keychain prompt for /Applications/Almost Human.app" lines since the
install started, and read which button the log says was chosen.
**Shown on the Mac (13:14–13:16):** the owner chose "Always Allow" (system log), the key's access list then held the
running build, and the next restart showed no box. A new build will ask once; choose "Always Allow" again. Ending that
too would need a signing certificate with a team id (untested, not decided).

## BUG-41 — A take over worded with a time could start at once; "cancel" could remove every one — FIXED (2026-12-04, found in review of new code)

**Cause (read in code):** only "at <number>" and "in <number> minutes" counted as a time, so "in about 5 minutes",
"half past six" or "by 6 pm" started now or went to the model. Cancel took any word containing "all" as "all".
**Fix:** a wide "sounds timed" check, used only to hold back; "all" must be a whole word. Tests:
`anyWordingThatSoundsTimedNeitherStartsNorReachesTheModel`, `onlyTheWholeWordAllCancelsEverything`.
**Changed behaviour:** a take over whose task mentions a time ("write meet at 3") no longer starts; she asks for the
time to be said first.
**NEVER AGAIN:** when unsure whether the owner meant later, don't act now.
**Changed on the owner's decision (2026-12-04, see BUG-39):** a readable time anywhere in the command now schedules the
take over (read back, one yes), also when the time was meant as content ("write call mom at ten"): say no and reword.
A time that can't be read ("half past six", "later") still gets the example line and never starts now. Test:
`aTimeInsideTheTaskIsAskedAboutNeverStarted`.

## BUG-42 — A "take over in 2 minutes" command scrolled at once — WATCHING (owner: reported a failure, 2026-12-04 13:39; the next try worked)

**Log:** 13:37:50–13:37:58 the first command worked (helper started, opened Safari, scrolled, ended). At 13:39:23 the
next one ran as an ordinary request: open Safari, scroll, no helper notice, nothing scheduled.
**What is known:** neither "take over mentioned, left to the model" nor "not started" was logged, so the words she
received did not contain "take over". The saved request words (reworked by the learner, not the full sentence) name
Safari, scrolling and a minute, and not "take over". Heard words aren't logged, so whether the ears misheard or the
sentence was worded differently is **not known**.
**Fix:** none yet; first capture the words (screen, or a log of heard words if the owner allows it).
**Capture (owner: agreed to saving them, 2026-12-04):** TEMPORARY. `AppModel.helperReply` writes each request's heard words
to the local activity log ("helper heard, temporary"), leaving out private-looking ones. **Remove it, and delete
nothing without asking, once this bug is closed.** Never copy those words into the repository.
**Next try (13:49):** the words were heard with "take over" and the delay, the take over was set, warned and ran on
time (13:49:38 set, 13:51:50 warned, 13:52:05 ended). The failure was not reproduced. Likely, not proven: the ears
missed "take over" the first time. The temporary log stays until a miss is caught or the owner says to remove it.

## BUG-43 — "Forget everything" keeps waiting take overs — OPEN (2026-12-04, found by reading the code; not fixed)

**Cause (read in code):** `MemoryStore.forgetAll` does not delete the `helpers` table, so a take over set for later
still runs, and its words stay in `memory.sqlite`, after "forget everything".
**Fix:** none yet; waiting for the owner's OK.

## BUG-44 — The agents' corner panel came up 0 by 0 — FIXED (2026-12-04, found in Claude's own test of new code)

**Seen:** during the test run the window list showed Almost Human's corner window on screen with width and height 0.
**Cause (reproduced in a small script):** a panel whose view is sized with `preferredContentSize` measures as 0 by 0
after being off screen; with `intrinsicContentSize` it measures correctly.
**Fix:** the corner panel uses the intrinsic size; the main overlay is unchanged. Check: RELEASE_CHECKLIST M10.
**Not yet seen** in the installed app.

**Seen in the installed app, on the main bubble (5 Dec ~00:11–00:15):** owner said Right Shift was not working. Window
list: the main overlay on screen at bottom right, width and height 0, while the mic restarted every 8 s (she was on and
listening, unseen). Likely cause: the same measuring fault. Not yet checked by tapping. No change yet.

**Two-tap test (owner tapped, 5 Dec 00:18):** the main overlay went off and on screen and the mic requests stopped and
started with it, so Right Shift reaches her. Every time it was on screen it was 0 by 0. She was left off. No change yet;
the owner has been asked about a fix.

**Fix for the main bubble (5 Dec ~00:25, owner said yes):** reproduced in a small program: the bubble panel measured 0 by 0
on every showing. Changing the sizing alone was not enough (it stayed at its first height when an answer arrived), so
every overlay panel now uses the intrinsic size and the main bubble also resizes with its content, bottom-right fixed.
The same program with the app's own panel code: 410x100 on showing, 410x246 with an answer, back again, three rounds.
No automated test (app target has none); check: RELEASE_CHECKLIST M10. Not FIXED until the owner is satisfied.

**Whole app taken back to 4 Dec 19:30 (owner, 5 Dec ~00:23):** `Sources` and `Tests` restored to commit 6bb9b21 and
installed. This takes back the conversation tidy-up (767c627) and the main-bubble fix (da0f9f7, committed, never
installed), so BUG-44 is open again for the main bubble. Mic and Right Shift code are unchanged by this. Both stay in git.

## BUG-45 — A finished researcher was told late, long, and twice — FIXED, owner satisfied (2026-12-04)

**Owner:** the research worked, but it took a long time to be told, and then it was said again.
**Log:** finished 14:27:56. Almost Human stayed on screen listening (mic restarting every 8 s), and an unasked line is said only
when she is hidden. At 14:29:16 the owner spoke, the model read the result (agent list, result) and said it. After she
was closed, the waiting announcement, up to 600 characters of findings, was played (14:30:33–14:31:14).
**Fix:** the announcement is one short line without the findings; it is checked every 5 s (was 20 s); it is dropped once
the result has been read or its card closed; while she is on screen it is written in her bubble. Tests:
`theAnnouncementIsShortAndDoesNotReadTheFindings`, `whatTheOwnerAlreadyHasIsNotSaidAgain`,
`theAgentToolStartsListsReadsAndStops`.
**Not changed:** she still doesn't speak up while listening. That would turn the mic off and on again by itself, which
needs the owner's OK.
**NEVER AGAIN:** something the owner already has is not said to them again.

## BUG-12 note — timing tests under a very busy Mac (2026-12-04 14:40)

An install stopped in the tests with the load average at 27: `cancelDuringToolReturnsQuickly`, `aTurnHasATimeLimit`,
`aBusyModelIsNotCutOff` (all older) and the new `theLoopHoldsBeforeEachStepAndThatTimeIsNotCounted` ran past their
time limits. The new test's limits were too tight and are widened; the older three are unchanged.

## BUG-45 follow-up — the owner changed the behaviour: answers come back aloud, and she can be talked over (2026-12-04)

The owner asked for the research to be spoken back and to be able to cut in while she says it (design
`docs/design/specs/2026-12-04-talk-over-design.md`). With their OK the locked mic code changed: she now tells a
result while listening too (if nobody is mid-sentence), with the findings instead of a one-line notice.
Rewritten test, because the behaviour changed: `theAnnouncementIsShortAndDoesNotReadTheFindings` is now
`theFindingsComeBackWithoutTheTalkAboutFiles`. "Never said twice" stays.

## BUG-46 — In a noisy room the talk-over mic would have paused her again and again — fixed before install (2026-12-04)

Found by driving the real mics from a temporary, never-committed build; the unit tests with fake mics passed.
**Seen:** with a steady room noise (echo-cancelled mic median about 0.017–0.022, peaks 0.056; the fixed bar was 0.025)
she was paused for 15–30 s at a time with nobody talking, and one false cut-in dropped the rest of an answer.
**Cause:** the bar was fixed, set from a measurement taken when the room was quieter.
**Fix:** `CutInDetector`: the bar is the higher of 0.025 and twice the room's recent level; a pause is capped at 15 s;
each pause for nothing raises the bar, and after three she stops listening for that answer. A told result followed
only by noise now lets her go after one listen.
**Re-run on the real mics:** three long answers, two short false pauses (1.6 s and 3.2 s, both resumed), no false cut-in.
Right Shift closed both mics and nothing reopened. The ordinary mic heard 16 of 16 words both before and right after
the echo-cancelled mic, three times.
**Not measured:** the owner's own voice through the echo-cancelled mic, headphones, other Macs.
**NEVER AGAIN:** a mic change is run against the real mics before it is installed.

## BUG-47 — In a noisy room ordinary listening waits up to 30 s for silence — watching, no change (2026-12-04)

Measured while testing BUG-46: with nothing playing, the ordinary mic read a median of about 0.023–0.025 in the room,
above its fixed speech line of 0.012. Listening then "hears speech" at once and ends only at the 30 s cap. This is the
locked, older behaviour, not changed by M4.12. Also: while that lasts, a finished result waits until she is closed.
Not fixed; tell the owner first.

**Owner hit it (2026-12-04 about 22:25, the mic seemed broken, Right Shift seemed to do nothing):** log since the 21:27
start: four of five transcriptions ran the full 30 s, and the notes show she heard loud music around then. The words did
arrive after the 30 s, so the mic and key reach her; no crash; mic permission and Accessibility allowed; mic lock ok.
Mic files unchanged. **To confirm:** the same request with all sound off ends about 1.6 s after speaking. Any change
to the locked mic needs the owner's OK first.

**Quiet-room try (owner: no faster, 2026-12-04 22:32):** every ordinary transcription from 22:29 to 22:32 ran the
full 30.00 s, short sentences included. By `SilenceDetector`'s own rules that means the mic never read 1.6 s below
0.012 in any of them. Why it reads that high tonight is not known (level not measured; whether all sound was off is not
confirmed). Notes around 19:29 the same day came about 10 s apart, so listening was probably ending sooner then.
Proposed to the owner: judge the end of speech against the room's own level. Waiting for the OK; nothing built.

**Owner's OK for the mic change (2026-12-04, described):** she should answer quickly whether the room is quiet or loud (answering the proposal to judge quiet against the room's own level).
**Reproduced on the real mic:** room alone read min 0.0126, median 0.0177, peaks 0.031; no moment under 0.012.
**Fix (written, NOT YET INSTALLED):** `SilenceDetector(followsRoom:)`, used only by the ordinary mic's default in
`TurnCoordinator` (listening and yes/no answers). Bar = higher of 0.012 and twice the quietest 0.3 s heard in this
listen; that value only goes down, and what was heard earlier is judged again, so instant speech is not lost
(BUG-01 #7). Quiet room: as before. The talk-over mic is unchanged. Tests: `SilenceRoomTests`,
`herOwnDetectorEndsSpeechInANoisyRoom`; whole suite passed once.
**Real mic, old and new side by side, test voice through the speakers, two rounds:** old never ended. New: room alone
gave up at 8 s; short questions ended 1.6-1.7 s after speech; a long sentence started at once ended 1.5 s and 3.9 s
after it.
**Not measured:** the owner's own voice, music or TV playing. Limits: a room that gets much louder in the middle of a
listen, or swings more than twofold (music), can still reach the 30 s cap; a very soft voice in a loud room may be missed.
**Install:** Claude Code's permission check refused the install with the lock override; it needs the owner to run
`MIC_CHANGE_APPROVED=1 scripts/install.sh`. Do not move `mic-locked-v1` until the owner says the new one is good.

**Taken back (owner, 2026-12-04 about 23:50):** restore only the mic code as it was at 8:10-8:30 PM, change nothing else.
The room-aware listening above was never installed; its code and tests are removed again (kept in commit `eb1b6a9`).
The installed app is still the 19:43 build, so its mic code is that version. BUG-47 stays open, watching.

**Owner, 5 Dec ~00:00:** full sentences are still answered only after a long wait; asked to go back to the mic code as at 11:59.
Checked, nothing changed or installed: the mic code at 11:59 on 4 Dec (and 23:59 on 3 Dec) is `mic-locked-v1-before-talk-over`.
It ends ordinary listening by the same rule (level 0.012, 30 s cap), so going back is not expected to help, and it removes
talk-over. The installed app is still the 19:43 build, which answered quickly around 19:30, so the likelier change is the
sound reaching the mic (input volume read 50; not yet tried lower). Waiting for the owner.

**After the owner lowered input volume (5 Dec ~00:09, read 21):** the owner's own sentences were recorded for 4–16 s,
not 30 s, and an empty listen gave up every 8 s. Waiting for the owner's own judgement; stays open.

**Owner (5 Dec ~00:30), after the 19:30 code was installed (00:28) with input volume 21:** reported that it works. Whether the
main bubble is visible was not said. Left open, watching: the code that ends listening is the same as when it was slow.

## BUG-48 — Right Shift after speaking seemed not to respond — CLOSED, not a fault (2026-12-04)

**Owner (described):** a Right Shift tap after speaking should hide her and fetch the answer, and she should then come back and say it
**Claude's reading, to be confirmed with the owner:** speak, tap Right Shift → the orb goes away but the work goes on;
she then says the whole answer aloud, and afterwards comes back and listens so the talk can go on.
**Today's code:** a tap while she is on screen calls `TurnCoordinator.dismiss()`: the turn is cancelled and nothing
is said. That is what checklist M4 and BUG-07 ("off means off") ask for, so this is a change of behaviour in the
locked mic, not a plain defect. Not reproduced as a key that fails to register; check the log first for that too.
**To settle before building:** how the owner then turns everything off (a second tap? "stop"?).

**Closed 2026-12-04, about 16:55:** the owner says the key was their own mistake; it responds, and no change in what
a tap does is wanted. Nothing was built.

## BUG-49 — Almost Human's own handoff note came out wrong — open, seen in the log (2026-12-04 16:32)

While the owner was asking for a handoff, Almost Human (still listening) also acted: it wrote `handoff.md` to the Desktop.
The note holds misheard words and out-of-date next steps. It is not the project handoff (`docs/HANDOFF.md`); the file
was left in place. A write to BUGS.md was attempted with missing text and failed; BUGS.md was not changed by it.
Again at 16:53 (log): it wrote `bug.md` and `cloud.md` to the Desktop. The project's files are `BUGS.md` and
`CLAUDE.md` in the repo; the Desktop ones are Almost Human's and were left alone.

## Owner's verdict on M4.12 (2026-12-04, about 16:55)

The owner: talking over her works, listening cuts off properly, Right Shift responds, satisfied.
BUG-45 and BUG-46 closed with it. BUG-47: the owner does not see it now and asked for no bug work on it. For the
record: the log shows listens ending at the 30 s cap between 16:30 and 16:35; from 16:42 to 16:53 they mostly ended
after 3 to 15 s (two longer: 22 s and 50 s). The room's measured noise also fell during that period. No code changed.
If it returns: ordinary listening uses a fixed silence line (0.012); judging against the room's own noise is the
likely fix, and needs the owner's OK first.

## BUG-50 — The organizer refused a folder because of a capital letter — FIXED, owner satisfied (2026-12-04; opened on reported a failure)

**Log (17:28:04):** the model gave the folder in lower case; refused as "a system, app, project or Almost Human folder". It tried
again with the folder's real capitals 3 s later and that run worked.
**Cause (reproduced with realpath):** the Mac finds the folder either way, but `realpath` answers with the name as it is
on disk; `Organizer.folder` compares the two exactly, so a difference in capitals looks like a link.
**Fix:** none yet; waiting for the owner's OK.

## M4.11 organizer: what the log shows of the owner's try (2026-12-04 17:28–18:54)

- 17:28 first run: looked, asked, the owner's click was taken as yes, 7 files moved, MOVES.md right, finished, told.
- 17:29 asked again: no helper started. Then a follow-up asking to repeat the file task: she only listed the folders.
  What she said back is not in the log.
- 18:51: only the start of the sentence was heard (music playing); the model filled in a folder; refused, as it should.
- 18:53: ran; every file was already in a subfolder, so "moved nothing" and no question. So **No** is still untried.
- No new crash report.

**BUG-50, 2026-12-04 evening (owner: agreed to the fix and reset):** fixed: a folder that differs from its name on disk only
in capitals now goes by the disk name. Test `otherCapitalsAreTheSameFolder` failed before with the logged refusal and
passes now. The practice folder was put back unsorted. Not marked FIXED until the owner is satisfied.

**BUG-50, 2026-12-04 19:06 (owner: both tries worked):** installed log: the folder was given in lower case and accepted
first time, twice.

## BUG-51 — The owner couldn't find the maker's finished document — OPEN (2026-12-04 19:26, seen in the log)

**Heard after maker 10 finished (described):** they had opened the folders and could not find the summary; they wanted
it opened and shown on screen. Almost Human read it, then needed several steps and one failed click before it was on screen.
At the end they said they had got it.
**Cause:** the card's button opens the agent's folder, which also holds BRIEF.md and RESULT.md; nothing opens the
document itself, and she doesn't read it out. This is how it was built, not a crash.
**Fix:** none yet. Suggested: an "Open document" button on a finished maker's card. Needs the owner's OK.

## BUG-52 — "Forget everything" leaves the current conversation — OPEN (2026-12-04, found by reading the code)

**Cause:** `memory` action `forget_all` clears the saved facts; nothing calls `AgentBrain.forget()`, so what was said
stays in the conversation until Almost Human is quit. Older than this; the tidy-up makes it last longer (up to 30 older
exchanges on top of the recent ones).
**Fix:** none yet. Suggested: clear the conversation too on "forget everything". Needs the owner's OK.

## Mic, delay and Right Shift, evening of 4–5 Dec 2026 — summary

| Bug | What the owner saw | Evidence | State |
|---|---|---|---|
| BUG-47 delay | Answers came only after a long wait | Recordings ran the full 30 s (about 22:25–22:37). Room measured about 22:35: never under the fixed 0.012 silence line. After input volume was lowered from 50 to 21 (about 00:09) recordings lasted 4–16 s | **OPEN, watching.** Code unchanged; it can return with a louder room or higher input volume |
| BUG-44 main bubble | Right Shift seemed dead, mic seemed broken | Two-tap test 00:18: the key switched her on and off; her window was 0 by 0 whenever she was on. Reproduced in a small program | **OPEN.** A fix was written and tried in that program (commit da0f9f7, local backup branch), then taken back with the 19:30 restore. Not installed |
| Whole app restored | Owner asked for the 19:30 version | Mic and Right Shift files were the same before and after | Installed 00:28; the owner reported that it works |

**Not proven:** that BUG-44 was behind the 22:25 report (no window data from then); what made the room read louder;
whether the main bubble is visible in the installed build (its sizing code is the one that measured 0 by 0).
**Tried and not installed:** ending listening against the room's own noise (commit eb1b6a9, local backup branch;
tested with a computer voice only). Any return to it needs the owner's OK in words.

**Locked (owner, 5 Dec):** the mic and Right Shift version now installed. `scripts/check-mic-lock.sh` covers the
coordinator, `Audio/`, `Hotkey/` and, new, the line in `AppModel` that connects the Right Shift tap to her.
The lock stops code changes from being installed. It does not stop BUG-47 or BUG-44, which are still open.

## BUG-12 note — one talk-over test failed once (2026-12-05 ~00:39)
`aResultToldCanBeTalkedOver` failed once (its 10 s wait ran out) in a full run with no source change since the 00:28
install, which had passed three runs; three further full runs passed (234 and 273). Treated as the timing fault of
BUG-12, not proven. If it fails again, look before installing; the test was not changed.

## Tidy-up restored (2026-12-05, owner's request)
The long-conversation tidy-up (AgentBrain and its 6 tests) is back on top of the 19:30 code. Mic and Right Shift files
unchanged (lock ok). BUG-52 matters more with it: older words stay in the conversation longer, also after "forget
everything", until Almost Human is quit. BUG-44 (main bubble) and BUG-47 stay open.

## BUG-53 — "Open Finder" fails: she can't find the app — OPEN (2026-12-05 00:57, seen in the log)
**Seen:** twice, `open` with target Finder failed with "can't find an app, file or website". The first time she then
asked to run a command that opens the home folder; the question waited 2 minutes and was counted as no.
**Cause (read in code):** `MacScreen.findApp` searches the Applications folders only; Finder is in
`/System/Library/CoreServices`.
**Fix:** none yet; needs the owner's OK.

## BUG-54 — Focus mode ignores natural ways of adding a distraction — OPEN (found 2026-12-05, owner's first try)
- Seen: "add <name> as my distraction" (not "... to my distractions") was not read as a focus command. It went to the
  model, which saved a note titled "Distractions" with the notebook tool. Asking with a leading word ("then what is on
  ...") also went to the model, which read that note back, so it sounded as if the site was listed. `focus.json` was
  never created: focus mode's own list stayed empty.
- Cause: `FocusRequest.read` accepts only "add X to ... distractions", and strips only hey/hi/ok/okay/so in front.
- Also in the same try: with input volume 21 nothing she heard counted as speech; after it was at 50 she heard.
  Voice level at 21 was not measured.
- Not fixed. Needs the owner's OK.
- 2026-12-05: "add <name> as a/my distraction" and a leading "then/and/now" are now read (test
  `otherWaysOfAddingADistraction`). Waiting for the owner's try; stays OPEN until they confirm.
- 2026-12-05 02:18, owner's try, from the log: BUG-54 NOT fixed. A doubled ending ("add <name> as my distraction in
  distraction list") was not read; it went to the model, which added to the "Distractions" note again. `focus.json`
  unchanged. Asking "what's on my distraction list" was read by focus mode (no tool call). Same log: a 3-minute focus
  gave three nudges and ended with 3 slips, as designed.
- 2026-12-05 02:25: second attempt installed (with the owner's OK). "as/to <distractions> [list]" and "in/into/on
  <distraction list>", repeated, are accepted. 241 + 287 tests, 3 passes; mic lock ok. Waiting for the owner's try; OPEN.
- 2026-12-05: **BUG-54 FIXED** — the owner confirmed both names are listed after adding the second one by voice (build
  of 02:25). The older "Distractions" note she wrote before the fix is the owner's; left alone.

## BUG-55 — Talking over her is slow or sometimes does nothing — OPEN, not diagnosed to a cause (reported 2026-12-05 ~02:40)
- Mic, talk-over, speech and coordinator files are identical to the accepted 4 Dec version (5b4f8f4); lock ok.
- Log 02:34-02:38: the talk-over mic opened for several answers and cut in three times (about 02:35:18, 02:35:26,
  02:35:55), each time with only a fragment, which became a new request. One answer of about 19 s (02:36:49-02:37:08)
  caught nothing; whether anyone spoke then is not known.
- By design: no talk-over when under 60 characters are left to say, and the second mic opens only after the whole
  answer is written.
- Unmeasured: the owner's voice through the echo-cancelled mic against the bar (BUG-46). Input volume moved from 21 to
  50 around 01:57. Next: a controlled try (checklist M11) lined up with the log. No change without the owner's OK.
- 2026-12-05 02:41-02:45, the owner's try (input volume 68, speaker 50), from the log: cut-ins registered at about
  02:43:36, 02:44:06, 02:45:13 and 02:45:25. The one at 02:45:13 arrived whole and she acted on it. The other three
  were only a few opening words ending in a pause, each taken as a complete request.
  Cause (code and log agree): the talk-over detector ends the owner's sentence after 1.0 s of quiet
  (`CutInDetector`), while ordinary listening waits 1.6 s (`TurnCoordinator`); its loudness bar is also higher
  (0.025 against 0.012). Same since M4.12, not a regression. How quickly she pauses is not in the log.
  Proposed: wait 1.6 s after a cut-in too. Locked file: needs the owner's OK and a real-mic check.
- 2026-12-05: the owner chose to leave it as it is. Nothing changed. Do not change the talk-back wait without a new OK.

## BUG-56 — The activity log keeps a taught shortcut's steps — OPEN (found 2026-12-05 while building skill files)
- The `shortcut` tool's `steps` argument is not one the log shortens, so it is written out in the local activity log.
  Private-looking things are refused before saving; the log never leaves the Mac. Skill files do not do this (their
  steps are logged as a length only). Not changed. Needs the owner's OK.

## BUG-44 — main bubble fix restored (5 Dec, owner's yes: the first step of M5)
- Reproduced again in the small program with the installed panel code: 0 by 0 on every showing.
- The saved fix (the `Sources` part of da0f9f7, on a local branch) applied cleanly. Same program with it: 410x100 on
  showing, 410x246 with an answer, back, three rounds. 243 + 298 tests, mic lock ok. Not installed yet. Not FIXED
  until the owner is satisfied (checklist M1a, M10).
- Installed 5 Dec 03:31 (3 passes by the install script); she started. Waiting for the owner's look.
- 2026-12-05: **BUG-44 FIXED** (main bubble) — the owner confirmed the bubble shows (build of 03:31).

## BUG-12 note — the same talk-over test failed once again (2026-12-05 ~21:40)
`aResultToldCanBeTalkedOver` failed once (10 s wait ran out) in the first full run after the drawn-cards code was
added. That code touches no talk-over or mic file (lock ok). Alone it passed 6 of 6; three further full runs passed.
Cause not proven. The test was not changed.

## BUG-57 — A requested table or chart doesn't come out as asked — (1) FIXED, (2) OPEN (2026-12-05 ~23:00, owner's first try of cards)
- Seen in the activity log: (1) a request for a comparison table, made in the same breath as words about opening
  Notes, led to `open`, `inspect` and `operate`: she typed it into Notes and never called `card`. (2) A request to
  chart three amounts: the first hearing got a word wrong and drew nothing; on the retry she drew a card of
  kind `table`, not `bars`.
- Timeline, sums and parts each called `card` with the right kind and succeeded.
- Likely cause (read in code, not proven): the `card` description never says that "chart" or "graph" means bars, or
  that a table asked for goes on a card and is not typed into an app. The model chooses.
- Not fixed. Needs the owner's OK. The mic is not part of this.
- 2026-12-05: the owner OK'd fixing (1) only, the table typed into Notes. The `card` description now says a table or
  comparison asked for goes on a card even when an app is also named, and is written into an app only when they say
  so. A test holds the wording; what the model does can only be seen on the owner's try. (2), chart drawn as a
  table, was left as is.
- 2026-12-05 23:06: the fix for (1) is installed. Waiting for the owner's try.
- 2026-12-05 23:11: (1) FIXED. The owner asked for the comparison table and a card appeared; the log shows `card`,
  kind table, ok, and no app tool. This try named no app, so the original mix with "open Notes" was not tried again.

## Owner's OK, 2026-12-09: end-of-speech wait 1.6 s to 1.1 s
Owner: "Yes, 1.1 seconds" (thinking started too late after speaking). One value changed, `TurnCoordinator` default detector
`endSilence`. Nothing else in the mic files. Installed with `MIC_CHANGE_APPROVED=1 scripts/install.sh`. `mic-locked-v1` NOT moved
until the owner says it is good. **To confirm:** the same request ends about 1.1 s after speaking; a long number said with a short
pause is still heard whole. Undo: `git checkout mic-locked-v1 -- Sources/AlmostHumanMac/Session/TurnCoordinator.swift`.

## 2026-12-10: "call me when it's ready" never called
- Cause: she said "I'll call you" but had no way to; a finished agent only spoke on the Mac. Calls also left no trace in the activity log.
- Fix: `call_me` takes `after_agent` (rings when the background agent ends, with its findings, no Mac announcement; falls back to the Mac if the line can't ring). A call asked for during a call rings when it ends. Call openings are cut to about 240 characters. The activity log now has "phone: ..." steps (ringing, picked up, heard you / nothing, talked over her, ended and why), never words.
- Not yet tried by the owner on a real call.

## 2026-12-10: call after research still came on the Mac
- Log: the model heard "call me once you get the report", started the agent, never used `call_me`; the result was spoken on the Mac.
- Fix: the owner's own words decide (`PhoneTool.asksForCallAfter`): checked on the agent's brief when it ends, and on later requests while one is going. The model no longer has to remember. Listening on a call ends after 25 s of speech at most.
- Working in the same log: calls ring, are picked up, cut-in ("you talked over her") works, answers come.

## 2026-12-10: first two words of her opening line cut off when the owner picks up
- Cause: she spoke the instant the call connected, before the sound path was open. (Also, "Hello?" on picking up could now cut her off.)
- Fix: she waits 1 s after the call connects before the opening; cut-in is not armed in the first 1.5 s of any sentence.
- To confirm: the owner hears the whole opening. If words are still lost, raise `Limits.settle`.

## Only NVIDIA and Google could be used as brains
- Seen: owner wanted any API key (OpenAI, OpenRouter, Groq...), the Brains tab only had two key boxes.
- Fix: "Add any other brain" in Settings > Brains (name, address, key, with a service picker). Any OpenAI-style service works; added brains get their own key row, can be chosen as Main/Backup, and can be removed.

## On a call, voice cut after two words, then silence
- Seen: after picking up, Almost Human spoke two words, stopped, and never answered; the call died when the owner hung up.
- Cause: the helper's "quiet line" level started at the first reading, which can be near digital silence (-100 dB). Then ordinary line noise counted as "someone talking": it cut her off 2-3 s in, and later it never saw the owner stop talking, so listening never ended.
- Fix: the quiet level never sits below -58 dB; cutting in needs above -45 dB; listening counts only above -48 dB. Her opening line can no longer be cut. The helper now writes numbers-only levels (no words) to the temp folder almost-human-phone/levels.log, so a bad call can be read afterwards.

## Almost Human couldn't keep an eye on anything
- Seen: "keep an eye on the visa dates and book it", "call me when Priya mails me": she had no way to keep checking.
- Fix (feature): watches. Mail (Apple Mail, plain code, every 2 min), web pages (read-only check every 20 min), and signed-in pages in Safari (only when the Mac is idle 2 min; touch stops it; a sign-in page pauses the watch). When it happens she calls (else tells on the Mac) and starts the follow-up; robot tests, passwords, payments and final buttons stay with the owner. "...and call me when..." in a watch request no longer attaches the call to a background agent.

## Watches were saved but never checked
- Seen: owner set three watches; the log showed one check, then nothing for 15+ minutes.
- Cause: checks ran only inside the "quiet moment", which needs Almost Human put away and idle; while the owner kept talking to her, it never ran. Also the visa site was saved as a public "web" watch, though it needs sign-in.
- Fix: watches have their own 20-second beat. Mail and web checks run whether she's open or not; only signed-in page checks wait for her to be put away and the Mac idle 2 min. The tool now says sign-in sites (visa, bank, orders) are "screen" watches. The saved visa watch was switched to screen.

## Mail watch never called for an address said aloud
- Seen: "keep an eye on mail from novanotsss@gmail.com" — the mail came, no call.
- Cause: speech to text wrote the address as "novaot sss@gmail.com" / "NOVA NOVA NOTSSS@gmail.com", and matching wanted it exact. Also a watch firing right after Almost Human restarted found the phone line not up yet and fell straight back to telling on the Mac.
- Fix: spoken addresses match the real one when the domain is the same and the name is a close mishearing (spaces, "at"/"dot", a letter lost, a part said twice; names under 6 letters must be exact). A watch with no "what" uses the owner's sentence. A fired watch waits up to 2 minutes for the phone line before telling on the Mac.

## Mail watch: old mail called again, new mail held back, silent call
- Seen: a second call came for an old mail; the owner's new test mail brought no call; one call was silent and the owner hung up.
- Cause: a mail's time is worked out from whole seconds ago and drifted, so a seen mail looked new; the once-an-hour limit then swallowed the real new mail with no word; and just after a restart her voice took seconds to load after pickup.
- Fix: a mail must be over 5 s newer than the last seen to count; a repeating watch rings at most once in 10 minutes, and mail in between is told on the Mac, never dropped; her opening line is made before the phone rings.

## Email addresses heard wrong; spelled ones refused
- Seen: addresses came out as "novaot sss@gmail.com" or "NOVA NOVA NOTSSS"; a spelled-out "n a m e … at the rate gmail.com" was refused four times; she rang just to confirm a watch; a refusal read "it wasn't scheduled".
- Fix: a type box. When she needs something exact (an email address to watch, a number, a web address, a spelling) a small box slides out of the orb with the keyboard in it; what the owner types counts as their own words, used exactly. On a call she asks them to spell it. Typing time doesn't count against her turn time. Also: a spelled-out address counts as said; the call tool knows watches call later; the "not run" text is general.

## On a watch call, the mail was cut off and words blurred
- Seen: she started reading the mail, then stopped mid-way, sometimes mid-word; some words came out blurred.
- Cause: the whole mail was squeezed into one opening line capped at 300 characters (cut wherever it fell), and the raw text, links and odd marks included, went to her voice in one long piece.
- Fix: the call opens with who and the subject, then reads the whole mail (about a minute and a half at most, ending on a whole sentence) in short clean pieces: quoted older mail dropped, links and addresses named ("a link", "an email address"), odd marks removed, long sentences split between words. Talking over her stops the reading and she listens.

## Watch call: opening heard, then silence
- Seen: "Almost Human here… new email from … the subject …" then nothing.
- Cause: levels.log showed the line loud (about −11 dB) all through the call — her own voice echoing back from a phone on speaker. 1.7 s into the reading that counted as the owner talking over her, so she stopped and listened in silence.
- Fix: the mail reading plays to the end (hanging up stops it); only her replies afterwards can be talked over.

## Two watches for one address: double calls, then a call lost
- Seen: the same mail rang twice; later a new mail brought no call, only a note on the Mac.
- Cause: each "keep an eye on…" added a new watch, so one sender had two (one under a misheard spelling). Both fired for one mail; then one's 10-minute call gap swallowed the next mail's call.
- Fix: watching the same sender (or page) again replaces the old watch, however the address was written.

## Page watches: never checked, hung Almost Human, or rang for old news
- Seen: a web watch was never looked at; a page check hung for minutes; a news page would have rung for news already there.
- Causes: watches were picked in number order and five mail watches always came first; the checker ran inside the loop that also sends messages, so a slow brain held everything up; a background check had the 90 s limit of a spoken request; a job's answer comes as one line; travel.state.gov turns automatic readers away (Cloudflare 403).
- Fix: the watch that has waited longest goes first; checks run on their own, page checks in their own turn (mail never waits), at most 5 minutes with a 280 s budget; "only something new" watches remember what the page showed (NEW: … SEEN: …) and ring only when the model says NEW and the list changed, never on the first look; a blocked page is not remembered and the watch moves to the owner's Safari, with one note to them.
- Still: a slow free brain (NVIDIA) can make a page check take minutes or time out; a faster backup brain helps.

## A watch gave no picture of where things stand, and page watches rang for old news by default
- Seen: "keep an eye on Claude news" said nothing about what's there now, and rang for a post already on the page.
- Fix: page watches look for new things by default (only a "ring once it's true" condition, like a slot open or a price below, uses yes/no). On the first look she tells them what it shows right now and what will ring; a mail watch tells when the last mail from that sender came and its subject. Dates are each item's own, not today's.

## Watches on one page replaced each other; gold every 5 minutes; blocked page remembered
- Seen: "Bitcoin below 48,000" vanished when "above 48,300" was added on the same page; "gold, any change in five minutes" could only be looked at every 20; the visa news page's "blocked by a security check" was saved as what it showed; the gold list had titles but no price; a new-things watch ended after one call.
- Fix: same page with a different question is its own watch; page watches take every_minutes (at least 5; signed-in pages at least 20); a blocked or empty page is caught in the list too and the watch moves to Safari; prices are kept as figures; new-things watches keep watching after they ring (one call per 10 minutes).
- Seen working: Bitcoin crossed 48,300 at 18:56 and she called.

## On the Mac, a bare "stop" or "that's enough" can't answer "keep checking?" — KNOWN LIMIT (2026-12-10, found while building, not by the owner)
- Seen in code: the locked listener (`TurnCoordinator.handle`) turns a bare "stop", "that's enough" or "cancel" into
  "stop talking" before the brain hears it, so it can't stop a watch.
- Not fixed (the mic files are locked). Workaround in code: on the Mac she asks "Should I keep checking, or stop
  watching it?", and "stop watching" / "keep going" reach her. On a call the answer is read in code and any wording works.
  No answer in 10 minutes takes the watch's usual (keep for news/every, stop for when-it-happens).

## First try of watches v2: gold never called, setup refused 6 times, question every 30 s — FIXED in code (2026-12-10), owner's try pending
- Seen (log): "after one minute call me with the gold price" — the page was too big to read; she took it as blocked,
  moved it to Safari (waits for an idle Mac) and wrote on the Mac although a call was asked. Setting up "bitcoin every
  30 seconds" was refused 6 times (a follow-up the model made up; no yes/no question; the request said a sentence earlier).
  The keep-going question came every 30 s.
- Owner: fixes must be general, never per case.
- Fix (general): any failed check retries another way in 30 s (web search), then Safari, then the owner is told once on
  their channel; setup drops made-up parts instead of refusing and reads their last five sentences; question at most
  every 10 minutes. Tests: WatchTroubleTests, aFollowUpThatIsntTheirWordsIsDroppedNotRefused,
  whatTheySaidAFewSentencesAgoStillCounts, theQuestionIsAskedAtMostEveryTenMinutes.

## Second try of watches v2: stale updates after stopping, Right Shift didn't stop updates, gold every 10 s never checked, silver by call_me — FIXED in code (2026-12-10), owner's try pending
- Seen (log 21:04–21:11): each Mac update took about 20 s to say (long lines), so with a 30 s watch she talked almost
  without pause; updates she couldn't say went to the general news queue and were read out later, one by one, even
  after the watches were stopped. Right Shift only cut the current line; the next came 30 s later. Gold: the quiet page
  read had no prices (the page draws them with scripts) and the web search refused robots; after two tries the watch
  moved to Safari, which only ran with the Mac left alone, so it never ran. "After one minute call me with the silver
  price" used call_me with a price looked up at once.
- Fix (general): Mac updates are one short sentence; waiting updates keep only the newest per watch and are dropped when
  the watch is gone; Right Shift during an update pauses that watch (resume brings it back); pages that fail the quiet
  read, and every signed-in page, are read in a background Safari tab (reused, never the tab in front, closed when the
  watch ends) at any time; the screen is only the last resort; call_me's description sends "later, with something that
  changes" to a watch. Tests: WatchNewsTests, SafariTabTests, aMacReportIsOneShortSentence.
- Checked from the shell: the Safari tab read got the gold page (3 s, then 2 s reusing the tab) and the Bitcoin page
  (5 s); Safari stayed behind; tab count back to the start after closing.
- NEVER AGAIN: a watch update that is late is worthless — never queue it behind others or read it after the watch ended.

## Third try of watches: "research 21, 22" chatter, a Safari page in front, robotic updates — FIXED in code (2026-12-10 night), owner's try pending
- Seen (log 22:10–22:15): setting up "gold every 30 seconds", the brain first looked the price up itself (search failed → it
  opened a Google page in front and looked at the screen). The watch was made with follow-up "tell me the updated gold
  price", so every report also started a background research job that announced itself ("research 21", "research 22").
  Right Shift did pause the watch (22:12:39); the talking that went on was those jobs. The silver call came on time.
- Fix (general): a follow-up that only tells, calls or lets them know is dropped (the watch already reports); the watch tool
  says to add the watch straight away without looking anything up or opening anything; reports are asked for as one
  natural spoken sentence (units as words, no repeating the request). Test: aFollowUpThatOnlyReportsIsDropped.
- NEVER AGAIN: one request makes one thing. A watch report must never start more work that talks.

## Fourth try of watches: silent while Almost Human was open, then a burst after Right Shift — FIXED in code (2026-12-10 night), owner's try pending
- Seen (owner, about 22:31–22:40): with Almost Human open, no gold or Bitcoin update was heard, though the log said "told on the
  Mac". On closing her with Right Shift she read the waiting gold and Bitcoin updates. Cause: watch updates were only
  spoken while Almost Human was closed; while open they waited, and the log line was written either way. Claude's own test ran
  with Almost Human closed, so it missed this.
- Fix (general): open and free, an update is said through the orb like any reply; closed, on her own. Closing her
  during an update pauses that watch. A status update that waits more than 15 s is dropped, and closing Almost Human drops all
  waiting status updates (alerts stay). The log now says "said on the Mac" only when it was said, "update waiting" otherwise.
- NEVER AGAIN: test with Almost Human open AND closed; a log line must say what happened, not what was meant to happen.

## Claude's own test round (2026-12-10, 22:51–): request repeated back, blocked search — FIXED in code
- Test 2 (when-watch): the first look said "I'm watching tell me if Bitcoin goes above 1 million dollars. Right now: ..."
  (the watch's name is the owner's own sentence). Fix: spoken lines never use the watch's name; the first look is the
  finding plus "I'll let you know the moment it happens"; sign-in and trouble lines name the site instead.
- Test 3 (gold every 20 s): the chosen page shows the price only as a chart, and the quiet web search is refused for
  robots, so the check failed even in Safari. Fix (general): when the quiet search is refused, web_search searches in a
  background Safari tab (closed afterwards) and answers from that page — for every task, not only watches. Test:
  aRefusedQuietSearchIsDoneInABackgroundBrowserTab.
- Test 5 (two watches, stop one): a silver check already running when the owner said "stop the silver one" finished
  and was said 7 s after the stop. Fix: a report is said or rung only if the watch still exists and isn't paused.
- Test 10 (call after a minute): the call came and was picked up; 17 s later the line ended while she listened for
  "keep checking?" — same note as the 22:15 silver call. Asked the owner what they heard before any change.
- Retest of test 5 (23:25): a silver check running when the watch was stopped ended with "stopped during the check,
  not told". Fixed. Owner confirmed test 10: heard the price on the call and hung up themself (not a bug).
- Seen, not fixed (mic files locked): with two 30-second watches she talks almost nonstop, the owner's words are often
  missed while she speaks, and the mic twice picked up words nobody said ("I have a orange color…", "We love you"),
  once making her look at the screen. Told the owner.

## Room talk taken for requests (2026-12-10 night) — FIXED in code, not in the mic
- Seen: with the orb open, the mic picked up other voices in the room (an ad, a video, people) as garbled sentences,
  and she acted on them (once she looked at the screen). Owner agreed to a fix outside the locked mic files.
- Fix: her instructions say the mic is in a room; talk that isn't meant for her gets the reply "[not for me]", which is
  never said or shown, not kept in the conversation and not learned from (Overheard.swift, AgentBrain).
  Tests: OverheardTests.
- Not fixed (locked, needs the owner's OK in words): her first words being lost when the owner talks over her.
- Checked live (23:34): an ad and a garbled sentence played near the Mac were ignored (no reply, no tool);
  "what time is it?" and "open Notes" still worked.

## App watches added (2026-12-10 night)
- New: "keep an eye on" an app (WhatsApp, Messages, Slack…) reads its window through Accessibility in the background,
  also when minimized; never opens, clicks or types. Tests: anAppCanBeWatchedWhenTheOwnerNamedIt,
  anAppTheOwnerNeverNamedIsRefused, aMissingAppWindowIsToldAfterTwoTries.
- First live try (23:56): the watch tool had no field for the app's name, so the add was refused and she fell back to
  WhatsApp Web in Safari (opened in front, asked to sign in). Fix: an `app` field; the refusal says to give the app's
  name; the description says never use the web version of an app on the Mac. Test: theToolMakesAnAppWatchFromTheAppsName.
- Second live try (00:39): the WhatsApp watch worked (checked in the app, count said every 30 s, WhatsApp stayed
  minimized) but the first read took about 1 min 45 s and froze Almost Human for about 35 s: the window was walked on the main
  thread. Fix: the read runs off the main thread.
- Final live try (00:46): first WhatsApp check 19 s after asking, then every 22–30 s; Almost Human's own heartbeat kept
  ticking every few seconds (no freeze); WhatsApp stayed minimized.
- Owner's try (00:49–00:54): two WhatsApp watches ("call me if Uncle Sam messages", "tell me if Friend Bo
  messages"). She asked for phone numbers and asked the check about numbers, but WhatsApp lists chats by name, so it
  could never match. Fix: the tool says to ask about the name as they said it, never look up a number. The two watches
  were corrected by hand. Also: the WhatsApp window was then closed (app still running, no window), so the checks
  failed and she said once to leave it open — as designed. Asked the owner whether she may put the window back in the Dock herself.
- Owner allowed (00:58): when a watched app is running but its window was closed, Almost Human reopens the window without
  bringing the app forward and minimizes it into the Dock, then reads it (DockWindow.swift). An app that isn't running
  is never started; blocked apps are never touched.
- Checked live (01:03): the owner closed WhatsApp's window; the next check put it back minimized in the Dock
  ("window put back in the Dock"), read it, and nothing came to the front.
- Owner's try (01:23–01:30): "call me on any new WhatsApp message" rang, but only at the next 5-minute look (message
  about 01:24, call 01:29). Fix: app watches glance every 10 s when no time was given, and ask the brain only when the
  window's text changed since the last good check; the tool no longer suggests "default 5". Test:
  anAppWatchGlancesEveryFewSecondsUnlessTheyGaveATime.
- After the 10 s glance (01:39): glances were really 1–2 minutes apart. The window read is cut off after 3 s, so its
  text differed each time, every glance looked like a change, and every one asked the brain (20–30 s). Fix: the glance
  is the unread number on the app's Dock icon (one quick read of the Dock); a full look only when it changed, or once a
  minute (a message in an already-open chat may not change it).
- After the Dock-badge glance (01:54): the Friend Bo watch "fired" at its first full look though no new message was
  known: it was a "when" watch ("is there a new message from…"), which the chat list can seem to answer yes to.
  Fix: an app watch asked as "when" is kept as "new" (reports only what changed since the last look). Test:
  aMessageWatchOnAnAppLooksForNewThings. The owner's two watches were switched to "new" by hand.
- Owner's test (02:01): the message in the Friend Bo chat reached the owner on the Mac at 02:02:23 (~1 min+), from
  the once-a-minute full look; the Dock-badge glance never logged a change (maybe the message was sent from the
  owner's own account, which adds no unread number — not confirmed). Separately, 01:59:53 the Uncle Sam watch
  CALLED the owner with nothing new (his last message was 9 Dec): the brain judged "new" wrongly from two text blocks.
  Proposed (not installed yet, waiting for the owner's OK): decide "new" in code, line by line (AppLines), and only
  ask the brain about the new lines.
- Fix (owner said yes): "new" app watches decide what is new in code, line by line (AppLines); the brain is only asked
  whether the newly appeared lines answer the question, so an old chat can't set off a call. Full look every 20 s at
  most when the Dock number doesn't change. Tests: onlyLinesNeverSeenBeforeCountAsNew, blankAndRepeatedLinesAreIgnored.
- Owner's test (02:11): the test message was sent from the owner's own number, so WhatsApp shows it as "Your message".
  Both watches saw the new lines within ~20 s and correctly said it wasn't from either person. Not a bug: a message
  the owner sends never counts as one from someone else. Live check with a real sender still to do.
- Owner's Java lesson (12:09): it started with installing Java instead of what Java is; a follow-up "explain what Java
  is" got no drawing; the spoken words didn't show on the board. Fixes: the rule now says draw for every explanation
  (follow-ups too) and teach the idea before the setup; she speaks the drawing's lines word for word; the board follows
  her voice (SpeechQueue.clip + BoardSync), drawing each part and captioning the sentence as she says it; tutor levels
  Caveman (default) / Intermediate / Pro on the dashboard's new Tutor page.
- Owner: "the drawings are not coming" (13:08–13:12). Cause, from the log: she made 3–6 drawings at once for one
  answer (calls sent together), and each replaced the one before within milliseconds, so only the last one was seen
  while she spoke all of them. Fix: drawings from one answer become pages ("1 of 4"); the board shows the first and
  turns to the next when her voice reaches its words (or by time if they never match). The board now logs what it
  does ("board shown", "page queued", "turned to page", "drew part … as she said it").
- Claude's own test (13:27): with two drawings she spoke the second one's lines first, so the board turned straight
  to page 2 and page 1 was never shown. Fix: the board turns to whichever page her words are from, in any order; the
  tool result asks for every drawing's lines in the order the drawings were made. The board window can now be
  screenshotted or recorded (it holds a lesson, not her chat).
- Claude's screenshot test (13:44): a two-page for-loop lesson drew in step with her captions and turned pages
  correctly. Polish: the board was small (720 pt), so it now scales to about 60% of the screen; a long title is
  shortened instead of refused (a refusal cost a redo); code notes are asked for.
- Orb v2 (roadmap phase 3): the orb was a flat disc with a thick flat ring. Now: glass light (soft window, glint,
  light bent through the bottom right), depth toward the edge, a thinner rim, living ink inside that drifts when
  idle, rises when listening, swirls when thinking and pulses with her voice, and rings that leave her edge while she
  listens. Face, moods and personas unchanged. Renders: docs/design/orb-v2-before.png / orb-v2-after.png.
- Orb v2 (glass, living ink, ripples) was reverted at the owner's request ("go back to old one"). The before/after
  renders were removed with it. Ask what they want before trying another orb look.
- Correction to the line above: the owner did NOT want the old orb. They wanted the new orb kept, with the coloured
  glow around her and the rings removed, and a matte finish. Done: the aura and ripples are gone, the glass shine is
  gone; the body, ink inside, rim, face and the dots around her stay. Render: docs/design/orb-v2-matte.png.
- Owner: "make in black and white". The orb is now greys only, for every look (the Butler tie and Commander cap keep
  their colours; an error still tints the rim red). Render: docs/design/orb-v2-mono.png.
- Phase 4 (ordering), first step: Swiggy added to Connections (mcp.swiggy.com/food, browser sign-in; Swiggy's
  sign-in accepted Almost Human's 127.0.0.1 return address in a test on 11 Dec). Owner chose pay-by-scan: SwiggyRules forces
  UPI + QR on place_food_order, refuses cash, opens only a swiggy.com/.in payment page, asks yes before placing or
  confirming, hides delete_address. Swiggy stays offered for 8 requests after it is named (others: 2). Not yet tried
  with the owner's real account.
- 11 Dec 14:59–15:01, first live Swiggy test (owner answering): signed in fine; get_addresses → owner picked
  "the PG2" → search_restaurants → search_menu (first try failed, retry ok) → update_food_cart ×3 + get_food_cart.
  No place_food_order call. To check: the owner had to say "the first one" twice (15:00:26 got no action), and why
  three cart updates for one item.
- Phase 5 (website): new black-and-white matte site (website/): live orb (orb.js now matches the app: grey, no aura,
  ink inside), a live pencil board (board.js) with Caveman/Intermediate/Pro switches, drawn cards, scroll reveals,
  and a 20 s film (media/almost-human.mp4, made with the brag-slim recipe; source in docs/design/film). Old film.js removed.
  Not published: push only on "push it".
- Phase 5 correction (owner: the black-and-white redesign "looks like shit"): the old website is back (film.js demo,
  bento, looks, setup), with the matte grey orb and no rings round the hero orb. Added: a one-minute capabilities film
  (media/almost-human-film.mp4, source in docs/design/film/film.html) in the old site's style, a live pencil-board tile with
  Caveman/Intermediate/Pro, "Keeps watch and calls you" and "Orders food" tiles, and the real list of connections.
  Not published: push only on "push it".
- Website/film follow-up (owner: "a little faster, reduce speed"; check everything): film slowed 25% (81 s, music 80 BPM).
  Fixed: heading said "one minute"; Safety list said she asks before "Paying" while the food tile says she never pays
  (now "Placing an order or buying"); the watch tile now says the phone call needs her phone line; the film section
  now fades in like the others; play button moved off the poster title; file version tags so browsers load new copies.
  Orb left as it is (owner: "leave the orb").
- Notch and orb (owner picked option 18, 2026-12-11): quick turns show a black pill that grows out of the notch (eyes,
  voice line, a small card with what she heard and says); the board, cards, yes/no questions, the type box, notices and
  errors bring the orb down to the corner; clicking the pill brings the orb down until she sleeps. Settings, Voice,
  "Where she shows": Notch and orb (default) or Orb only. Rule in AlmostHumanCore `Presence.choose` (PresenceTests).
  Mic, Right Shift and wakeUp untouched. Tried live: a quick question showed only the pill (384x142 at the top
  centre); "draw me how a rainbow is made" showed the board and the orb came down as the pill closed.
- Eyes and words (owner, 2026-12-11): the notch pill's eyes now use the orb's face engine (eased blinks, slow glances
  when idle); the orb and the pill look straight ahead while the owner talks and while she talks (no glancing, no
  following the mouse, no sway). The voice line is eased. New switch: Settings, Voice, "Show what we say on screen"
  (on by default; off = voice only). Tests: OrbTests sheLooksStraight…, herBlinkIsSmooth…, PresenceTests wordsShow….
- Lesson notes (owner, 2026-12-11): after explaining (anything drawn) she asks "Should I save this as a note?"; only on
  a yes she calls `save_lesson` (AlmostHumanCore `Lessons`), which writes detailed markdown notes to
  ~/Documents/Almost Human Notes/Lessons/<topic>.md (same topic adds to the same note; secrets refused; stays in the folder).
  Dashboard, Tutor: a Notes list under the levels, newest first, click to read, "Open folder". Tests: LessonsTests.
  Tried live: "Explain what a Python list is", then "Yes, save it" saved "Python list.md" with summary, code, example
  and key terms, and it showed in the Tutor tab. Her spoken question itself is not in the log (replies aren't kept).

## BUG-47 follow-up — listening that adjusts to every mic volume, voice and room (owner's OK in words, 2026-12-11)
**Owner:** "the user cannot adjust the sound input… however the user talks, Almost Human should be able to listen and respond."
**Cause (seen):** one fixed loudness line (0.012). Today the room alone at input volume 29 read min 0.008, median
0.024, bursts to 0.08 (talk or a TV nearby; nothing playing on the Mac), so the old line never heard silence (30 s).
**Fix (installed):** `SilenceDetector(adaptive:)`, used by `TurnCoordinator.defaultDetector` (listening and yes/no).
Speech = 2.5 × the quietest quarter second of this listen (at least 0.003), everything heard re-judged as the room
turns out quieter (BUG-01 #7). End = 1.1 s of quarter-second averages under 2 × the room's usual level, never more
than half the owner's own voice. Talk-over (`CutInDetector`), Right Shift, wake: unchanged.
Tests: SilenceAdaptTests (12), old SilenceDetectorTests unchanged; `RealMicReplayTests` replays recordings when
ALMOSTHUMAN_MIC_DIR is set.
**Real mic, test voice from the Mac's speaker (recordings at input 20/29/50/80):** old never ended at 29, 50, 80 and cut
a soft sentence at 20; new ended 0.8–1.4 s after the sentence in all loud-voice cases and gave up correctly on room
alone. A voice softer than the room's talk still does not end (30 s cap), as before.
**Live (input 29, same noisy room):** first try ended 0.9 s after (transcription unclear); after the second change:
"capital of Japan" heard right but ended ~11 s after; "two plus two" heard right but at the 30 s cap. Not solved live
with the test voice, which reaches the mic about as loud as the room's own talk. Two fixes tried: stopped, told the owner.
**Next (needs the owner):** their own voice at normal distance; if still slow, Apple's voice processing (noise
suppression and automatic gain) on her mic, with the owner's OK.
**Owner tried it with their own voice (2026-12-11):** "Answers fast." Accepted. Voice processing not needed now;
keep it as the next step only if slow answers come back in a loud room.

## "What is time" opened the drawing board — FIXED (2026-12-11)
**Owner:** asked the time; she drew "Sun up, sun down…" on the board. **Log:** heard "So what is time? So what is
time?" (no "the"), then `draw` (flow). The drawing rule told her to draw for every "what is…".
**Fix:** `QuickAsk.isQuick` (AlmostHumanCore, plain rules): the time, date, day, weather, rain, battery, a bare "what is
time" included, with fillers like "so", "hey Almost Human" ignored. The `draw` tool refuses when the current request is
quick (AppModel passes `coordinator.heard`), and her rule says quick things get one sentence and a bare "what is
time" means the clock. Explanations ("what is time travel", "explain time zones", "how does weather forecasting work")
still draw. Tests: QuickAskTests. **Live:** "What is time?" heard right, spoken answer, no board.

## Slow answers and mishearing in a room with talk or a TV — voice cleanup on her mic (owner chose option 2, 2026-12-11)
**Seen:** the owner's last three questions each ran the full 30.00 s (`Decoding 0.00s - 30.00s`); one was heard as
"is the following you do you be in it". Thinking itself took 2–4 s. Cause: background talk never let the room go quiet.
**Fix (installed):** `MicCapture` opens ordinary listening with Apple's voice processing (same settings as the
talk-over `EchoCancelledMic`: automatic gain off, other audio not ducked). Measured on the real mic: room median
0.0012 plain vs 0.0002 cleaned; the Mac's own sound is removed. Opening takes 0.9 s (plain 0.3 s), so: it opens on its
own queue; on a fresh wake the pill appears when audio arrives (`TurnCoordinator.micReady`, at most 2 s); the
cleaned mic stays open 1 s after a stop, so the 8-second "keep listening" restarts reuse it with no deaf gap; if
cleanup can't start, the plain mic is used. Yes/no answers keep the quick plain mic. Longest listen 30 s → 20 s.
Two cleaned mics at once (warm listening mic + talk-over) both deliver on this Mac (tested).
Tests: PresenceTests (ears ready), TurnCoordinatorTests herEarsReady…, SilenceAdaptTests …TwentySeconds.
**Live:** Right Shift woke her, pill at about 1–1.5 s, listening continued past the 8 s points, Right Shift off.
**Not testable by me:** listening with a voice from the Mac's speakers (cleanup removes it). Owner's own voice decides.
**Undo:** `cleanMic: true` → false in AppModel.
**Owner (2026-12-11):** "ok this good" after trying the voice cleanup. Accepted.

## Wake and sleep sound with a trackpad tap — "Bubble" (owner's pick, 2026-12-11)
**Asked:** a minimal, unique, Apple-like sound and feel when Right Shift brings her up. The owner heard about 25
original candidates (none copied from other apps) and chose "Bubble": a soft round tone that rises with a small wobble
(wake) and falls (sleep). Files: `Resources/almost-human-wake.wav`, `Resources/almost-human-sleep.wav` (copied into the app by
`scripts/build-app.sh`); how they were made: `docs/design/sounds/`.
**How:** `Cue.on(wasAwake:isAwake:enabled:)` (AlmostHumanCore/Sound) decides; `Chime` (Almost Human) plays it and taps the trackpad
(two quick taps on wake, one on sleep — felt only with a finger on the trackpad; a Mac has no vibration motor).
Only hidden ↔ shown plays; listening/thinking/speaking changes don't. Settings → Voice: "Sound and trackpad tap"
(on by default; old settings files keep it on). No mic files touched; the cleaned mic removes the Mac's own sound.
Tests: PresenceTests herSoundPlaysOnlyWhenSheWakesOrSleeps, oldSettingsWithoutSoundKeepSoundOn.
**Owner (2026-12-11):** "Feels great." Accepted.

## A voice with nothing on the notch; menu-bar menu once did nothing (owner, 2026-12-11)
**Owner:** "the sound is coming… but on the notch the Almost Human is not showing up"; once the menu-bar logo's menu did not
open / Talk to Almost Human did nothing.
**Seen in the log:** 21:04:10 the owner turned her off; 21:04:11 the 9 PM pending-notes reminder (`sayUnprompted`,
held back since 21:00 because she was open) spoke at once, while she was hidden, so a voice played with no pill.
**Fix (installed):** while she says something on her own the pill comes out of the notch with her speaking look and
the words (`AppModel.saying` → `NotchShapeModel.alone`); nothing unprompted for 60 s after the owner puts her away
(`Unprompted.mayTalk`, AlmostHumanCore). Watch reports and finished agents use `tell()` and are unchanged.
Also: a quick off/on could let a late "open" land after "close" (`NotchPanel.grow` now opens only if still wanted).
**Menu:** not reproduced (macOS blocks test clicks from here). The log now records "menu opened" and "menu talk"
(with her state), so next time it shows whether the click reached Almost Human.
Tests: PresenceTests sheStaysQuietForAMinuteAfterBeingPutAway. No mic, hotkey or TurnCoordinator files touched.
**Still open (needs the owner's OK in words, TurnCoordinator is locked):** she keeps listening until Right Shift and
answers nearby talk ("He's in a minute", "What about you?", "I didn't say you anything, Almost Human"). Proposed: after she
answers, listen ~10 s for a follow-up, then go quiet.

## Pill one second late, and missing on other desktops / full-screen apps (owner, 2026-12-11)
**Owner:** "I hate that one second delay… it should exactly match the timing" and "from desktop 1 to desktop 2, from
app to app, Almost Human is not coming… it should be a universal notch pill."
**Cause 1 (seen in code):** the ears-ready wait chosen earlier today (option 2) held the pill until the cleaned mic
opened (~0.9 s, up to 2 s). **Fix:** the pill shows at the tap; the voice line stays dim until her ears are open.
`Presence.choose(earsReady:)` is kept but AssistantApp no longer waits on it.
**Cause 2 (likely, from how macOS works; not reproduced, I can't switch Spaces from here):** the dashboard opens at
launch and makes her a Dock app (`.regular`); macOS shows a Dock app's panels only on ordinary desktops, never over
another app's full-screen space (this Mac has several). **Fix:** she is a Dock app only while the owner is in the
dashboard; when they switch to another app she becomes a background app again (dashboard stays open behind).
No mic, hotkey or TurnCoordinator files touched. Owner to try: desktop 2 and a full-screen app.
**Owner (2026-12-11):** "correct" after trying it (rapid Right Shift taps 21:49:45–54 all followed). Accepted.

## Stuck "listening" after thinking: the mic went deaf (owner's OK in words, 2026-12-11: "Yes, fix the mic")
**Owner:** after listening → thinking, "the mic is not coming to listen anymore."
**Seen (macOS log, 21:51:17):** her cleaned mic reopened, and 0.5 s later AVAudioEngine logged "iounit configuration
changed > stopping the engine". `MicCapture` had no handler, so she showed "listening" with no audio arriving.
The trigger inside macOS was not reproduced (tried: a second cleaned engine, a sound right after reopening, Dock/
background app switches, a speaker sample-rate change).
**Fix (installed):** `MicCapture` watches `AVAudioEngineConfigurationChange` for its engine and, if someone is
listening, opens the mic again; three resets in 10 s → the plain mic. With nobody listening it just closes.
**Checked on the real mic** (scratch harness, engine stopped + notice posted as macOS does): old code 0 samples/s
for good; new code back to 16,000 samples/s within ~1.4 s, twice in a row. Install tests passed.
**Install note:** first install attempt stopped on an unrelated timing test (aBusyModelIsNotCutOff, passes 5/5 alone, busy Mac); second install passed all 787 and installed.
**Owner (2026-12-11):** "ok now every thing is good" after using it. Accepted.

## Dashboard redesign: black and white, 4 pages, Activity as a story (owner approved the design, 2026-12-11)
**Owner:** the dashboard was "cluttered, too much"; Activity "looks so odd, continuously logging". Asked for black and
white and a senior designer's arrangement. Design note: `docs/superpowers/specs/2026-12-11-dashboard-design.md`.
**Cause of the Activity noise (seen in the log):** it listed every note she makes for herself: 3,426 "watch checked",
2,978 "helper timing listening", and one row per tool step.
**Now:** sidebar Home · Activity · Tutor · Settings (the six old setting pages are a row of sections inside
Settings; old links like Settings… open the right section). Home: one inverted status card, three numbers, watches,
last 5 things + See all. Activity: `ActivityStory.moments` (AlmostHumanCore) makes one line per request ("Opened something,
then worked in an app · 3 steps · Done"), hides the bookkeeping, keeps a few that matter (a watch fired, she called
you, the evening reminder); today open, earlier days folded; filter All / Didn't work. Red only for failures.
**Not done as first described:** lines can't say "played the stream" because the log never keeps what you said
(privacy rule), so they name the kind of action instead.
Tests: ActivityStoryTests (6). No mic, hotkey or TurnCoordinator files touched. A blue "Get one" link in Brain is
still system blue.

## Logo in the dashboard and menu bar matches the app icon (owner, 2026-12-11)
**Owner:** "almost human logo it should exactly match like it is on the application."
**Was:** an SF Symbol hexagon grid in the sidebar, the menu bar and the Home card; the app icon is a purple tile with
seven rings. **Now:** the sidebar shows the app icon itself; the menu bar and the Home card draw the same seven rings
(`AssistantMark`, Sources/AlmostHuman/Dashboard/AssistantMark.swift; the menu bar one is a template image so macOS inks it for the bar).
Installed; waiting for the owner's look.
**Owner (2026-12-11):** "ok" after seeing the logo and the new dashboard. Accepted.

## Voice ID: she answers only the owner's voice (owner's OK in words, 2026-12-11: "ok lets do it")
**Owner:** she answered people nearby and videos ("He's in a minute", "What about you?"). The loudness filter was
dropped in favour of telling voices apart.
**How:** FluidAudio's speaker model (already a dependency; downloads once like her other models) turns speech into 256
numbers. Settings → Voice → "Only my voice" → Teach her my voice: five sentences read aloud (7 s each, her cleaned
mic), trimmed to speech, kept as numbers in `Application Support/Almost Human/voiceprint.json` (mode 600, never audio, never
in the repo). `VoicePrint` (AlmostHumanCore): cosine distance, limit set from how much the owner's own clips differ (clamped
0.25–0.6), closest clip wins. `TurnCoordinator.voiceGate` (locked file, owner's OK) runs beside Whisper; not the
owner → no reply, she keeps listening. Yes/no answers (plain `ask` mic), clips under 1.2 s of speech, no print, the
switch off, or any error → let through (never makes her deaf). Each check logs only "voice check: you / someone else"
and the distance (hidden from the Activity page).
**Measured on three computer voices × three sentences:** same voice 0.08–0.16, different voices 0.69–0.91 (limit
would sit near 0.25). Real voices, whispering, colds, and the TV are untested until the owner teaches her.
Tests: VoicePrintTests (8), TurnCoordinatorTests (2 gate tests). Dev check: `almost-human-cli voiceid a.wav b.wav …`.
**Undo:** turn the switch off in Settings, or "Forget my voice".
**Owner's first try (2026-12-11 00:14–00:16, five sentences):** five other voices (video / nearby) scored 0.72–1.04 and
were ignored; three of the owner's own scored 0.36, 0.49, 0.59 and were answered. The limit came out at 0.59, so the
owner's 0.59 was right on the edge. **Change (installed):** eight sentences in different ways of speaking (normal,
softer, faster, slower, tired, louder) so the summary of the owner's voice is steadier; limit ceiling 0.25–0.65.
Others seen so far start at 0.72. Owner to teach her again and watch "voice check" distances in the log.
**Owner taught her again with eight sentences (00:2x) and accepted ("ok great"):** limit 0.53; the owner scored 0.18,
0.26, 0.22 (was 0.36–0.59), other voices 0.75, 0.77, 0.89. A wide gap now. Voice ID accepted.

## "NVIDIA isn't responding" again and again → offline brain as last backup + "switch to your local brain" (owner, 2026-12-11)
**Seen:** both her brains were NVIDIA (main `nemotron-3.5-super-vl-120b`, backup `minimax-m3.1-flash`). The free shared
service slows in bursts (65 of 453 thinking spells > 8 s today; one 43 s; busy notices 6 on Dec 10, 15 on Dec 11).
After 20 s of silence she tried the backup, which was the same busy service, then said "NVIDIA isn't answering".
The network was fine (0.2 s to the NVIDIA host).
**Fix (installed):** (1) Router: while online the local brain is the LAST backup (main → fallbacks → local); at launch
the Mac's Ollama model is found and set as `routing.local` (now `ollama:qwen3:4b`; nothing downloaded). (2) Voice: "switch to
your local brain / offline brain / local mode" and "go back online" are decided in code (`BrainSwitch`, only direct
orders; questions about local models stay normal requests). Local mode = ONLY the local brain, never online; she says
so if Ollama isn't running. Home's status card shows "(offline)" in local mode.
**Checked:** `almost-human-cli probe ollama:qwen3:4b` → streams yes, tools yes, images no (so "look at my screen" needs the
online brain). Tests: BrainSwitchTests (3), RouterTests updated. No mic/hotkey files touched.
**Not done:** a Google (Gemini) key as a second online backup: the owner pastes their own key in Settings → Brain.
**Owner's try (00:30–00:43):** "Switch to your local brain" worked at once (00:39:08). But "So Almost Human, I want you to use your
offline brain" and "so I wanted to switch to your online brain main brain" were not recognised (the "I want you to / I
wanted to" start; "online brain main brain" has two words after "brain"), so they went to the slow local model, which
took ~2 minutes, and she stayed in local mode. **Fix (installed):** lead-ins like "I want(ed) you to", "can you", "let's",
"you should" and stacked words after "brain" are accepted; questions still aren't switches (3 more cases tested).
**Seen, not fixed:** in local mode "look at my screen" took 104 s (the local model can't see images). Local mode is for
simple talk; say "switch back to online" for screen work.
**Owner's second try (00:51–00:54):** the mic heard "brain" as "branding" / "brand" ("switch back to the online
branding"), so the switch back still wasn't recognised and she stayed offline. **Fix (installed):** "brand / branding / brane
/ bring" accepted after the switch words (tests added). Also seen: the offline model scheduled two `call_me` calls
(00:46, 00:53) from loose talk — the small model over-uses tools; online brain is safer for anything with actions.

## Online / Offline switch on Home and in Settings → Brain (owner, 2026-12-12)
Added `BrainToggle` (capsule: Online | Offline) in the Home status card and at the top of Settings → Brain, both calling
`AppModel.setOffline(_:)` (same effect as the voice command; says so if no local model exists). Voice switch confirmed working by the owner.
## Voice ID vs reels playing beside the laptop (owner, 2026-12-12)
Log 00:56–00:59: ten checks "someone else", distances 0.76–1.06 while the owner spoke over reels. Owner alone: 0.20–0.48;
reels alone earlier: 0.72–0.89. So voice mixed with reel audio looks like a stranger's voice and the two cannot be told apart by distance alone.
**Voice ID over reels — experiment (computer voices, mixed in a file):** me alone 0.09–0.19; a reel at half my loudness → me
0.33–0.47 (passes); a reel as loud as me → 0.57–0.83 (fails), and the mix then matches the *reel's* voice (0.03–0.11), so
teaching her in noise would let that reel through instead. Loudness is the only thing that separates them; voice ID can't fix equal-loud overlap.
**Change (installed):** "patient" look: two turned-away tries within 60 s → the next passes if the distance is ≤ 0.85
(`VoiceCheck.patientLimit`); logged as "voice check: you (patient)". Cost: a reel can get through after two rejections.
Owner can still switch "Answer only my voice" off. To check with real use: distances in the log while reels play.
**Owner's reel test (01:13–01:14):** 0.35 pass, 0.63 and 0.80 turned away, 0.53 pass: three tries. Patient look now after ONE
turn-away within 60 s, limit 0.70 (was two, 0.85). Reels alone were 0.72+ so most are still ignored. Owner's words over loud reels are also misheard (not a voice-ID issue).

## Rebrand to Almost Human; name, he/she/they and voice chosen by the owner; Butler/Commander removed; new website (owner, 2026-12-12)
**Owner:** new domain myalmosthuman.online; app, website and GitHub all become Almost Human; no fixed female assistant; remove
Butler and Commander; the wake name is whatever the user names it; study voiceos.com and make an original site.
**Built (committed, NOT yet installed):** `PersonaSettings` gets `name` (empty until chosen; `displayName` falls back to "Almost Human"),
`pronoun` (she/he/they) and `introduced`; a first-run "Meet your assistant" sheet and Settings → Voice → "Your assistant" (name,
referred to as, voice grouped feminine/masculine). `Called.current` feeds every place that stripped "hey <name>" from the owner's
words; `WakePhrase` matches any name, one word or several (touches the locked Audio folder, with the owner's words as the OK).
Look (Calm/Commander/Butler) removed everywhere; old config files still load. Whole code base renamed: modules AlmostHumanCore/Mac/CLI,
app AlmostHuman, bundle `ai.almosthuman.app`, data folder `Application Support/Almost Human`, keychain service `ai.almosthuman.keys`,
`Documents/Almost Human {Notes,Agents,Skills}`, chimes, scripts (`.signing-id` untracked file keeps the existing signing certificate).
**Before the first install:** move the data folders and copy the saved keys to the new keychain service (one password box), or the new app starts empty.
macOS will ask again for Microphone, Speech, Accessibility, Screen Recording (new bundle id). Tag `mic-locked-v1` still points at the old paths: install with `MIC_CHANGE_APPROVED=1`; move the tag only with the owner's OK.
**Website:** old Lara site, film and orb scripts removed; new plain HTML/CSS/JS (name, pronouns and voice live on the page; the demo uses the visitor's name). No download exists yet, so the button points to the owner's GitHub profile. Not published anywhere.
**Study:** voiceos.com (dictation + agent app, "point and ask", privacy panel, testimonials, YC badge). Not copied: no testimonials, stats or badges (none exist for this product).

## Website redone on a new visual system; capability record added; notch not showing in the renamed app (owner, 2026-12-12)
**Owner:** the first website "looks like shit"; "what is Kai?"; build it like the reference site's look (theme, lettering, gradients), with the
product's own data from the whole history, not only this session; write a record of everything it can do so later work reads it.
**Done:** `docs/CAPABILITIES.md` (every capability from day one, with accepted/built status; read it before writing any site copy). Website rebuilt
(white page, near-black navy text, heavy tight headline, soft sky gradients, glass pill button, very round cards, mono footer; own touches: a live
notch + orb demo that types a message and waits for a yes, eyes that follow the pointer, tabbed scenes, watch/helper/phone mini-screens, a name-pronoun-voice
shaper, privacy panel with an Online/Offline switch, the full capability wall, a day-by-day timeline). No invented people or numbers. The name box starts
empty; nothing is pre-filled. Checked in the browser pane at 1440 px and 390 px (no sideways scroll).
**Notch (open, not fixed):** Right Shift shows the orb, not the notch, in the new app. Findings: the notch panel exists (layer 26, 384x142, top centre);
Presence chooses the orb when any "big" reason is set (status line, helper news, error, question, card, board). Since the install the log shows the
WhatsApp watch failing every 20 s ("app not readable": Accessibility is not granted to the new app yet) and the app asking macOS for permission every 5 s,
so a status/error reason is the likely trigger. Not proven: no way to press Right Shift from here, so what the orb says on screen is the missing fact.
No code changed for it.

## 2026-12-12 — Website rebuilt as `site/` (Astro) from the owner's PRD
- Owner gave a PRD and chose: name Almost Human, main button "Join the waitlist", domain myalmosthuman.online, look = the reference site's white/navy/sky-gradient theme (no orange), no recordings (film built in the browser, labelled illustration), install allowed.
- Built `site/`: tokens, waveform orb, hero scripted moment, proof strip (real numbers only), demo with chapters, command ticker, scroll-scrubbed 5-stage pipeline (mobile stepper), bento, under the hood, open source, waitlist form + Cloudflare function, /docs, /changelog, /lab, SEO, OG image, robots, sitemap.
- Not done / needs owner: GitHub CLI (`gh`) is not installed, so the repository was NOT renamed; waitlist needs a KV binding; contact email not given (footer links GitHub issues); Lighthouse and phone-trace checks not run here; real recordings not made.
- The earlier `website/` folder is kept untouched for reference.

## The pill must come out whatever else is showing (owner, 2026-12-12)
**Owner:** "Anything it should come out. It should be universal."
**Cause (seen in code):** `AppDelegate.showPresence` shrank the pill whenever the orb came down (any status line, error,
notice, question, card or board).
**Fix (not installed yet):** while she is awake in "Notch and orb" the pill stays out and the orb comes as well
(`Presence.pill`). Test thePillIsOutWheneverSheIsAwake; all 808 tests passed. No mic, hotkey or TurnCoordinator files touched.
**Also 2026-12-12:** from 13:44 the built-in mic failed to start in FluidVoice and in her (macOS error 1937010544 from
13:46); the owner's Mac was restarted about 13:53.
**Correction, 2026-12-12:** the owner does not want the pill while the orb is down. The change above was undone and never
installed. Rule: whenever the pill is the thing showing, it must be visible over every app, desktop and full screen.

## The pill stuck on one desktop after a full-screen app (owner, 2026-12-12) — FOUND
**Owner:** "it should be universal… it should be seen on anything", "a full-screen app".
**Reproduced on the Mac:** a fresh app had the pill on every desktop; after TextEdit left full screen the pill's window
belonged to desktop 1 only, so it did not follow to desktop 2. A small test app with the same panel settings did the same.
**Cause:** `.stationary` in the panel's collectionBehavior. Without it the panel gets all desktops back (test app, 3 runs).
Setting the behaviour again, or cycling it, did not help.
**Fix (not installed yet):** `Panels.everywhere` (no `.stationary`) for the pill and the orb; test
herPanelsFollowTheOwnerToEveryDesktopAndFullScreen; all 808 tests passed. No mic, hotkey or TurnCoordinator files touched.
Still to check in the installed app: the same full-screen steps, and how the pill looks in Mission Control and during a swipe.
**Installed and checked, 2026-12-12 14:2x:** after TextEdit left full screen the pill's window was still on every desktop
and full-screen space, and showed on the next full-screen app and on desktop 2 (window server check; the pill is hidden
from screenshots). Still not checked: Mission Control, how it looks during a swipe.
