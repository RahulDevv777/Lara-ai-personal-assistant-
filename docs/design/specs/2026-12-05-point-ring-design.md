# Point and circle, one ring — design (M5)

Status: **approved by the owner 2026-12-05.** Source: `2026-12-02-almost-human-assistant-design.md` ("Show: point and draw"). The owner
chose one ring (2026-12-05).

## Intent
When the owner asks where something is or how to do it, Almost Human shows it on the real screen instead of only describing it.

## Behaviour
- "Show me where to …", "where is the … button?": she finds one button, link, field or menu in the front window (or a
  named app), draws a ring round it, and says in one line what it is.
- The ring fades after about 8 seconds. It also goes on the next request, on the next ring, and when she is turned off.
- Clicks pass straight through it. She does not click, type or move anything by pointing.
- Not found, no place known, off screen, or covered: she says so and draws nothing. No guessing from pictures.
- One ring at a time.

## Safety
- Password apps and secret windows: never (the existing hands-off rule).
- Looking and drawing only, so no question first; works with "Let Almost Human act" off.
- The ring is left out of her own screenshots. The log gets the tool and how it went, not window text.

## Approaches
| | How | Trade-off |
|---|---|---|
| **A, chosen** | One ring on a control found through Accessibility | Simple and exact; apps that hide their controls can't be ringed |
| B | Step trail that waits for each click | A walk-through; must watch clicks; more to go wrong. Possible later |
| C | The model guesses a spot from a screenshot | Works anywhere; can ring the wrong thing |

## How (builder's call)
A new `point` tool beside `inspect`, using the same finding by visible words (`TextMatch`) and the control's screen
frame. A small click-through window draws the ring on whichever screen holds it.

## Limits found while building
- The menu bar at the top of the screen is not part of a window, so it isn't ringed.
- "Covered" means another app's ordinary or floating window is over the spot; a sheet inside the same app is not checked.

## Not doing
Arrows, labels, trails, drawings, cards, any mic or Right Shift change.

## Done when
Tests pass three runs; on the owner's Mac: a button ringed in the right place in two apps, on both screens if there are
two; a click goes through; a thing that isn't there draws nothing.
