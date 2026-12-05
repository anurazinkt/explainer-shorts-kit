---
name: explainer-script
description: Write a hook-first script and shot list for a vertical 3D explainer short (30 to 50 seconds) that follows the creator's style guide, with sources for every fact. Use when someone asks for a short "about" a topic, a script, a hook, or a shot list.
---

# Explainer script

## Steps

1. **Read the style.** Load the `style-guide` skill first and follow the creator's style file.
2. **Find the question.** Turn the topic into one concrete "what if / what happens when" question a viewer can picture themselves in. Offer 3 hooks and recommend one. Prefer questions that have a clear physical process to show.
3. **Check the facts.** Research the answer from reliable sources (encyclopaedias, medical or science organisations, peer-reviewed papers, official agencies). Write down each fact with its source. If the sources disagree or a claim can't be checked, leave it out or say it's uncertain.
4. **Write the script** in the style file's shape and word count. Short sentences. Second person. One idea per sentence, because each sentence becomes a shot.
5. **Make the shot list.** One row per sentence (or half sentence), with:
   - time (start to end, at the style's words per second),
   - narration line,
   - what we see (subject, setting, action),
   - camera (pick from the `shot-library` skill: push-in, orbit, macro close-up, impact shake, x-ray fade, hard cut),
   - sound effects.
6. **Write it to files** in the project:
   - `shorts/<slug>/script.md`: hook, script, shot list table, and a Sources list.
   - `shorts/<slug>/narration.txt`: only the narration lines, one per line (for the voice tool).
7. **Stop for approval.** Show the hook, script and shot list and wait for the creator's OK before any Blender work.

## Quality bar

- The first shot alone makes sense with the sound off.
- No line says something the picture doesn't show.
- No made-up numbers. Every number has a source.
- Simplified visuals are fine, false ones are not. Note any simplification in `script.md`.
- Stay away from copying another channel's characters, branding, or exact scripts.
