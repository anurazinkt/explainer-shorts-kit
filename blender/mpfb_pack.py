"""Run inside Blender:  blender -b --python mpfb_pack.py -- <pack.zip> [<pack2.zip> ...]

Installs MakeHuman asset packs into MPFB's user library without opening the UI.
MPFB's own "Load pack" button runs as a background batch that never finishes in
`blender -b`, so this calls MPFB's install service directly.

Prints one line per pack:  SHORTSKIT_MPFB_PACK ok|fail <reason> <zip>
"""
import importlib
import sys

import bpy  # noqa: F401  (loads Blender's Python environment)
import addon_utils


def find_mpfb_module():
    """Return MPFB's package name, e.g. 'bl_ext.blender_org.mpfb', enabling it if needed."""
    names = [m.__name__ for m in addon_utils.modules() if m.__name__.split(".")[-1] == "mpfb"]
    for name in names:
        addon_utils.enable(name, default_set=True)
        if name in sys.modules:
            return name
    return None


def extract_pack(zip_path, target):
    """Same rule MPFB uses: the pack's folders (with packs/) go straight into MPFB's user data.

    Accepts packs/ at the top of the zip, or inside one wrapping folder.
    """
    import os
    import zipfile

    with zipfile.ZipFile(zip_path) as zf:
        names = [n for n in zf.namelist() if not n.startswith("__MACOSX") and not n.endswith("/")]
        prefix = ""
        if not any(n.startswith("packs/") for n in names):
            roots = {n.split("/")[0] for n in names if "/" in n}
            if len(roots) == 1 and any(n.startswith(f"{next(iter(roots))}/packs/") for n in names):
                prefix = next(iter(roots)) + "/"
            else:
                return False, "NO_PACKS"
        target_real = os.path.realpath(target)
        for n in names:
            if not n.startswith(prefix):
                continue
            rel = n[len(prefix):]
            dest = os.path.realpath(os.path.join(target, rel))
            if not dest.startswith(target_real + os.sep):  # never write outside MPFB's folder
                continue
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            with zf.open(n) as src, open(dest, "wb") as out:
                out.write(src.read())
    return True, None


def main():
    zips = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    if not zips:
        print("SHORTSKIT_MPFB_PACK fail no-zip-given")
        return 1

    pkg = find_mpfb_module()
    if not pkg:
        for z in zips:
            print(f"SHORTSKIT_MPFB_PACK fail mpfb-not-installed {z}")
        return 1

    services = importlib.import_module(pkg + ".services")
    asset_service = services.AssetService
    target = services.LocationService.get_user_data()

    failed = 0
    for z in zips:
        try:
            if hasattr(asset_service, "install_asset_pack_zip"):  # newer MPFB
                ok, status, _fixed = asset_service.install_asset_pack_zip(z, target, "FIX")
            else:  # MPFB releases before the install service existed
                ok, status = extract_pack(z, target)
        except Exception as exc:  # keep going with the other packs
            import traceback
            traceback.print_exc()
            ok, status = False, f"error:{type(exc).__name__}:{exc}"
        print(f"SHORTSKIT_MPFB_PACK {'ok' if ok else 'fail ' + str(status)} {z}")
        failed += 0 if ok else 1

    try:
        asset_service.update_all_asset_lists()
    except Exception:
        pass
    return 1 if failed else 0


if __name__ == "__main__":
    main()
