# Skill files — design (M4)

Status: **approved by the owner 2026-12-05.** Source: `2026-12-02-almost-human-assistant-design.md` ("skills: use, save"). The owner
chose teaching by voice, then, after trying the shortcuts that already exist (M4.7), asked for skill files too.

## Intent
Longer ways of doing things, kept as text files the owner can read, edit and add. Shortcuts stay as they are.

## Behaviour
- Folder `~/Documents/Almost Human Skills`, one skill per `.md` file. The file name is the skill's name; the text is the steps.
- Teach: "learn a skill called morning start: …". More steps later: "add to morning start: …" (one spoken request is
  limited by the mic's end-of-speech rule, so long skills are built in pieces or typed into the file).
- Run: "do morning start", "run morning start", "do the morning start skill". Only a whole request counts.
- "What skills do you have?" lists them. "Forget the skill morning start" moves the file to the Trash.
- She carries the steps out afresh with her ordinary tools; nothing is replayed by code.

## Safety
- A skill that is new or was changed other than by the owner teaching it by voice: she asks once, "Run the changed
  skill <name>?", before first using it. This covers hand edits and a file planted by anything else.
- Saved by voice only from the owner's own words (the shortcut rule). Passwords, keys, bank and ID details are refused
  (`MemoryFilter`, unchanged); a file containing them is not used.
- Sends during a skill ask first, as with shortcuts. Delete, pay, overwrite and risky commands ask as always.
- Up to 50 skills, 4000 characters each; a longer file is not used, and she says so.
- A turn that teaches or runs a skill teaches her nothing else. Skill text never enters the activity log or the repo.

## Approaches
| | How | Trade-off |
|---|---|---|
| **1, chosen** | Files beside shortcuts; the run phrase is matched in code, the file's text goes to the model that turn | Predictable; the owner says "do" or "run" and the name |
| 2 | The model sees the names and decides which file to read | Looser wording; may skip it or pick the wrong one |
| 3 | Turn shortcuts into files | One system; risks a feature already accepted |

## Not doing
Learning skills on her own, saving "what we just did", installing skills from the internet, a settings screen, any mic
or Right Shift change.

## Left to the builder
Exact wording of her lines and the accepted ways of saying the commands (tested with several natural phrasings).

## Done when
Tests pass three runs; on the owner's Mac: teach a skill by voice, run it, open and edit the file, run it again and get
the one question, forget it. Shortcuts still work. Mic lock ok.
