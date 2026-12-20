# COLOSSEUM+ asset library (LEGENDS round 17): ORIGINAL models for chapter E10 "Echoes of Orre" - the GREEN AGE's standing
# stone, the FOUNDING-era ranch at the oasis (Phenac being built, Pyrite's first shaft) and the FUTURE RIDGE - built headless
# from code (no disc data; seeded, so a run rebuilds the same files):
#   * lib_standing_stone  the first STANDING STONE: a tall rough monolith, a ring of carved leaves round an hourglass-like
#                         waist line, a low kerb of set stones at its foot
#   * lib_stone_sledge    the cut stone lying on a log sledge with rope traces (the haul from the river cliff)
#   * lib_wind_pump       the ranch's wind pump: a timber lattice tower, a many-bladed wheel, a tail vane, a pump rod
#   * lib_first_pump      PHENAC's FIRST PUMP: a dressed-stone plinth, a cast-iron pump body with a long lever, a big
#                         valve wheel, a pipe into the ground, a bronze maker's plate (blank: the mark is Wes's to make)
#   * lib_scaffold        timber scaffolding: poles, ledgers, plank decks, a ladder
#   * lib_adobe_wall      a half-built adobe wall: courses stepping down, a gap, loose bricks, a mortar tub
#   * lib_hay_bales       a stack of hay bales
#   * lib_trough          a plank water trough on legs
#   * lib_headframe       Pyrite's first mine HEADFRAME: a timber A-frame, a sheave wheel, a shaft collar, a cart on rails
#   * lib_wagon           a covered wagon: canvas hood, spoked wheels, a tongue
#   * lib_storm_cloud     a towering storm cloud mass (the ridge's sea storm), dark with a lit underside
#   * lib_coast_lights    a distant shoreline: low dark buildings with lit windows and a beacon (the ridge's view)
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the field camera at f 0).
# Run (TEMP / config on a scratch drive, see the kit's run_blender.ps1):
#   blender.exe -b --factory-startup --python make_library_models_l17.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, tex_*, material, Builder, export, model, MODELS, OUT, ONLY
MODELS.clear()
SEED17 = 1717

WOOD, WOOD_DK, WOOD_LT = hx("#8A6440"), hx("#5E4228"), hx("#B08A5E")
IRON, IRON_DK, BRONZE = hx("#4A4C50"), hx("#2C2E32"), hx("#A8783A")
ADOBE, ADOBE_DK, ADOBE_LT = hx("#C89668"), hx("#A47450"), hx("#DDB088")
STONE, STONE_DK, STONE_LT = hx("#8E8C84"), hx("#62605A"), hx("#B4B0A6")
MOSS, HAY, HAY_DK, CANVAS = hx("#5E7A3A"), hx("#D8B860"), hx("#B0903E"), hx("#E4DCC8")


def beam(B, a, b, w, color, mi):
    """a square timber from point a to point b (Vector), w thick"""
    a, b = Vector(a), Vector(b)
    d = b - a
    L = d.length
    if L < 1e-4: return
    faces = B.box((0, 0, 0), (w, w, L), color, mi)
    z = Vector((0, 0, 1))
    q = z.rotation_difference(d.normalized())
    mid = (a + b) / 2
    for v in {v for f in faces for v in f.verts}:
        v.co = q @ v.co + mid


