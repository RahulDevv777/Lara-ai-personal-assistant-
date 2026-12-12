# Screen helper (M4.10) Implementation Plan

> Executed in this session, one step at a time, each installed and checked on the Mac before the next.

**Goal:** A longer task done in the owner's apps, on command or at a set time, stopped by their touch.
**Spec:** `docs/design/specs/2026-12-03-helper-design.md`

## Global constraints
- No change to `Session/TurnCoordinator.swift`, `Audio/`, `Hotkey/` (mic lock). Normal requests behave as before.
- Install only with `scripts/install.sh`. If her events can't be told from the owner's, or a new macOS permission is
  needed, stop and tell the owner.

## Step 1: proof of telling the owner's touch from hers
**Files:** create `Sources/AlmostHumanMac/Hands/TouchWatch.swift`, `Tests/AlmostHumanMacTests/TouchWatchTests.swift`;
modify `Sources/AlmostHuman/AppModel.swift` (wrap `operate`).
- `TouchWatch.note(sourcePID: Int64?)`: hers when it equals Almost Human's process id; anything else, or unknown, is the owner's.
- Watched: key down, mouse buttons down, scroll. Not mouse movement. Same kind of global monitor as the Right Shift
  key, so no new permission is expected.
- `TouchWatch.wrap(tool, watch:, settle:, report:)`: counts during one call; every other part of the tool unchanged.
- Log: notice `touch check` with the numbers `hers` and `owner` only. No keys, characters or places.
- Tests: the two are told apart; unknown counts as the owner's; counts are per call; the wrapped tool keeps its
  question, check and result, and a call that throws is still counted.
- Owner's check: hands off → hers > 0, owner = 0; one tap during a wait → owner ≥ 1.

## Step 2: helper on command (detailed 2026-12-04, owner: asked for step 2)
**Files:** create `AlmostHumanMac/Helper/HelperPlan.swift` (the owner's words → task and apps; `HandRules`),
`AlmostHumanMac/Helper/Helper.swift` (restricted tools, its own loop, the report), `Tests/AlmostHumanMacTests/HelperTests.swift`;
modify `Hands/StepRunner.swift` (optional rules), `Hands/MacDriver.swift`, `Hands/TouchWatch.swift`,
`Session/AgentBrain.swift` (an intercept), `Almost Human/AppModel.swift` (start, stop, waiting).
- Start is code only: the owner's words begin with "take over". No model decides it, so no page can. No app named: she
  asks. A password, command-window or settings app named: refused. "What did the helper do?" repeats the last report.
- AppModel puts Almost Human away, says "Taking your mouse and keyboard. Hands off until I say done.", waits a second, arms the
  touch watch and runs the helper in a task it can cancel. 30 model steps, 60 calls, 5 minutes, no history, facts,
  know-how or learning; no one to ask, so anything that would ask is refused.
- Tools: open (an allowed app; an address only if the owner said it, in an allowed app), inspect and operate (an allowed
  app by name, never "front"), notebook add.
- `HandRules`, checked before the call and again on the app really found, and the front app after every step: only named
  apps; no clicks at points; keys limited to plain navigation keys and command A, C, N, T, F, Z; browsers: no Return,
  line breaks or command T, N, and text only into fields inside the web page; chat and mail apps: no Return or line
  breaks; code editors: scroll and wait only; no typing into a password field.
- Stop: the owner's key, modifier (so Right Shift), click or scroll; "Hey Almost Human"; the 5 minutes. A Right Shift tap that
  stopped her does not also open her.
- While it runs: jobs, scheduled messages and unprompted speech wait. Her last line never says her name.

## Step 3: helper at a set time (detailed 2026-12-04, owner: asked for step 3)
**Files:** create `AlmostHumanCore/Jobs/TimedHelpers.swift` (table `helpers`, 5 waiting, 10 runs a day, 10-minute lateness,
removed or moved on before it is handed over), `AlmostHumanMac/Helper/HelperWhen.swift` (the time, read by code),
`AlmostHumanMac/Helper/HelperRequest.swift` (the owner's words → now / at a time / list / cancel / say; the yes-or-no),
`AlmostHumanMac/Helper/TimedHelperRunner.swift` (due → warn → hands still → check → take → start), `Tests/AlmostHumanMacTests/TimedHelperTests.swift`;
modify `AlmostHumanMac/Memory/…` schema in `AlmostHumanCore/Memory/MemoryStore.swift`, `Almost Human/AppModel.swift`.
**Rules:** a "take over" with any time in it never starts now: it is scheduled from a time at its head, or she says how
to say it. No model tool adds one. The question starts "Schedule this take over" and is put straight to the confirmer.
Right Shift or "Hey Almost Human" during the warning drops that run.

## Review focus
- Her own typing counted as the owner's → she would stop herself.
- The owner's tap missed during her typing → she would not stop.
- A `front` target that resolves to an app not named (step 2).
- A click that brings another app forward (step 2).
- A long `type` step that ignores a stop (step 2).
