# COLOSSEUM+ asset library (RANGER round 2, 2026-12-24, "-- ranger2"): ORIGINAL model for RANGER SPOT 1's quest (RS1
# "Rockfall on the Mine Road": three SIGNAL FLARE cases the rockfall scattered) - built headless from code (no disc data, no
# reference image; seeded, so a run rebuilds the same file):
#   * lib_flare_case_rg2  a ranger's SIGNAL FLARE CASE knocked over in the sand: a ribbed hard case in ranger green with an
#                         orange band, its lid sprung open on the hinge, a foam tray with red flare sticks (one rolled out),
#                         latches, a carry handle, grit drifted against it
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y.
#   blender.exe -b --factory-startup --python make_library_models_ranger2.py -- <outdir> [name,name,...]
# then: python pack_glb.py <outdir>/<name>.glb  (each file < 64 KB)
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEEDR2 = 4902

SAND, SAND_LT = hx("#B89A6A"), hx("#D8C090")
GREEN, GREEN_DK, GREEN_LT = hx("#3E5C3A"), hx("#26392A"), hx("#5E7E52")
ORANGE = hx("#D8762C")
FOAM = hx("#33302C")
RED, RED_DK, CAP = hx("#C23A2A"), hx("#7E2218"), hx("#E8E0C8")
STEEL, STEEL_DK = hx("#8C9196"), hx("#44474A")


@model
def lib_flare_case_rg2():
    rnd = random.Random(SEEDR2 + 1)
    B = Builder(); mi = B.mat(material("flare_case_rg2_vc"))
    L, W, H = 12.0, 7.0, 3.6              # the case body (X long, Y deep, Z tall)
    tilt = 0.12                            # knocked a little askew in the sand
    # the sand drift it landed in
    B.blob((0.5, 0.6, 0.0), (9.5, 6.5, 1.1), 1, 1.0, SAND_LT, mi, rnd, amp=0.14)
    # the BODY: a ribbed shell, an orange band, the foam tray
    B.box((0, 0, H / 2 + 0.3), (L, W, H), GREEN, mi, bevel=0.35, rot=tilt)
    for k in range(4):
        x = -L / 2 + 1.6 + k * (L - 3.2) / 3
        B.box((x, -W / 2 - 0.05, H / 2 + 0.3), (0.7, 0.3, H - 0.6), GREEN_DK, mi, rot=tilt)
    B.box((0, -W / 2 - 0.12, H - 0.5), (L - 0.6, 0.2, 0.7), ORANGE, mi, rot=tilt)
    B.box((0, 0, H + 0.32), (L - 0.9, W - 0.9, 0.2), FOAM, mi, rot=tilt)
    # flare sticks in the tray (red tubes, cream caps), along X
    for k in range(3):
        y = -1.8 + k * 1.8
        B.cyl((-3.8, y, H + 0.75), 0.6, 0.6, 7.2, 8, RED if k != 1 else RED_DK, mi, rot=(0, math.pi / 2))
        B.cyl((3.6, y, H + 0.75), 0.68, 0.68, 0.9, 8, CAP, mi, rot=(0, math.pi / 2))
    # the LID sprung open on its hinge (the back edge, +Y), leaning back
    lid = B.box((0, W / 2 + 1.2, H + 2.4), (L, 1.0, W * 0.72), GREEN_LT, mi, bevel=0.3)
    for k in range(3):
        x = -L / 2 + 2.2 + k * (L - 4.4) / 2
        B.box((x, W / 2 + 0.6, H + 2.4), (1.4, 0.3, W * 0.6), GREEN_DK, mi)
    B.box((0, W / 2 + 0.6, H + 4.4), (4.0, 0.25, 1.2), ORANGE, mi)                 # the lid's flare mark
    B.box((0, W / 2 + 0.6, H + 4.4), (1.2, 0.3, 2.8), CAP, mi)
    # the hinge pins, two latches hanging open, the carry handle
    for s in (-1, 1):
        B.cyl((s * (L / 2 - 1.5), W / 2 + 0.2, H + 0.4), 0.35, 0.35, 1.4, 6, STEEL_DK, mi, rot=(0, math.pi / 2))
        B.box((s * (L / 2 - 2.0), -W / 2 - 0.3, H - 0.2), (1.2, 0.3, 1.6), STEEL, mi, rot=tilt)
    B.box((0, -W / 2 - 0.6, H * 0.55), (4.2, 0.5, 0.5), STEEL_DK, mi, rot=tilt)
    # one flare rolled out onto the sand
    B.cyl((6.0, -5.2, 0.9), 0.6, 0.6, 7.0, 8, RED, mi, rot=(0, math.pi / 2 - 0.4))
    B.cyl((9.0, -6.6, 0.9), 0.68, 0.68, 0.9, 8, CAP, mi, rot=(0, math.pi / 2 - 0.4))
    # grit drifted against the front
    for k in range(5):
        B.blob((rnd.uniform(-5, 5), -W / 2 - 1.2, 0.3), (rnd.uniform(1.0, 2.0), 1.0, rnd.uniform(0.5, 0.9)), 1, 1.0, SAND, mi, rnd, amp=0.2)
    B.finish("lib_flare_case_rg2", ao=0.4)


# ranger4 (CPLUS-RANGER-4, "-- ranger4"): the `bramble` ranger obstacle (BURN clears it) - a DRY THORN THICKET grown across
# a way: a low mound of dead grey-brown stems arching out and crossing in every direction, hooked thorns along them, a few
# clumps of dead tan leaves and seed heads caught in it, wind-blown grit and old stalks at its foot. About 28 u across,
# 15 u tall (Wes 17.5) - too thick and too thorny to push through; a fire burns it away (the ash patch is code-built).
BARK, BARK_DK, BARK_LT = hx("#6A5A48"), hx("#43372C"), hx("#8E7C64")
LEAF, LEAF_DK, SEED = hx("#A88E58"), hx("#7A6A3E"), hx("#C8B484")
EARTH = hx("#7C6448")


