# COLOSSEUM+ asset library (CPLUS-DOORS-1, 2026-12-28): SLIDING DOOR LEAVES for the + buildings whose door was the game's
# clear glass pane (it read as an open hole): lib_leaf_steel_cpd1 (7 x 21 u) and lib_leaf_bronze_cpd1 (14 x 36 u, the League's
# grand door). A pair closes an opening: the second leaf is the same model turned round. Built headless from code (no disc
# data, no reference image; seeded). Run:
#   blender.exe -b --factory-startup --python make_library_models_cpdoor1.py -- <outdir> [name,name,...]
# Units: 1 BU = 1 field unit. Blender Z up, exported Y up; FRONT = -Y (exported +Z). The origin is the MEETING edge at the
# bottom, the leaf runs +X; both faces are finished.
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models_b9.py"), encoding="utf-8").read()
exec(_src.split("@model\ndef lib_ore_rock_ob3")[0])
MODELS.clear()
SEEDD = 28128

STEEL, STEEL_LT, STEEL_DK = (0.62, 0.68, 0.76, 1), (0.90, 0.95, 1.0, 1), (0.30, 0.34, 0.40, 1)
RUBBER, GLOW, HAZ, HAZ_DK = (0.10, 0.11, 0.13, 1), (0.72, 1.0, 1.0, 1), (1.0, 0.72, 0.16, 1), (0.16, 0.15, 0.14, 1)
BRZ, BRZ_LT, BRZ_DK = (0.86, 0.58, 0.30, 1), (1.0, 0.80, 0.44, 1), (0.48, 0.30, 0.16, 1)
def mat3(kind):   # cleaner plate than the outposts' rusted scrap
    if "door" not in TEX: TEX["door"] = material("cpd1_mat_metal", tex_metal9("b9_metal_door", SEEDD, base=(0.74, 0.76, 0.80), rust=(0.60, 0.56, 0.52), amount=0.18))
    return TEX["door"]

@model
def lib_leaf_steel_cpd1():
    B = Builder(); m = B.mat(mat3("metal"))
    W, H = 7.0, 21.0
    B.box((W / 2, 0, H / 2), (W, 0.7, H), STEEL, m)                                  # the slab
    B.box((0.12, 0, H / 2), (0.34, 0.9, H), RUBBER, m)                               # the meeting seal
    for s in (-1, 1):                                                                # both faces
        y = s * 0.45
        B.box((0.85, y, H / 2), (1.0, 0.5, H - 0.4), STEEL_LT, m, bevel=0.12)        # stiles
        B.box((W - 0.6, y, H / 2), (1.1, 0.5, H - 0.4), STEEL_LT, m, bevel=0.12)
        for z, h in ((0.95, 1.7), (7.4, 0.9), (12.2, 0.9), (H - 0.8, 1.4)):          # rails
            B.box((W / 2 - 0.1, y, z), (W - 1.6, 0.52, h), STEEL_LT, m, bevel=0.12)
        B.box((W / 2 - 0.1, s * 0.40, 16.0), (W - 2.9, 0.3, 5.4), STEEL_DK, m)       # the window's frame
        B.box((W / 2 - 0.1, s * 0.58, 16.0), (W - 3.9, 0.16, 4.3), GLOW, m)          # the lit pane
        for z in (15.0, 17.0): B.box((W / 2 - 0.1, s * 0.68, z), (W - 3.9, 0.12, 0.28), STEEL_DK, m)
        for k in range(3): B.box((W / 2 - 0.1, s * 0.46, 8.9 + k * 1.1), (W - 3.0, 0.24, 0.55), STEEL_DK, m)   # louvres
        for k in range(4):                                                           # the hazard kick plate
            B.box((1.9 + k * 1.05, s * 0.48, 2.7), (1.02, 0.22, 1.5), HAZ if k % 2 else HAZ_DK, m)
        B.box((1.05, s * 0.86, 10.0), (0.5, 0.5, 3.2), STEEL_DK, m, bevel=0.1)       # the pull
    bolts(B, [(x, -0.72, z) for x in (0.85, W - 0.6) for z in (1.0, 7.4, 12.2, H - 0.8)], m, r=0.2, col=STEEL_DK)
    B.finish("lib_leaf_steel_cpd1", ao=0.3)

@model
def lib_leaf_bronze_cpd1():
    B = Builder(); m = B.mat(mat3("metal"))
    W, H = 14.0, 36.0
    B.box((W / 2, 0, H / 2), (W, 0.9, H), BRZ, m)
    B.box((0.2, 0, H / 2), (0.5, 1.3, H), BRZ_DK, m)
    for s in (-1, 1):
        y = s * 0.55
        for x, w in ((1.2, 1.7), (W - 0.95, 1.7)): B.box((x, y, H / 2), (w, 0.6, H - 0.4), BRZ_LT, m, bevel=0.15)
        for z, h in ((1.5, 2.8), (10.2, 1.4), (24.2, 1.4), (H - 1.2, 2.2)): B.box((W / 2, y, z), (W - 3.2, 0.62, h), BRZ_LT, m, bevel=0.15)
        for cx in (4.35, 9.75):                                                      # raised coffers in two rows
            for z, h in ((6.3, 5.6), (29.2, 7.0)):
                B.box((cx, s * 0.52, z), (4.6, 0.35, h), BRZ_DK, m)
                B.box((cx, s * 0.72, z), (3.6, 0.4, h - 1.0), BRZ, m, bevel=0.3)
        # the middle field: half the League's ring, met by the other leaf's
        B.box((W / 2 + 0.2, s * 0.50, 17.2), (W - 3.4, 0.3, 12.2), BRZ_DK, m)
        n = 9
        for k in range(n):
            a = -math.pi / 2 + math.pi * (k + 0.5) / n
            c = (0.5 + 5.6 * math.cos(a), s * 0.78, 17.2 + 5.6 * math.sin(a))
            if c[0] > 0.6: B.box(c, (1.9, 0.6, 1.9), BRZ_LT, m)
        B.box((3.4, s * 0.74, 17.2), (5.4, 0.5, 1.1), BRZ_LT, m, bevel=0.15)
        B.cyl((2.2, s * 1.15, 17.2), 1.5, 1.5, 0.7, 8, BRZ, m, rot=(math.pi / 2, 0))
        B.cyl((2.2, s * 1.6, 17.2), 0.8, 0.8, 0.4, 6, BRZ_LT, m, rot=(math.pi / 2, 0))
    B.finish("lib_leaf_bronze_cpd1", ao=0.3)

for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    TEX.clear()
    fn()
    p, tris = export(name)
    print("EXPORTED", name, tris, os.path.getsize(p))
print("DONE")
