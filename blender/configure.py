"""Run inside Blender:  blender -b --python configure.py -- <profile.json>

Enables the MCP add-on, sets the Cycles render device from the profile,
points Blender's asset library at the kit's asset folder, and saves preferences.
"""
import json
import os
import sys

import bpy

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
profile = json.load(open(args[0], encoding="utf-8")) if args else {}
report = {"mcp_addon": False, "cycles_device": "CPU", "gpu_devices": [], "asset_library": False}

# 1. MCP add-on (copied into the add-ons folder by `uvx mcp-for-blender install-addon`)
for module in ("blender_mcp", "mcp_for_blender", "addon"):
    try:
        bpy.ops.preferences.addon_enable(module=module)
        report["mcp_addon"] = module
        break
    except Exception:
        continue

# 2. Cycles device. Try the profile's choice, then the vendor's fallbacks, then CPU.
wanted = profile.get("CyclesDevice", "NONE")
order = {"OPTIX": ["OPTIX", "CUDA"], "CUDA": ["CUDA"], "HIP": ["HIP"], "ONEAPI": ["ONEAPI"]}.get(wanted, [])
try:
    bpy.ops.preferences.addon_enable(module="cycles")
    cprefs = bpy.context.preferences.addons["cycles"].preferences
    for dev_type in order:
        try:
            cprefs.compute_device_type = dev_type
        except TypeError:
            continue
        cprefs.get_devices()
        gpus = [d for d in cprefs.devices if d.type == dev_type]
        if gpus:
            for d in cprefs.devices:
                d.use = d.type == dev_type
            report["cycles_device"] = dev_type
            report["gpu_devices"] = [d.name for d in gpus]
            break
    else:
        cprefs.compute_device_type = "NONE"
except Exception as exc:  # Cycles missing or broken: stay on CPU
    report["cycles_error"] = str(exc)

# 3. Asset library pointing at the kit's assets folder
assets_dir = profile.get("AssetsDir")
if assets_dir and os.path.isdir(assets_dir):
    libs = bpy.context.preferences.filepaths.asset_libraries
    if not any(os.path.normcase(l.path) == os.path.normcase(assets_dir) for l in libs):
        try:
            libs.new(name="Shorts Kit", directory=assets_dir)
        except Exception:
            bpy.ops.preferences.asset_library_add(directory=assets_dir)
    report["asset_library"] = True

bpy.context.preferences.use_preferences_save = True
bpy.ops.wm.save_userpref()
print("SHORTSKIT_CONFIG " + json.dumps(report))
