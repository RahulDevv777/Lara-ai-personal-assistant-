# Almost Human Ink: drawings, a look of her own, and ordering (roadmap and design)

Date: 2026-12-11. Status: waiting for the owner's approval.

## Intent: why

The owner wants Almost Human to stand out from Jarvis-style assistants, so that someone seeing her for the first time says
"that's different."
- Today she only talks: an explanation comes with no picture.
- The orb and the cards (table, bars, timeline, parts, maths) look ordinary.
- She can't order food or things.

The owner handed every design decision to Claude ("I'm leaving it on you"). VoiceOS (YC) was named only as an
example of a clean website and screen-aware assistant, not as something to copy.

## Goals

- **Drawings that explain.** When she explains something or answers a doubt, she draws while she speaks: flow
  diagrams, cycles, trees, comparisons, timelines, and simple stick-figure scenes. The drawings are minimal, clean and
  beautiful.
- **One identity, called "Ink".** The orb, the cards, the drawings and the website all share one material, so Almost Human is
  recognisable at a glance.
- **Ordering.** She finds the food or item, fills the cart, and reads the order back. The owner places it.
- **Website.** The website gets refreshed in the same identity, as clean as VoiceOS's.

## Non-goals

- No AI-generated images or pictures. They are slow, cost money, can't be drawn stroke by stroke, and are never
  minimal.
- No 3D, and no avatar or human face beyond the orb's own little face, which stays because it is hers.
- No drawing for quick answers that don't need one, such as "what time is it".

## Anti-goals (failure even if it works)

- Clip-art, cartoon wobble or a "whiteboard video" look.
- A drawing that covers the owner's work and can't be dismissed instantly.
- Drawings that lag behind her voice, or finish long before she does.
- Ordering that pays or presses the final order button. The standing rule stays: **Almost Human never pays and never presses
  the final order button.**

## The signature idea: the orb is the pen

Every other assistant shows an orb, then a separate text box. Almost Human's orb *draws*:

1. A thin filament of light leaves the orb, crosses to a dark glass slate, and draws the diagram one stroke at a time.
2. Each part is drawn as she says its words. While she says "the water evaporates", the arrow up from the sea draws
   itself and the word "evaporates" lights up under it.
3. When she finishes, the filament returns to the orb. The drawing stays until the owner closes it or asks something
   else.

```
                ╭──────────────────────────────────────────────╮
   ( ◕‿◕ )~~~~~~│   How rain forms                             │
     orb   ink  │                                              │
                │        ☁  ←───── condenses ─────╮           │
                │        │                         │           │
                │      falls                   evaporates      │
                │        ↓                         │           │
                │   ～～～～～～ sea ～～～～～～～～～╯           │
                │                                              │
                ╰──────────────────────────────────────────────╯
                  thin lines of light on dark glass; one accent colour
```

### The Ink style

- **Strokes:** a single 1.75 pt line with a soft glow, steady with slight pen pressure (thicker in the middle of a
  stroke, tapering at the ends), never wobbly.
- **Colour:** one colour per persona, taken from the orb. Calm uses violet light, Commander coral and Butler gold. Text
  is soft white, with the accent colour only on the part being spoken.
- **Type:** SF Pro Rounded for labels, and New York (serif) for the title only.
- **Space:** generous empty space, at most about 9 parts per drawing, and one idea per drawing (a craft rule from
  explainer animation).
- **Motion:** each stroke eases in and finishes at the pace of her voice. A light "settle" plays when a part
  completes. Reduce Motion shows parts fading in instead of drawing.

## How it gets built: approaches

| | Approach | Trade-off |
|---|---|---|
| **A, chosen** | The brain describes *what* to draw (parts, links, what to say for each). Swift code does all of the layout and drawing natively. | Crisp, instant, offline and free, with one consistent style. The model never invents positions; code owns them, the same rule as dates in LifeDesk. Only the shapes we build exist. |
| B | The brain writes SVG/HTML, shown in a web view. | Any shape is possible, but positions come out messy, the style is inconsistent, it is slower, and it gives the "generic AI" look we're avoiding. |
| C | AI image generation. | Slow, costs money, can't be animated stroke by stroke, and not minimal. |

### The drawing kinds (phase 2)

The brain gets one tool, `draw`, which takes a kind plus a short list of parts, each with what she says for that part:

1. **flow:** steps with arrows. Example: how a bill becomes law.
2. **cycle:** a loop. Example: the water cycle.
3. **tree:** parts of a whole, or a hierarchy.
4. **compare:** two or three things side by side. This replaces the comparison table.
5. **timeline**
6. **sequence:** who sends what to whom. Example: how a payment works.
7. **scene:** stick figures with a few props from a small built-in set (person, phone, laptop, house, car, sun, cloud,
   money, document, server, heart, clock). Example: explaining a concept with a story.
