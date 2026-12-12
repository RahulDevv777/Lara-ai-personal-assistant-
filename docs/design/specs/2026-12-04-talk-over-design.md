# Talking over Almost Human, and answers that come back — design (M4.12)

## Intent (owner, 2026-12-04)
A researched answer should be spoken back, and the owner should be able to cut in midway and take it from there — like a live voice agent.
The owner gave the OK to change the locked mic for this, and asked that no earlier mic bug comes back.
This moves "talking over her while she speaks" (PRD §8) into scope. Design §5.6 already names echo cancelling.

## Measured on the Mac before building (built-in speakers and mic, full volume)
| | Mic while she speaks |
|---|---|
| Ordinary mic | hears her sentence word for word (loudness p90 0.10) |
| Apple voice processing, automatic gain **on** | her words gone, but room noise boosted to look like speech |
| Voice processing, automatic gain **off** | her words gone; leftover loudness p90 about 0.02; other talk in the room still heard |
Started in the middle of a sentence: ready in 0.7–0.9 s, her voice unaffected, pause and resume work, no burst of
echo at the start. Not measured: headphones, other Macs, the owner's own voice level.

## Behaviour
- The ordinary listening mic is **unchanged**. A second "interrupt mic" (voice processing, gain off) is on only while
  she is speaking and the thinking is finished, so a running job can never be cut off by noise (BUG-01 #20).
- Speech loud enough for 0.3 s pauses her. When it ends it is transcribed:
  - fillers, noise, a single stray word, or her own words coming back → she carries on where she was;
  - "stop", "wait", "hold on" → she stops and listens;
  - anything else → she drops the rest and answers it. The model is told what she was saying when cut off.
- A finished researcher's findings are **spoken**, when Almost Human is hidden or listening with nobody mid-sentence, and can be
  talked over. If she was hidden, she listens once afterwards and goes away if nothing is said (BUG-07).
- Right Shift stops everything, as before.
- Setting "Let me interrupt her by talking", on by default. Off: exactly the old listening behaviour.
- Visible change: the orange mic dot is on while she speaks an answer.

## Approaches
| | Approach | Trade-off |
|---|---|---|
| **Chosen** | Keep playback and listening mic as they are; add a second mic only during speech | Smallest change to accepted code; measured to work |
| B | One always-on voice-processing engine for listening and playback | Rewrites the accepted mic; gain boost breaks the silence detector |
| C | A cloud live-voice model (speech to speech) | Real barge-in, but needs a cloud key, sends audio off the Mac, second brain (M5 "call mode") |

## Changed after driving the real mics (BUG-46)
- A fixed bar failed in a noisy room. The bar is now the higher of 0.025 and twice the room's recent level; each pause
  for nothing raises it, and after three she stops listening for that answer. A pause lasts at most 15 s.
- Replies with under 60 characters left to say don't open the second mic: opening and closing it takes about a second.

## Not covered
Interrupting while she is still thinking or running tools (Right Shift does that). Talking over reminders and other
unasked lines.
