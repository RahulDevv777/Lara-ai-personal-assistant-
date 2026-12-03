# Lara — bugs (read at the start of every session)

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
| N11 | Burn time and credits re-reading everything or looping on tests | Read the five project files, then only what the task needs |
| N12 | Answer with long or technical text | Short: what I changed / what I updated / what to do now, click by click |
| N13 | Delete or rewrite bug history | Only add; change a status with a date and the evidence |
| N14 | Build the next milestone on an unchecked one | Owner says the current one is OK first |

---

## BUG-01 — Right Shift / mic / listening breaks (returned 7 times) — FIXED and LOCKED (owner accepted 2026-12-02)

**Resolution (2026-12-02, night):** `8d7bc80` (restore of the 9:20 PM design) was reported still broken.
`b883ad0` put the listening code back to `8ade9e3` (5:24 PM). The owner: this is exactly the version they need.
Saved as git tag `mic-locked-v1`. **Do not edit** `Session/TurnCoordinator.swift`, `LaraMac/Audio/`, `LaraMac/Hotkey/`
without the owner's clear OK. Restore with:
`git checkout mic-locked-v1 -- Sources/LaraMac/Session/TurnCoordinator.swift Sources/LaraMac/Audio Sources/LaraMac/Hotkey`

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
**Root cause:** `scripts/build-app.sh` signs ad-hoc (`codesign --sign -`) unless `LARA_SIGN_ID` is set. Each
build has a new signature; macOS ties permissions to it. Evidence: TCC log "Failed to match existing code
requirement for subject ai.lara.app and service kTCCServiceMicrophone" at 22:11 and 22:22.
**Fix:** create one stable self-signed code-signing identity once ("Lara Dev"), always build with it, never ad-hoc.
**Verify:** checklist R3 (`codesign -dv` shows the identity, not `adhoc`) and R6 (no permission prompts after install).
**Seen again 2026-12-02 23:19 and 23:23:** `look` failed with "Screen Recording permission is off for Lara".
**Next:** fix before the next install (ask the owner; it adds a certificate to their keychain).
**Update 2026-12-02 (owner said "Yes, add it") — FIXED-NOT-INSTALLED:** self-signed certificate "Lara Dev" created in
the login keychain (valid 10 years; key usable by codesign; not added as a trusted root). `scripts/build-app.sh`
now always signs with it, never ad-hoc, and fails if the built app has no certificate requirement.
Checked: `build/Lara.app` → `identifier "ai.lara.app" and certificate leaf = H"0e67a5eb…"`; the installed app is still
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
**Fix (ffdbad8):** model copied to `~/Library/Application Support/Lara/huggingface`, loaded offline
(`download: false`), one load at a time. `lara-cli ears`: 2.1 s offline (first compile after the move: 161 s, once).
**Verify:** test `whisperLoadsFromLarasOwnFolderWhenPresent`; checklist R4 (log `Loaded models in`, no huggingface.co request).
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

## BUG-13 — Password apps can be opened and looked at — OPEN (found 2026-12-02 in the log, M2 #12)

**Symptom:** at 23:48:07 `open Passwords` succeeded. `look Passwords` failed only because no window was visible.
Later, on request, Lara asked before quitting it. What she said aloud is not logged.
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
**Update 2026-12-03 — installed 00:09 (`5e56856`), awaiting the owner's re-check** (owner: "the bug 14 has really failed" — "hello from Lara" never appeared).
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

**Symptom:** asked to message a person, Lara opened WhatsApp, found them, and also sent the text in a group they are in.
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
for the number. Lara can no longer send to WhatsApp groups at all.
One older expectation was changed because the owner changed the rule: submittingKeysAskOnlyInEmail (WhatsApp "Send" click).
**Verify:** WhatsAppGuardTests (4 of 5 checks failed on the old code); M3 #10 on the Mac, then check no group got it.
**Related:** BUG-09 (sending: wrong chat) — came back through this path.

## BUG-16 — Lara crashes when pressing a keyboard shortcut — installed 2026-12-03 01:00, watching for crashes (found 2026-12-03 in the crash reports)

**Symptom:** at 00:30:01, while editing an email in Safari (`cmd+a`), Lara crashed (`Lara-2026-12-03-003006.ips`).
The step never finished in the activity log; her next activity is a new session at 00:30:39. Not reported by the owner.
**Root cause (crash report):** `MacDriver.usLayout()` reads the keyboard layout (`TISGetInputSourceProperty`) off the
main thread; macOS stops the app (`dispatch_assert_queue_fail`). Runs for every letter shortcut with cmd/ctrl/option;
it did not crash every time.
**Fix:** none yet; needs the owner's OK (proposed: do that one read on the main thread). **Verify:** a test or checklist
step pressing shortcuts repeatedly; no new Lara report in `~/Library/Logs/DiagnosticReports`.
**Owner's OK (2026-12-03):** "fix the bug 16, but do not change anything in the architecture or anything that is working."
**Plan:** only `MacDriver.usLayout()`: run it on the main thread. Key table, US-layout refusal and the rest unchanged.
**Update 2026-12-03 01:00 (`e49a227`):** `usLayout()` is now `@MainActor`; the compiler refuses a call that skips the
main thread. The old failure is shown by the crash report, not by a test (it was intermittent and would kill the test
run). Test: keyboardLayoutCanBeAskedFromABackgroundTask. After install: no new crash report so far.
**FIXED** only after days of normal use with no new Lara `.ips` (checklist R7).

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
as well, which can be taken for Lara's spoken reminder. **Root cause:** the model treats "remind me" as both.
**Fix (owner: "Yes, fix it"):** the `reminders` tool refuses, in code, to add a reminder whose title is about pending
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
owner's ears: the system log hides Lara's own lines, so it can't confirm this.
**Same area:** BUG-10.

## BUG-30 — Asking to forget a how-to note is itself given the note — OPEN, minor (log, 2026-12-03 15:29)
**Symptom:** none seen: she forgot it as asked and did not do the task. **Root cause:** the forget request shares
words with the note, so it counts as alike. **Fix:** none yet; needs the owner's OK (proposed: give no hint when the
request is about forgetting or listing).

## BUG-31 — Saved key shown as missing until Lara was quit and reopened — fixed, installed 2026-12-03 21:09, watching (owner, 2026-12-03 evening)
**Symptom:** "api key is missing" in the running app (installed 15:47); after quitting and opening Lara the key was
there. The Keychain item had not changed since 2026-12-02. Which screen or sentence showed it was not captured.
**Cause (likely, not proven):** `CachedKeys` (`Sources/Lara/AppModel.swift`) also remembers a failed Keychain read,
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
