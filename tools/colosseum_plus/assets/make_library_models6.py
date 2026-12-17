# COLOSSEUM+ asset library (ROAD round 6, COLOSSEUM_PLUS.md 15.20): OUTPOST LIFE pieces - a LAUNDRY LINE (two T-posts,
# a sagging rope, washing pegged out) and a WORKBENCH (a plank top on trestles, a vice, tools, a bucket) for the open
# road's outposts. Same machinery as rounds 4-5 (make_library_models4.py / 5.py: detail maps per material class, baked
# AO in the vertex colours); no disc data - every shape and texel is made here.
# Run (TEMP / config on a scratch drive, see ../run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models6.py -- <outdir> [name,name,...]
# then tools/colosseum_plus/assets/pack_glb.py <outdir>/*.glb (smaller vertex data; see that file).
import os, sys, math, random, json
_here = os.path.dirname(os.path.abspath(__file__))
_s5 = open(os.path.join(_here, "make_library_models5.py"), encoding="utf-8").read()
__file__ = os.path.join(_here, "make_library_models5.py")
exec(_s5.split("# ---- the harbour pieces")[0], globals())  # round 5's helpers (ring, rod, polyrod, plank, colours)
MODELS.clear()
SEED6 = 606

CLOTH = [hx("#E8E2D4"), hx("#7C9CC0"), hx("#B8584A"), hx("#D8C890"), hx("#8AA870"), hx("#C8C0B0")]

@model
def lib_laundry_line():  # two T-posts on stone feet, a rope sagging between them, washing pegged out on it (front = -y)
    rnd = random.Random(SEED6 + 1)
    B = Builder(); mi = B.mat(material("laundry6"))
    span, top = 30.0, 21.0
    for sx in (-1, 1):
        x = sx * span / 2
        B.blob((x, 0, 0), (1.8, 1.6, 0.9), 1, 1.0, STONE_DK, mi, rnd, amp=0.25)          # foot stones
        B.box((x, 0, top / 2), (1.3, 1.3, top), WOOD_DK, mi, bevel=0.0)                   # the post
        B.box((x, 0, top - 0.6), (1.0, 6.0, 0.9), WOOD, mi, bevel=0.0)                  # the cross bar
        rod(B, (x, -0.3, top - 5.0), (x, -2.6, top - 0.9), 0.25, 0.25, 4, WOOD_DK, mi)  # braces
        rod(B, (x, 0.3, top - 5.0), (x, 2.6, top - 0.9), 0.25, 0.25, 4, WOOD_DK, mi)
    # two ropes (front and back of the cross bars), each a sagging polyline
    for ry in (-2.2, 2.2):
        pts = []
        for k in range(6):
            t = k / 5
            x = -span / 2 + span * t
            z = top - 1.1 - 2.2 * math.sin(math.pi * t)
            pts.append((x, ry, z))
        polyrod(B, pts, 0.16, 0.16, 4, ROPE, mi)
    # the washing: shirts / sheets / towels on the front rope (thin boxes, a little sway), pegs on top
    x = -span / 2 + 2.5
    k = 0
    while x < span / 2 - 4:
        w = rnd.uniform(3.6, 6.4)
        h = rnd.uniform(4.0, 8.0)
        t = (x + w / 2 + span / 2) / span
        z = top - 1.1 - 2.2 * math.sin(math.pi * t)
        col = CLOTH[k % len(CLOTH)]
        B.box((x + w / 2, -2.2 + rnd.uniform(-0.2, 0.2), z - h / 2 - 0.2), (w, 0.25, h), col, mi, bevel=0.0, rot=rnd.uniform(-0.12, 0.12))
        for px in (x + 0.6, x + w - 0.6):
            B.box((px, -2.2, z + 0.1), (0.35, 0.5, 0.9), WOOD_LT, mi)                    # pegs
        x += w + rnd.uniform(0.6, 1.6)
        k += 1
    # a few things on the back rope (smaller, fewer: depth when seen from the front)
    for x0, w, h, c in ((-10.0, 4.0, 5.0, 3), (2.0, 5.0, 6.0, 5), (9.0, 3.5, 4.0, 1)):
        t = (x0 + w / 2 + span / 2) / span
        z = top - 1.1 - 2.2 * math.sin(math.pi * t)
        B.box((x0 + w / 2, 2.2, z - h / 2 - 0.2), (w, 0.25, h), CLOTH[c], mi, bevel=0.0, rot=rnd.uniform(-0.1, 0.1))
    # a wicker basket at the foot of the left post
    B.cyl((-span / 2 + 4.5, -3.0, 0.0), 2.4, 2.8, 2.6, 6, hx("#B89A64"), mi)
    B.box((-span / 2 + 4.5, -3.0, 2.8), (3.6, 3.6, 0.9), CLOTH[0], mi, bevel=0.0)
    B.finish("lib_laundry_line", ao=0.35, top=0.25, bounce=0.1)

