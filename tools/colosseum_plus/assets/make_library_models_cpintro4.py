# COLOSSEUM+ asset library (CPLUS-INTRO-4, 2026-12-26, "-- cpintro4"): ORIGINAL models for THE AERIE'S WRECK - the
# floating lab of the opening cinematic (docs/colosseum/CPLUS_INTRO.md), fallen far into the Orre desert. Used twice:
# the cinematic's shot 4.4 THE RUINS (CpiSet.wreck loads the .glb files) and the AERIE WRECK landmark in the SABLE DEEP
# (data/quests/desert.lua). Built headless from code (no disc data, no reference image; seeded, so a run rebuilds the same
# files). The Aerie's look (CpiSet): a white / pearl upper hull with gold trim, a gunmetal belly, cyan running lights -
# here sand-scoured, sun-bleached and burnt.
#   * lib_aerie_hull_ci4     a broken section of the LENS HULL: a curved shell plate (outer white, inner gunmetal) leaning
#                            out of the sand, torn edges with exposed rib frames, the gold rim band and dead window slots,
#                            burn streaks; ~220 u wide, ~95 u tall
#   * lib_aerie_ring_ci4     the broken ROTOR RING arching out of a dune: one end buried, the other sheared off high in the
#                            air with torn cables; gold light bands; ~250 u across, ~105 u tall
#   * lib_aerie_dais_ci4     the burst TUBE DAIS: the stepped dais, two tube bases ringed by burst glass shards, a fallen tube
#                            cap, bent feed pipes, sand drifted over one side; ~74 x 52 u
#   * lib_aerie_debris_ci4   a DEBRIS field: bent hull plates, a rib girder, an engine pod half under the sand; ~110 x 70 u
#   * lib_aerie_console_ci4  a toppled lab CONSOLE, its screen still faintly lit (the readable log); ~22 x 14 u
# Units: 1 BU = 1 field unit (Wes ~17.5 u). Blender Z up, exported Y up; FRONT = -Y (faces the camera at f 0).
#   blender.exe -b --factory-startup --python make_library_models_cpintro4.py -- <outdir> [name,name,...]
import os, sys
_here = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(_here, "make_library_models.py"), encoding="utf-8").read()
exec(_src.split("# ---- the models")[0])   # PAL, hx, reset, material, Builder, export, model, MODELS, OUT, ONLY, tex_*
import random
MODELS.clear()
SEEDC4 = 4150

HULL, HULL_LT, PEARL = hx("#CFC9BC"), hx("#E2DDD0"), hx("#B9B4AA")
GUN, GUN_DK, STEEL = hx("#3C4148"), hx("#24272C"), hx("#6E737A")
GOLD, GOLD_DK = hx("#B8924A"), hx("#7E6232")
BURN, ASH = hx("#3A332E"), hx("#5E544C")
SAND, SAND_DK, SAND_LT = PAL["sand"], PAL["sand_dk"], hx("#E6CDA0")
RUST = hx("#7A4A30")
GLASS, GLASS_DK = hx("#9CC8CC"), hx("#5E8C92")
LIT, LIT_DIM = hx("#7FE8F0"), hx("#3E9CA8")
WIN = hx("#1C2024")


def vc(B, key):
    return B.mat(material("cpintro4_vc_" + key))


def mixc(a, b, t):
    return tuple(a[k] * (1 - t) + b[k] * t for k in range(3)) + (1.0,)


def sand_mound(B, mv, rnd, x, y, rx, ry, h, col=None):
    """a drift of sand round a piece's foot (a squashed noisy blob, flat-bottomed)"""
    B.blob((x, y, -h * 0.35), (rx, ry, h), 2, 1.0, col or SAND, mv, rnd=rnd, amp=0.22, smooth=True)


