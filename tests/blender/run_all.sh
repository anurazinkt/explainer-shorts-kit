#!/usr/bin/env bash
# Runs the kit's Blender scripts against the `bpy` module (Blender 5.3 as a Python package).
# Usage: tests/blender/run_all.sh <python-with-bpy> <path-to-mpfb2-src-mpfb or "">
set -euo pipefail
PY="$1"; MPFB_SRC="${2:-}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TMP="$(mktemp -d)"
BCFG="$HOME/.config/blender/5.3"

echo "== test render (CPU)"
"$PY" "$ROOT/blender/test_render.py" -- "$TMP/render" CPU | grep -q "SHORTSKIT_RENDER ok"
test "$(ls "$TMP/render" | wc -l)" -ge 3

echo "== configure (profile, asset library, prefs)"
if [ -n "${MCP_ADDON:-}" ]; then
  mkdir -p "$BCFG/scripts/addons" && cp "$MCP_ADDON" "$BCFG/scripts/addons/blender_mcp.py"
fi
mkdir -p "$TMP/assets"
printf '{"CyclesDevice":"OPTIX","AssetsDir":"%s"}' "$TMP/assets" > "$TMP/profile.json"
"$PY" "$ROOT/blender/configure.py" -- "$TMP/profile.json" | grep "SHORTSKIT_CONFIG" | tee "$TMP/cfg.txt"
grep -q '"asset_library": true' "$TMP/cfg.txt"
if [ -n "${MCP_ADDON:-}" ]; then grep -q '"mcp_addon": "blender_mcp"' "$TMP/cfg.txt"; fi

echo "== shot library"
"$PY" "$ROOT/tests/blender/shots_scene.py" "$ROOT/plugin/skills/shot-library/scripts/shots.py" | grep "SHOTS_OK True 1080 1920"

if [ -n "$MPFB_SRC" ]; then
  echo "== MPFB asset pack install"
  mkdir -p "$BCFG/extensions/blender_org"
  cp -r "$MPFB_SRC" "$BCFG/extensions/blender_org/mpfb"
  mkdir -p "$TMP/pack/packs" "$TMP/pack/skins/ci_skin"
  echo '{}' > "$TMP/pack/packs/ci.json"
  echo 'name ci_skin' > "$TMP/pack/skins/ci_skin/ci_skin.mhmat"
  (cd "$TMP/pack" && python3 -c "import shutil; shutil.make_archive('../pack', 'zip', '.')")
  "$PY" "$ROOT/blender/mpfb_pack.py" -- "$TMP/pack.zip" | grep -q "SHORTSKIT_MPFB_PACK ok"
  find "$BCFG/extensions/.user" -name ci_skin.mhmat | grep -q ci_skin
fi
echo "All Blender script tests passed."
