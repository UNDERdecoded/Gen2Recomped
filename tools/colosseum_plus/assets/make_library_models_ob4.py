# COLOSSEUM+ asset library (BUILD round 4, 2026-12-23): ORRE OUTPOSTS' editor kit, the ANIMATED DOOR (COLOSSEUM_PLUS.md 43.30)
# - the plank door split in two: its FRAME (jambs, lintel, threshold - drawn with the piece) and its LEAF (planks, iron straps,
# a ring pull on both faces), whose origin is the HINGE so the field turns it open / shut (outpost/OutpostDoor). Built headless
# from code (no disc data, no reference image; seeded). Run:
#   blender.exe -b --factory-startup --python make_library_models_ob4.py -- <outdir> [name,name,...]
# Units: 1 BU = 1 field unit. Blender Z up, exported Y up; FRONT = -Y (exported +Z). The frame's origin is the middle of its
# footprint at its bottom (as lib_door_ob3); the leaf's origin is its hinge edge at the bottom, the leaf running +X (11 u).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_ob3.py"), encoding="utf-8").read()
exec(_src.split("# ---- STRUCTURE")[0])
MODELS.clear()
SEED4 = 4404

@model
def lib_door_frame_ob4():
    B = Builder(); mw, ms = B.mat(mat3("wood")), B.mat(mat3("stone"))
    for x in (-6.1, 6.1):
        B.box((x, 0, 10.5), (1.0, 3.0, 21), WOOD_DK, mw)                           # jambs
        B.box((x * 1.04, -1.7, 10.5), (0.5, 0.4, 20.6), W9, mw)                     # stop beads (front)
    B.box((0, 0, 20.6), (13.2, 3.0, 1.0), WOOD_DK, mw)                              # lintel
    B.box((0, -0.2, 21.3), (14.4, 3.6, 0.6), W9, mw)                                # its drip cap
    B.box((0, 0, 0.2), (12.6, 3.4, 0.4), STONE_DK, ms)                              # stone threshold
    for z in (3.5, 16.5): B.box((-5.75, 0.0, z), (0.5, 1.2, 2.2), IRON_DK, B.mat(mat3("metal")))   # hinge pins on the jamb
    B.finish("lib_door_frame_ob4", ao=0.3)

@model
def lib_door_leaf_ob4():
    rnd = random.Random(SEED4 + 1); B = Builder(); mw, mm = B.mat(mat3("wood")), B.mat(mat3("metal"))
    for k in range(4):                                                              # four planks, hinge at x = 0, the leaf to x = 11
        x = 1.375 + k * 2.75
        B.box((x + rnd.uniform(-0.05, 0.05), 0, 9.9), (2.65, 1.0, 19.6), W1 if k % 2 else W9, mw)
    for z in (4, 16):                                                               # strap hinges both faces
        for y in (-0.62, 0.62): B.box((5.2, y, z), (10.0, 0.25, 1.1), IRON_DK, mm)
    bar(B, (1.2, -0.6, 5.0), (9.6, -0.6, 15.0), 0.9, WOOD_DK, mw, h=0.4)           # the brace
    for y in (-0.9, 0.9):                                                           # ring pulls
        B.cyl((9.4, y, 10.2), 0.45, 0.45, 0.4, 8, IRON_DK, mm, rot=(math.pi / 2, 0))
        B.cyl((9.4, y * 1.25, 9.4), 0.9, 0.9, 0.18, 10, IRON_DK, mm, rot=(math.pi / 2, 0))
    bolts(B, [(x, -0.62, z) for x in (2.5, 5.2, 7.9) for z in (4, 16)], mm, r=0.22, col=IRON)
    B.finish("lib_door_leaf_ob4", ao=0.25)

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_ob4.py", "seed": SEED4,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    TEX.clear()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_ob4_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
