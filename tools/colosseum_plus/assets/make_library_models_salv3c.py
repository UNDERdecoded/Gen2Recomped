# COLOSSEUM+ asset library (CPLUS-SALVAGE-3C, 2026-12-27, "-- cpsalv3c"): THE SKYFALL CLIMB's pieces. USER (verbatim): "Keep
# skyfall camp make it more like a mountain your climbing I guess" + "Skyfall needs a lot more polish as well no low poly models".
# The new ascent room plus:salv_climb (R15's mouth -> switchbacks -> a rope bridge over a gorge -> the crew's hoist -> the summit
# col -> SKYFALL CAMP) dresses its climb with:
#   * lib_salv_ropebridge_cps3c  a rope-and-plank bridge, 150 u along X (origin = the deck's middle at the ends' height), sagging
#                                4 u, planks 20 u wide, two hand ropes, suspenders, a timber post pair + anchor stakes each end
#   * lib_salv_hoist_cps3c       the crew's rope hoist over a 36 u well: four timber posts 56 u tall (origin = the well's centre on
#                                the LOWER ledge), braces, a header beam with the sheave wheel, the cable down, a ladder, a rock-
#                                filled counterweight cage hung off the east side
#   * lib_salv_anchor_cps3c      a climbing anchor: an iron eye-bolt in a rock stub, a coiled fixed rope, a crew pennant on a stake
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y. Each file < 64 KB, <= 1500 triangles.
# Original geometry from code; no disc data, no reference image. Seeded.
#   blender.exe -b --factory-startup --python make_library_models_salv3c.py -- <outdir> [name,name,...]
import os, sys, math, random
_here = os.path.dirname(os.path.abspath(__file__))
_s3 = open(os.path.join(_here, "make_library_models_salv3.py"), encoding="utf-8").read()
exec(_s3.split("# ---- THE DOCK")[0])   # salv3's prelude: Builder/export, palettes, tube, ptube, sag, light
MODELS.clear()
SEED = 2612 + 3303

ROPE, ROPE_DK = hx("#B49A6E"), hx("#7E6A48")
PLANK, PLANK_DK, PLANK_LT = hx("#8C6C4A"), hx("#5C4632"), hx("#A8885E")
IRON = hx("#4A4C52")
ROCKC, ROCKD = hx("#8E6E56"), hx("#6A5242")
FLAG_R, FLAG_W = hx("#C8452E"), hx("#E8E2D2")


@model
def lib_salv_ropebridge_cps3c():
    B = Builder(); mi = vc(B, "ropebridge3c")
    rnd = random.Random(SEED + 1)
    L, W, SAG = 150.0, 20.0, 4.0
    def deck_z(x):
        t = (x + L / 2) / L
        return -SAG * 4 * t * (1 - t)
    # the planks (slightly uneven, a few cracked short)
    n = 30
    for k in range(n):
        x = -L / 2 + 3 + k * (L - 6) / (n - 1)
        w = W * (0.86 if rnd.random() < 0.12 else 1.0)
        col = PLANK if k % 3 else (PLANK_LT if k % 2 else PLANK_DK)
        B.box((x, rnd.uniform(-0.6, 0.6), deck_z(x) - 0.8), (3.6, w, 1.4), col, mi, rot=rnd.uniform(-0.05, 0.05))
    # the two stringer ropes under the plank ends, the sill beams
    for s in (-1, 1):
        sag(B, mi, (-L / 2, s * (W / 2 - 1.5), -1.6), (L / 2, s * (W / 2 - 1.5), -1.6), SAG, 0.7, ROPE_DK, 12)
    for e in (-1, 1):
        B.box((e * (L / 2 + 3.5), 0, -1.0), (5, W + 4, 2.2), PLANK_DK, mi)
    B.finish("lib_salv_ropebridge_cps3c", ao=0.35, top=0.24, bounce=0.06)


@model
def lib_salv_ropebridgeb_cps3c():
    # the bridge's rigging (same origin as the deck; split for the 64 KB cap): hand ropes, suspenders, posts, stakes, back-stays
    B = Builder(); mi = vc(B, "ropebridgeb3c")
    L, W, SAG = 150.0, 20.0, 4.0
    def deck_z(x):
        t = (x + L / 2) / L
        return -SAG * 4 * t * (1 - t)
    for s in (-1, 1):
        sag(B, mi, (-L / 2, s * (W / 2 + 0.5), 14.0), (L / 2, s * (W / 2 + 0.5), 14.0), SAG + 1.5, 0.6, ROPE, 12)
    # suspenders: hand rope -> stringer every few planks
    for k in range(1, 10):
        x = -L / 2 + k * L / 10
        t = (x + L / 2) / L
        zt = 14.0 - (SAG + 1.5) * 4 * t * (1 - t)
        for s in (-1, 1):
            tube(B, (x, s * (W / 2), zt), (x, s * (W / 2 - 1.2), deck_z(x) - 1.6), 0.28, 4, ROPE_DK, mi)
    # the end posts, rope wraps, anchor stakes and the back-stay ropes
    for e in (-1, 1):
        xe = e * (L / 2 + 2)
        for s in (-1, 1):
            B.box((xe, s * (W / 2 + 1), 8), (2.6, 2.6, 22), PLANK_DK, mi, bevel=0.3)
            B.box((xe, s * (W / 2 + 1), 19.4), (3.2, 3.2, 0.8), PLANK, mi)
            for q in range(3): B.cyl((xe, s * (W / 2 + 1), 11 + q * 1.3), 1.7, 1.7, 1.0, 6, ROPE, mi)
            xs = xe + e * 12
            B.box((xs, s * (W / 2 + 3), 1), (1.4, 1.4, 6), IRON, mi, rot=0.3 * s)
            tube(B, (xe, s * (W / 2 + 1), 14), (xs, s * (W / 2 + 3), 3), 0.5, 4, ROPE_DK, mi)
    B.finish("lib_salv_ropebridgeb_cps3c", ao=0.35, top=0.24, bounce=0.06)


