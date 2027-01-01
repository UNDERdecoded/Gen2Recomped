# COLOSSEUM+ asset library (MS8, 2026-12-31): THE SALVAGE DOCK's cradle and scaffolds and the hull wreck on road R8 RE-MADE - ORIGINAL
# models (no disc data, no game art; every shape and texture generated here, seeded).
# The ship itself is NOT here: rooms/salv_camp.lua draws the cutscenes' own AERIE (plus/salv/SalvAerie). These pieces are fitted round
# that mesh as it is drawn: lens centre (0, 165), z 70, radius 195, belly fins at -20 / 0 / 20 degrees (r 157 .. 198.6), rim lights to
# r 198.7, rotor ring r 242 .. 258. Origin = the dock's; front -Y. A piece in two files is split by MATERIAL (timber / steel).
#   blender.exe -b --factory-startup --python make_library_models_ms8.py -- <outdir> [name,name,...]
import os, sys
_h13 = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_h13, "make_library_models_ms6.py"), encoding="utf-8").read().rsplit("\n# ---- run ---", 1)[0])
MODELS.clear(); SEED8 = 9960; FAR = [False]
OAKS = [hx(c) for c in ("#8A6A48", "#7A5B3D", "#977650", "#6E5238", "#84694C")]; PLANKS = [hx(c) for c in ("#B08F62", "#A28156", "#BC9C70", "#957650", "#AA8C66")]
TUBEC, TUBED, CLAMP, GIRD, GIRDD, YEL, BLK = hx("#A2ACB3"), hx("#87929A"), hx("#C08A3A"), hx("#5E7078"), hx("#46555C"), hx("#E0B030"), hx("#2A2C2E")
def both(fn):
    """fn(name) builds the near version and, with FAR set, the far one (fewer sides, no small parts)"""
    nm = fn.__name__
    def near(): FAR[0] = False; fn(nm)
    def far(): FAR[0] = True; fn(nm.replace("_ms8", "_lod_ms8")); FAR[0] = False
    MODELS[nm] = near; MODELS[nm.replace("_ms8", "_lod_ms8")] = far; return fn
def pol(r, a, z=0.0): return Vector((r * math.sin(a), 165 - r * math.cos(a), z))
def STN(a): return T(0, 165, 0) @ Rz(a)                                                    # a station's frame: x = along the rim, -y = out from the lens centre
def sawn(col, k):                                                                          # sawn timber: its cut ends paler
    return lambda c, n: mix(col, hx("#CDB084"), 0.55) if abs(n["xyz".index(k)]) > 0.8 else col
def baulk8(B, c, s, col, mi, k, r=0.22): rbeam(B, c, s, r, sawn(col, k), mi, k, 0.1, 0.05, 0 if FAR[0] else 1)
def bar(B, a, b, r, col, mi, n=6, caps=True):
    """a straight tube"""
    a, b = Vector(a), Vector(b); L = (b - a).length; n = 4 if FAR[0] else n
    grab(B, lambda: loft(B, [[(math.cos(i / n * tau) * r, math.sin(i / n * tau) * r, z) for i in range(n)] for z in (0, L)], col, mi, (caps, caps), 0.05, 1.2), fr(a, b - a))
def slab(B, q, z0, z1, col, mi, uv=0.05):
    """a board: the four corners (x, y) of its outline from z0 to z1"""
    return loft(B, [[(x, y, z) for x, y in q] for z in (z0, z1)], col, mi, s=uv)
def bx(B, c, s, col, mi, M=ID):
    x, y, z = c; a, b, h = s[0] / 2, s[1] / 2, s[2] / 2
    grab(B, lambda: slab(B, [(x - a, y - b), (x + a, y - b), (x + a, y + b), (x - a, y + b)], z - h, z + h, col, mi), M)
SEAT = 2.31
UNDER = ((140, 21.7), (144, 23.3), (148, 24.9), (152, 26.5), (156, 28.0), (160, 29.6), (164, 31.2), (166, 32.0), (168, 34.4), (172, 36.6), (174, 36.9), (177.4, 38.2), (180, 42.6), (182, 43.9), (184, 46.3), (186, 47.4), (188, 50.3), (190, 51.4), (192, 54.6))
def under(r):
    """the lowest of the drawn belly at r (measured on the cutscene mesh with its ribs and lamps), seen from the sand: the game seats the dock pieces at y -2.31"""
    for a, b in zip(UNDER, UNDER[1:]):
        if r <= b[0]: return SEAT + a[1] + (b[1] - a[1]) * max(0, r - a[0]) / (b[0] - a[0])
    return SEAT + UNDER[-1][1]