@model
def lib_standing_stone():
    rnd = random.Random(SEED17 + 1)
    B = Builder(); mi = B.mat(material("standing_stone_vc"))
    # the monolith: stacked, slightly twisted rough slabs, tapering
    h = 0.0
    for k, (w, d, sh) in enumerate([(13, 8, 10), (12, 7.5, 10), (11, 7, 9), (9.5, 6.4, 8), (7.5, 5.4, 6)]):
        B.blob((rnd.uniform(-0.6, 0.6), rnd.uniform(-0.4, 0.4), h - 1.5), (w / 2, d / 2, sh / 1.3), 2, 1.0,
               STONE if k % 2 == 0 else STONE_LT, mi, rnd, amp=0.12)
        h += sh * 0.9
    # the carved ring of leaves (raised pale leaves round the waist) and the cut line across the face
    for k in range(12):
        a = k * math.tau / 12
        B.blob((math.cos(a) * 6.0, math.sin(a) * 3.9, 15.5 + math.sin(a * 2) * 0.6), (1.4, 0.7, 2.0), 1, 1.0, hx("#CFE0B0"), mi, rnd, amp=0.08)
    B.box((0, -3.6, 20), (6.0, 0.6, 0.7), hx("#E8F0D8"), mi)
    B.box((0, -3.6, 12), (6.0, 0.6, 0.7), hx("#E8F0D8"), mi)
    for s in (-1, 1):   # the hourglass's two slants between the lines
        B.box((s * 1.3, -3.7, 16), (0.6, 0.6, 8.6), hx("#E8F0D8"), mi, rot=0)
    # moss on the north side, a kerb of set stones round the foot
    for k in range(4):
        B.blob((rnd.uniform(-4, 4), 3.0, rnd.uniform(2, 20)), (2.2, 1.0, 2.4), 1, 1.0, MOSS, mi, rnd, amp=0.2)
    for k in range(9):
        a = k * math.tau / 9 + 0.2
        B.blob((math.cos(a) * 12, math.sin(a) * 10, 0), (2.6, 2.0, 1.6), 1, 1.0, STONE_DK, mi, rnd, amp=0.25)
    B.finish("lib_standing_stone", ao=0.35, top=0.3, bounce=0.05)


@model
def lib_stone_sledge():
    rnd = random.Random(SEED17 + 2)
    B = Builder(); mi = B.mat(material("stone_sledge_vc"))
    for x in (-7, 7):   # the two log runners
        B.cyl((x, -20, 2.2), 2.2, 2.2, 40, 8, WOOD_DK, mi, rot=(math.pi / 2, 0))
    for y in (-14, 0, 14):   # cross bearers
        B.box((0, y, 4.6), (20, 3, 2.2), WOOD, mi, bevel=0.3)
    # the cut stone lying along the sledge, its fresh face pale
    B.blob((0, 0, 4.5), (6.5, 16, 5.2), 2, 1.0, STONE, mi, rnd, amp=0.08)
    B.box((0, -16.5, 9.0), (10, 0.8, 8), STONE_LT, mi)
    # rope traces forward and a coil
    for x in (-5, 5):
        beam(B, (x, -18, 6), (x * 2.2, -40, 2.5), 0.9, hx("#C8B080"), mi)
    B.cyl((12, -10, 0), 3.4, 3.0, 2.0, 10, hx("#C8B080"), mi)
    B.finish("lib_stone_sledge", ao=0.35, top=0.25)


@model
def lib_wind_pump():
    B = Builder(); mi = B.mat(material("wind_pump_vc"))
    H = 62.0
    legs = [(-9, -9), (9, -9), (9, 9), (-9, 9)]
    top = 2.6
    for (x, y) in legs:   # four splayed legs
        beam(B, (x, y, 0), (x * top / 9, y * top / 9, H), 1.6, WOOD, mi)
    for k in range(1, 5):   # cross braces and girts
        z0, z1 = H * (k - 1) / 4, H * k / 4
        f0, f1 = 1 - (1 - top / 9) * z0 / H, 1 - (1 - top / 9) * z1 / H
        for i in range(4):
            (ax, ay), (bx, by) = legs[i], legs[(i + 1) % 4]
            beam(B, (ax * f0, ay * f0, z0), (bx * f1, by * f1, z1), 0.8, WOOD_DK, mi)
            beam(B, (ax * f1, ay * f1, z1), (bx * f1, by * f1, z1), 0.9, WOOD_LT, mi)
    # the platform, the wheel (hub + many blades) facing the camera (-y), the tail vane behind
    B.box((0, 0, H), (8, 8, 1.2), WOOD, mi)
    B.box((0, 1, H + 4), (3, 9, 3), IRON, mi, bevel=0.4)
    hub = Vector((0, -5, H + 5))
    B.cyl(tuple(hub), 2.2, 2.2, 2.5, 10, IRON_DK, mi, rot=(math.pi / 2, 0))
    for k in range(12):
        a = k * math.tau / 12
        p = hub + Vector((math.cos(a) * 9.5, 0, math.sin(a) * 9.5))
        B.box(tuple(p), (2.6, 0.3, 10.5), hx("#C9C2B2") if k % 2 else hx("#B7AF9E"), mi, rot=0)
    B.cyl(tuple(hub - Vector((0, 0.4, 0))), 15, 15, 0.6, 16, IRON_DK, mi, rot=(math.pi / 2, 0), cap=False)
    beam(B, (0, 2, H + 5), (0, 22, H + 6), 0.9, IRON, mi)
    B.box((0, 24, H + 7), (0.4, 9, 7), hx("#B8463A"), mi)
    # the pump rod down the middle, the pump head and a small tank at the foot
    beam(B, (0, 0, H), (0, 0, 4), 0.6, IRON, mi)
    B.box((0, 0, 3), (3, 3, 6), IRON_DK, mi, bevel=0.3)
    B.cyl((7, -6, 0), 5, 5, 6, 14, WOOD_DK, mi)
    B.finish("lib_wind_pump", ao=0.25, top=0.25, bounce=0.05)


