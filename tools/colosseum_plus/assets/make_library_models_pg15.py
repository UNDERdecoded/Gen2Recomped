# COLOSSEUM+ asset library (POSTGAME round 15, 2026-12-22): ORIGINAL pieces for the post-game roads R10 THE CALDERA ROAD,
# R11 THE COAST ROAD and R12 THE HIGHMESA CLIMB (COLOSSEUM_PLUS.md 15.3) - built headless from code (no disc data, no reference
# image; seeded):
#   * lib_dry_well_pg15       R10's DRY WELL: a round fieldstone well head, a cracked dry bottom, a timber A-frame windlass
#                             with a crank, a frayed rope and a bucket left on the rim, a stone trough beside it
#   * lib_stranded_boat_pg15  R11's STRANDED BOAT: a timber fishing boat heeled over on the sand, planked hull, a broken mast,
#                             a wheelhouse box, nets and a crate spilt beside it
#   * lib_vault_door_pg15     R12's ICE VAULT DOOR (E7): a sealed slab door set in a cut-stone frame in rock, a ring of six
#                             carved glyph stones round it, frost on the lintel
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])
MODELS.clear()
SEED15 = 1515

FIELD, FIELD_DK, FIELD_LT = hx("#9A8A72"), hx("#6A5C4A"), hx("#BBA98C")
TIMBER, TIMBER_DK, TIMBER_LT = hx("#7A5A3C"), hx("#4E3A28"), hx("#9C7A54")
ROPE = hx("#B8A070")
IRON = hx("#4A4B4E")
DRY = hx("#5A4C3E")
HULL, HULL_DK, HULL_PAINT = hx("#8A6A4A"), hx("#5A4430"), hx("#3E6A7A")
NET = hx("#6E7A5E")
ROCK, ROCK_DK = hx("#8C8478"), hx("#5E5850")
SLAB, SLAB_DK = hx("#A6B4BC"), hx("#6E7C86")
FROST = hx("#E4F0F6")
GLYPH = hx("#4A7A9A")


def bar(B, a, b, w, color, mi, h=None):
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return
    faces = B.box((0, 0, 0), (w, h or w, L), color, mi)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid


@model
def lib_dry_well_pg15():
    rnd = random.Random(SEED15 + 1)
    B = Builder(); mi = B.mat(material("dry_well_pg15_vc"))
    R, H = 11.0, 9.0
    # the well head: a ring of fieldstones in three courses round a dark dry shaft
    n = 14
    for c in range(3):
        for i in range(n):
            a = (i + 0.5 * (c % 2)) / n * 2 * math.pi
            col = (FIELD, FIELD_LT, FIELD_DK)[(i + c) % 3]
            B.blob((math.cos(a) * R, math.sin(a) * R, 1.6 + c * 3.0), (3.0, 2.4, 1.7), 1, 1.0, col, mi, rnd, amp=0.16)
    B.cyl((0, 0, 0.2), R - 2.6, R - 2.6, 0.4, 14, DRY, mi)                     # the cracked dry bottom (seen down the shaft)
    for k in range(5):
        a = rnd.uniform(0, 2 * math.pi)
        bar(B, (math.cos(a) * 2, math.sin(a) * 2, 0.5), (math.cos(a) * (R - 3), math.sin(a) * (R - 3), 0.5), 0.35, ROCK_DK, mi, h=0.1)
    B.cyl((0, 0, H + 0.2), R + 0.6, R + 0.6, 0.8, 16, FIELD_DK, mi)            # a capstone course
    # the windlass: an A-frame each side, the axle, a crank, the rope down and a bucket on the rim
    for s in (-1, 1):
        bar(B, (s * (R + 1), -4, H), (s * (R - 1), 0, H + 16), 1.3, TIMBER, mi)
        bar(B, (s * (R + 1), 4, H), (s * (R - 1), 0, H + 16), 1.3, TIMBER, mi)
    bar(B, (-(R + 1), 0, H + 15), (R + 1, 0, H + 15), 1.6, TIMBER_DK, mi)
    B.cyl((0, 0, H + 15), 2.0, 2.0, 8, 8, ROPE, mi, rot=(0, math.pi / 2))
    bar(B, (R + 1.5, 0, H + 15), (R + 2.5, 0, H + 11), 0.7, IRON, mi)
    bar(B, (R + 2.5, 0, H + 11), (R + 2.5, -3, H + 11), 0.7, IRON, mi)
    bar(B, (0, 2, H + 14), (0.4, 1.2, H - 2), 0.35, ROPE, mi)                   # the frayed rope end, hanging short
    B.cyl((R - 1.5, -R * 0.55, H + 1.0), 2.2, 1.7, 3.6, 10, TIMBER_LT, mi)      # the bucket on the rim
    B.cyl((R - 1.5, -R * 0.55, H + 2.8), 2.3, 2.3, 0.4, 10, IRON, mi)
    # the stone trough beside it, dry, a crack along it
    B.box((-R - 12, -10, 2.2), (8, 18, 4.4), FIELD, mi)
    B.box((-R - 12, -10, 4.2), (5.6, 15.6, 0.6), DRY, mi)
    B.finish("lib_dry_well_pg15", ao=0.45)


