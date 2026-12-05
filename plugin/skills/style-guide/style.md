# Default style: realistic 3D explainer short

A starting point. Copy it to `.explainer-shorts/style.md` in your project and make it yours.

## Format
- Vertical 1080x1920, 30 fps, H.264 + AAC.
- Length 30 to 50 seconds. Never over 60 unless the topic truly needs it.
- One question, one answer. No intro, no "in this video".

## Rules
- The hook is the first sentence AND the first shot, both inside the first second. It's a "what if" or "what happens when" question with a concrete, slightly uncomfortable image (for example: "What happens if you swallow a magnet?").
- Second person: "you" are in the story. Show a person the viewer can picture as themselves.
- Explain with the camera, not with text on screen. Go inside things: x-ray fades, cut-aways, macro close-ups.
- A new shot every 2 to 3 seconds. Average shot length under 3.5 seconds.
- Every factual claim in the script has a source you can name. Simplified or slowed-down depictions are allowed but must stay true to how it actually works.
- Captions: 1 to 4 words at a time, centred in the lower-middle third (clear of the platform buttons), bold sans-serif, white with a dark outline, the key word highlighted in one accent colour.
- Voice-over: calm, clear narrator, about 2.5 to 3.2 words per second. Mixed to about -14 LUFS, peaks under -1 dBTP.
- End on the payoff or a twist, then cut. No "subscribe" outro.

## Preferences
- Realistic but clean: soft studio light (three-point), shallow depth of field, AgX colour with medium-high contrast.
- Camera moves: slow push-in on reveals, orbit to show an object from all sides, impact shake on hits, hard cuts between ideas.
- Sound: a subtle whoosh on cuts, real-world sound effects on every action, low background music under the voice.
- Colours: neutral greys and skin tones, with one saturated accent for the thing being explained (red for danger, blue for cold, and so on).

## Script shape (about 100 to 130 words)
1. Hook question (1 sentence).
2. Set-up: what happens first, shown in 2 to 3 shots.
3. Escalation: what happens next inside the body/object, 3 to 5 shots, getting closer.
4. Turn: the surprising part.
5. Payoff: the answer, in one short sentence.

## Rules for the checker
```json
{
  "target_duration_s": [30, 50],
  "max_avg_shot_s": 3.5,
  "hook_caption_by_s": 1.0,
  "max_caption_chars": 32,
  "max_words_per_second": 3.2,
  "target_lufs": -14.0
}
```
