"""Shot library for 3D explainer shorts.

Reusable Blender helpers for the shots these videos use again and again.
Load it inside Blender (for example through the Blender MCP "execute code" tool):

    exec(open(r"<path>/shots.py", encoding="utf-8").read())
    setup_vertical()
    cam = add_camera("Cam_Hook", location=(0, -6, 1.6), target=(0, 0, 1))
    push_in(cam, frame_start=1, frame_end=48, distance=2.0)

Every function only uses Blender's own Python API (tested on Blender 5.3).
Frames are counted at the scene frame rate (30 fps by default).
"""
import json
import math
import os

import bpy
from mathutils import Vector

# ----------------------------------------------------------------- profile


def load_profile():
    """Settings written by the kit's setup (texture size, preview scale, render device)."""
    base = os.environ.get("LOCALAPPDATA") or os.path.expanduser("~/.local/share")
    path = os.path.join(base, "ExplainerShortsKit", "profile.json")
    try:
        with open(path, encoding="utf-8-sig") as f:
            return json.load(f)
    except (OSError, ValueError):
        return {"Profile": "medium", "CyclesDevice": "NONE", "PreviewScale": 100, "TextureRes": "2k"}


# ----------------------------------------------------------------- scene


def setup_vertical(fps=30, seconds=None, engine=None, preview=False):
    """Make the scene a 1080x1920 vertical short with filmic-looking colour and motion blur."""
    scene = bpy.context.scene
    prof = load_profile()
    r = scene.render
    r.resolution_x, r.resolution_y = 1080, 1920
    r.resolution_percentage = int(prof.get("PreviewScale", 100)) if preview else 100
    r.fps = fps
    r.use_motion_blur = True
    if seconds:
        scene.frame_start, scene.frame_end = 1, int(seconds * fps)
    if engine is None:
        engine = "BLENDER_EEVEE" if preview else "CYCLES"
    r.engine = _engine_id(engine)
    if r.engine == "CYCLES":
        scene.cycles.device = "CPU" if prof.get("CyclesDevice", "NONE") == "NONE" else "GPU"
        scene.cycles.samples = 64 if preview else 256
        scene.cycles.use_denoising = True
    try:
        scene.view_settings.view_transform = "AgX"
        scene.view_settings.look = "AgX - Medium High Contrast"
    except TypeError:
        pass
    return scene


def _engine_id(name):
    items = {e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items}
    if name in items:
        return name
    for alt in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        if name.startswith("BLENDER_EEVEE") and alt in items:
            return alt
    return "CYCLES"


# ----------------------------------------------------------------- camera


def _target_empty(name, target):
    empty = bpy.data.objects.get(name)
    if empty is None:
        empty = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(empty)
        empty.empty_display_size = 0.2
    empty.location = Vector(target) if not hasattr(target, "location") else target.location
    return empty


def add_camera(name="Cam", location=(0, -6, 1.6), target=(0, 0, 1), lens=35, make_active=True):
    """Camera that always looks at a target (a point or an object)."""
    cam_data = bpy.data.cameras.new(name)
    cam_data.lens = lens
    cam = bpy.data.objects.new(name, cam_data)
    bpy.context.scene.collection.objects.link(cam)
    cam.location = location
    look = _target_empty(f"{name}_Target", target)
    c = cam.constraints.new("TRACK_TO")
    c.target = look
    c.track_axis, c.up_axis = "TRACK_NEGATIVE_Z", "UP_Y"
    if make_active:
        bpy.context.scene.camera = cam
    return cam


def _key(obj, path, frame, value, interpolation="BEZIER", easing="EASE_IN_OUT"):
    setattr(obj, path, value)
    obj.keyframe_insert(path, frame=frame)
    for fc in _fcurves(obj, path):
        for kp in fc.keyframe_points:
            if int(kp.co.x) == frame:
                kp.interpolation = interpolation
                kp.easing = easing


def _fcurves(obj, path):
    """F-curves for a property, on both the classic and the layered (Blender 5) action system."""
    ad = obj.animation_data
    if not ad or not ad.action:
        return []
    act = ad.action
    curves = []
    if hasattr(act, "fcurves") and not hasattr(act, "layers"):
        curves = list(act.fcurves)
    else:
        try:
            from bpy_extras import anim_utils
            bag = anim_utils.action_get_channelbag_for_slot(act, ad.action_slot)
            curves = list(bag.fcurves) if bag else []
        except Exception:
            for layer in getattr(act, "layers", []):
                for strip in layer.strips:
                    for bag in getattr(strip, "channelbags", []):
                        curves += list(bag.fcurves)
    return [fc for fc in curves if fc.data_path == path]


def push_in(cam, frame_start, frame_end, distance=1.5, easing="EASE_IN_OUT"):
    """Slow dolly towards what the camera is looking at: the classic 'reveal' move."""
    target = cam.constraints[0].target.location if cam.constraints else Vector((0, 0, 0))
    start = cam.location.copy()
    direction = (target - start).normalized()
    _key(cam, "location", frame_start, start, easing=easing)
    _key(cam, "location", frame_end, start + direction * distance, easing=easing)
    return cam


