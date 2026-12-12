# Scheduled messages — plan

Spec: `docs/design/specs/2026-12-03-scheduled-messages-design.md`. Locked mic files untouched. Built in session, tests first.

- `AlmostHumanCore/Jobs/Outgoing.swift`: `Outgoing(id, channel, name, handle, subject, text, time, days, next)`;
  `MemoryStore.addOutgoing/outgoing/cancelOutgoing/takeDueOutgoing(now:calendar:) -> (Outgoing, late: Bool)?`
  (removed or moved on before it is returned; late = over 600 s); text must be made of the owner's words of this turn or
  the two before; at most 5; `isTimedSend`; `OutgoingGuard.wrap(tools, store)` turns a `reminders` add during a timed
  send into a refusal. A timed send marks `send_message` to ask first.
- `SafetyGate`: new category `.scheduledSend` asks whatever Settings say.
- `AlmostHumanMac/Apple/ScheduledSend.swift`: tool `scheduled_message` (add/list/cancel). add needs an exact number or
  address in `recipient`; a name is looked up and handed back first. The question is built from the arguments;
  `run` checks the name owns the number. `deliver` sends the stored values through `send_message`'s own code;
  WhatsApp only if the screen is unlocked and no key or click for 60 s.
- Wiring: AppModel (tool, guard, due check before anything else in the 20 s loop, spoken afterwards, log number only);
  `schedule` refusals and hold name the new tool; never learned as know-how; "forget everything" clears.

Review focus: a send with no yes; sending something other than what was read back; a double send; a timed request
sent at once or turned into a reminder; the recipient or text in the log.