def shell(B, mv, rnd, R, flat, lon0, lon1, lat0, lat1, nlon, nlat, thick, xf, outer_col, inner_col, edge_col, keep):
    """a piece of the lens shell (lon / lat in degrees): outer and inner surfaces (smooth) and torn edge strips where a
    cell has no neighbour. keep(i, j) decides the cells (the torn outline). xf maps a point. Returns the boundary cells."""
    def P(lo, la, r):
        lo, la = math.radians(lo), math.radians(la)
        return xf(Vector((r * math.cos(la) * math.cos(lo), r * math.cos(la) * math.sin(lo), r * flat * math.sin(la) * (r / R))))
    cells = {(i, j) for i in range(nlon) for j in range(nlat) if keep(i, j)}
    lo = lambda i: lon0 + (lon1 - lon0) * i / nlon
    la = lambda j: lat0 + (lat1 - lat0) * j / nlat
    vo, vi = {}, {}
    for i in range(nlon + 1):
        for j in range(nlat + 1):
            if any(c in cells for c in ((i, j), (i - 1, j), (i, j - 1), (i - 1, j - 1))):
                vo[(i, j)] = B.bm.verts.new(P(lo(i), la(j), R))
                vi[(i, j)] = B.bm.verts.new(P(lo(i), la(j), R - thick))
    outer, inner, edges = [], [], []
    for (i, j) in cells:
        a, b, c, d = (i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)
        f = B.bm.faces.new([vo[a], vo[b], vo[c], vo[d]]); outer.append(f)
        g = B.bm.faces.new([vi[d], vi[c], vi[b], vi[a]]); inner.append(g)
        for (n, e0, e1) in (((i, j - 1), a, b), ((i + 1, j), b, c), ((i, j + 1), c, d), ((i - 1, j), d, a)):
            if n not in cells:
                edges.append(B.bm.faces.new([vo[e1], vo[e0], vi[e0], vi[e1]]))
    for f in outer: f.smooth = True
    for f in inner: f.smooth = True
    # outer colour: white with burn streaks and scouring (per face, seeded noise)
    for f in outer:
        c = f.calc_center_median()
        n = noise.noise(Vector((c.x * 0.018, c.y * 0.018, c.z * 0.03 + 7)))
        col = outer_col(c, n)
        B.tag([f], col, mv)
    B.tag(inner, inner_col, mv)
    B.tag(edges, edge_col, mv)
    return [c for c in cells if any(n not in cells for n in ((c[0] + 1, c[1]), (c[0] - 1, c[1]), (c[0], c[1] + 1), (c[0], c[1] - 1)))], P, lo, la


@model
def lib_aerie_hull_ci4():
    B = Builder(); mv = vc(B, "hull")
    rnd = random.Random(SEEDC4 + 1)
    R, FL = 150.0, 0.55
    tilt = math.radians(52)
    def xf(p):
        # the sector faces -Y (lon -90); lean it back so the dome face looks at the camera, sink its lower rim
        y, z = p.y, p.z
        y2 = y * math.cos(tilt) - z * math.sin(tilt)
        z2 = y * math.sin(tilt) + z * math.cos(tilt)
        return Vector((p.x, y2 + 70.0, z2 + 118.0 - 40.0))
    NL, NA = 14, 7
    tops = [NA - (1 if rnd.random() < 0.5 else 0) - (1 if rnd.random() < 0.3 else 0) for _ in range(NL)]
    tops[0] = min(tops[0], NA - 2); tops[-1] = min(tops[-1], NA - 3)
    def keep(i, j):
        if j >= tops[i]: return False
        if (i == 0 or i == NL - 1) and j < 1: return False      # the corners torn away low down
        return True
    def outer_col(c, n):
        base = HULL_LT if n > 0.15 else HULL
        if n < -0.28: base = mixc(HULL, BURN, 0.75)                  # burn streaks
        elif n < -0.12: base = mixc(HULL, ASH, 0.45)
        if c.z < 14: base = mixc(base, SAND_DK, min(1.0, (14 - c.z) / 14) * 0.6)  # sand-scoured toward the dune
        return base
    edge, P, lo, la = shell(B, mv, rnd, R, FL, -140, -40, 4, 62, NL, NA, 4.0, xf, outer_col, GUN_DK, RUST, keep)
    # the gold rim band and the dead observation windows along the lowest kept row
    for i in range(NL):
        if keep(i, 0):
            a, b = P(lo(i), la(0) + 2.5, R + 0.6), P(lo(i + 1), la(0) + 2.5, R + 0.6)
            a2, b2 = P(lo(i), la(0) + 5.0, R + 0.6), P(lo(i + 1), la(0) + 5.0, R + 0.6)
            B.quad([a, b, b2, a2], GOLD if i % 3 else GOLD_DK, mv)
            if i % 2 == 0:
                w0, w1 = P(lo(i) + 1.5, la(0) + 7.5, R + 0.4), P(lo(i + 1) - 1.5, la(0) + 7.5, R + 0.4)
                w2, w3 = P(lo(i + 1) - 1.5, la(0) + 11.0, R + 0.4), P(lo(i) + 1.5, la(0) + 11.0, R + 0.4)
                B.quad([w0, w1, w2, w3], WIN, mv)
    # exposed rib frames along the torn top edge: gunmetal stubs sticking out of the break
    for (i, j) in edge:
        if j >= tops[i] - 1 and rnd.random() < 0.55:
            p = P(lo(i) + (lo(1) - lo(0)) * 0.5, la(j + 1), R - 2)
            q = P(lo(i) + (lo(1) - lo(0)) * 0.5, la(j + 1) + rnd.uniform(3, 7), R - 2)
            d = q - p
            L = max(4.0, d.length + rnd.uniform(4, 9))
            ang = math.atan2(d.y, d.x)
            B.box(((p.x + q.x) / 2, (p.y + q.y) / 2, (p.z + q.z) / 2 + 2), (L * 0.35, 2.4, L), GUN, mv, rot=ang)
    # the dune banked against its foot
    for k in range(4):
        sand_mound(B, mv, rnd, -90 + k * 60 + rnd.uniform(-10, 10), -30 + rnd.uniform(-8, 8), 46, 30, 16, SAND if k % 2 else SAND_LT)
    B.finish("lib_aerie_hull_ci4", ao=0.4, top=0.22)


