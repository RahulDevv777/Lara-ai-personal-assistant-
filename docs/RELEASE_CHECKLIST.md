# Release checklist — run in full before every install

A version is installed only when every line passes. If one fails: don't install, add the finding to `BUGS.md`.
Known exceptions until fixed (tell the owner before installing): R3 and R6 (BUG-02); M5 may blink once and
M7 does not pass in the locked mic version (BUG-01, BUG-06).

## R — Release checks (automated or one command)

- [ ] **R0 Mic lock (BUG-01).** `scripts/check-mic-lock.sh` passes (`install.sh` runs it first).
- [ ] **R1 Clean tree.** `git status` shows nothing uncommitted (or only what this release includes).
- [ ] **R2 All tests, 3 runs.** `scripts/install.sh` runs `swift test` three times and refuses on any `✘`.
      Every BUGS.md entry lists its tests; all of them are in this run. Fix flaky tests' timing, never skip them.
- [ ] **R3 Stable signature (BUG-02).** After building:
      `codesign -dv build/Lara.app 2>&1 | grep -E "Authority|Signature"` → shows the stable identity, **not** `Signature=adhoc`.
- [ ] **R4 Models offline (BUG-03).** After launching the new build, within 1 minute:
      `/usr/bin/log show --info --last 2m --predicate 'process == "Lara" AND subsystem == "ai.lara.app"' | grep "Loaded models in"` → present.
      (It is an Info line: without `--info` it never shows, and it doesn't stay in the log long.)
      And no `huggingface.co` request: `/usr/bin/log show --last 2m --predicate 'process == "Lara"' | grep -c huggingface.co` → 0.
      Model folder exists: `ls ~/Library/Application\ Support/Lara/huggingface/models/argmaxinc/whisperkit-coreml/`.
- [ ] **R5 Brain answers.** `.build/debug/lara-cli run "What's 2+2?" "List my Desktop"` → both answered, each under 10 s.
- [ ] **R6 No permission prompts (BUG-02).** After install, the TCC log shows no "Failed to match existing code requirement":
      `/usr/bin/log show --last 5m --predicate 'subsystem == "com.apple.TCC"' | grep -c "Failed to match existing code requirement for subject ai.lara.app"` → 0.
      Judge by the line times: only lines stamped after the install count (`--start` has returned earlier lines).

- [ ] **R7 No new crash (BUG-16).** `find ~/Library/Logs/DiagnosticReports -name 'Lara*' -newermt "<install time>"`
      → nothing, right after the install and again before the next one.

## M — On the owner's Mac (can't be automated; do them or ask the owner, and record the result)

Watch the orange mic dot at the top of the screen during each step.

- [ ] **M1 Right Shift on (BUG-01).** Tap Right Shift → orb appears and mic dot ON within 1 s.
- [ ] **M2 One request (BUG-01, BUG-10).** Say "What time is it?" → when you stop talking the dot goes OFF,
      she answers out loud in full sentences, then the dot comes back ON.
- [ ] **M3 Ten in a row (BUG-01).** Ten different short requests, back to back. Every one answered; the dot
      goes OFF while she works and ON while she waits, every time.
- [ ] **M4 Off means off (BUG-07).** Tap Right Shift while she is (a) listening, (b) thinking, (c) speaking →
      everything stops within 1 s, dot OFF, nothing restarts by itself for 30 s.
- [ ] **M5 Silence (BUG-01).** Tap Right Shift, say nothing for 60 s → dot stays ON, steady, no blinking.
      Then ask something → heard in full and answered.
- [ ] **M6 Long job (BUG-05).** "Open Safari, go to Alibaba and search ladies' dresses" → done or a spoken reason within 90 s.
- [ ] **M7 New command wins (BUG-06).** Ask something that makes her ask yes/no; answer with a different
      request instead → she drops the first job and does the new one.
- [ ] **M8 Sending (BUG-09).** Text a contact by iMessage → sent, no question. WhatsApp to a contact → sent,
      no question. Email → she shows address and text and waits for yes.
- [ ] **M9 After reinstall.** Quit Lara, open it again → M1 and M2 pass with no permission prompt and no
      "getting my ears ready" longer than a few seconds.

## Record

Write the date, version (`VERSION`), commit and which M-steps passed into `docs/verification/` before telling the owner it's ready.
