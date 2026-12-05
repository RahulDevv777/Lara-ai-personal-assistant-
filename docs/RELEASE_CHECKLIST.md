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

## M-agents — Questions from an agent (from the first version with an agent that asks)

- [ ] The question shows whole on the card; a real mouse click on **Yes** is taken (check the log: "agent said yes");
      **No** and **Stop** leave things undone.

- [ ] "Organize the <made-up folder>": card shows the moves; **Yes** moves them and MOVES.md lists them; a second run
      answered **No** moves nothing.

- [ ] "Read the <made-up folder> and write a summary": card lists the files; **No** writes nothing; **Yes** writes a
      document holding the facts, including one only in the PDF.

- [ ] After a long session (a few busy requests in between), "What did I ask you about at the start?" is answered.

## M — On the owner's Mac (can't be automated; do them or ask the owner, and record the result)

Watch the orange mic dot at the top of the screen during each step.

- [ ] **M1 Right Shift on (BUG-01).** Tap Right Shift → orb appears and mic dot ON within 1 s.
- [ ] **M2 One request (BUG-01, BUG-10).** Say "What time is it?" → when you stop talking the dot goes OFF,
      she answers out loud in full sentences, then the dot comes back ON. (With "Let me interrupt her" on, in a longer
      answer the dot is also on while she speaks.)
- [ ] **M3 Ten in a row (BUG-01).** Ten different short requests, back to back. Every one answered; the dot
      goes OFF while she works and ON while she waits (and during longer answers, see M2), every time.
- [ ] **M4 Off means off (BUG-07).** Tap Right Shift while she is (a) listening, (b) thinking, (c) speaking →
      everything stops within 1 s, dot OFF, nothing restarts by itself for 30 s.
- [ ] **M1a Seen (BUG-44).** After that tap her bubble is visible at the bottom right (window not 0 by 0).
- [ ] **M1b Quick (BUG-47).** Say one sentence and stop: the answer starts within a few seconds, not after 30 s.
      Note the input volume.
- [ ] **M5 Silence (BUG-01).** Tap Right Shift, say nothing for 60 s → dot stays ON, steady, no blinking.
      Then ask something → heard in full and answered.
- [ ] **M6 Long job (BUG-05).** "Open Safari, go to Alibaba and search ladies' dresses" → done or a spoken reason within 90 s.
- [ ] **M7 New command wins (BUG-06).** Ask something that makes her ask yes/no; answer with a different
      request instead → she drops the first job and does the new one.
- [ ] **M8 Sending (BUG-09).** Text a contact by iMessage → sent, no question. WhatsApp to a contact → sent,
      no question. Email → she shows address and text and waits for yes.
- [ ] **M9 After reinstall.** Quit Lara, open it again → M1 and M2 pass with no permission prompt and no
      "getting my ears ready" longer than a few seconds.
- [ ] **M10 Background agent.** "Research quiet keyboards in the background and write me a report" → one short answer,
      a panel at the top right showing it working, later a spoken "your researcher is done", and report.md in
      Documents → Lara Agents. The panel must have a visible size (it once came up 0 by 0).
- [ ] **M10a Her bubble (BUG-44).** Tap Right Shift → the bubble is visible at the bottom right; ask for a long answer →
      it grows to show it and shrinks again; a second tap hides it.
- [ ] **M12 Focus.** (Each nudge in one focus is sterner; "add <a site> as my distraction" works too.) "Add <a video site> to my distractions" → "focus for 2 minutes". Open Notes: silent. Open that site
      in Safari: one line after about 10–15 s; also with an app added to the list. Try once with her put away and once
      listening. "Stop focus" ends it; at time up she says one line. The activity log holds no names or addresses.
- [ ] **M11 Talking over her (BUG-46).** Ask for a long answer ("tell me three things about quiet keyboards, in
      detail"). (a) Stay quiet → she says all of it, at most a brief pause. (b) Talk over her with a question → she
      stops and answers it. (c) Say "stop" over her → she stops and listens. (d) Tap Right Shift over her → dot OFF,
      nothing restarts. (e) Settings → turn "Let me interrupt her by talking" off → she behaves as before.
- [ ] **M13 Skills.** "Learn a skill called morning check: open Calendar, then open Mail" → a file in Documents → Lara
      Skills. "Do morning check": both happen. Edit the file, "do morning check": one question with the new steps; No
      runs nothing, Yes runs it, and the next time nothing is asked. "Forget the skill morning check" asks, then the
      file is in the Trash. The shortcuts still work.
- [x] **M14 Pointing ring.** (owner, 5 Dec; second screen not reported) With Mail or Safari in front: "show me where the <button> button is" → one red ring round
      the right button, one spoken line, gone after about 8 seconds. A click goes through the ring. Same in a second
      app (and on a second screen if there is one). Something that isn't there: she says so and draws nothing.
- [ ] **M15 Drawn cards.** With another app in front, ask for each: "compare tea and coffee in a table", "chart
      3 meetings Monday, 1 Tuesday, 5 Wednesday", "show a timeline: 9 call, 1 lunch, 5 gym", "break down a budget:
      rent 12000, food 6000, other 6000", "work out 18 percent tip on 2400 on a card". Each card appears beside the
      bubble, numbers right, one short spoken line. Typing still goes to the app in front. ✕ closes it; a new
      request replaces it; turning her off closes it. The bubble behaves as before.

## Record

Write the date, version (`VERSION`), commit and which M-steps passed into `docs/verification/` before telling the owner it's ready.