@model
def lib_aerie_breach_ci4():
    """THE BREACH: a steep hull wall with a torn, walkable opening at ground level (the way into the wreck): the hole's
    torn rim (rust edges, bent rib stubs), a dark passage box behind it, a sand ramp up to its sill, a fallen hatch door.
    The opening: x -18..18 clear, floor at z 2, the torn top ~z 31 (the lean lowers it); the passage runs to +Y."""
    B = Builder(); mv = vc(B, "breach")
    rnd = random.Random(SEEDC4 + 6)
    R, FL = 120.0, 1.0
    tilt = math.radians(14)
    def xf(p):
        y, z = p.y, p.z
        y2 = y * math.cos(tilt) - z * math.sin(tilt)
        z2 = y * math.sin(tilt) + z * math.cos(tilt)
        return Vector((p.x, y2 + R, z2 - 2.0))
    NL, NA = 12, 8                      # lon -125..-55 (5.83 deg cells ~ 12 u), lat 0..64 (8 deg cells ~ 14 u high)
    tops = [NA - (1 if rnd.random() < 0.45 else 0) for _ in range(NL)]
    tops[0], tops[-1] = NA - 3, NA - 2
    def keep(i, j):
        if j >= tops[i]: return False
        if 4 <= i <= 7 and j <= 3: return False     # the breach (4 cells: the lean brings its top to ~35 u; 48 u wide)
        if i == 4 and j == 4: return False                         # a torn notch above its left side
        return True
    def outer_col(c, n):
        base = HULL_LT if n > 0.1 else HULL
        if n < -0.25: base = mixc(HULL, BURN, 0.7)
        if c.z < 10: base = mixc(base, SAND_DK, 0.5)
        return base
    edge, P, lo, la = shell(B, mv, rnd, R, FL, -125, -55, 0, 64, NL, NA, 5.0, xf, outer_col, GUN_DK, RUST, keep)
    # bent rib stubs round the hole's rim
    for (i, j) in edge:
        if 3 <= i <= 8 and j <= 4 and rnd.random() < 0.7:
            p = P(lo(i) + 2.9, la(j) + 4, R - 2.5)
            B.box((p.x, p.y, p.z), (2.2, 3.0, rnd.uniform(5, 9)), GUN, mv, rot=rnd.uniform(-0.5, 0.5))
    # the dark passage behind the hole (reads as an opening from the field camera): floor, walls, roof, back
    B.box((0, 26, 0.5), (46, 40, 1.0), GUN_DK, mv)
    B.box((-23.5, 26, 22), (2, 40, 44), GUN_DK, mv); B.box((23.5, 26, 22), (2, 40, 44), GUN_DK, mv)
    B.box((0, 26, 44), (48, 40, 2), GUN_DK, mv); B.box((0, 46, 22), (48, 2, 44), WIN, mv)
    for k in range(3):                                   # dim cyan emergency strips inside
        B.box((-22.2, 14 + k * 11, 20), (0.4, 4, 1.2), LIT_DIM, mv); B.box((22.2, 14 + k * 11, 20), (0.4, 4, 1.2), LIT_DIM, mv)
    # the sand ramp up to the sill and the hatch door lying on it
    B.box((0, -16, 0.6), (40, 22, 1.2), SAND, mv)
    sand_mound(B, mv, rnd, -40, -14, 22, 16, 10, SAND_LT); sand_mound(B, mv, rnd, 42, -12, 24, 16, 12)
    B.box((26, -26, 1.8), (20, 24, 1.6), GUN, mv, rot=0.6)
    B.box((26, -26, 2.8), (14, 18, 0.5), GOLD_DK, mv, rot=0.6)
    B.finish("lib_aerie_breach_ci4", ao=0.4, top=0.22)