@model
def lib_stranded_boat_pg15():
    rnd = random.Random(SEED15 + 2)
    B = Builder(); mi = B.mat(material("stranded_boat_pg15_vc"))
    L, Wd, Dp = 56.0, 16.0, 9.0
    # the hull: planked ribs as stacked strakes along X, tapering to the bow (+X) and a square transom (-X)
    strakes = 4
    parts = []
    for k in range(strakes):
        z = 1.0 + k * Dp / strakes
        half = Wd / 2 * (0.55 + 0.45 * k / (strakes - 1))
        col = HULL_PAINT if k == strakes - 1 else (HULL if k % 2 else HULL_DK)
        for s in (-1, 1):
            segs = 5
            for i in range(segs):
                x0 = -L / 2 + i * L / segs; x1 = x0 + L / segs
                def w(x): t = (x + L / 2) / L; return half * (1.0 if t < 0.6 else max(0.05, 1 - (t - 0.6) / 0.4) ** 0.8)
                bar(B, (x0, s * w(x0), z), (x1, s * w(x1), z), Dp / strakes * 0.98, col, mi, h=0.8)
    B.box((-L / 2 + 0.4, 0, Dp / 2 + 0.6), (0.8, Wd * 0.98, Dp), HULL_DK, mi)    # the transom
    bar(B, (-L / 2, 0, 0.5), (L / 2 + 1, 0, 0.5), 1.6, HULL_DK, mi)              # the keel
    bar(B, (L / 2 - 1, 0, 0.5), (L / 2 + 2, 0, Dp + 2), 1.4, HULL_DK, mi)        # the stem
    B.box((0, 0, 2.0), (L * 0.8, Wd * 0.6, 0.6), TIMBER_LT, mi)                  # the deck boards inside
    # the wheelhouse box aft, its window band; the broken mast and a snapped boom on the sand
    B.box((-L / 2 + 10, 0, Dp + 4), (10, Wd * 0.55, 8), TIMBER_LT, mi)
    B.box((-L / 2 + 10, -Wd * 0.28, Dp + 5.5), (8, 0.3, 2.4), HULL_PAINT, mi)
    B.box((-L / 2 + 10, 0, Dp + 8.4), (11, Wd * 0.6, 0.8), HULL_DK, mi)
    bar(B, (4, 0, 2), (6, 0, Dp + 16), 1.4, TIMBER, mi)
    bar(B, (6, 0, Dp + 16), (9, 2, Dp + 18), 1.0, TIMBER_LT, mi)
    bar(B, (14, Wd / 2 + 6, 0.6), (34, Wd / 2 + 9, 0.6), 1.1, TIMBER, mi)
    # nets spilt over the side, a crate and floats
    for k in range(3):
        B.blob((rnd.uniform(-12, 10), -Wd / 2 - 3 - rnd.uniform(0, 5), 0.6), (5, 3, 0.9), 0, 1.0, NET, mi, rnd, amp=0.3)
    B.box((-6, -Wd / 2 - 12, 2.2), (5, 5, 4.4), TIMBER_LT, mi, rot=0.4)
    for k in range(3):
        B.cyl((rnd.uniform(-10, 12), -Wd / 2 - rnd.uniform(6, 12), 0.9), 1.0, 1.0, 1.6, 8, HULL_PAINT, mi)
    # the sand piled against the low side
    B.blob((0, -Wd / 2 + 1, 0.0), (L * 0.42, 5, 1.8), 1, 1.0, hx("#CDB48C"), mi, rnd, amp=0.12)
    B.finish("lib_stranded_boat_pg15", ao=0.45)