STAT = [math.radians(a) for a in (-29, -10.5, 10.5, 29)]; CRIB = ((155.0, 7.2), (179.0, 7.2)); ZG = 8.0          # four stations between the fins; two cribs each; the girders' top

# ==== the cradle: oak cribs ================================================================================================
@both
def lib_salv_dockcradlea_ms8(name):   # old a + b: x -99.84 .. 99.94, y -42 .. 54, z 0 .. 46.6
    B = Builder(); wd, = mats(B, "wood"); rnd = random.Random(SEED8 + 1); K[0] = 1.0
    for s, A in enumerate(STAT):
        def station():
            for r, L in ((145.5, 17), (154.5, 18.5), (166.5, 17), (178.5, 18.5), (189.5, 16.5)):                               # the ground mats, bedded in the sand
                for o in (-1.55, 1.55): baulk8(B, (rnd.uniform(-0.5, 0.5), -r + o, 0.35), (L + rnd.uniform(-0.8, 0.8), 2.95, 4.5), mul(rnd.choice(OAKS), 0.88), wd, "x")
            for r, w in CRIB:
                top = min(under(r - 6.2), under(r)) - 4.4; z = ZG + 0.02; n = round((top - z) / 3.3); h = (top - z) / n
                for k in range(n):                                                                                             # the crib: pairs of baulks laid crosswise, none quite true
                    for o in (-4.7, 4.7):
                        j = rnd.uniform(-0.35, 0.35); c = rnd.choice(OAKS); L = 2 * w + rnd.uniform(-0.6, 1.4)
                        if k % 2 == 0: baulk8(B, (j, -r + o, z + h * (k + 0.5)), (L, 3.5, h - 0.05), c, wd, "x")
                        else: baulk8(B, (o, -r + j, z + h * (k + 0.5)), (3.5, L, h - 0.05), c, wd, "y")
                nu = 2 if FAR[0] else 5; cuts = [-6.4 + 12.8 * i / nu for i in range(nu + 1)]                                  # the bolster on top, cut to the belly step by step
                for i in range(nu):
                    a, b = cuts[i], cuts[i + 1]; t = under(r + a - 0.4) - 0.25; bo = lambda q: [(-7.4, -(r + a) - 0.03), (7.4, -(r + a) - 0.03), (7.4, -(r + b) + 0.03), (-7.4, -(r + b) + 0.03)][::-1]
                    h = t - 0.75 - top; m = 1 if FAR[0] else max(1, round(h / 3.4)); [slab(B, bo(0), top + 0.02 + h * q / m, top + h * (q + 1) / m - 0.06 * (q < m - 1), sawn(mul(OAKS[(i + s + 2 * q) % 5], 1.1 - 0.08 * (q % 2)), "x"), wd) for q in range(m)]; slab(B, [(x * 0.96, y) for x, y in bo(0)], t - 0.75, t, hx("#3B3632"), wd)
                if not FAR[0]:
                    for o in (-5.6, 5.6): slab(B, [(o - 1.1, -r - 8.6), (o + 1.1, -r - 8.6), (o + 1.0, -r - 5.0), (o - 1.0, -r - 5.0)], top - 0.95, top - 0.05, PLANKS[0], wd)   # wedges driven in at the front
        grab(B, station, STN(A))
    def pile(x, y, a, n, L):                                                                                                   # spare baulks beside the cradle
        def go():
            for k in range(n):
                row, o = (0, k) if k < 3 else (1, k - 2.5) if k < 5 else (2, 1.0); baulk8(B, (rnd.uniform(-0.8, 0.8), (o - 1) * 3.6, 1.7 + row * 3.35), (L + rnd.uniform(-1.5, 1.5), 3.4, 3.3), rnd.choice(OAKS), wd, "x")
        grab(B, go, T(x, y, 0) @ Rz(a))
    pile(-88, 42, 0.35, 6, 17); pile(87, 41, -0.3, 5, 18)
    if not FAR[0]:
        for k, (x, y, a) in enumerate(((-12, 14, 0.3), (-9, 17, 1.1), (14, 10, -0.4))): bx(B, (0, 0, 0.8), (6.5, 2.4, 1.6), rnd.choice(PLANKS), wd, T(x, y, 0) @ Rz(a))
    B.finish(name, ao=0.42, top=0.26, bounce=0.08)

