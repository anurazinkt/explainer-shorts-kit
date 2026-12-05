---
name: style-guide
description: The channel's visual and storytelling rules for 3D explainer shorts (hook, pacing, shots, lighting, captions, sound). Read it before writing a script or building a scene, and use it to create or update a creator's own style from their best videos.
---

# Style guide

Every short this plugin makes follows one style file. The default lives next to this skill in `style.md`. A creator's own version lives in their project at `.explainer-shorts/style.md` and always wins.

## Before any script or scene

1. Look for `.explainer-shorts/style.md` in the current project. If it exists, read it. If not, read `style.md` from this skill folder.
2. Treat every line under **Rules** as a hard rule, and every line under **Preferences** as a default you may break only with a reason you state.
3. If the style file has a **Rules for the checker** JSON block, save it to `.explainer-shorts/rules.json` so the `style-check` skill measures the same numbers.

## Make a creator's own style (from their videos)

Use this when someone says "learn my style", "copy my style from these videos", or "set up my style".

1. Ask for 3 to 5 links or files of their best shorts. Ask which one performed best.
2. For each video, write down: total length, the exact hook (first sentence and first shot), number of shots and the average shot length, camera moves used, lighting mood and colours, caption font/size/position/colour, words per second of the voice-over, music and sound effects, and how it ends.
   - With local files you can measure: `ffprobe` for length and frame rate, and the `style-check` script for shots, loudness and pace.
   - With links only, ask the creator to describe or upload them. Don't guess numbers you didn't measure.
3. Write `.explainer-shorts/style.md` using the same headings as the default `style.md`. Mark anything you inferred rather than measured with "(estimate)".
4. Show the creator the file and ask them to correct it. Their corrections are final.

## Updating the style

When the creator says a short "doesn't feel like my channel", ask what's off, then edit their `style.md` so the next short gets it right. Keep the file short: rules, not essays.
