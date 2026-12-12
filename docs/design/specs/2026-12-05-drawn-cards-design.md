# Drawn cards — design (M5)

Status: **approved by the owner 2026-12-05.** Source: `2026-12-02-almost-human-assistant-design.md` ("Drawn cards beside the
window"). The owner chose five kinds on 2026-12-05: table, bars, timeline, parts, simple maths.

## Intent
When something is easier to see than hear, Almost Human draws it in a small card beside her bubble and says one short line.

## Behaviour
- "Compare these in a table", "chart my meetings this week", "show my day", "break down my budget", "work out 18% tip
  on 2400".
- One card at a time, in its own window beside the bubble. It stays until closed (its ✕), replaced by the next request,
  or Almost Human is turned off. It never takes the keyboard from the app in front.
- A card taller than the screen keeps its title and ✕ in place and scrolls.
- It only shows. No links, buttons that act, pictures or web content.

| Kind | Shows | Limit |
|---|---|---|
| Table | a title, column names, rows (also used for numbered steps) | 5 columns, 10 rows |
| Bars | names with numbers, bar lengths drawn from the numbers | 10 bars, no negatives |
| Timeline | a time or date and what happens, in the order given | 12 entries |
| Parts | a whole and its parts, each with its share; amounts add up in code | 10 parts |
| Simple maths | sums with + − × ÷ % and brackets; **Almost Human's code works out each answer** | 8 lines |

- Too big or badly formed: no card; she says it in words and says why.
- Table, bars and timeline show what she found or was told, as true as her spoken answer. Only the sums are
  calculated by code.

## Safety
- Showing only, so no question first; works with "Let Almost Human act" off.
- The log gets the kind of card and how it went, never what is on it.
- Background agents, jobs and helpers can't draw cards.
- No change to the mic or Right Shift files.

## Approaches
| | How | Trade-off |
|---|---|---|
| **A, chosen** | A `card` tool with fixed kinds, drawn natively | Looks consistent, easy to test; only these kinds |
| B | The model writes a small web page | Any shape; unpredictable looks, harder to keep safe |
| C | The model writes text art in the bubble | Least work; ragged and cramped |

## Build order
Table first with the card window, then bars, timeline, parts, maths. Tests for each; one install when all five pass,
asked first.

## Not doing
Maps, flow diagrams, formula typesetting, saving or exporting cards, history of cards, colours or themes to choose.

## Done when
Tests pass three runs; on the owner's Mac each of the five draws correctly, ✕ closes it, the app in front keeps the
keyboard, and the bubble behaves as before.
