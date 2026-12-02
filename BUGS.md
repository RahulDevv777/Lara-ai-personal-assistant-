# Lara — bugs (read at the start of every session)

Every bug the owner hit or a review found: **symptom → root cause → fix → how to verify**.
Never delete an entry. A bug is "verified" only by its test (automated) or its on-Mac step in
`docs/RELEASE_CHECKLIST.md`. The full dated log of every fix (#1–#30) is in `docs/bug-history.md`.

Status: **OPEN** (not fixed), **FIXED-NOT-INSTALLED** (in git, not on the owner's Mac), **FIXED** (installed and checked).

---

## BUG-01 — Right Shift / mic / listening breaks (returned 7 times) — OPEN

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

**Verify:** RELEASE_CHECKLIST M1–M5 (on the Mac). Tests: RightShiftTapTests (all), TurnCoordinatorTests:
fullTurnSpeaksAndListensAgain, silenceKeepsListeningUntilRightShift, silenceDoesNotRestartTheMic,
aBusyAppDoesNotRestartAWorkingMic, deadMicIsRestarted, noiseIsIgnoredAndSheKeepsListening, toggleHidesWhenVisible.

---

## BUG-02 — macOS permissions reset on every rebuild — OPEN

**Symptom:** after every update, macOS asks again for Microphone, Accessibility, Screen Recording, Speech…;
features silently fail until he re-grants (e.g. `look` failing, mic not hearing).
**Root cause:** `scripts/build-app.sh` signs ad-hoc (`codesign --sign -`) unless `LARA_SIGN_ID` is set. Each
build has a new signature; macOS ties permissions to it. Evidence: TCC log "Failed to match existing code
requirement for subject ai.lara.app and service kTCCServiceMicrophone" at 22:11 and 22:22.
**Fix:** create one stable self-signed code-signing identity once ("Lara Dev"), always build with it, never ad-hoc.
**Verify:** checklist R3 (`codesign -dv` shows the identity, not `adhoc`) and R6 (no permission prompts after install).

## BUG-03 — Speech model (WhisperKit) re-downloads / fails at launch — FIXED-NOT-INSTALLED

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

## BUG-05 — Stuck "thinking" / loops that never answer — FIXED

#11, #12, #18, #23. Causes: no deadline on the model; yes/no waiting forever; retrying after "no"; no turn budget.
Fixes: model handover after 20 s of real silence; questions end after 12 s; one "no" ends the job; stop after 3
failed steps or 90 s with a spoken reason. **Verify:** AgentLoopTests silentModelTimesOutInsteadOfHangingForever,
silentModelHandsOverToTheBackup, aBusyModelIsNotCutOff, afterNoNothingElseIsTriedOrAsked, repeatedFailuresStopAndExplain,
aTurnHasATimeLimit; YesNoTests unclearAnswersCountAsNoInsteadOfWaitingForever; TurnCoordinatorTests aQuestionCantHangOnADeadMic. Checklist M6.

## BUG-06 — New command lost during a yes/no question — FIXED

#17. Anything not yes/no was thrown away. Now: it's a "no" and becomes the next command.
**Verify:** aNewCommandDuringAQuestionIsKept, takeOverStopsTheOldJobAndStartsTheNewOne, somethingElseIsANoAndANewCommand. Checklist M7.

## BUG-07 — Talking after stop / turning herself back on — FIXED

#4, #28. Old speech after Stop; a failure message reopening the mic after Right Shift off; questions while off; echo.
**Verify:** stopWhileSpeakingCancels, stopAfterFirstSentenceSilencesTheRest, offStaysOffAfterAFailedTranscription,
noQuestionsAfterOff, herOwnVoiceTailIsIgnored, micPausedWhileSpeaking. Checklist M4.

## BUG-08 — Secrets and dangerous commands — FIXED

#3, #9, #14, #15, #24. Read a backup-codes file; password apps reachable; shell tricks reading keys/deleting;
shell/AppleScript hangs. Fixes: PathRules by name, bundle-id blocks, shell allow-list, Spawn runner.
**Verify:** SafetyTests (all), ShellToolsTests (all), HandsToolsTests passwordAppsBlockedByBundle, ScriptTests longScriptOutputDoesNotDeadlock.

## BUG-09 — Sending: asks too much / wrong chat / wrong number — FIXED (WhatsApp/Slack need on-Mac check)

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