@model
def lib_aerie_ring_ci4():
    B = Builder(); mv = vc(B, "ring")
    rnd = random.Random(SEEDC4 + 2)
    R, cz = 150.0, -52.0
    a0, a1, NS, SIDES = 16.0, 128.0, 28, 8
    rw, rh = 7.0, 10.0           # the ring's cross-section half sizes (across, radial)
    rings = []
    for k in range(NS + 1):
        a = math.radians(a0 + (a1 - a0) * k / NS)
        cx, cz2 = R * math.cos(a), cz + R * math.sin(a)
        ring = []
        for s in range(SIDES):
            t = 2 * math.pi * s / SIDES
            u, v = rw * math.cos(t), rh * math.sin(t)       # u along Y (across), v radial
            ring.append(B.bm.verts.new((cx + v * math.cos(a), u, cz2 + v * math.sin(a))))
        rings.append(ring)
    body, bands = [], []
    for k in range(NS):
        for s in range(SIDES):
            f = B.bm.faces.new([rings[k][s], rings[k][(s + 1) % SIDES], rings[k + 1][(s + 1) % SIDES], rings[k + 1][s]])
            f.smooth = True
            (bands if k % 4 == 2 else body).append(f)
    B.tag(body, PEARL, mv)
    B.tag(bands, GOLD, mv)
    # scorch along the underside, sand scouring near the dune
    for f in body:
        c = f.calc_center_median()
        n = noise.noise(Vector((c.x * 0.03, c.y * 0.03, c.z * 0.03 + 3)))
        if n < -0.2: B.tag([f], mixc(PEARL, BURN, 0.7), mv)
        elif c.z < 12: B.tag([f], mixc(PEARL, SAND_DK, 0.5), mv)
    # the sheared end (high up): a jagged gunmetal cap pushed in, torn cables hanging
    end = rings[-1]
    c = sum((v.co for v in end), Vector()) / SIDES
    inner = [B.bm.verts.new(c + (v.co - c) * 0.55 + Vector((0, 0, -2.5 + rnd.uniform(-1.5, 1.5)))) for v in end]
    caps = []
    for s in range(SIDES):
        caps.append(B.bm.faces.new([end[s], inner[s], inner[(s + 1) % SIDES], end[(s + 1) % SIDES]]))
    caps.append(B.bm.faces.new(list(reversed(inner))))
    B.tag(caps, GUN_DK, mv)
    for k in range(3):
        L = rnd.uniform(14, 26)
        B.cyl((c.x + rnd.uniform(-4, 4), rnd.uniform(-4, 4), c.z - L), 0.9, 0.7, L, 5, GUN if k else RUST, mv)
    # a pylon stub still bolted on (inner side), and the buried end's dune
    a = math.radians(a0 + (a1 - a0) * 0.62)
    px, pz = (R - 16) * math.cos(a), cz + (R - 16) * math.sin(a)
    B.box((px, 0, pz), (10, 12, 18), GUN, mv, rot=0)
    B.box((px - 8 * math.cos(a), 0, pz - 8 * math.sin(a)), (7, 9, 7), GUN_DK, mv)
    a = math.radians(a0)
    sand_mound(B, mv, rnd, R * math.cos(a), 0, 40, 30, 18, SAND_LT)
    sand_mound(B, mv, rnd, R * math.cos(a) - 34, -10, 30, 22, 10)
    B.finish("lib_aerie_ring_ci4", ao=0.35, top=0.2)