@model
def lib_first_pump():
    # legends18: rebuilt (the coordinator: "primitive boxes and cylinders") - a FOUNDRY-CAST hand pump the way the 1940s
    # frontier made them: a dressed-stone plinth of coursed blocks with a chamfered cap, a cast-iron column with a base
    # flange, a fluted shaft and banded rings, the round AIR CHAMBER dome and finial, a lipped spout with a drip lip, the
    # long lever on a pivot fork with a counterweight ball, a spoked VALVE WHEEL on its own fluted pedestal, flanged pipes
    # with bolt heads into the ground, a rope-wrapped bucket hook and the blank BRONZE maker's plate on the plinth face
    rnd = random.Random(SEED17 + 4)
    B = Builder(); mi = B.mat(material("first_pump_vc"))
    bm = B.bm
    # the plinth: coursed blocks (two courses, staggered), a chamfered cap slab, a worn step at the front
    for c, (w, d, z0, h) in enumerate([(24, 20, 0, 3.2), (20, 16, 3.2, 3.0)]):
        n = 2 if c == 0 else 1
        for k in range(n):
            bw = w / n
            x = -w / 2 + bw * (k + 0.5) + (bw / 2 if c == 1 and k == n - 1 else 0) * 0
            B.box((x, 0, z0 + h / 2), (bw - 0.25, d, h - 0.15), [STONE, STONE_LT, STONE_DK][rnd.randrange(3)], mi)
    B.box((0, 0, 6.6), (19, 15, 1.0), STONE_LT, mi)
    B.box((0, -11.5, 0.7), (12, 3.2, 1.4), STONE_DK, mi)
    # the cast-iron column: base flange + bolts, fluted shaft (12 flutes as shallow ribs), banded rings
    B.cyl((0, 1, 7.1), 4.6, 4.2, 1.2, 12, IRON_DK, mi)
    B.cyl((0, 1, 8.3), 3.2, 2.7, 12.5, 12, IRON, mi)
    for z in (11.5, 17.5):
        B.cyl((0, 1, z), 3.4, 3.4, 0.8, 12, IRON_DK, mi, cap=False)
    # the air chamber: a dome on a collar, a finial
    B.cyl((0, 1, 21.0), 3.6, 3.6, 1.0, 12, IRON_DK, mi)
    rows = []
    R0, Z0 = 3.4, 22.0
    for k in range(4):
        el = (math.pi / 2) * k / 3
        rows.append([bm.verts.new((math.cos(t * math.tau / 12) * R0 * max(0.05, math.cos(el)), 1 + math.sin(t * math.tau / 12) * R0 * max(0.05, math.cos(el)), Z0 + R0 * 1.15 * math.sin(el))) for t in range(12)])
    for k in range(3):
        for t in range(12):
            f = bm.faces.new([rows[k][t], rows[k][(t + 1) % 12], rows[k + 1][(t + 1) % 12], rows[k + 1][t]])
            B.tag([f], IRON, mi); f.smooth = True
    B.cyl((0, 1, Z0 + R0 * 1.15 - 0.2), 0.9, 0.5, 1.6, 8, BRONZE, mi)
    B.cyl((0, 1, Z0 + R0 * 1.15 + 1.2), 0.3, 0.9, 1.2, 6, BRONZE, mi)
    # the spout: a bent pipe to the front (-y) with a thickened lip and a drip lip
    prev = Vector((0, -1.8, 16.5))
    for k in range(1, 4):
        t = k / 3
        cur = Vector((0, -1.8 - 6.0 * t, 16.5 - 4.5 * t * t))
        beam(B, tuple(prev), tuple(cur), 1.5, IRON, mi)
        prev = cur
    B.cyl(tuple(prev - Vector((0, 0, 0.6))), 1.2, 1.0, 1.2, 8, IRON_DK, mi)
    # the lever: a pivot fork on the column's back, a curved handle, a counterweight ball
    for x in (-1.0, 1.0):
        B.box((x, 4.2, 19.4), (0.6, 2.0, 3.0), IRON_DK, mi)
    B.cyl((0, 4.4, 20.2), 0.5, 0.5, 2.8, 8, BRONZE, mi, rot=(0, math.pi / 2))
    pts = [Vector((0, 4.4, 20.2)), Vector((0, 8.5, 22.2)), Vector((0, 13, 23.6)), Vector((0, 17, 24.2))]
    for a, b in zip(pts, pts[1:]):
        beam(B, tuple(a), tuple(b), 1.0, IRON, mi)
    B.cyl((0, 17.8, 24.3), 0.9, 0.9, 3.4, 8, WOOD, mi, rot=(0, math.pi / 2))
    beam(B, (0, 4.4, 20.2), (0, 1.5, 18.4), 0.8, IRON, mi)
    B.cyl((0, 1.0, 16.8), 1.3, 1.3, 1.6, 8, IRON_DK, mi)
    # the VALVE WHEEL on its pedestal (east): fluted post, a hub, a rim, six spokes, the gland nut
    B.box((12.5, 2, 3.6), (3.4, 3.4, 7.2), STONE, mi, bevel=0.3)
    B.cyl((12.5, 2, 7.2), 1.3, 1.1, 5.2, 8, IRON_DK, mi)
    c = Vector((14.4, 2, 13.4))
    B.cyl(tuple(c - Vector((1.2, 0, 0))), 1.0, 1.0, 1.6, 8, IRON_DK, mi, rot=(0, math.pi / 2))
    rim_r = 5.2
    B.cyl(tuple(c), rim_r, rim_r, 0.9, 16, hx("#8A2C24"), mi, rot=(0, math.pi / 2), cap=False)
    for k in range(5):
        a = k * math.tau / 5 + 0.3
        beam(B, tuple(c), tuple(c + Vector((0, math.cos(a) * (rim_r - 0.3), math.sin(a) * (rim_r - 0.3)))), 0.45, hx("#7A2620"), mi)
    B.cyl(tuple(c + Vector((0.2, 0, 0))), 1.1, 1.1, 0.9, 8, BRONZE, mi, rot=(0, math.pi / 2))
    # flanged pipes into the ground (west), bolt heads on each flange
    beam(B, (-3.2, 4, 7.4), (-3.2, 4, 1.8), 1.7, IRON_DK, mi)
    beam(B, (-3.2, 4, 1.8), (-16, 4, 1.8), 1.7, IRON_DK, mi)
    B.cyl((-3.2, 4, 5.0), 1.5, 1.5, 0.6, 8, IRON, mi)
    B.cyl((-9.0, 4, 1.8), 1.5, 1.5, 0.6, 8, IRON, mi, rot=(0, math.pi / 2))
    # a bucket on the hook, the blank bronze maker's plate on the plinth face
    B.cyl((6.5, -9.0, 7.1), 1.8, 1.4, 2.6, 8, WOOD_DK, mi)
    B.box((0, -8.1, 4.6), (6.0, 0.5, 2.9), BRONZE, mi)
    B.finish("lib_first_pump", ao=0.32, top=0.3, bounce=0.06)