@model
def lib_workbench():  # a plank bench on trestles: a vice, a saw, a hammer, a tool box, a bucket, a few offcuts (front = -y)
    rnd = random.Random(SEED6 + 2)
    B = Builder(); mi = B.mat(material("bench6"))
    L, D, H = 24.0, 8.0, 8.4
    for sx in (-1, 1):                                                                     # two A-trestles
        x = sx * (L / 2 - 3)
        for sy in (-1, 1):
            rod(B, (x, sy * 3.4, 0.0), (x, sy * 1.2, H - 0.6), 0.45, 0.4, 4, WOOD_DK, mi)
        B.box((x, 0, H - 0.5), (1.2, 4.2, 1.0), WOOD_DK, mi, bevel=0.0)
        rod(B, (x, -2.6, 2.4), (x, 2.6, 2.4), 0.3, 0.3, 4, WOOD_DK, mi)
    for k, y in enumerate((-2.8, 0.0, 2.8)):                                               # the top: three planks
        B.box((rnd.uniform(-0.3, 0.3), y, H + 0.4), (L, 2.6, 0.8), (WOOD_LT, WOOD, WOOD_LT)[k], mi, bevel=0.0)
    B.box((0, 3.6, 4.6), (L - 4, 0.6, 0.6), WOOD_DK, mi)                                  # shelf rail
    for x in (-7.0, -3.0, 2.0, 6.5):                                                       # offcuts on the shelf
        B.box((x, 0.0, 2.9), (rnd.uniform(2.5, 3.5), 5.4, 0.6), WOOD, mi, bevel=0.0, rot=rnd.uniform(-0.1, 0.1))
    # the vice at the left front corner
    B.box((-L / 2 + 2.6, -4.2, H + 0.9), (2.6, 1.4, 1.8), IRON_DK, mi, bevel=0.0)
    rod(B, (-L / 2 + 2.6, -5.0, H + 0.9), (-L / 2 + 2.6, -7.0, H + 0.9), 0.22, 0.22, 5, IRON, mi)
    B.box((-L / 2 + 2.6, -7.0, H + 0.9), (2.0, 0.3, 0.3), IRON, mi)
    # a saw (blade + handle), a hammer, a tool box with a handle
    B.box((2.0, -1.2, H + 0.95), (9.0, 2.0, 0.12), hx("#B8BCC0"), mi, rot=0.15)
    B.box((-2.9, -1.9, H + 1.0), (2.2, 1.4, 0.5), hx("#8A4A30"), mi, bevel=0.0, rot=0.15)
    B.box((-4.0, 1.6, H + 0.95), (5.0, 0.5, 0.5), WOOD, mi, rot=-0.4)
    B.box((-6.0, 0.6, H + 1.1), (1.0, 2.4, 1.0), IRON_DK, mi, rot=-0.4)
    B.box((7.6, 1.2, H + 1.9), (6.0, 3.0, 2.6), hx("#B84A3A"), mi, bevel=0.0)
    rod(B, (5.6, 1.2, H + 3.3), (9.6, 1.2, H + 3.3), 0.2, 0.2, 4, IRON_DK, mi)
    # a bucket and a sack beside the bench
    B.cyl((L / 2 + 3.4, -2.0, 0.0), 2.0, 2.4, 4.2, 6, hx("#8C9094"), mi)
    B.blob((-L / 2 - 3.0, -1.0, 0.0), (2.6, 2.2, 3.6), 1, 1.0, hx("#C2A878"), mi, rnd, amp=0.2)
    B.finish("lib_workbench", ao=0.4, top=0.25, bounce=0.1)

manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models6.py", "seed": SEED6,
            "units": "1 BU = 1 field unit", "texture": TEX, "tile_u": TILE, "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export4(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library6_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