# ==== the cradle: steel girders, jacks, tie rods ============================================================================
@both
def lib_salv_dockcradleb_ms8(name):
    B = Builder(); mt, = mats(B, "metal"); rnd = random.Random(SEED8 + 2); K[0] = 0.7 if not FAR[0] else 0.5
    def girder(L, h, w, t, col):
        """a rolled H beam along y, foot at z 0, its middle at y 0"""
        o = [(-w, 0), (w, 0), (w, t), (t * 0.4, t), (t * 0.4, h - t), (w, h - t), (w, h), (-w, h), (-w, h - t), (-t * 0.4, h - t), (-t * 0.4, t), (-w, t)]
        loft(B, [[(x, y, z) for x, z in o] for y in (-L / 2, L / 2)], col, mt, s=0.04)
    for s, A in enumerate(STAT):
        def station():
            for v in (-4.7, 4.7):                                                                                              # two girders run out from under the belly to past the rim
                grab(B, lambda: girder(56, ZG - 2.62, 2.0, 0.6, GIRD), T(v, -169.5, 2.62))
                for y in ((-160.7, -167.0, -173.0, -185.6, -194.5) if not FAR[0] else ()):
                    for q in (-1, 1): bx(B, (v + q * 1.1, y, 2.62 + (ZG - 2.62) / 2), (1.6, 0.35, ZG - 3.86), GIRDD, mt)       # web stiffeners
                for q in range(3): bx(B, (v, -197.0 + 0.72 * q, 5.3), (4.4 - 0.02 * q, 0.70, 5.7 - 0.02 * q), YEL if q % 2 == 0 else BLK, mt)                    # the hazard end block
                if not FAR[0]:
                    for r in (145.5, 189.5): [stud(B, (v + q * 1.55, -r, 3.22), (0, 0, 1), 0.42, TUBED, mt, 5) for q in (-1, 1)]
            for r in (167.0, 188.6):                                                                                           # screw jacks: a cross head on the girders, the spindle, a swivel pad on the belly
                if r > 180: bx(B, (0, -r, ZG + 0.62), (15, 3.4, 1.2), GIRDD, mt)
                for v in ((-5.2, 5.2) if r > 180 else (0,)):
                    zb = ZG + (1.2 if r > 180 else 0.02); zt = min(under(r - 1.7), under(r + 1.7)) - 0.2; H = zt - zb
                    if r < 180: bx(B, (0, -r, zb + 0.6), (13.4, 3.6, 1.2), GIRDD, mt)
                    turned(B, [(1.9, 0), (1.9, 0.5), (1.45, 0.9), (1.3, H * 0.52), (1.62, H * 0.52 + 0.1), (1.62, H * 0.52 + 1.5), (0.72, H * 0.52 + 1.7), (0.72, H - 1.6), (1.1, H - 1.4), (1.7, H - 0.75), (1.7, H)], 10, lambda i, k: (YEL if 2 < i < 4 or 2 < k < 4 else TUBEC), mt, T(v, -r, zb))
                    if not FAR[0]:
                        for q in range(2): bar(B, (v - 3.0 * math.cos(q * pi / 2 + 0.4), -r - 3.0 * math.sin(q * pi / 2 + 0.4), zb + H * 0.52 + 0.8), (v + 3.0 * math.cos(q * pi / 2 + 0.4), -r + 3.0 * math.sin(q * pi / 2 + 0.4), zb + H * 0.52 + 0.8), 0.24, TUBED, mt, 5)
            top = min(under(172.8), under(179)) - 5.0
            for q in (-1, 1):                                                                                                  # tie rods over the tall crib, crosswise, with their turnbuckles
                for f in (-1, 1):
                    y = -179 + f * 8.4; a, b = Vector((q * 6.6, y, ZG + 0.8)), Vector((-q * 6.6, y - 0.55 * q * f, top)); bar(B, a, b, 0.26, TUBED, mt, 5)
                    if not FAR[0]: m, d = a.lerp(b, 0.3), (b - a).normalized() * 1.5; bar(B, m - d, m + d, 0.62, CLAMP, mt, 6)
            for f in (-1, 1): bar(B, (-7.6, -179 + f * 8.4, ZG + 0.8), (7.6, -179 + f * 8.4, ZG + 0.8), 0.55, GIRDD, mt); bar(B, (-7.6, -179 + f * 8.4, top), (7.6, -179 + f * 8.4, top), 0.55, GIRDD, mt)
        grab(B, station, STN(A))
    for a, b in zip(STAT, STAT[1:]):                                                                                           # the ties from station to station, along the rim
        for r in (142.8, 192.4):
            p, q = pol(r, a + 7.9 / r), pol(r, b - 7.9 / r); d = q - p; grab(B, lambda: girder(d.length, 3.4, 1.5, 0.5, GIRDD), T(*((p + q) / 2)) @ T(0, 0, 3.2) @ Rz(math.atan2(d.y, d.x) - pi / 2))
            for e, w in ((p, 1), (q, -1)): bx(B, (0, 0, 0), (0.5, 4.4, 4.6), GIRD, mt, T(*e) @ T(0, 0, 4.9) @ Rz(math.atan2(d.y, d.x)))
    if not FAR[0]:                                                                                                             # the pump and its hoses to the jacks, a chain in a heap, a cable drum
        rbeam(B, (0, 24, 2.4), (9, 5.4, 3.6), 0.6, hx("#B4483C"), mt, "x", 0.3); turned(B, [(1.5, 0), (1.5, 3.4), (1.1, 3.9), (0.001, 4.0)], 9, TUBEC, mt, T(-2.4, 24, 4.2)); bar(B, (3.0, 24, 4.0), (6.6, 22.4, 8.4), 0.3, TUBED, mt, 5)
        for q in (-1, 1): swept(B, [(q * 4.4, 23, 2.2), (q * 10, 18, 0.5), (q * 17, 13, 0.45), (q * 23, 10, 2.0), (q * 27.0, 5.5, 8.9)], 0.34, BLK, mt, 5, 2)
        grab(B, lambda: (turned(B, [(4.4, -3.2), (4.4, -2.6), (2.0, -2.6), (3.0, -2.3), (3.4, 0), (3.0, 2.3), (2.0, 2.6), (4.4, 2.6), (4.4, 3.2), (0.9, 3.2), (0.9, 3.0)], 12, lambda i, k: BLK if 2 < i < 7 and False else GIRD, mt, ID), torus(B, (0, 0, 0), 3.2, 0.9, 12, 5, BLK, mt), torus(B, (0, 0, -1.6), 3.1, 0.8, 12, 5, BLK, mt), torus(B, (0, 0, 1.6), 3.1, 0.8, 12, 5, BLK, mt)), T(47, 31, 3.3) @ Rz(0.6))
    B.finish(name, ao=0.40, top=0.26, bounce=0.08)

