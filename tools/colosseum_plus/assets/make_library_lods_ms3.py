# COLOSSEUM+ asset library (MS3, 2026-12-31): FAR versions ("<id>_lod", assets/PieceLod) of the heavy pieces the rounds MB1 / MO1 / MI1 re-made:
# their own makers build them again, a decimate modifier keeps a share of the triangles; the pictures keep the same bytes (one image in the TexCache).
#   blender.exe -b --factory-startup --python make_library_lods_ms3.py -- <outdir>
import os, sys, bpy
_h = os.path.dirname(os.path.abspath(__file__)); OUTDIR = sys.argv[sys.argv.index("--") + 1]
SETS = {
    "mb1": {"lib_wt_house_mb1": 0.20, "lib_adobe_wall_mb1": 0.24, "lib_j1_house_20_mb1": 0.25, "lib_j1_house_36_mb1": 0.22, "lib_j1_house_50_mb1": 0.22},
    "mo1": {"lib_wt_dome_mo1": 0.55, "lib_wt_stairs_mo1": 0.35, "lib_wt_stall_mo1": 0.25, "lib_wt_planterbed_mo1": 0.35, "lib_league_hall_mo1": 0.50, "lib_league_tower_mo1": 0.25,
            "lib_league_dome_mo1": 0.50, "lib_league_stair_mo1": 0.30, "lib_league_portal_mo1": 0.30, "lib_headframe_mo1": 0.25, "lib_pier_mo1": 0.30},
    "mi1": {"lib_lantern_post_mi1": 0.38, "lib_wt_walllamp_mi1": 0.40, "lib_fame_databank_mi1": 0.35, "lib_workbench_mi1": 0.35, "lib_lab_crate_mi1": 0.32},
}
def share(keep):
    import bmesh
    ob = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]; bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    m = ob.modifiers.new("far", "DECIMATE"); m.ratio = keep; bpy.ops.object.modifier_apply(modifier="far")
for key, want in SETS.items():
    f = os.path.join(_h, "make_library_models_%s.py" % key); src = open(f, encoding="utf-8").read(); g = {"__file__": f, "__name__": "far_" + key}
    cut = src.rfind("\nmanifest = ") if key == "mb1" else src.rfind('\nexec("manifest = ') if key == "mo1" else src.rfind("\n# ---- run ---")
    exec(compile(src[:cut], f, "exec"), g)
    for name, keep in want.items():
        g["reset"]()
        if "K" in g and isinstance(g["K"], list): g["K"][0] = 1.0
        g["MODELS"][name](); share(keep); far = name.replace("_" + key, "_lod_ms3")
        if "export_jpg" in g: g["BOUNDS"][far] = g["BOUNDS"].get(name, ((0, 0, 0), (1, 1, 1))); print("TRIS", far, g["export_jpg"](far)[1])
        else: print("TRIS", far, g["export"](far)[1])
print("DONE")
