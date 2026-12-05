import bpy, sys, os
"""Exercises every shot-library function and renders one tiny frame."""
bpy.ops.wm.read_factory_settings(use_empty=True)
exec(open(sys.argv[-1], encoding="utf-8").read())
setup_vertical(seconds=2, preview=True, engine="CYCLES")
sc = bpy.context.scene
bpy.ops.mesh.primitive_uv_sphere_add(location=(0,0,1))
ball = bpy.context.active_object
mat = bpy.data.materials.new("Skin"); mat.use_nodes = True; ball.data.materials.append(mat)
cam = add_camera("Cam_Hook", location=(0,-6,1.6), target=(0,0,1))
push_in(cam, 1, 30, distance=2)
cam2 = add_camera("Cam_Orbit", location=(4,0,2), target=ball, make_active=False)
orbit(cam2, 31, 60, degrees=120)
macro_closeup(cam2)
impact_shake(cam, 20)
cut_to(cam, 1); cut_to(cam2, 31)
xray_fade(ball, 10, 40)
studio_lights()
print("fcurves cam:", len(_fcurves(cam, "location")), "keys:", len(_fcurves(cam,"location")[0].keyframe_points))
print("alpha anim:", mat.node_tree.animation_data is not None)
sc.cycles.samples = 4
sc.render.resolution_percentage = 10
sc.frame_set(45)
print("active cam at 45:", sc.camera.name)
sc.render.filepath = os.path.join(os.environ.get("RUNNER_TEMP", "/tmp"), "shot_test.png")
bpy.ops.render.render(write_still=True)
print("SHOTS_OK", os.path.exists(os.path.join(os.environ.get("RUNNER_TEMP", "/tmp"), "shot_test.png")), sc.render.resolution_x, sc.render.resolution_y, sc.render.engine, sc.view_settings.view_transform)