# ==== the scaffolds ========================================================================================================
RI, RO = 203.4, 212.2                                                                     # standards inside and outside; the drawn ship ends at r 198.7
def tubes(B, mt, degs, lifts, H, rnd, brace=True):
    """standards, ledgers, transoms, guard rails, braces, couplers and screw feet"""
    A = [math.radians(d) for d in degs]; r = 0.62
    def cl(p):
        if not FAR[0]: bx(B, p, (1.75, 1.75, 1.5), CLAMP, mt)
    for k, a in enumerate(A):
        for R0, h in ((RI, lifts[-1] + 3.0 if lifts[-1] > 60 else H), (RO, H)):
            j = rnd.uniform(-1.5, 1.5) if R0 == RO else 0; bar(B, pol(R0, a, 1.6), pol(R0, a, h + j), r, TUBEC if k % 2 else TUBED, mt)
            bar(B, pol(R0, a, 0.75), pol(R0, a, 2.4), 0.4, CLAMP, mt, 5); bx(B, (0, 0, 0.62), (3.0, 3.0, 0.3), TUBED, mt, T(*pol(R0, a)) @ Rz(a))
        for z in (2.9,) + tuple(z - 1.35 for z in lifts):                                                                        # transoms: they carry the boards
            bar(B, pol(RI - 1.5 if z > 3 else RI - 0.8, a, z), pol(RO + 1.6, a, z), 0.55, TUBED, mt); cl(pol(RI, a, z)); cl(pol(RO, a, z))
    for k, (a, b) in enumerate(zip(A, A[1:])):
        for z in (2.9,) + tuple(z - 1.35 for z in lifts):
            for R0, o in ((RI, 0.95), (RO, -0.95)): bar(B, pol(R0 + o, a, z - 0.9), pol(R0 + o, b, z - 0.9), 0.55, TUBEC, mt)
        for z in lifts:
            if z == lifts[-1] or len(lifts) > 1:
                for h in (4.8, 9.6): bar(B, pol(RO - 0.95, a, z + h), pol(RO - 0.95, b, z + h), 0.5, TUBEC, mt)
        if brace:
            zs = (2.9,) + tuple(lifts)
            for q, (z0, z1) in enumerate(zip(zs, zs[1:])):
                p0, p1 = (a, b) if (q + k) % 2 == 0 else (b, a); bar(B, pol(RO + 1.1, p0, z0 + 1), pol(RO + 1.1, p1, z1 - 2.6), 0.5, TUBED, mt)