@model
def lib_bramble_rg4():
    rnd = random.Random(SEEDR2 + 4)
    B = Builder(); mi = B.mat(material("bramble_rg4_vc"))
    R, HT = 13.0, 14.0
    # the litter mound under it
    B.blob((0, 0, 0.0), (R * 0.95, R * 0.8, 1.6), 1, 1.0, EARTH, mi, rnd, amp=0.2)
    B.blob((rnd.uniform(-2, 2), rnd.uniform(-2, 2), 0.6), (R * 0.6, R * 0.5, 2.6), 0, 1.0, BARK_DK, mi, rnd, amp=0.25)
    stems = []
    # the main canes: from roots near the middle, arching up and out (two bent segments each)
    for k in range(21):
        az = k * 2.399 + rnd.uniform(-0.3, 0.3)
        r0 = rnd.uniform(0.0, R * 0.35)
        base = (math.cos(az) * r0, math.sin(az) * r0, 0.8)
        L1, L2 = rnd.uniform(6.5, 9.5), rnd.uniform(5.5, 8.5)
        el1, el2 = rnd.uniform(0.55, 1.15), rnd.uniform(-0.25, 0.35)    # up and out, then arching over
        d1 = (math.cos(az) * math.cos(el1), math.sin(az) * math.cos(el1), math.sin(el1))
        az2 = az + rnd.uniform(-0.6, 0.6)
        d2 = (math.cos(az2) * math.cos(el2), math.sin(az2) * math.cos(el2), math.sin(el2))
        mid = (base[0] + d1[0] * L1, base[1] + d1[1] * L1, min(HT, base[2] + d1[2] * L1))
        col = BARK if k % 3 else (BARK_LT if k % 2 else BARK_DK)
        stems.append((base, d1, L1, 0.55, 0.34, col))
        stems.append((mid, d2, L2, 0.34, 0.14, col))
    # cross twigs filling the tangle
    for k in range(18):
        c = (rnd.uniform(-R * 0.75, R * 0.75), rnd.uniform(-R * 0.65, R * 0.65), rnd.uniform(2.0, HT * 0.75))
        if c[0] ** 2 / (R * R) + c[1] ** 2 / (R * R * 0.7) > 0.7: continue
        az, el = rnd.uniform(0, 2 * math.pi), rnd.uniform(-0.5, 0.6)
        d = (math.cos(az) * math.cos(el), math.sin(az) * math.cos(el), math.sin(el))
        stems.append((c, d, rnd.uniform(3.5, 6.5), 0.22, 0.08, BARK_DK if k % 2 else BARK))

    def along(p, d, L, r1, r2, col, thorns):
        # a stem as a cylinder from p along d: cyl's +Z axis -> d via rot (rx about X, then ry about Y)
        rx = -math.asin(max(-1.0, min(1.0, d[1])))
        ry = math.atan2(d[0], d[2])
        B.cyl(p, r1, r2, L, 4, col, mi, cap=False, rot=(rx, ry))    # (open, 4 sides: the < 64 KB budget)
        for t in range(thorns):
            u = (t + 0.6) / (thorns + 0.4)
            q = (p[0] + d[0] * L * u, p[1] + d[1] * L * u, p[2] + d[2] * L * u)
            a = rnd.uniform(0, 2 * math.pi)
            # a thorn: a tiny cone sticking out sideways
            tx, ty = math.cos(a), math.sin(a)
            trx = -math.asin(max(-1.0, min(1.0, ty * 0.9)))
            try_ = math.atan2(tx, 0.3)
            B.cyl(q, 0.16, 0.0, 1.1, 3, BARK_LT, mi, cap=False, rot=(trx, try_))

    for i, (p, d, L, r1, r2, col) in enumerate(stems):
        along(p, d, L, r1, r2, col, 2 if r1 > 0.5 else (1 if r1 > 0.3 else 0))   # (thorns: 2 on a cane's root half, 1 on its tip, none on twigs - the < 64 KB budget)
    # dead leaf clumps and seed heads caught in it
    for k in range(6):
        az = rnd.uniform(0, 2 * math.pi); rr = rnd.uniform(R * 0.2, R * 0.7)
        B.blob((math.cos(az) * rr, math.sin(az) * rr, rnd.uniform(4, HT * 0.8)), (rnd.uniform(1.4, 2.4), rnd.uniform(1.2, 2.0), rnd.uniform(0.9, 1.4)), 0, 1.0,
               LEAF if k % 2 else LEAF_DK, mi, rnd, amp=0.35, flat_bottom=False)
    for k in range(6):  # seed heads: small pale cones on stalk tips
        az = rnd.uniform(0, 2 * math.pi); rr = rnd.uniform(R * 0.3, R * 0.8)
        B.cyl((math.cos(az) * rr, math.sin(az) * rr, rnd.uniform(6, HT)), 0.6, 0.15, 1.6, 4, SEED, mi, cap=False)
    # old stalks and grit at the foot
    for k in range(10):
        az = rnd.uniform(0, 2 * math.pi); rr = rnd.uniform(R * 0.7, R * 1.0)
        B.cyl((math.cos(az) * rr, math.sin(az) * rr, 0.2), 0.18, 0.05, rnd.uniform(2.0, 4.0), 3, LEAF_DK, mi, rot=(rnd.uniform(-0.4, 0.4), rnd.uniform(-0.4, 0.4)))
    B.finish("lib_bramble_rg4", ao=0.55)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_ranger2.py", "seed": SEEDR2,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_ranger2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
