---
name: style-check
description: Check a finished vertical short against the style guide before publishing (size, frame rate, length, loudness, pacing, hook timing, caption length and speech pace). Use after rendering, or when someone asks if a video is ready to upload.
---

# Style check

Measures a rendered short with ffmpeg and prints PASS, WARN or FAIL for each rule.

## Run it

```
python "<this skill folder>/scripts/style_check.py" shorts/<slug>/final.mp4 --srt shorts/<slug>/captions.srt --rules .explainer-shorts/rules.json
```

- `--srt` is optional but needed for the hook, caption and pace checks.
- `--rules` is optional. Without it the defaults are used. The style guide's "Rules for the checker" block is the place to change numbers.
- `--json` prints the results as JSON.
- Exit code 0 = no failures, 1 = something failed, 2 = bad input or ffmpeg missing.

## What it checks

| Rule | Default |
|---|---|
| Resolution | exactly 1080x1920 |
| Frame rate | at least 24 fps |
| Length | under 180 s (Shorts limit); 25 to 60 s is the sweet spot |
| Codec | H.264 |
| Loudness | -14 LUFS +/- 2, true peak under -1 dBTP |
| Pacing | average shot under 3.5 s (cuts found by scene detection) |
| Hook | first caption within 1 s |
| Captions | at most 32 characters each, no captions after the video ends |
| Speech pace | at most 3.6 words per second |

## After the check

- Fix every FAIL before publishing. Explain each WARN to the creator and let them decide.
- Scene detection counts hard cuts. Slow cross-fades may not count, so a WARN on pacing for a video with many dissolves is expected.
- Then look at the video yourself as a viewer: is the hook clear with the sound off, is anything floating or clipping, is any caption hidden behind the platform buttons?