8. **plot:** a simple chart or graph. This replaces bars.

Maths keeps its own card, redrawn in Ink.

- Layout is deterministic Swift code: rows, rings, trees and lanes, with automatic spacing.
- If the brain's description doesn't fit, she says so and answers without a drawing, rather than drawing a mess.

### Where it appears

- **Board:** for "explain…", "how does…", "why…", "teach me…" and "draw…". A large slate fades in at the centre of
  the screen, and the screen behind it dims slightly and blurs.
- **Card:** for quick answers that need a picture (a quick comparison, a small chart). It is drawn beside the orb,
  in the same place cards appear today.
- **Closing:** Right Shift, Esc, or "close it" closes either one.
- **Replay:** "again" replays the drawing.
- **Focus:** neither one takes the keyboard from the app in front.

### Keeping it in step with her voice

- Kokoro, her voice, doesn't report the timing of each word. So the time each part is spoken is estimated from its
  words and her speaking speed.
- The estimate is re-aligned whenever she starts a new sentence.
- If her voice falls behind, the drawing waits. If the drawing falls behind, it speeds up.

## Orb v2 (phase 3)

- It keeps her face, the personas and the eyes that follow the mouse.
- The glass is refined: real refraction at the rim, and a slowly moving ribbon of ink inside it.
- The ink reacts to each state:
  - **Listening:** the rim ripples with the owner's voice.
  - **Thinking:** the ink swirls slowly.
  - **Speaking:** the ink pulses with her syllables.
  - **Drawing:** the filament leaves the orb.
- **Unprompted lines** (watch updates while she is hidden): a thin line of her colour draws along the top of the
  screen under the menu bar, instead of the full orb popping up.
- None of this touches the locked mic, Hotkey or TurnCoordinator files. It is drawing only.

## Ordering (phase 4)

- **Swiggy first.** Swiggy has an official connection for AI assistants (an MCP server, launched January 2026) for
  food, Instamart and Dineout. Almost Human already supports MCP connections.
- **The flow:**
  1. "Order my usual biryani from Paradise."
  2. She searches and builds the cart.
  3. An **order card** is drawn in Ink: the items, the restaurant, the total, the delivery time and any coupon applied.
  4. She reads it back.
  5. On the owner's "yes", she opens Swiggy straight at checkout, and **the owner taps Place order / Pay.**
- **Zomato, Zepto and Amazon:** next, through their connections if they offer one. Otherwise Almost Human's screen hands fill
  the cart and stop at checkout.
- **Never:** she never enters card numbers or UPI PINs, and never pays.
- **Possible later change:** some of these services can now take payment inside an AI chat (Razorpay agentic
  payments). Using that would change the owner's own standing rule. It needs the owner's explicit decision and stays
  out of this roadmap.

## Website (phase 5)

- The same Ink identity.
- **Hero:** the live orb drawing a small diagram while a caption types what she says.
- **Below:** three short sections (she talks, she draws, she does), a short "what stays on your Mac" privacy section,
  and the download.
- **Feel:** clean and quiet like VoiceOS's site: lots of space and one accent colour.
- It builds on the existing `website/` folder (which already has `orb.js`).

## Order of work

1. **Ink foundation:** the style tokens, the slate (board and card), the stroke engine with drawing in time to her
   voice, and the existing five cards redrawn in Ink.
2. **Explain with drawings:** the `draw` tool, the 8 kinds, the layout, the stick-figure set, and choosing between
   board and card.
3. **Orb v2**, including the pen filament.
4. **Ordering:** Swiggy, the order card and the checkout hand-off.
5. **Website refresh.**

Phases 1 and 2 come first because they are the biggest gap ("the visuals are zero") and everything else reuses Ink.
Each phase gets its own detailed plan, and the owner tries it before the next phase starts.

## Left to the builder

- Exact spacing, glow radius and timing curves, tuned by eye on the owner's screen.
- Exact Swiggy tool names, read from its connection when it is added.
- Where the board sits on a second screen: the screen the orb is on.

### Owner's decision on ordering (11 Dec 2026)

Swiggy's connection has no "open the cart in the app" step: its last step either places a cash-on-delivery order or
creates an order waiting for UPI payment with a QR code. The owner chose **pay by scan**: after reading the cart back
and the owner's clear yes, Almost Human calls `place_food_order` with UPI and a QR code, opens Swiggy's payment page, and the
owner scans and pays in their own UPI app. Fixed in code (`SwiggyRules`): never cash, never a UPI app tap, only
Swiggy's own payment page is opened, placing and confirming always need the owner's yes, deleting addresses is never
offered. Cart changes need no yes (they spend nothing). Almost Human still never pays.