@model
def lib_salv_hoist_cps3c():
    B = Builder(); mi = vc(B, "hoist3c")
    H, S = 56.0, 19.0
    for (x, y) in ((-S, -S), (S, -S), (-S, S), (S, S)):
        B.box((x, y, H / 2), (3.0, 3.0, H), PLANK_DK, mi)   # (no bevel: the 64 KB cap)
        B.box((x, y, 0.8), (5.0, 5.0, 1.6), IRON, mi)                           # the iron shoe
    # ring beams at three heights, cross braces on the back and the sides
    for z in (16.0, 33.0, H - 1.5):
        for s in (-1, 1):
            B.box((0, s * S, z), (2 * S + 3, 2.2, 2.2), PLANK, mi)
            B.box((s * S, 0, z), (2.2, 2 * S + 3, 2.2), PLANK, mi)
    for (a, b) in (((-S, S, 2), (S, S, 31)), ((S, S, 2), (-S, S, 31)), ((-S, -S, 18), (-S, S, 31)), ((S, -S, 18), (S, S, 31))):
        tube(B, a, b, 0.9, 4, PLANK_LT, mi)
    # the header beam and the sheave
    B.box((0, 0, H + 1.5), (2 * S + 10, 4.0, 3.4), PLANK_DK, mi, bevel=0.3)
    B.cyl((0, -2.6, H - 3.5), 4.2, 4.2, 1.6, 14, IRON, mi, rot=(math.pi / 2, 0))
    B.cyl((0, -3.4, H - 3.5), 1.2, 1.2, 3.0, 8, STEEL, mi, rot=(math.pi / 2, 0))
    # the cables down to the platform's hanger (the platform itself is the lift obstacle's own model)
    for s in (-1, 1):
        tube(B, (s * 3.6, -2.6, H - 3.5), (s * 12, 0, 6), 0.35, 4, CABLE, mi)
    # a ladder up the south-west post, a lantern on the header
    ladder(B, mi, -S - 2.4, -S, 0, H - 4, PLANK_LT)
    B.box((S + 4, -2, H - 2), (2.4, 2.4, 3.6), hx("#F2C86A"), mi)
    # the counterweight cage hung off the east side: an iron frame, rocks inside, its rope over the beam
    cx = S + 12
    for (x, y) in ((cx - 6, -6), (cx + 6, -6), (cx - 6, 6), (cx + 6, 6)):
        B.box((x, y, 12), (1.0, 1.0, 14), IRON, mi)
    for z in (5.5, 18.5):
        for s in (-1, 1):
            B.box((cx, s * 6, z), (13, 1.0, 1.0), IRON, mi)
            B.box((cx + s * 6, 0, z), (1.0, 13, 1.0), IRON, mi)
    rnd = random.Random(SEED + 7)
    for k in range(4):   # (4 rocks: the 64 KB cap)
        rr = rnd.uniform(3.0, 4.0)
        B.blob((cx + rnd.uniform(-3, 3), rnd.uniform(-3, 3), 6 + rnd.uniform(0, 5)), (rr, rr, rr), 1, 0.8, ROCKC if k % 2 else ROCKD, mi, rnd=rnd)
    tube(B, (cx, 0, 18.5), (S + 2, 0, H + 1), 0.4, 4, CABLE, mi)
    B.finish("lib_salv_hoist_cps3c", ao=0.35, top=0.22, bounce=0.05)


@model
def lib_salv_anchor_cps3c():
    B = Builder(); mi = vc(B, "anchor3c")
    rnd = random.Random(SEED + 11)
    B.blob((0, 0, 0), (7.0, 6.0, 6.0), 2, 0.55, ROCKC, mi, rnd=rnd)              # the rock stub
    B.cyl((0, -2, 5.6), 0.5, 0.5, 2.6, 6, IRON, mi)                             # the eye-bolt
    B.cyl((0, -2, 8.4), 1.4, 1.4, 0.5, 8, IRON, mi)
    for q in range(4):                                                          # the coiled fixed rope
        B.cyl((4.5, 3.5, 0.6 + q * 0.9), 4.2 - q * 0.25, 4.2 - q * 0.25, 0.8, 12, ROPE if q % 2 else ROPE_DK, mi, cap=False)
    sag(B, mi, (0, -2, 8.4), (4.5, 1.0, 3.8), 1.5, 0.45, ROPE, 5)
    sag(B, mi, (0, -2, 8.4), (-14, -6, 0.4), 2.5, 0.45, ROPE, 6)                # the rope running off down the climb
    B.box((-6, 4, 11), (1.0, 1.0, 22), PLANK_DK, mi)                            # the pennant stake
    B.quad([(-5.5, 4, 21.5), (3.5, 4, 19.8), (3.5, 4, 17.6), (-5.5, 4, 16.4)], FLAG_R, mi)
    B.quad([(-5.5, 4.05, 18.4), (1.0, 4.05, 17.6), (1.0, 4.05, 17.0), (-5.5, 4.05, 17.4)], FLAG_W, mi)
    B.finish("lib_salv_anchor_cps3c", ao=0.4, top=0.24, bounce=0.05)


for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    export(name)
