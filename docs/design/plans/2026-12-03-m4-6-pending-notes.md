# M4.6 Pending notes — plan

Spec: docs/design/specs/2026-12-03-pending-notes-design.md. One task.

- `Notebook`: `add(info:)`, `pending()`, `done(words:all:)`, evening setting in `Application Support/Almost Human/evening.json`,
  `eveningMessage(now:calendar:)`, `eveningSaid(now:calendar:)`; tool actions pending, done, evening.
- `Briefing.make(pendingNotes:)`; `AppModel` checks once a minute and speaks only while hidden and quiet.
- Tests first: `NotebookTests`, `BriefingTests`.

Review focus: ticking the wrong line; speaking twice or over a conversation; a note edited by hand.
