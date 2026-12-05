# Explainer Shorts Kit (working name)

One-command setup for Windows 10 and 11 that installs everything you need to make 3D explainer shorts with Claude Code and Blender.

> Status: v0.1 draft. The scripts have been written and reviewed but **not yet run on a real Windows PC**. Run it on a test machine first.

## What it installs

| Part | Licence | Where it comes from |
|---|---|---|
| Blender (latest) | GPL | winget, official Blender build |
| Python 3.12, uv, Node.js LTS (npm, npx), FFmpeg, Git | free / open source | winget |
| MCP for Blender (add-on + server) | MIT | official installer `uvx mcp-for-blender install-addon` |
| MPFB (realistic humans) | GPL | official Blender extensions site |
| MakeHuman system assets (skins, eyes, hair, clothes) | CC0 | makehumancommunity.org |
| Starter skies and textures | CC0 | Poly Haven API, ambientCG API |

Claude Code is **not** included (its licence doesn't allow it). Setup checks for it and offers to run Anthropic's official installer.

Nothing third-party is stored in this repository. Every file is downloaded from its official source when you run setup. See `manifest.json` for the full list with sources and licences.

## How to run it

1. Download this folder (Code > Download ZIP) and unzip it.
2. Double-click `install.cmd`.
3. Read the summary (your graphics card, the profile it picked, disk space needed) and type `y`.
4. Wait. Setup ends with a doctor check: one PASS or FAIL line for each part.

Run `doctor.ps1` any time to check the setup again. Run `install.cmd` again to repair or resume: anything already installed is skipped.

## Works on any computer

Setup detects the graphics card and its video memory, then picks a profile:

| Profile | When | Textures | Final renders on |
|---|---|---|---|
| Low | no usable GPU, or under 4 GB video memory | 1K | CPU |
| Medium | 4 to 7 GB | 2K | GPU (OptiX/CUDA on NVIDIA, HIP on AMD, oneAPI on Intel Arc) |
| High | 8 GB or more | 4K | GPU |

Pick one yourself with `powershell -ExecutionPolicy Bypass -File setup.ps1 -Profile high`. If the GPU test render fails, the doctor check switches that computer to CPU rendering.

Other options: `-AssetsDir D:\ShortsAssets` (asset folder), `-SkipAssets` (tools only), `-Yes` (don't ask).

## Files

```
install.cmd          double-click to start
setup.ps1            the installer
doctor.ps1           PASS/FAIL check of every part, with fixes
manifest.json        every component: source, licence, profiles
lib/hardware.ps1     graphics card and memory detection
lib/assets.ps1       CC0 asset downloads + CREDITS.md
lib/blender.ps1      finds blender.exe
blender/configure.py enables the MCP add-on, sets the render device, adds the asset library
blender/mpfb_pack.py loads the MakeHuman pack into MPFB
blender/test_render.py 3-frame test render
```

Setup writes a log and your profile to `%LOCALAPPDATA%\ExplainerShortsKit\`, and asset credits to `<assets folder>\CREDITS.md`.

## Coming next

- The Claude Code plugin: a style guide, script, shot library and style checker, built on blender-shorts-agent (MIT).
- Optional local voice (Kokoro) and CC0 sound effects (Freesound, needs your own key).

## Credits

Assets: Poly Haven, ambientCG and the MakeHuman community (all CC0). Blender MCP by Siddharth Ahuja (MIT). MPFB by the MakeHuman team (GPL).
