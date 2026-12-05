"""Run inside Blender: prints SHORTSKIT_MPFB_ASSETS <number of skin, hair and clothes files in MPFB's user library>."""
import importlib
import os

import bpy  # noqa: F401
import addon_utils

count = -1
for m in addon_utils.modules():
    if m.__name__.split(".")[-1] == "mpfb":
        addon_utils.enable(m.__name__, default_set=True)  # not saved: nothing calls save_userpref
        try:
            services = importlib.import_module(m.__name__ + ".services")
            root = services.LocationService.get_user_data()
            count = 0
            for sub in ("skins", "hair", "clothes", "eyes"):
                for _d, _s, files in os.walk(os.path.join(root, sub)):
                    count += sum(f.endswith((".mhmat", ".mhclo")) for f in files)
        except Exception as exc:
            print("SHORTSKIT_MPFB_ERROR", exc)
        break
print("SHORTSKIT_MPFB_ASSETS", count)
