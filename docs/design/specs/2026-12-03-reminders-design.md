# M4.3 — Lists and reminders with snooze (design)

Status: approved by the owner 2026-12-03 ("Yes, build it"). Task know-how, earlier numbered M4.3, moves later.

## What the user can say
| Say | She does |
|---|---|
| "Add milk and eggs to my shopping list." | Adds to the Shopping list in Apple Reminders, creating it if needed |
| "What's on my shopping list?" | Reads only that list |
| "Tick off milk." | Marks it done |
| "What do I have due today?" | Today's and overdue reminders |
| "Snooze the call mom reminder for 30 minutes." / "till tomorrow 9" | Moves its time and alert |
| "Delete the eggs reminder." | Asks first, then deletes |

## Rules
- Everything lives in the user's own Apple Reminders; no list or name is built in.
- Only delete asks. Tick off and snooze run when asked.
- A delete names the reminder in the question, and removes only a single reminder with exactly that title (and that id, if one is given).
- Words that match several open reminders change nothing; she asks which.
- A repeating reminder is not snoozed (that would move the whole series); she says so.
- Dates are parsed in code. No new window. The mic is not touched. Calendar events are still never edited or deleted.

## Approaches
Extend the existing `reminders` tool (chosen: one tool, one path) or add a separate lists tool (two ways to do the
same thing) or keep Almost Human's own list store (would not reach the iPhone).