@model
def lib_scaffold():
    rnd = random.Random(SEED17 + 5)
    B = Builder(); mi = B.mat(material("scaffold_vc"))
    W, D, H = 36.0, 10.0, 36.0
    for x in (-W / 2, -W / 6, W / 6, W / 2):
        for y in (-D / 2, D / 2):
            beam(B, (x + rnd.uniform(-0.4, 0.4), y, 0), (x, y, H + rnd.uniform(-1, 2)), 1.1, WOOD_LT, mi)
    for z in (12, 24, 35):
        for y in (-D / 2, D / 2):
            beam(B, (-W / 2 - 1, y, z), (W / 2 + 1, y, z), 0.9, WOOD, mi)
        for k in range(7):   # plank deck
            B.box((-W / 2 + 2.5 + k * (W - 5) / 6, 0, z + 0.7), (W / 7 - 0.4, D + 1, 0.5), WOOD_LT if k % 2 else WOOD, mi)
    for i in range(3):   # diagonal braces on the front
        beam(B, (-W / 2 + i * W / 3, -D / 2 - 0.6, 0.5), (-W / 2 + (i + 1) * W / 3, -D / 2 - 0.6, 12), 0.7, WOOD_DK, mi)
    # a ladder leaning on the front, a bucket on a rope
    for s in (-1.8, 1.8):
        beam(B, (W / 2 - 6 + s, -D / 2 - 9, 0), (W / 2 - 6 + s, -D / 2 - 1, 24), 0.7, WOOD_DK, mi)
    for k in range(1, 8):
        t = k / 8
        B.box((W / 2 - 6, -D / 2 - 9 + 8 * t, 24 * t), (3.8, 0.5, 0.5), WOOD, mi)
    B.cyl((-8, -D / 2 - 1.2, 18), 1.6, 1.3, 2.6, 8, WOOD_DK, mi)
    B.finish("lib_scaffold", ao=0.3, top=0.25)


