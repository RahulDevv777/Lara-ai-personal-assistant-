# Looks with voices — design (M5)

Status: **approved by the owner 2026-12-05.** Source: `2026-12-02-almost-human-assistant-design.md` ("several characters for
the orb, each with its own voice and style"). The owner chose looks with voices over better voices only or online
voices (2026-12-05).

## Intent
The owner picks how Almost Human looks, sounds and talks. She stays Almost Human.

## The three looks

| Look | Orb | Voice | How she talks |
|---|---|---|---|
| Calm (default, today's) | teal, slow breathing, exactly as now | `af_heart`, speed 1.0 | as now (persona settings) |
| Commander | red, sharp quick pulses | `bm_lewis`, speed 1.05 | short and firm, no jokes |
| Butler | gold, slow gentle rings | `bm_george`, speed 0.95 | polite and formal |

## Behaviour
- Settings → Voice → **Look**: choose one. The orb, voice, speed and talking style change at once, with no restart.
- The voice picker and speed slider stay; changing them keeps the look's orb and talking style. One voice record,
  as now.
- **Hear it** (the button that was already there) plays one sample line in the chosen voice. It works only while Almost Human is off, so
  she can't hear herself and answer; the line never says her name.
- Her name, "Hey Almost Human", Right Shift, safety rules and the questions she asks are the same in every look. Focus mode's
  fixed lines stay as they are, spoken in the chosen voice.
- A saved settings file without a look reads as Calm.

## Things to know
- A voice not yet on this Mac (Butler's here) is fetched once from the internet by the voice engine, the first time it
  is used. Nothing of the owner's is sent. If it can't be fetched, she says the voice didn't load and the owner can
  pick another look.
- The first sentence after switching can be a few seconds late while the voice loads.
- The talking style depends on the model, so it varies.

## Safety
No change to the mic or Right Shift files.

## Approaches
| | How | Trade-off |
|---|---|---|
| **A, chosen** | Three fixed looks using the local voices | Simple, private; only these three |
| B | Only clearer voice names and Hear it | Orb unchanged |
| C | Online Google voices | Spoken text goes to Google, needs internet, limits |

## Not doing
Switching looks by voice, new names or wake words, making your own look, online voices.

## Done when
Tests pass three runs; on the owner's Mac each look shows its orb, sounds different and talks differently, Hear it
plays without waking her, and going back to Calm is exactly as before.