@model
def lib_aerie_dais_ci4():
    B = Builder(); mv = vc(B, "dais")
    rnd = random.Random(SEEDC4 + 3)
    # the stepped dais, cracked and tilted a little
    B.cyl((0, 0, 0), 37, 36, 3.0, 24, GUN, mv)
    B.cyl((0, 0, 3.0), 32, 31, 2.6, 24, PEARL, mv)
    B.cyl((0, 0, 5.6), 31.4, 31.4, 0.5, 24, GOLD_DK, mv, cap=False)
    for x in (-15.0, 15.0):
        B.cyl((x, 0, 5.6), 11.5, 10.5, 3.4, 16, STEEL, mv)
        B.cyl((x, 0, 9.0), 10.2, 10.2, 0.6, 16, LIT_DIM if x < 0 else GUN_DK, mv, cap=False)
        # the burst glass: shards standing round the ring, jagged heights, leaning out
        n = 11
        for k in range(n):
            a = 2 * math.pi * (k + rnd.uniform(-0.2, 0.2)) / n
            h = rnd.uniform(2.5, 13.0) if rnd.random() < 0.75 else rnd.uniform(0.5, 2.0)
            w = rnd.uniform(2.4, 4.2)
            r0 = 9.4
            px, py = x + r0 * math.cos(a), r0 * math.sin(a)
            tx, ty = -math.sin(a), math.cos(a)
            lean = rnd.uniform(1.0, 3.5)
            pts = [(px - tx * w / 2, py - ty * w / 2, 9.0), (px + tx * w / 2, py + ty * w / 2, 9.0),
                   (px + math.cos(a) * lean + tx * w * 0.1, py + math.sin(a) * lean + ty * w * 0.1, 9.0 + h)]
            f = B.bm.faces.new([B.bm.verts.new(p) for p in pts])
            B.tag([f], GLASS if k % 3 else GLASS_DK, mv)
        # three feed lines bent over
        for k in range(3):
            a = 2 * math.pi * k / 3 + 0.4
            B.cyl((x + 6.5 * math.cos(a), 6.5 * math.sin(a), 9.0), 1.1, 1.1, rnd.uniform(6, 14), 6, GUN_DK, mv,
                  rot=(rnd.uniform(-0.9, 0.9), rnd.uniform(-0.9, 0.9)))
    # a fallen tube cap lying on its side by the dais, glass grit round it
    B.cyl((30, -22, 6.5), 11.5, 11.5, 6.0, 16, STEEL, mv, rot=(math.pi / 2, 0.3))
    B.cyl((30, -25.2, 6.5), 9.5, 9.5, 0.6, 16, GUN_DK, mv, rot=(math.pi / 2, 0.3), cap=False)
    # sand drifted over the back half (the wind's side) and filling the right tube
    sand_mound(B, mv, rnd, -6, 26, 40, 18, 12, SAND_LT)
    sand_mound(B, mv, rnd, 22, 16, 22, 16, 10)
    B.cyl((15, 0, 9.0), 9.0, 7.0, 3.0, 16, SAND, mv)
    B.finish("lib_aerie_dais_ci4", ao=0.4, top=0.24)


def plate(B, mv, rnd, cx, cy, w, d, bend, rot, tiltx, col_top, col_bot):
    """a bent hull plate: a 4 x 2 strip curled by bend, turned rot, tipped tiltx, two-sided"""
    nx, ny = 4, 2
    vt, vb = {}, {}
    cr, sr = math.cos(rot), math.sin(rot)
    for i in range(nx + 1):
        for j in range(ny + 1):
            u, v = (i / nx - 0.5) * w, (j / ny - 0.5) * d
            z = bend * (u / (w / 2)) ** 2 + v * math.sin(tiltx)
            v2 = v * math.cos(tiltx)
            x, y = cx + cr * u - sr * v2, cy + sr * u + cr * v2
            vt[(i, j)] = B.bm.verts.new((x, y, z + 1.4))
            vb[(i, j)] = B.bm.verts.new((x, y, z))
    top, bot = [], []
    for i in range(nx):
        for j in range(ny):
            top.append(B.bm.faces.new([vt[(i, j)], vt[(i + 1, j)], vt[(i + 1, j + 1)], vt[(i, j + 1)]]))
            bot.append(B.bm.faces.new([vb[(i, j + 1)], vb[(i + 1, j + 1)], vb[(i + 1, j)], vb[(i, j)]]))
    B.tag(top, col_top, mv); B.tag(bot, col_bot, mv)