@model
def lib_adobe_wall():
    rnd = random.Random(SEED17 + 6)
    B = Builder(); mi = B.mat(material("adobe_wall_vc"))
    # brick courses stepping down toward the gap (right), the wall's foot of rubble
    L, BW, BH = 48.0, 8.0, 3.6
    for c in range(6):
        n = int((L / BW) * (1 - c / 8.0))
        off = (BW / 2) if c % 2 else 0
        for i in range(n):
            if i * BW + off > L - 2: break
            x = -L / 2 + off + i * BW + BW / 2
            if c >= 4 and i > n - 3: continue
            B.box((x, rnd.uniform(-0.2, 0.2), c * BH + BH / 2), (BW - 0.35, 4.6, BH - 0.3),
                  [ADOBE, ADOBE_DK, ADOBE_LT][rnd.randrange(3)], mi)
    for k in range(5):   # loose bricks and a mortar tub
        B.box((L / 2 + rnd.uniform(2, 14), rnd.uniform(-8, 6), 1.4 + (k % 3) * 2.8), (BW - 0.4, 4.2, BH - 0.3), ADOBE, mi, rot=rnd.uniform(-0.3, 0.3))
    B.cyl((L / 2 + 10, -12, 0), 4, 3.5, 3, 12, WOOD_DK, mi)
    B.cyl((L / 2 + 10, -12, 2.6), 3.4, 3.4, 0.4, 12, hx("#9C8670"), mi)
    B.finish("lib_adobe_wall", ao=0.35, top=0.25)


@model
def lib_hay_bales():
    rnd = random.Random(SEED17 + 7)
    B = Builder(); mi = B.mat(material("hay_bales_vc"))
    spots = [(-7, 0, 0), (7, 0, 0), (0, 6, 0), (-3.5, 2, 6), (4, 2, 6), (0, 3, 12)]
    for (x, y, z) in spots:
        B.box((x, y, z + 3), (13, 7, 6), HAY if rnd.random() < 0.6 else HAY_DK, mi, bevel=0.6, rot=rnd.uniform(-0.15, 0.15))
        for s in (-3, 3):
            B.box((x + s, y - 3.6, z + 3), (0.5, 0.3, 6.2), hx("#7A5E30"), mi)
    B.finish("lib_hay_bales", ao=0.35, top=0.3)


