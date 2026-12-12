# M4.5 — Notes folder (design)

Status: approved by the owner 2026-12-03 ("A folder of notes", over Apple Notes).

- `~/Documents/Almost Human Notes`, plain text files, made the first time it is used. Each user gets their own, empty.
- Say "Note down: …" → added to a note (named by the user, else Inbox). Adds only: never overwrites or deletes.
- "What do my notes say about …?" searches the notes and `raw/`; "read my … note"; "what notes do I have?"
- `raw/`: the user drops their own material there. Almost Human reads it, her file tools can't change it.
- `RULES.md`: the user's standing instructions for notes. Lines go with each request; lines starting with # are
  ignored. Almost Human's file tools can't write it, so nothing she reads can plant a rule. Rules never loosen safety (code).
- Passwords, keys, card and ID numbers are refused. Secret-named files are never read.
- A note's text goes to the online model only when she reads or searches it. Notes teach her memory nothing.
- Changed by the owner's choice: a plain "make a note" (the M3 check) now goes to this folder. Apple Notes stays
  available when the user asks for it by name. A shell command that changes things still asks.
- The skills subfolder from the product design comes with the skills step. Mic files untouched.
