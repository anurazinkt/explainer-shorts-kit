"""Run inside Blender:  blender -b --python mpfb_pack.py -- <pack.zip>
Loads a MakeHuman asset pack into MPFB's user library."""
import sys
import bpy

zip_path = sys.argv[sys.argv.index("--") + 1]
ok = False
for op_name in ("load_library_pack", "load_pack"):
    op = getattr(bpy.ops.mpfb, op_name, None)
    if op is None:
        continue
    try:
        op(filepath=zip_path)
        ok = True
        break
    except Exception as exc:
        print("SHORTSKIT_MPFB_ERROR " + str(exc))
print("SHORTSKIT_MPFB_PACK " + ("ok" if ok else "manual"))