def boards(B, wd, degs, lifts, rnd, sole=True):
    A = [math.radians(d) for d in degs]; g = 0.14
    for z in lifts:
        for a, b in zip(A, A[1:]):
            n = 3 if FAR[0] else 4; w = (RO - 1.75 - (RI + 0.75)) / n
            for k in range(n):                                                                                                   # the deck: boards cut to the curve, one a little up, one a little down
                r0, r1 = RI + 0.75 + w * k + 0.05, RI + 0.75 + w * (k + 1) - 0.05; e = g / r0; q = [pol(r0, a + e), pol(r1, a + e), pol(r1, b - e), pol(r0, b - e)]; dz = rnd.uniform(-0.07, 0.07)
                slab(B, [(p.x, p.y) for p in q], z - 0.78, z + dz, mul(rnd.choice(PLANKS), rnd.uniform(0.9, 1.08)), wd, 0.06)
            q = [pol(RO - 1.6, a + 0.0045), pol(RO - 1.25, a + 0.0045), pol(RO - 1.25, b - 0.0045), pol(RO - 1.6, b - 0.0045)]; slab(B, [(p.x, p.y) for p in q], z - 0.3, z + 2.0, mul(rnd.choice(PLANKS), 0.92), wd, 0.06)    # the toe board
    if sole:
        for a in A: baulk8(B, (0, 0, 0.1), (4.2, RO - RI + 7, 0.75), OAKS[1], wd, "y") if False else grab(B, lambda: baulk8(B, (0, -(RI + RO) / 2, 0.08), (4.2, RO - RI + 6.5, 0.8), rnd.choice(OAKS), wd, "y"), STN(a))
def rungs(B, mi, a, z0, z1, col, off=0.0):
    """a ladder standing against the outside of the frame at the angle a"""
    M = STN(a); y = -(RO + 2.6); n = int((z1 - z0 - 2) / (6.4 if FAR[0] else 3.2))
    def go():
        for v in (-2.4, 2.4): slab(B, [(off + v - 0.28, y - 0.62), (off + v + 0.28, y - 0.62), (off + v + 0.28, y + 0.62), (off + v - 0.28, y + 0.62)], z0, z1, col, mi, 0.06)
        for k in range(n): z = z0 + 2 + k * (z1 - z0 - 3) / (n - 1); bar(B, (off - 2.3, y, z), (off + 2.3, y, z), 0.3, mul(col, 1.12), mi, 4, False)
        for z in (z0 + 4, z1 - 11): slab(B, [(off - 3.1, y + 0.3), (off + 3.1, y + 0.3), (off + 3.1, y + 1.3), (off - 3.1, y + 1.3)], z - 0.5, z + 0.5, col, mi, 0.06); [bar(B, (off + v, y + 0.8, z), (off + v, y + 3.4, z), 0.34, col, mi, 4) for v in (-2.7, 2.7)]
    grab(B, go, M)
def lamp(B, mt, a, z):
    """a work light clamped to an inner standard, its face to the hull"""
    def go():
        y = -(RO - 0.2); rbeam(B, (0, y + 1.9, z), (5.0, 2.0, 3.4), 0.5, YEL, mt, "x", 0.25); bx(B, (0, y + 3.0, z), (4.2, 0.24, 2.7), hx("#FFF4D0"), mt); bar(B, (0, y - 0.2, z - 2.6), (0, y + 1.6, z - 1.4), 0.4, TUBED, mt, 5)
    grab(B, go, STN(a))
@both
def lib_salv_dockscaf_ms8(name):   # the bare start scaffold; old x +-58.76, y -44.36 .. -25.79, z -0.04 .. 60
    B = Builder(); mt, = mats(B, "metal"); rnd = random.Random(SEED8 + 3); D = (-16, -5.4, 5.4, 16); tubes(B, mt, D, (30,), 58, rnd); boards(B, mt, D, (30,), rnd); K[0] = 0.8
    a = math.radians(-13.2); rungs(B, mt, a, 0.2, 39, PLANKS[1])
    if not FAR[0]:                                                                                                               # a tool box and a pail on the deck, a rope and its hook over the rail
        bx(B, (0, -207.6, 31.55), (6.4, 3.0, 3.0), hx("#B4483C"), mt, STN(math.radians(3))); turned(B, [(1.1, 0), (1.45, 2.6), (1.3, 2.6), (1.0, 0.3), (0.001, 0.3)], 9, TUBEC, mt, T(*pol(206.6, math.radians(-3), 30.05)))
        swept(B, [pol(210.8, math.radians(9), 39.8), pol(212.6, math.radians(9.1), 40.3), pol(213.6, math.radians(9.1), 36), pol(213.7, math.radians(9.1), 14)], 0.24, PLANKS[2], mt, 5, 2); torus(B, tuple(pol(213.7, math.radians(9.1), 13.0)), 0.9, 0.24, 8, 4, TUBED, mt)
    B.finish(name, ao=0.34, top=0.22, bounce=0.06)
