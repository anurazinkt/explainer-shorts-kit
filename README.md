# Explainer Shorts Kit

Make vertical 3D explainer shorts with **Claude Code** and **Blender**, in your own style.

The kit has two parts:

1. **One-command Windows setup.** Installs Blender, Python, uv, Node.js, FFmpeg, Git, the Blender MCP add-on, MPFB (realistic humans) and free CC0 textures and skies, then picks render settings that suit your graphics card.
2. **A Claude Code plugin.** A style guide you can make your own, a hook-first script writer with sources, a tested Blender shot library, a style checker for finished videos, and one command that runs it all: `/make-explainer-short`.

[![Test](https://github.com/anurazinkt/explainer-shorts-kit/actions/workflows/test.yml/badge.svg)](https://github.com/anurazinkt/explainer-shorts-kit/actions/workflows/test.yml)

## Quick start (Windows 10 or 11)

1. **Code > Download ZIP** on this page, then unzip it anywhere.
2. Double-click **`install.cmd`**.
3. Read the summary (your graphics card, the profile it picked, the disk space it needs) and type `y`.
4. Wait for the doctor check at the end: one PASS or FAIL line per part, with a fix for each FAIL.
5. Open Blender. The MCP add-on starts its server on its own. If Claude can't reach Blender, press **N** in the 3D viewport, open the **MCP for Blender** tab and click **Start MCP Server**.
6. Open Claude Code in an empty folder and type:

   ```
   /make-explainer-short what happens if you swallow a magnet?
   ```

Claude writes the script and stops for your OK, builds and previews the scene and stops again, then renders the final video and checks it.

Run `install.cmd` again any time to repair or resume, and `doctor.ps1` to re-check.

### Already have the tools?

Just add the plugin in Claude Code:

```
/plugin install explainer-shorts --marketplace anurazinkt/explainer-shorts-kit
```

## Works on any computer

Setup detects your graphics card and its memory and picks a profile:

| Profile | When | Textures | Final renders on |
|---|---|---|---|
| Low | no usable GPU, or under 4 GB video memory | 1K | CPU |
| Medium | 4 to 7 GB | 2K | GPU (OptiX/CUDA on NVIDIA, HIP on AMD, oneAPI on Intel Arc) |
| High | 8 GB or more | 4K | GPU |

If the GPU test render fails, the doctor switches that computer to CPU rendering instead of crashing.

Options (run from PowerShell in the kit folder):

```
powershell -ExecutionPolicy Bypass -File setup.ps1 -Profile high      # choose the profile yourself
powershell -ExecutionPolicy Bypass -File setup.ps1 -AssetsDir D:\ShortsAssets
powershell -ExecutionPolicy Bypass -File setup.ps1 -SkipAssets        # tools only
powershell -ExecutionPolicy Bypass -File setup.ps1 -AssetLimit 5      # small test install
powershell -ExecutionPolicy Bypass -File setup.ps1 -Yes               # don't ask
```

## What gets installed

Nothing third-party is stored in this repository. Everything is downloaded from its official source when you run setup. `manifest.json` lists every part with its source and licence.

| Part | Licence | From |
|---|---|---|
| Blender (latest) | GPL | winget (official build) |
| Python 3.12, uv, Node.js LTS (npm, npx), FFmpeg, Git | open source | winget |
| MCP for Blender (add-on + server) | MIT | `uvx mcp-for-blender install-addon` |
| MPFB | GPL | Blender extensions site |
| MakeHuman system assets (skins, eyes, hair, clothes) | CC0 | makehumancommunity.org |
| Skies (HDRI) and textures | CC0 | Poly Haven API, ambientCG API |
| explainer-shorts plugin | MIT | this repository |
| blender-shorts-agent plugin (voice, captions, sound mix) | MIT | goinsidemachines/blender-shorts-agent |

**Claude Code is not included** (its licence doesn't allow redistribution). Setup checks for it and offers to run Anthropic's official installer. You need a Claude account to use it.

## The plugin

| Part | What it does |
|---|---|
| `/make-explainer-short <idea>` | Runs the whole pipeline with two stops for your approval |
| `style-guide` skill | The rules every short follows. Say "learn my style from these videos" to make your own `.explainer-shorts/style.md` |
| `explainer-script` skill | Hook options, a fact-checked script with sources, and a shot list |
| `shot-library` skill | Tested Blender helpers: vertical setup, push-in, orbit, macro close-up, impact shake, hard cuts, x-ray fade, studio lights, HDRI sky |
| `style-check` skill | Checks the final MP4: 1080x1920, frame rate, length, loudness (-14 LUFS), pacing, hook in the first second, caption length, speech pace |

Run the style checker on any video:

```
python plugin/skills/style-check/scripts/style_check.py final.mp4 --srt captions.srt
```

## Files

```
install.cmd                 double-click to start
setup.ps1                   the installer
doctor.ps1                  PASS/FAIL check of every part
manifest.json               every component: source, licence, profiles, plugins
lib/                        hardware detection, asset downloads, Blender finder
blender/                    scripts run inside Blender by setup and doctor
plugin/                     the Claude Code plugin (skills, command, icon)
.claude-plugin/             marketplace file, so Claude Code can install the plugin from this repo
tests/                      style checker and Blender script tests
.github/workflows/test.yml  runs every test, plus a full install on a clean Windows machine
```

Setup writes a log and your profile to `%LOCALAPPDATA%\ExplainerShortsKit\`, and asset credits to `<assets folder>\CREDITS.md`.

## Testing

Every push runs:

- style checker tests with real test videos (FFmpeg),
- the Blender scripts on Blender 5.3 (camera moves, render device setup, MPFB pack install, test render),
- plugin and marketplace validation,
- PowerShell parsing on Windows PowerShell 5.1 and 7, plus PSScriptAnalyzer,
- a full install on a clean Windows Server 2025 machine, followed by the doctor check.

Real hardware differs, so if something fails on your computer, please open an issue with the doctor output and `%LOCALAPPDATA%\ExplainerShortsKit\setup-log.txt`.

## Responsible use

- Every fact in a script needs a source; the script skill lists them so you can put them in the video description.
- Make your own style. Don't copy another creator's characters, branding or scripts.
- Asset credits go in your video description: copy them from `CREDITS.md`.

## Credits

Skies and textures: [Poly Haven](https://polyhaven.com) and [ambientCG](https://ambientcg.com) (CC0). Humans: the [MakeHuman community](https://static.makehumancommunity.org) and [MPFB](https://github.com/makehumancommunity/mpfb2) (GPL). Blender control: [Blender MCP](https://github.com/ahujasid/blender-mcp) (MIT). Voice and audio pipeline: [blender-shorts-agent](https://github.com/goinsidemachines/blender-shorts-agent) (MIT). And [Blender](https://www.blender.org) itself.

## Licence

MIT. See [LICENSE](LICENSE).
