---
description: Make a vertical 3D explainer short from one idea, in your style, with two stops for your approval
argument-hint: "<topic or what-if question>"
---

Make a vertical 3D explainer short about: $ARGUMENTS

Follow these stages in order. Keep a short progress list for the creator.

1. **Style.** Use the `style-guide` skill. If the project has no `.explainer-shorts/style.md`, tell the creator the default style is being used and that they can run the style setup later.
2. **Script.** Use the `explainer-script` skill to write the hook, script, shot list and sources into `shorts/<slug>/`. **Stop and wait for approval.**
3. **Check the tools.** Make sure the Blender MCP server is connected (try getting the scene info). If it isn't, tell the creator to open Blender, press N in the 3D viewport, open the "MCP for Blender" tab and click "Start MCP Server", and to run `doctor.ps1` from the kit if that fails.
4. **Voice.** Make the narration from `narration.txt`. If the blender-shorts-agent plugin is installed, use its voice step (local voice, no key needed). Otherwise ask the creator for a voice file or a voice tool they use. Get word timings, and write `captions.srt` with 1 to 4 words per caption.
5. **Scene.** Use the `shot-library` skill to build each shot in Blender with the Blender MCP server, using MPFB for people and the kit's downloaded assets for skies and materials. Render one still per shot and look at each before animating.
6. **Preview.** Render a fast preview (EEVEE, preview size), add the voice, captions and sound effects with ffmpeg, and show it. **Stop and wait for approval.**
7. **Final.** Render the final frames, then build `shorts/<slug>/final.mp4` with ffmpeg: H.264, AAC, 1080x1920, loudness normalised to the style's target (`loudnorm=I=-14:TP=-1.5`).
8. **Check.** Run the `style-check` skill on `final.mp4` with `captions.srt`. Fix any FAIL, then report the result with the file path, a suggested title, a description that lists the sources, and the asset credits from the kit's `CREDITS.md`.