FULL = (-20, -10, 0, 10, 20); LIFTS = (24, 48, 72)
@both
def lib_salv_dockscafba_ms8(name):   # the full scaffold's timber; old x +-73.09, y -45 .. -21.5, z -0.04 .. 96
    B = Builder(); wd, = mats(B, "wood"); rnd = random.Random(SEED8 + 4); boards(B, wd, FULL, LIFTS, rnd)
    for d, z0, z1 in ((-13.0, 0.2, 34), (-7.0, 24.6, 58), (-13.0, 48.6, 82), (13.0, 0.2, 58)): rungs(B, wd, math.radians(d), z0, z1, PLANKS[1] if d < 0 else OAKS[2])
    if not FAR[0]:                                                                                                               # what the crew left up there: a crate, two trestle boards, a block
        grab(B, lambda: (bx(B, (0, 0, 2.2), (6, 4.2, 4.3), PLANKS[3], wd), [bx(B, (0, q * 2.2, 2.2), (6.3, 0.3, 0.9), OAKS[0], wd) for q in (-1, 1)]), STN(math.radians(-16)) @ T(0, -207.4, 48.05)); bx(B, (0, -207.0, 72.7), (13, 1.8, 1.2), PLANKS[2], wd, STN(math.radians(6))); bx(B, (3, -208.9, 72.6), (11, 1.6, 1.0), PLANKS[0], wd, STN(math.radians(6)))
    B.finish(name, ao=0.34, top=0.24, bounce=0.06)
@both
def lib_salv_dockscafbb_ms8(name):   # the full scaffold's steel, its work lights and the davit
    B = Builder(); mt, = mats(B, "metal"); rnd = random.Random(SEED8 + 5); tubes(B, mt, FULL, LIFTS, 90, rnd); K[0] = 0.8
    for d in (-20, 0, 20): lamp(B, mt, math.radians(d), 85.5)
    a = math.radians(16.5); p = pol(RO - 0.95, a, 46); q = pol(RO - 0.95, a, 93); bar(B, p, q, 0.8, YEL, mt, 7); o = pol(RO + 9.5, a, 96); bar(B, q - Vector((0, 0, 1)), o, 0.65, YEL, mt); bar(B, pol(RO - 0.95, a, 84), q.lerp(o, 0.6), 0.4, YEL, mt, 5)
    w = pol(RO + 9.2, a, 0); turned(B, [(0.7, -0.55), (1.6, -0.5), (1.15, 0), (1.6, 0.5), (0.7, 0.55)], 10, TUBED, mt, fr((w.x, w.y, 93.4), (math.cos(a), math.sin(a), 0)))                     # the gin wheel, its rope and a hull plate on its way up
    bar(B, (w.x, w.y, 92.4), (w.x, w.y, 62), 0.2, PLANKS[2], mt, 4); M = T(w.x, w.y, 0) @ Rz(a + 0.35)
    def load():
        for x in (-5, 5): bar(B, (0, 0, 62), (x, 0, 55.6), 0.18, TUBED, mt, 4)
        rbeam(B, (0, 0, 50.4), (14, 0.7, 10.4), 0.1, hx("#E4E8EE"), mt, "x", 0.05); bx(B, (0, 0, 46.2), (14.1, 0.9, 1.0), hx("#D9A345"), mt)
        if not FAR[0]: [stud(B, (x, s * 0.36, z), (0, s, 0), 0.3, TUBED, mt, 4) for s in (-1, 1) for x in (-6, -3, 0, 3, 6) for z in (47.6, 54.8)]
    grab(B, load, M)
    B.finish(name, ao=0.34, top=0.24, bounce=0.06)