@model
def lib_trough():
    B = Builder(); mi = B.mat(material("trough_vc"))
    B.box((0, 0, 4.5), (28, 8, 0.8), WOOD, mi)
    for y in (-4, 4):
        B.box((0, y, 6.5), (28, 0.8, 4.8), WOOD if y < 0 else WOOD_DK, mi)
    for x in (-14, 14):
        B.box((x, 0, 6.5), (0.8, 8.8, 4.8), WOOD_DK, mi)
    for x in (-11, 11):
        for y in (-3, 3):
            B.box((x, y, 2), (1.2, 1.2, 4), WOOD_DK, mi)
    B.box((0, 0, 7.6), (26.4, 6.4, 0.3), hx("#5C88A0"), mi)
    B.finish("lib_trough", ao=0.3, top=0.3)


@model
def lib_headframe():
    B = Builder(); mi = B.mat(material("headframe_vc"))
    H = 52.0
    # the shaft collar: a timber-lined square with a dark mouth, a low rail
    B.box((0, 0, 1), (26, 26, 2), WOOD_DK, mi)
    B.box((0, 0, 1.6), (18, 18, 1.4), hx("#141210"), mi)
    for (x, y) in [(-11, -11), (11, -11), (11, 11), (-11, 11)]:
        beam(B, (x, y, 0), (x * 0.25, y * 0.25 + 1, H), 1.8, WOOD, mi)
    for z in (14, 28, 40):
        f = 1 - 0.75 * z / H
        for (ax, ay, bx, by) in [(-11, -11, 11, -11), (11, -11, 11, 11), (11, 11, -11, 11), (-11, 11, -11, -11)]:
            beam(B, (ax * f, ay * f, z), (bx * f, by * f, z), 1.0, WOOD_LT, mi)
    # the back leg (the A-frame's strut) and the sheave wheel at the top facing the camera
    beam(B, (0, 34, 0), (0, 3, H - 4), 1.8, WOOD, mi)
    c = Vector((0, 0, H + 2))
    B.cyl(tuple(c), 7, 7, 1.4, 20, IRON_DK, mi, rot=(math.pi / 2, 0), cap=False)
    for k in range(6):
        a = k * math.tau / 6
        beam(B, tuple(c), tuple(c + Vector((math.cos(a) * 6.8, 0, math.sin(a) * 6.8))), 0.6, IRON, mi)
    B.box((0, 0, H - 1), (6, 6, 2), WOOD_DK, mi)
    beam(B, (0, 0, H + 2), (0, 0, 2), 0.3, hx("#3A3630"), mi)
    # rails out of the collar to the front and an ore cart
    for x in (-3, 3):
        B.box((x, -26, 2.3), (0.6, 30, 0.6), IRON, mi)
    for k in range(6):
        B.box((0, -14 - k * 5, 1.9), (10, 1.2, 0.6), WOOD_DK, mi)
    B.box((0, -30, 6), (8, 11, 5), IRON, mi, bevel=0.4)
    B.box((0, -30, 8.9), (7, 10, 1.2), hx("#6A5A48"), mi)
    for x in (-3.6, 3.6):
        for y in (-34, -26):
            B.cyl((x, y, 2.6), 1.6, 1.6, 0.8, 10, IRON_DK, mi, rot=(0, math.pi / 2))
    B.finish("lib_headframe", ao=0.3, top=0.25, bounce=0.05)


@model
def lib_wagon():
    B = Builder(); mi = B.mat(material("wagon_vc"))
    B.box((0, 0, 9), (14, 30, 5), WOOD, mi, bevel=0.3)
    B.box((0, 0, 6.3), (12, 28, 0.8), WOOD_DK, mi)
    # the canvas hood: arched hoops and a skin
    SEG = 8
    bm = B.bm
    rows = []
    for yk in range(5):
        y = -13 + yk * 6.5
        rows.append([bm.verts.new((math.cos(math.pi * s / SEG) * 7.6, y, 11.5 + math.sin(math.pi * s / SEG) * 10)) for s in range(SEG + 1)])
    for yk in range(4):
        for s in range(SEG):
            f = bm.faces.new([rows[yk][s], rows[yk][s + 1], rows[yk + 1][s + 1], rows[yk + 1][s]])
            B.tag([f], CANVAS if yk % 2 == 0 else hx("#D6CDB6"), mi); f.smooth = True
    for y in (-13, 13):   # the hoops' ends
        B.cyl((0, y, 11.5), 7.9, 7.9, 0.8, 14, WOOD_DK, mi, rot=(math.pi / 2, 0), cap=False)
    for x in (-8, 8):
        for y in (-10, 10):
            c = Vector((x, y, 6))
            B.cyl(tuple(c), 6, 6, 1.0, 16, WOOD_DK, mi, rot=(0, math.pi / 2), cap=False)
            for k in range(6):
                a = k * math.tau / 6
                beam(B, tuple(c), tuple(c + Vector((0, math.cos(a) * 5.8, math.sin(a) * 5.8))), 0.5, WOOD, mi)
    beam(B, (0, -15, 6), (0, -32, 3), 1.2, WOOD, mi)
    B.finish("lib_wagon", ao=0.3, top=0.3)


