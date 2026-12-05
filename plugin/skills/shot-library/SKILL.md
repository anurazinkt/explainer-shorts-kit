---
name: shot-library
description: Reusable Blender camera moves, lighting and looks for 3D explainer shorts (vertical setup, push-in, orbit, macro close-up, impact shake, hard cuts, x-ray fade, studio lights, HDRI sky). Use when building or animating a scene in Blender, through the Blender MCP server or a Blender script.
---

# Shot library

`scripts/shots.py` holds tested helper functions (Blender 5.3). Load it into Blender, then build each shot from the script's shot list.

## Load it

Through the Blender MCP server's "execute code" tool, or in Blender's Python console:

```python
exec(open(r"<this skill folder>/scripts/shots.py", encoding="utf-8").read())
```

Use the absolute path of `scripts/shots.py` next to this file.

## Functions

| Function | Use it for |
|---|---|
| `setup_vertical(fps=30, seconds=None, engine=None, preview=False)` | 1080x1920 scene, AgX colour, motion blur. `preview=True` uses EEVEE at the profile's preview size; final uses Cycles on the GPU or CPU the setup chose |
| `add_camera(name, location, target, lens=35)` | Camera that keeps looking at a point or an object |
| `push_in(cam, frame_start, frame_end, distance=1.5)` | Slow dolly in for a reveal |
| `orbit(cam, frame_start, frame_end, degrees=90)` | Circle around the subject |
| `macro_closeup(cam, focus_object=None, lens=85, f_stop=1.8)` | Close-up with blurred background |
| `impact_shake(cam, frame, strength=0.08, frames=8)` | Shake on a hit or crash |
| `cut_to(cam, frame)` | Hard cut to another camera at a frame |
| `xray_fade(obj, frame_start, frame_end, to_alpha=0.15)` | Fade skin or a shell to see-through to show what's inside |
| `studio_lights(target)` | Warm key, cool fill, bright rim |
| `hdri_world(path, strength=1.0, rotation_deg=0)` | HDRI sky lighting |
| `find_assets("hdri")` / `find_assets("textures")` | Files the kit's setup downloaded |
| `load_profile()` | The computer's profile from setup (texture size, render device) |

## How to build a short

1. `setup_vertical(seconds=<script length>, preview=True)`.
2. Build the set and characters. For people, use MPFB (installed by the kit): its "New human" panel, with skins and hair from the MakeHuman asset pack. For skies and materials use `find_assets()`.
3. One camera per shot in the shot list, named `Cam_01`, `Cam_02`, ... Animate each with the functions above, then `cut_to(cam, frame)` at each shot's start frame.
4. For slow motion, animate the moment over more frames (for example 4 times as many). Don't change the scene frame rate.
5. Render a few still frames (one per shot) and look at them before animating further. Check for: subject out of frame, objects floating or passing through each other, empty shots, text under the platform buttons.
6. Preview render with EEVEE, get approval, then final render with `setup_vertical(preview=False)`.

## Performance

`load_profile()["Profile"]` is `low`, `medium` or `high`. On `low`, keep scenes light: 1K textures, fewer lights, EEVEE preview at half size, Cycles on CPU with fewer samples.