# ==== the wreck on road R8: a piece of the rim, half sunk =================================================================
@both
def lib_salv_dockribsa_ms8(name):   # old x -94.24 .. 0.73, y -0.68 .. 62.2, z 5.54 .. 104.61 (loose bars hanging in the air)
    B = Builder(); ru, = mats(B, "metal"); rnd = random.Random(SEED8 + 6); CX, CY, R8, W = -47.0, 199.0, 195.0, 0.232; ZR = 27.0; K[0] = 0.8
    WH, WD_, GU, GD, GO, DK = hx("#E4E0D6"), hx("#C9C5BB"), hx("#5A636C"), hx("#444C54"), hx("#CFA046"), hx("#2A2C30"); SA = hx("#A85A36"); RU = hx("#9A5434")
    def H(d, up): h = math.sqrt(max(0.0, R8 * R8 - (R8 - d) ** 2)); return ZR + 2.5 + 0.20 * h if up else ZR - 3.5 - 0.34 * h
    def P(a, d, up, o=0.0):                                                                  # a = along the rim, d = inboard of it, o = below the skin
        q = Vector((CX + (R8 - d) * math.sin(a), CY - (R8 - d) * math.cos(a), H(d, up) - (o if up else -o))); q.z += 5.5 * math.sin(a * 4.2) * (d / 60) ** 2 * (1 if up else 0.3); return q
    nu, D = (8, (0, 6, 14, 24, 36, 48)) if FAR[0] else (14, (0, 3, 8, 14, 21, 29, 38, 48, 58)); AN = [-W + 2 * W * i / nu for i in range(nu + 1)]
    tear = [30 + 16 * noise.noise(Vector((i * 0.9 * 14 / nu, 3.3, 1))) + 9 * math.sin(i * 1.9) + 12 * math.sin(i / nu * pi) for i in range(nu)]
    def tone(up, i, j, c):
        t = (WH if (i * 14 // nu // 4 + j // 3) % 2 else WD_) if up else GU; t = mix(t, RU, max(0, min(0.26, 0.08 + 0.30 * noise.noise(Vector((i * 0.45, j * 0.5, 6)))))); t = mix(t, hx("#5B4A42"), max(0, min(0.75, (D[j + 1] - tear[i] + 13) / 22))); return mix(SA, t, max(0.25, min(1, (c.z + 1) / 9)))
    for up in (True, False):                                                                 # the skin in plates, outside and inside; it ends in the tear
        for i in range(nu):
            for j in range(len(D) - 1):
                if D[j + 1] > tear[i] or (up and (i * 14 // nu, j) in ((4, 4), (5, 4), (5, 5), (10, 3))): continue
                q = [P(AN[i], D[j], up), P(AN[i + 1], D[j], up), P(AN[i + 1], D[j + 1], up), P(AN[i], D[j + 1], up)]
                if max(v.z for v in q) < -2: continue
                last = D[j + 2] > tear[i] if j + 2 < len(D) else True
                if last: e = rnd.uniform(1, 5); q[2] = q[2] + Vector((rnd.uniform(-2, 1), rnd.uniform(-1, 3), e if up else -0.5 * e)); q[3] = q[3] + Vector((rnd.uniform(-1, 2), rnd.uniform(-1, 3), 0.5 * e if up else -0.3 * e))
                c = sum(q, Vector()) / 4; th = Vector((0, 0, -0.9 if up else 0.9)); col = tone(up, i, j, c); w = [v + th for v in q]
                flat(B, q if up else q[::-1], col, ru); flat(B, w[::-1] if up else w, DK if (i + j) % 2 else mul(DK, 1.25), ru)
                if last: flat(B, ([q[3], q[2], w[2], w[3]]) if up else [w[3], w[2], q[2], q[3]], hx("#9A9C9C"), ru)
                for s, k in ((0, 0), (nu - 1, 1)):
                    if i == s: ed = [q[0], q[3], w[3], w[0]] if k == 0 else [q[2], q[1], w[1], w[2]]; flat(B, ed if up else ed[::-1], hx("#9A9C9C"), ru)
                if not FAR[0] and up and (i + j) % 2 == 0 and D[j + 1] - D[j] > 5: [stud(B, q[0].lerp(q[1], t) + (q[3] - q[0]).normalized() * 0.9 + Vector((0, 0, 0.02)), (0, 0, 1), 0.34, STEEL, ru, 4) for t in (0.15, 0.5, 0.85)]
    def sweep(pts, w, h, col, side):                                                          # a frame: a flat bar on edge along the points, `side` = its thickness direction
        rows = []
        for k, p in enumerate(pts): d = (pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]).normalized(); n = d.cross(side).normalized(); rows.append([p + side * (x * w / 2) + n * (z * h / 2) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        loft(B, rows, col, ru, s=0.04)
    n = 6
    for k in range(n):                                                                        # six frames: over the top, round the rim, down into the sand; they reach out of the tear by different lengths
        a = -W * 0.965 + 2 * W * 0.965 * k / (n - 1); i = min(nu - 1, int((a + W) / (2 * W) * nu)); L = min(62, tear[i] + (7, 17, 24, 10, 20, 5)[k]); s = Vector((math.cos(a), math.sin(a), 0)); dd = [2.2 + (L - 2.2) * (q / (5 if FAR[0] else 9)) ** 1.25 for q in range((5 if FAR[0] else 9) + 1)]
        of, sk = (3.4, 5.4) if FAR[0] else (3.0, 4.0); top = [P(a, d + of, True, sk) for d in dd]
        if k in (1, 2, 4): top[-1].z -= 5; top[-2].z -= 1.2
        low = [P(a, d + of, False, sk + 0.6) for d in dd if P(a, d + of, False, sk + 0.6).z > -4]; sweep(top[::-1] + low, 1.5, 2.8, mix(GD, hx("#8A5A40"), 0.2 + 0.1 * (k % 3)), s)
        zd = ZR - 5.5; b0, b1 = P(a, 11, True), P(a, min(L - 6, 40), True); b0.z = b1.z = zd - 1.2; sweep([b0, b1], 1.5, 2.6, GD, s)                                                   # the deck beam and its posts
        for d in ((16, 32) if L > 40 else (16,)): p = P(a, d, True, 3.6); bar(B, (p.x, p.y, zd - 1), p, 0.95, GU, ru, 5, False); bar(B, (p.x, p.y, zd - 2), (p.x, p.y, -3), 0.95, GD, ru, 5, False)
    for d, up in ((20, True), (34, True), (9, False)):                                        # stringers through the frames
        i1 = [i for i in range(nu + 1) if min(tear[max(0, i - 1)], tear[min(nu - 1, i)]) + 12 > d]
        if len(i1) > 2: rail(B, [P(AN[i], d, up, 2.6) for i in range(min(i1), max(i1) + 1)], 0.85, GU, ru, 4 if FAR[0] else 5)
    for i in range(nu):                                                                       # the deck in plates, two of them gone
        if i * 14 // nu in (4, 9): continue
        e = min(38, tear[i] + (2 if i % 2 else 5)); a, b = AN[i] + 0.0006, AN[i + 1] - 0.0006; q = [P(a, 10, True), P(b, 10, True), P(b, e, True), P(a, e + 2 * math.sin(i), True)]; slab(B, [(v.x, v.y) for v in q], ZR - 5.4, ZR - 4.6, mul(GU, 1.1 if i % 2 else 0.9), ru)
    for z, r in ((ZR + 2.2, 1.35), (ZR - 4.4, 1.1)): rail(B, [Vector((CX + (R8 + 0.7) * math.sin(a), CY - (R8 + 0.7) * math.cos(a), z)) for a in AN[: nu - (1 if z > ZR else 0)]], r, GO, ru, 5 if FAR[0] else 7)     # the gold rim rings, one snapped short
    for i in range(nu):                                                                       # the pearl band between them, its lamps dead
        a, b = AN[i], AN[i + 1]; q = [Vector((CX + (R8 + 0.35) * math.sin(t), CY - (R8 + 0.35) * math.cos(t), z)) for t, z in ((a, ZR - 4.4), (b, ZR - 4.4), (b, ZR + 2.4), (a, ZR + 2.4))]; flat(B, q, mul(hx("#CDD0D6"), 0.9 + 0.08 * (i % 3)), ru); flat(B, [v + Vector((0, 1.2, 0)) for v in q[::-1]], DK, ru)
        if not FAR[0] and i % 2 == 0: m = (a + b) / 2; turned(B, [(1.5, 0), (1.3, 0.5), (1.0, 0.75), (0.001, 1.0)], 8, lambda x, y: GD if y < 1 else hx("#58706F"), ru, fr((CX + (R8 + 0.3) * math.sin(m), CY - (R8 + 0.3) * math.cos(m), ZR - 0.9), (math.sin(m), -math.cos(m), 0)))
    if not FAR[0]:
        for k, (a, d, e) in enumerate(((-0.16, 33, 6), (-0.06, 40, -5), (0.03, 44, 7), (0.12, 30, -4), (0.19, 26, 5))):          # cables out of the tear, down to the sand
            p = P(a, d, True, 5); g = Vector((p.x + e, p.y + 11 + 2 * k % 5, 0.2)); m = p.lerp(g, 0.55) + Vector((0, 4, -5)); swept(B, [p + Vector((0, -6, 1)), p, m, g, g + Vector((e, 4, 0))], 0.55, (BLK, hx("#B4483C"), BLK, hx("#C98F3A"), BLK)[k], ru, 5, 2)
        for k, (x, y, a, w) in enumerate(((-70, 58, 0.4, 13), (-20, 55, -0.5, 11), (-6, 24, 1.2, 9))): grab(B, lambda: rbeam(B, (0, 0, 0), (w, w * 0.62, 0.9), 0.1, (WH, GU, WD_)[k], ru, "x", 0.05), T(x, y, 0.9) @ Rz(a) @ Rx(0.16) @ Ry(0.1))
    for x, y, rx, ry, h, s in ((-47, 14, 50, 17, 8.5, 3), (-86, 32, 13, 24, 9, 5), (-10, 32, 14, 23, 7.5, 7), (-50, 47, 30, 12, 5, 9)): grab(B, lambda: drift(B, 0, 0, rx, ry, h, SA, ru, s, 10 if FAR[0] else 18, 3 if FAR[0] else 5), T(x, y, -1.6))
    B.finish(name, ao=0.42, top=0.24, bounce=0.08)

# ---- run ---------------------------------------------------------------------------------------------------------------
if __name__ == "__main__":
    for name, fn in MODELS.items():
        if ONLY and name not in ONLY: continue
        reset(); K[0] = 1.0; fn(); p, tris = export(name); print("TRIS", name, tris, os.path.getsize(p) // 1024)
    print("DONE")