@model
def lib_vault_door_pg15():
    rnd = random.Random(SEED15 + 3)
    B = Builder(); mi = B.mat(material("vault_door_pg15_vc"))
    W, H = 30.0, 34.0
    # the rock it is cut into (lumps behind and round the frame)
    for k in range(11):
        a = k / 10 * math.pi
        B.blob((math.cos(a) * 30, 10, 4 + math.sin(a) * 30), (14, 12, 13), 1, 1.0, ROCK if k % 2 else ROCK_DK, mi, rnd, amp=0.3)
    B.box((0, 12, H / 2), (W + 30, 14, H + 8), ROCK_DK, mi)
    # the cut-stone frame: jambs, a lintel with frost along it, a sill step
    for s in (-1, 1):
        B.box((s * (W / 2 + 3), 0, H / 2), (6, 6, H), FIELD_LT, mi)
    B.box((0, 0, H + 3), (W + 14, 7, 6), FIELD_LT, mi)
    B.box((0, -0.5, H + 6.4), (W + 12, 6, 1.0), FROST, mi)
    for k in range(7):
        B.blob((-W / 2 + k * W / 6, -3.4, H + 0.4), (1.2, 0.8, 2.6), 0, 1.0, FROST, mi, rnd, amp=0.2)   # icicles
    B.box((0, -2, 0.8), (W + 16, 9, 1.6), FIELD, mi)
    # the sealed slab door: two leaves, a seam, an iron ring each, a round seal plate over the seam
    for s in (-1, 1):
        B.box((s * W / 4, 1, H / 2), (W / 2 - 0.4, 3, H), SLAB, mi)
        B.cyl((s * 4, -1.0, H / 2 - 2), 1.8, 1.8, 0.6, 10, IRON, mi, rot=(math.pi / 2, 0))
    B.cyl((0, -0.8, H / 2 + 6), 6.0, 6.0, 1.0, 16, SLAB_DK, mi, rot=(math.pi / 2, 0))
    B.cyl((0, -1.4, H / 2 + 6), 3.0, 3.0, 0.6, 12, GLYPH, mi, rot=(math.pi / 2, 0))
    # six glyph stones round the frame (the vault's own script: E7's seal)
    for k in range(6):
        a = math.pi * (0.1 + 0.8 * k / 5)
        x, z = math.cos(a) * (W / 2 + 14), H / 2 + math.sin(a) * (H / 2 + 6)
        B.box((x, -1.5, z), (5, 3, 5), FIELD, mi, rot=0.15 * (k - 2.5))
        B.box((x, -3.1, z), (2.6, 0.4, 2.6), GLYPH, mi, rot=0.15 * (k - 2.5) + 0.785)
    B.finish("lib_vault_door_pg15", ao=0.45)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_pg15.py", "seed": SEED15,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_pg15_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