@model
def lib_storm_cloud():
    rnd = random.Random(SEED17 + 11)
    B = Builder(); mi = B.mat(material("storm_cloud_vc"))
    for k in range(16):
        a = rnd.uniform(0, math.tau); r = rnd.uniform(0, 70)
        z = rnd.uniform(0, 60) + (70 - r) * 0.9
        s = rnd.uniform(28, 48) * (1.1 - r / 140)
        dark = 0.2 + 0.25 * (z / 130)
        col = (dark, dark * 1.02, dark * 1.12, 1.0)
        B.blob((math.cos(a) * r, math.sin(a) * r * 0.5, z), (s, s * 0.8, s * 0.7), 1, 1.0, col, mi, rnd, amp=0.3, flat_bottom=False)
    # the anvil top and a lit underside rim (the storm lit from within)
    B.blob((0, 0, 140), (110, 50, 22), 2, 1.0, (0.36, 0.38, 0.44, 1.0), mi, rnd, amp=0.25, flat_bottom=False)
    for k in range(5):
        a = rnd.uniform(0, math.tau)
        B.blob((math.cos(a) * 30, -20 + math.sin(a) * 8, 8), (18, 10, 6), 1, 1.0, (0.62, 0.66, 0.86, 1.0), mi, rnd, amp=0.2, flat_bottom=False)
    for k in range(4):   # rain curtains
        x = rnd.uniform(-60, 60)
        B.box((x, -10, -20), (rnd.uniform(14, 26), 2, 50), (0.18, 0.2, 0.26, 1.0), mi)
    B.finish("lib_storm_cloud", ao=0.15, top=0.15)


@model
def lib_coast_lights():
    rnd = random.Random(SEED17 + 12)
    B = Builder(); mi = B.mat(material("coast_lights_vc"))
    DARK = (0.08, 0.09, 0.12, 1.0)
    LIT = (1.0, 0.86, 0.5, 1.0)
    COOL = (0.7, 0.9, 1.0, 1.0)
    x = -90.0
    while x < 90:
        w, d, h = rnd.uniform(8, 18), rnd.uniform(8, 14), rnd.uniform(5, 16)
        B.box((x + w / 2, rnd.uniform(-4, 4), h / 2), (w, d, h), DARK, mi)
        for k in range(int(w // 4)):
            for j in range(int(h // 4)):
                if rnd.random() < 0.55:
                    B.box((x + 2 + k * 4, -d / 2 - 0.3 + rnd.uniform(-4, 4) * 0, 2.5 + j * 4), (1.6, 0.4, 1.4), LIT if rnd.random() < 0.8 else COOL, mi)
        x += w + rnd.uniform(2, 8)
    # the new research building (a long low block with a lit glass band) and a beacon mast
    B.box((30, 10, 7), (60, 18, 14), (0.12, 0.13, 0.17, 1.0), mi)
    B.box((30, 0.8, 9), (56, 0.4, 2.2), COOL, mi)
    B.box((60, 10, 26), (1.2, 1.2, 40), DARK, mi)
    B.blob((60, 10, 46), (2.4, 2.4, 2.4), 1, 1.0, (1.0, 0.3, 0.2, 1.0), mi, rnd, amp=0.05, flat_bottom=False)
    B.finish("lib_coast_lights", ao=0.0, top=0.0)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_l17.py", "seed": SEED17,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_l17_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