def orbit(cam, frame_start, frame_end, degrees=90, radius=None, height=None):
    """Circle around the target. Good for showing an object from every side."""
    target = cam.constraints[0].target.location if cam.constraints else Vector((0, 0, 0))
    rel = cam.location - target
    radius = radius or math.hypot(rel.x, rel.y)
    height = cam.location.z if height is None else height
    start_angle = math.atan2(rel.y, rel.x)
    steps = max(2, int(abs(degrees) / 15) + 1)
    for i in range(steps):
        t = i / (steps - 1)
        a = start_angle + math.radians(degrees) * t
        f = round(frame_start + (frame_end - frame_start) * t)
        loc = Vector((target.x + radius * math.cos(a), target.y + radius * math.sin(a), height))
        _key(cam, "location", f, loc, interpolation="BEZIER", easing="AUTO")
    return cam


def macro_closeup(cam, focus_object=None, lens=85, f_stop=1.8):
    """Long lens and shallow depth of field, so the background melts away."""
    cam.data.lens = lens
    cam.data.dof.use_dof = True
    cam.data.dof.aperture_fstop = f_stop
    if focus_object is not None:
        cam.data.dof.focus_object = focus_object
    elif cam.constraints:
        cam.data.dof.focus_object = cam.constraints[0].target
    return cam


def impact_shake(cam, frame, strength=0.08, frames=8):
    """Short camera shake on an impact frame, fading out over `frames`."""
    rest = cam.location.copy()
    _key(cam, "location", frame - 1, rest, interpolation="LINEAR")
    for i in range(frames):
        fall = 1 - i / frames
        off = Vector(((-1) ** i * strength * fall, 0, (-1) ** (i + 1) * strength * 0.6 * fall))
        _key(cam, "location", frame + i, rest + off, interpolation="LINEAR")
    _key(cam, "location", frame + frames, rest, interpolation="BEZIER")
    return cam


def cut_to(cam, frame):
    """Hard cut: switch the active camera at `frame` using a timeline marker."""
    marker = bpy.context.scene.timeline_markers.new(f"cut_{cam.name}_{frame}", frame=frame)
    marker.camera = cam
    return marker


# ----------------------------------------------------------------- objects and looks


def xray_fade(obj, frame_start, frame_end, to_alpha=0.15):
    """Fade an object's skin to see-through, to reveal what's inside (organs, engine parts)."""
    for slot in obj.material_slots:
        mat = slot.material
        if mat is None or not mat.use_nodes:
            continue
        bsdf = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            continue
        if hasattr(mat, "surface_render_method"):
            mat.surface_render_method = "DITHERED"
        alpha = bsdf.inputs["Alpha"]
        alpha.default_value = 1.0
        alpha.keyframe_insert("default_value", frame=frame_start)
        alpha.default_value = to_alpha
        alpha.keyframe_insert("default_value", frame=frame_end)
    return obj


def studio_lights(target=(0, 0, 1), strength=1.0):
    """Three-point lighting: warm key, cool fill, bright rim. Clean explainer look."""
    target = Vector(target)
    made = []
    for name, loc, energy, color, size in (
        ("Key", (3, -3, 4), 800, (1.0, 0.92, 0.85), 2.0),
        ("Fill", (-4, -2, 2), 250, (0.85, 0.9, 1.0), 3.0),
        ("Rim", (0, 4, 4), 600, (1.0, 1.0, 1.0), 1.0),
    ):
        data = bpy.data.lights.new(name, "AREA")
        data.energy, data.color, data.size = energy * strength, color, size
        light = bpy.data.objects.new(name, data)
        bpy.context.scene.collection.objects.link(light)
        light.location = target + Vector(loc)
        direction = target - light.location
        light.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
        made.append(light)
    return made


def hdri_world(path, strength=1.0, rotation_deg=0):
    """Light the scene with an HDRI sky from the kit's assets folder."""
    world = bpy.context.scene.world or bpy.data.worlds.new("World")
    bpy.context.scene.world = world
    world.use_nodes = True
    nt = world.node_tree
    nt.nodes.clear()
    coord = nt.nodes.new("ShaderNodeTexCoord")
    mapping = nt.nodes.new("ShaderNodeMapping")
    env = nt.nodes.new("ShaderNodeTexEnvironment")
    bg = nt.nodes.new("ShaderNodeBackground")
    out = nt.nodes.new("ShaderNodeOutputWorld")
    env.image = bpy.data.images.load(path, check_existing=True)
    mapping.inputs["Rotation"].default_value[2] = math.radians(rotation_deg)
    bg.inputs["Strength"].default_value = strength
    nt.links.new(coord.outputs["Generated"], mapping.inputs["Vector"])
    nt.links.new(mapping.outputs["Vector"], env.inputs["Vector"])
    nt.links.new(env.outputs["Color"], bg.inputs["Color"])
    nt.links.new(bg.outputs["Background"], out.inputs["Surface"])
    return world


def find_assets(kind="hdri"):
    """List files in the kit's assets folder: kind is 'hdri' or 'textures'."""
    root = load_profile().get("AssetsDir") or os.path.join(os.path.expanduser("~"), "ShortsAssets")
    folder = os.path.join(root, kind)
    found = []
    for dirpath, _dirs, files in os.walk(folder):
        found += [os.path.join(dirpath, f) for f in files if f.lower().endswith((".hdr", ".exr", ".jpg", ".png"))]
    return sorted(found)


SHOTS = {
    "push_in": push_in,
    "orbit": orbit,
    "macro_closeup": macro_closeup,
    "impact_shake": impact_shake,
    "cut_to": cut_to,
    "xray_fade": xray_fade,
}