@model
def lib_aerie_debris_ci4():
    B = Builder(); mv = vc(B, "debris")
    rnd = random.Random(SEEDC4 + 4)
    # bent hull plates
    plate(B, mv, rnd, -34, -8, 34, 18, 6.0, 0.4, 0.35, HULL, GUN_DK)
    plate(B, mv, rnd, 8, 18, 28, 14, -3.0, -0.7, 0.6, mixc(HULL, BURN, 0.5), GUN_DK)
    plate(B, mv, rnd, 36, -14, 22, 12, 4.0, 1.3, 0.2, HULL_LT, GUN_DK)
    # a rib girder snapped in two, one half jutting up
    for k in range(5):
        B.box((-8 + k * 7.0, -22, 2.0 + k * 3.2), (7.4, 3.0, 4.0), GUN, mv, rot=0.15)
    B.box((-12, -22, 2.0), (6, 3.2, 4.2), GUN_DK, mv, rot=0.15)
    # an ENGINE POD half under the sand: the gunmetal can, a gold ring, the dead cyan nozzle
    B.cyl((48, 16, 6), 11, 9, 26, 12, GUN, mv, rot=(math.pi / 2 - 0.25, 0.9))
    B.cyl((48, 16, 6), 12, 12, 2.4, 12, GOLD_DK, mv, rot=(math.pi / 2 - 0.25, 0.9), cap=False)
    B.cyl((38, 26, 2), 8.5, 8.5, 1.2, 12, LIT_DIM, mv, rot=(math.pi / 2 - 0.25, 0.9))
    # loose bits
    for k in range(6):
        x, y = rnd.uniform(-50, 50), rnd.uniform(-28, 28)
        B.box((x, y, 1.2), (rnd.uniform(3, 7), rnd.uniform(2, 5), rnd.uniform(1.5, 3.5)), GUN if k % 2 else RUST, mv, rot=rnd.uniform(0, 3))
    for k in range(4):
        sand_mound(B, mv, rnd, rnd.uniform(-45, 45), rnd.uniform(-20, 25), rnd.uniform(14, 24), rnd.uniform(10, 16), rnd.uniform(4, 7))
    sand_mound(B, mv, rnd, 52, 22, 20, 14, 9, SAND_LT)
    B.finish("lib_aerie_debris_ci4", ao=0.4, top=0.24)


@model
def lib_aerie_console_ci4():
    B = Builder(); mv = vc(B, "console")
    rnd = random.Random(SEEDC4 + 5)
    # the console knocked onto its back, its sloped panel facing up toward the camera
    B.box((0, 2, 3.5), (20, 10, 7), GUN, mv, rot=0.0)
    B.box((0, -2.5, 7.6), (19, 8, 1.4), PEARL, mv)
    B.box((0, -3.0, 8.4), (13, 5.6, 0.3), LIT, mv)          # the screen, still faintly lit
    B.box((0, -3.0, 8.6), (11, 0.6, 0.2), WIN, mv)          # a scan line
    for k in range(6):
        B.box((-7.5 + k * 3.0, 5.2, 7.2), (2.0, 1.4, 0.4), LIT_DIM if k % 2 else GOLD_DK, mv)
    B.box((11, 3, 1.5), (3, 4, 3), RUST, mv, rot=0.5)
    sand_mound(B, mv, rnd, 0, 9, 14, 7, 5, SAND_LT)
    B.finish("lib_aerie_console_ci4", ao=0.3, top=0.25, bounce=0.05)


# ---- run -----------------------------------------------------------------------------------------------
manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpintro4.py", "seed": SEEDC4,
            "units": "1 BU = 1 field unit", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    p, tris = export(name)
    manifest["assets"][name] = {"tris": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpintro4_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
