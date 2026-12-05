"""Run inside Blender:  blender -b --factory-startup --python test_render.py -- <out_dir> <GPU|CPU>
Builds a tiny scene and renders 3 frames with Cycles. Prints SHORTSKIT_RENDER ok|fail."""
import os
import sys
import bpy

out_dir, device = sys.argv[sys.argv.index("--") + 1:][:2]
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = device
scene.cycles.samples = 16
scene.render.resolution_x, scene.render.resolution_y = 270, 480  # 9:16, small
scene.frame_start, scene.frame_end = 1, 3
scene.render.filepath = os.path.join(out_dir, "frame_")

cube = bpy.data.objects.get("Cube")
if cube:
    cube.rotation_euler = (0, 0, 0)
    cube.keyframe_insert("rotation_euler", frame=1)
    cube.rotation_euler = (0, 0, 1.0)
    cube.keyframe_insert("rotation_euler", frame=3)
try:
    bpy.ops.render.render(animation=True)
    print("SHORTSKIT_RENDER ok")
except Exception as exc:
    print("SHORTSKIT_RENDER fail " + str(exc))
