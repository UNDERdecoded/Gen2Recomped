# COLOSSEUM+ asset library (CPLUS-CRAFT-2, 2026-12-27, "-- cpcraft2"): THE HUNTER CRAFT, GEOMETRY DETAIL PASS 3.
# USER 2026-12-26/27: "Add more detail to all the vehicles textures, refelectiosn, real time lighting lamps from their
# vehicles, bumpmaps etc more detail" + "The ships chasing are still very primitive polish the models add more details".
# Extra parts drawn by src/colosseum/plus/intro/CpiCraft.lua (M.XPARTS) at the SAME origin as each craft's cpintro12 body
# (code units, +Z forward, +Y up), so the old files stay untouched:
#   * lib_craft_<kind>_x_cpc2     permanent detail: chamfer / edge trims, panel insets with seams + bolts, nozzle petals,
#                                 heat shields, cable runs with clamps, sensor pods, gun details (ammo feeds, cooling
#                                 jackets, micro-guns), skid pads + oleo pistons, rubbing strakes, deck hatches, cleats
#   * lib_craft_<kind>_brk_cpc2   the breakable bits (antennae, masts, domes, pitot) - hidden once the craft is downed
#   * lib_craft_<kind>_xg_cpc2    their emissive bits (antenna-tip strobes, sensor lenses) - full emission, hidden downed
#   * lib_craft_<kind>_dmg_cpc2   the DAMAGE overlay (hit / downed): soot scorches, torn plates with jagged holes, exposed
#                                 frame ribs + stringers, bent flaps, dangling cables, broken antenna stumps, crumpled bits
#   * lib_craft_<kind>_emb_cpc2   its burning edges + embers (emissive, flickered by CpiCraft)
#   * lib_craft_drone_lod2_cpc2 (+ _glow) a richer swarm LOD (lofted pod, duct rims, skids) for the far drone swarm
# Everything is plain faces + vertex colour; CpiCraftGfx box-maps the craft textures over them by vertex-colour class
# (soot = rubber-matte, raw ribs = chrome, flaps = gunmetal, cables = paint / rubber). Seeded, original geometry, no disc
# data, no reference image. Each file < 60 KB (written in parts otherwise).
#   blender.exe -b --factory-startup --python make_library_models_cpcraft2.py -- <outdir> [name,name,...]
import os, sys, json, math
_here = os.path.dirname(os.path.abspath(__file__))
_c12 = open(os.path.join(_here, "make_library_models_cpintro12.py"), encoding="utf-8").read()
exec(_c12.split("# ---- the hover-bike")[0])   # cpintro12's helpers + palette (and through it make_library_models' Builder)
import random
MODELS.clear()
SEED = 2712
DR_ARMS, DR_R = 4, 6.4   # (cpintro12's drone arm count / radius: defined after its split marker)

SOOT = hx("#0C0B0B")        # burnt black (classifies as matte rubber in CpiCraftGfx)
SOOT2 = hx("#1E1813")       # the scorch's brown-black fringe
RUBBER = hx("#0E0F10")      # cable jackets, skid pads
CHROME = hx("#C8CDD3")      # oleo pistons, bare frame
EMBER = hx("#FF6A1A")
EMBER_HOT = hx("#FFC870")


# ---- vector helpers (code coordinates) ---------------------------------------------------------------------------------
def add3(a, b, k=1.0): return (a[0] + b[0] * k, a[1] + b[1] * k, a[2] + b[2] * k)
def sub3(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def dot3(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
def crs3(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def neg3(a): return (-a[0], -a[1], -a[2])
def nrm3(a):
    l = math.sqrt(dot3(a, a))
    return (0.0, 0.0, 1.0) if l < 1e-9 else (a[0] / l, a[1] / l, a[2] / l)


def obox(B, c, u, v, n, su, sv, sn, col, mi):
    """an oriented box: centre c, unit axes u / v / n (code), full sizes along them"""
    P = lambda a, b, d: add3(add3(add3(c, u, a * su / 2), v, b * sv / 2), n, d * sn / 2)
    face3(B, [P(-1, -1, 1), P(1, -1, 1), P(1, 1, 1), P(-1, 1, 1)], col, mi, n)
    face3(B, [P(-1, -1, -1), P(1, -1, -1), P(1, 1, -1), P(-1, 1, -1)], col, mi, neg3(n))
    face3(B, [P(1, -1, -1), P(1, 1, -1), P(1, 1, 1), P(1, -1, 1)], col, mi, u)
    face3(B, [P(-1, -1, -1), P(-1, 1, -1), P(-1, 1, 1), P(-1, -1, 1)], col, mi, neg3(u))
    face3(B, [P(-1, 1, -1), P(1, 1, -1), P(1, 1, 1), P(-1, 1, 1)], col, mi, v)
    face3(B, [P(-1, -1, -1), P(1, -1, -1), P(1, -1, 1), P(-1, -1, 1)], col, mi, neg3(v))


def frame_of(u, side=None):
    """(n, v) perpendicular to unit u; n leans toward `side` (default: the axis least aligned with u)"""
    if side is None:
        ax = min(range(3), key=lambda i: abs(u[i]))
        side = tuple(1.0 if i == ax else 0.0 for i in range(3))
    n = nrm3(sub3(side, tuple(x * dot3(side, u) for x in u)))
    return n, crs3(u, n)


def seg(B, p0, p1, sx, sy, col, mi, side=None):
    """a bar from p0 to p1: sx thick along the side direction, sy along the third axis"""
    d = sub3(p1, p0)
    L = math.sqrt(dot3(d, d))
    if L < 1e-6: return
    u = (d[0] / L, d[1] / L, d[2] / L)
    n, v = frame_of(u, side)
    obox(B, add3(p0, d, 0.5), u, v, n, L, sy, sx, col, mi)


def tube(B, pts, r, col, mi, k=5):
    """a cable / conduit through code points (open ends), k-sided"""
    bm = B.bm
    rings = []
    for i, p in enumerate(pts):
        a = pts[max(0, i - 1)]; b = pts[min(len(pts) - 1, i + 1)]
        t = nrm3(sub3(b, a))
        n, v = frame_of(t)
        rings.append([bm.verts.new(V(*add3(add3(p, n, r * math.cos(2 * math.pi * j / k)), v, r * math.sin(2 * math.pi * j / k)))) for j in range(k)])
    fs = []
    for ra, rb in zip(rings[:-1], rings[1:]):
        for j in range(k):
            j2 = (j + 1) % k
            try: fs.append(bm.faces.new([ra[j], ra[j2], rb[j2], rb[j]]))
            except ValueError: pass
    bmesh.ops.recalc_face_normals(bm, faces=fs)
    B.tag(fs, col, mi)


def tangent_frame(n, u):
    n = nrm3(n); u = nrm3(sub3(u, tuple(x * dot3(u, n) for x in n)))
    return n, u, crs3(n, u)


def plate(B, c, n, u, w, h, col, mi, t=0.04, off=0.0):
    """a thin plate lying on a surface: centre c, outward normal n, w along u, h along n x u"""
    n, u, v = tangent_frame(n, u)
    obox(B, add3(c, n, off + t / 2), u, v, n, w, h, t, col, mi)


def inset(B, c, n, u, w, h, mi, bolts=True):
    """a recessed access panel: a dark seam outline, the panel, a stiffener, four corner bolts"""
    n, u, v = tangent_frame(n, u)
    plate(B, c, n, u, w + 0.09, h + 0.09, BLACK, mi, t=0.02, off=0.004)
    plate(B, c, n, u, w, h, BLACK_LT, mi, t=0.02, off=0.018)
    plate(B, add3(c, v, h * 0.3), n, u, w * 0.86, 0.035, GUN, mi, t=0.012, off=0.036)
    if bolts:
        for a in (-1, 1):
            for b in (-1, 1):
                plate(B, add3(add3(c, u, a * (w / 2 - 0.07)), v, b * (h / 2 - 0.07)), n, u, 0.05, 0.05, STEEL, mi, t=0.03, off=0.036)


def petals(B, c, r, n, ln, mi, flare=0.22, col=None):
    """nozzle petals: n plates around the -z axis at code point c (radius r), flaring out over length ln"""
    w = 2 * math.pi * r / n * 0.82
    for k in range(n):
        a = 2 * math.pi * (k + 0.5) / n
        rad = (math.cos(a), math.sin(a), 0.0)
        p0 = add3(c, rad, r)
        p1 = add3(add3(c, (0, 0, -ln)), rad, r * (1 + flare))
        seg(B, p0, p1, 0.04, w, col or GUN_DK, mi, side=rad)
        seg(B, add3(p0, rad, 0.03), add3(p1, rad, 0.03), 0.02, w * 0.18, STEEL, mi, side=rad)


def scorch(B, c, n, u, r, mi, rng, k=11):
    """soot: an irregular burnt patch (dark core + brown fringe) lying on the surface"""
    n, u, v = tangent_frame(n, u)
    for rr, col, off in ((r * 1.3, SOOT2, 0.012), (r, SOOT, 0.022)):
        pts = []
        for j in range(k):
            a = 2 * math.pi * j / k
            q = rr * rng.uniform(0.72, 1.0)
            pts.append(add3(add3(add3(c, n, off), u, math.cos(a) * q), v, math.sin(a) * q * 0.8))
        face3(B, pts, col, mi, n)


def torn(B, c, n, u, w, h, mi, rng):
    """a torn hole: a jagged black opening, exposed frame ribs + a stringer, two bent flaps, dangling cables"""
    n, u, v = tangent_frame(n, u)
    scorch(B, c, n, u, max(w, h) * 0.62, mi, rng, k=9)
    k = 12
    pts = []
    for j in range(k):
        a = 2 * math.pi * j / k
        q = rng.uniform(0.6, 1.0) if j % 2 else rng.uniform(0.85, 1.05)
        pts.append(add3(add3(add3(c, n, 0.03), u, math.cos(a) * w / 2 * q), v, math.sin(a) * h / 2 * q))
    face3(B, pts, SOOT, mi, n)
    for t in (-0.28, 0.05, 0.33):   # the frame ribs (across the hole, standing proud)
        p = add3(c, u, t * w)
        seg(B, add3(add3(p, v, -h * 0.46), n, 0.06), add3(add3(p, v, h * 0.46), n, 0.06), 0.08, 0.1, CHROME, mi, side=n)
    seg(B, add3(add3(c, u, -w * 0.45), n, 0.04), add3(add3(c, u, w * 0.45), n, 0.04), 0.06, 0.08, STEEL, mi, side=n)
    for sgn in (-1, 1):   # the bent flaps, hinged on the hole's top / bottom edge, peeled outward
        e0 = add3(add3(c, v, sgn * h * 0.42), u, -w * rng.uniform(0.15, 0.35))
        e1 = add3(add3(c, v, sgn * h * 0.42), u, w * rng.uniform(0.05, 0.3))
        ang = rng.uniform(0.6, 1.0)
        d = add3(tuple(x * math.cos(ang) * sgn for x in v), n, math.sin(ang))
        ln = h * rng.uniform(0.35, 0.5)
        f0, f1 = add3(e0, d, ln), add3(e1, d, ln * rng.uniform(0.5, 0.8))
        face3(B, [e0, e1, f1, f0], GUN, mi, add3(n, v, sgn * 0.3))
        face3(B, [add3(e0, n, -0.02), add3(e1, n, -0.02), add3(f1, n, -0.02), add3(f0, n, -0.02)], SOOT2, mi, neg3(n))
    for j, col in enumerate((RED, HAZ_Y, RUBBER)):   # cables spilling out and hanging down (gravity = code -y)
        p0 = add3(add3(c, u, (j - 1) * w * 0.22), v, -h * 0.1)
        drop = rng.uniform(0.6, 1.1)
        p1 = add3(p0, n, 0.25)
        p2 = add3(add3(p1, n, 0.15), (0, -1, 0), drop * 0.5)
        p3 = add3(add3(p2, n, 0.05), (0, -1, 0), drop * 0.5)
        tube(B, [p0, p1, p2, p3], 0.035, col, mi, k=4)


def embers(B, c, n, u, w, h, mi, rng, hot=6):
    """burning edges round a torn hole + a few hot embers (the emissive part)"""
    n, u, v = tangent_frame(n, u)
    k = 10
    ring_pts = [add3(add3(add3(c, n, 0.045), u, math.cos(2 * math.pi * j / k) * w / 2 * rng.uniform(0.7, 1.0)), v, math.sin(2 * math.pi * j / k) * h / 2 * rng.uniform(0.7, 1.0)) for j in range(k)]
    for j in range(k):
        if rng.random() < 0.65:
            seg(B, ring_pts[j], ring_pts[(j + 1) % k], 0.03, 0.05, EMBER, mi, side=n)
    for _ in range(hot):
        p = add3(add3(add3(c, n, 0.06), u, rng.uniform(-0.4, 0.4) * w), v, rng.uniform(-0.4, 0.4) * h)
        plate(B, p, n, u, 0.08, 0.08, EMBER_HOT, mi, t=0.05)


def stump(B, p, up, ln, mi, rng):
    """a snapped antenna / mast: a short bent stub with a torn tip"""
    q = add3(p, up, ln)
    tip = add3(q, (rng.uniform(-0.2, 0.2), 0, rng.uniform(-0.2, 0.2)), ln * 0.4)
    seg(B, p, q, 0.08, 0.08, STEEL, mi)
    seg(B, q, tip, 0.06, 0.06, SOOT, mi)


def clamps(B, pts, r, mi, every=2):
    for i in range(1, len(pts) - 1, every):
        a, b = pts[i - 1], pts[i + 1]
        t = nrm3(sub3(b, a))
        seg(B, add3(pts[i], t, -0.05), add3(pts[i], t, 0.05), r * 3.2, r * 3.2, GUN_DK, mi)


# ---- per-craft damage specs (shared by the dmg + emb parts: same seeds -> the embers sit in the holes) ----------------
DMG = {
    "bike": {"torn": [((-1.10, 1.30, -1.4), (-1, 0, 0), (0, 0, 1), 0.9, 0.5)],
             "scorch": [((1.10, 1.30, -0.6), (1, 0, 0), 0.5), ((-1.10, 1.2, 1.9), (-1, 0, 0), 0.38), ((1.45, 1.53, -2.9), (0, 1, 0), 0.4),
                        ((0, 1.66, -3.55), (0, 0.4, -1), 0.35)],
             "stumps": [((0.35, 1.9, -3.4), (0.06, 1, -0.25), 0.35)]},
    "gunship": {"torn": [((2.77, -0.45, -4.0), (1, 0, 0), (0, 0, 1), 1.6, 0.9), ((-0.9, 1.84, -2.6), (0, 1, 0), (0, 0, 1), 1.2, 0.8)],
                "scorch": [((2.77, 0.2, -1.6), (1, 0, 0), 1.0), ((-2.77, -0.3, 3.4), (-1, 0, 0), 0.9), ((0.6, 1.86, 0.6), (0, 1, 0), 1.0),
                           ((0, 1.29, -11.0), (0, 1, 0), 0.5), ((1.2, 1.46, -8.0), (0, 1, 0), 0.55), ((-1.2, 1.46, -8.0), (0, 1, 0), 0.55)],
                "stumps": [((0, 1.86, -1.0), (0, 1, -0.4), 0.45), ((0, -0.05, 12.0), (0.15, 0.1, 1), 0.35)]},
    "boat": {"torn": [((-2.33, 0.75, -2.5), (-0.937, -0.349, 0), (0, 0, 1), 1.4, 0.6)],
             "scorch": [((2.31, 0.65, -1.0), (0.937, -0.349, 0), 0.7), ((-0.9, 1.47, -4.6), (0, 1, 0), 0.6), ((0, 3.79, -0.3), (0, 1, 0), 0.7),
                        ((1.2, 2.11, -7.0), (0, 1, 0), 0.4)],
             "stumps": [((1.55, 3.78, -2.9), (0.07, 1, -0.25), 0.4), ((-1.55, 3.78, -2.9), (-0.07, 1, -0.25), 0.3)]},
    "sub": {"torn": [((2.34, 0.53, -1.0), (0.97, 0.27, 0), (0, 0, 1), 1.6, 0.9)],
            "scorch": [((-2.29, 0.64, 2.0), (-0.95, 0.31, 0), 0.9), ((0, 2.02, -3.0), (0, 1, 0), 0.8), ((0.66, 3.0, 1.6), (1, 0, 0), 0.45),
                       ((-0.4, 1.70, 5.5), (-0.2, 1, 0.1), 0.6)],
            "stumps": [((-0.35, 4.31, 1.6), (0, 1, 0), 0.3), ((0.35, 4.31, -1.0), (0, 1, 0.1), 0.35)]},
    "drone": {"torn": [((2.03, 0.0, 0.6), (1, 0, 0), (0, 0, 1), 1.3, 0.7)],
              "scorch": [((0.5, 1.56, 1.2), (0, 1, 0), 0.6), ((-2.03, 0.2, -0.6), (-1, 0, 0), 0.6), ((3.2, 0.43, 3.2), (0, 1, 0), 0.45),
                         ((-4.53, 0.63, -4.53), (0, 1, 0), 0.7)],
              "stumps": [((0.8, 1.6, -1.6), (0.08, 1, -0.4), 0.3), ((-0.8, 1.6, -1.6), (-0.08, 1, -0.4), 0.25)]},
}
KSEED = {"bike": 1, "gunship": 2, "boat": 3, "sub": 4, "drone": 5}


def dmg_part(kind):
    B = Builder(); mi = vc(B, kind + "d2")
    rng = random.Random(SEED + KSEED[kind] * 101)
    D = DMG[kind]
    for (c, n, u, w, h) in D["torn"]:
        torn(B, c, n, u, w, h, mi, rng)
    for (c, n, r) in D["scorch"]:
        scorch(B, c, n, (0, 0, 1) if abs(nrm3(n)[2]) < 0.9 else (1, 0, 0), r, mi, rng)
    for (p, up, ln) in D["stumps"]:
        stump(B, p, nrm3(up), ln, mi, rng)
    extra = DMG_EXTRA.get(kind)
    if extra: extra(B, mi, rng)
    B.finish("lib_craft_%s_dmg_cpc2" % kind, ao=0.3, top=0.25)


def emb_part(kind):
    B = Builder(); mi = vc(B, kind + "e2")
    rng = random.Random(SEED + KSEED[kind] * 211)
    D = DMG[kind]
    for (c, n, u, w, h) in D["torn"]:
        embers(B, c, n, u, w, h, mi, rng)
    for (c, n, r) in D["scorch"]:
        u = (0, 0, 1) if abs(nrm3(n)[2]) < 0.9 else (1, 0, 0)
        embers(B, c, n, u, r * 0.7, r * 0.5, mi, rng, hot=2)
    B.finish("lib_craft_%s_emb_cpc2" % kind, ao=0.0, top=0.0)


def _bike_dmg(B, mi, rng):   # the crumpled nose cap: three bent shards
    for k in range(3):
        c = (rng.uniform(-0.25, 0.25), 1.2 + rng.uniform(-0.05, 0.1), 4.75 + k * 0.18)
        plate(B, c, nrm3((rng.uniform(-0.6, 0.6), 1, rng.uniform(0.2, 0.8))), (1, 0, 0), 0.32, 0.22, RED_DK if k == 1 else GUN, mi, t=0.03)


def _drone_dmg(B, mi, rng):   # a duct guard bent down into its duct
    cx, cz = math.cos(math.pi / 4) * DR_R, math.sin(math.pi / 4) * DR_R
    for k in range(3):
        a = k * 0.7
        p0 = (cx, 0.66, cz)
        p1 = (cx + math.cos(a) * 1.4, 0.3 - k * 0.12, cz + math.sin(a) * 1.4)
        p2 = (cx + math.cos(a) * 2.0, 0.66, cz + math.sin(a) * 2.0)
        tube(B, [p0, p1, p2], 0.04, STEEL, mi, k=4)


DMG_EXTRA = {"bike": _bike_dmg, "drone": _drone_dmg}


# ---- the hover-bike ------------------------------------------------------------------------------------------------------
@model
def lib_craft_bike_x_cpc2():
    B = Builder(); mi = vc(B, "bikex2")
    for s in (-1, 1):
        tube(B, [(s * 1.0, 1.82, -3.4), (s * 1.12, 2.0, -2.2), (s * 1.08, 2.04, 0.2), (s * 0.9, 1.9, 2.4), (s * 0.55, 1.62, 4.0)], 0.035, TRIM, mi, k=4)
        tube(B, [(s * 0.88, 0.86, -3.6), (s * 1.12, 0.74, -2.2), (s * 1.08, 0.76, 0.2), (s * 0.88, 0.84, 2.4), (s * 0.52, 1.0, 4.0)], 0.03, GUN, mi, k=4)
        inset(B, (s * 1.08, 1.32, -1.65), (s, 0, 0), (0, 0, 1), 0.8, 0.36, mi)
        inset(B, (s * 1.0, 1.28, 1.95), (s, 0, 0.12), (0, 0, 1), 0.62, 0.3, mi)
        petals(B, (s * 1.45, 0.9, -4.38), 0.5, 8, 0.32, mi)
        plate(B, (s * 1.45, 1.47, -3.95), (0, 1, 0), (0, 0, 1), 0.9, 0.62, STEEL, mi, t=0.05)        # heat shield over the nozzle
        for k in range(4):
            plate(B, (s * 1.45 - 0.3 + k * 0.2, 1.47, -3.95), (0, 1, 0), (0, 0, 1), 0.6, 0.05, GRILLE, mi, t=0.03, off=0.05)
        for k in range(3):   # heat-sink strakes on the pod's outer flank
            seg(B, (s * 2.0, 0.75 + k * 0.15, -3.4), (s * 2.0, 0.75 + k * 0.15, -1.0), 0.12, 0.04, GUN, mi, side=(s, 0, 0))
        cab = [(s * 1.22, 1.32, -0.25), (s * 1.08, 1.6, -0.9), (s * 1.12, 1.62, -2.0), (s * 1.06, 1.66, -3.25)]
        tube(B, cab, 0.045, RUBBER, mi, k=5); clamps(B, cab, 0.045, mi, every=1)
        tube(B, [(s * 1.25, 1.22, -0.25), (s * 1.12, 1.48, -0.95), (s * 1.15, 1.5, -2.1)], 0.03, RED_DK, mi, k=4)
        for z in (1.95, -3.15):   # skid shoes
            plate(B, (s * 0.7, 0.10, z), (0, 1, 0), (0, 0, 1), 0.42, 0.26, RUBBER, mi, t=0.08)
        seg(B, (s * 0.72, 0.3, 0.8), (s * 0.82, 0.74, 0.15), 0.07, 0.07, CHROME, mi)                # oleo piston + sleeve
        seg(B, (s * 0.72, 0.3, 0.8), (s * 0.77, 0.5, 0.5), 0.12, 0.12, GUN_DK, mi)
        cylx(B, (s * 0.72 - 0.17, 0.52, 1.45), 0.2, 0.2, 0.34, 8, GUN_DK, mi)                        # dart-gun ammo drum
        tube(B, [(s * 0.72, 0.62, 1.6), (s * 0.72, 0.72, 1.85)], 0.05, GUN, mi)
        for z in (2.6, 3.1, 3.6, 4.1):
            cylz(B, (s * 0.72, 0.78, z), 0.17, 0.17, 0.08, 6, GUN_DK, mi, cap=False)                # cooling jacket rings
        seg(B, (s * 0.55, 1.65, -3.1), (s * 0.6, 2.42, -3.45), 0.04, 0.6, TRIM, mi, side=(1, 0, 0))   # fin leading-edge trim
    cylz(B, (0, 0.78, 4.05), 0.17, 0.15, 0.4, 8, BLACK_LT, mi)                                        # chin sensor pod
    cylz(B, (0, 0.78, 4.45), 0.12, 0.12, 0.03, 8, GLASS_HI, mi)
    box(B, (0, 0.95, 4.0), (0.24, 0.12, 0.5), GUN_DK, mi)
    B.finish("lib_craft_bike_x_cpc2", ao=0.3, top=0.3)


@model
def lib_craft_bike_brk_cpc2():
    B = Builder(); mi = vc(B, "bikeb2")
    seg(B, (0.35, 1.9, -3.4), (0.5, 3.7, -3.95), 0.05, 0.05, STEEL, mi)
    box(B, (0.35, 1.9, -3.4), (0.2, 0.14, 0.2), GUN_DK, mi)
    cyly(B, (0, 1.66, -3.0), 0.22, 0.14, 0.12, 10, WHITE, mi)                                         # the GPS puck
    seg(B, (-0.5, 1.8, -3.55), (-0.5, 2.15, -3.85), 0.05, 0.05, GUN_DK, mi)                           # rear camera stalk
    box(B, (-0.5, 2.2, -3.9), (0.16, 0.12, 0.2), BLACK_LT, mi)
    B.finish("lib_craft_bike_brk_cpc2", ao=0.3, top=0.3)


@model
def lib_craft_bike_xg_cpc2():
    B = Builder(); mi = vc(B, "bikexg2")
    box(B, (0.5, 3.72, -3.96), (0.1, 0.1, 0.1), NAV_R, mi)
    cylz(B, (0, 0.78, 4.47), 0.06, 0.06, 0.03, 6, NAV_R, mi)
    box(B, (-0.5, 2.2, -4.01), (0.06, 0.06, 0.03), NAV_R, mi)
    B.finish("lib_craft_bike_xg_cpc2", ao=0.0, top=0.0)


# ---- the gunship --------------------------------------------------------------------------------------------------------
@model
def lib_craft_gunship_x_cpc2():
    B = Builder(); mi = vc(B, "gunx2")
    for s in (-1, 1):
        tube(B, [(s * 1.64, 1.15, -8.4), (s * 2.29, 1.49, -4.0), (s * 2.38, 1.53, 2.0), (s * 1.91, 1.2, 6.5), (s * 1.09, 0.8, 9.8)], 0.05, TRIM, mi, k=4)
        tube(B, [(s * 1.64, -0.94, -8.4), (s * 2.29, -1.38, -4.0), (s * 2.38, -1.42, 2.0), (s * 1.91, -1.19, 6.5), (s * 1.09, -0.78, 9.8)], 0.05, GUN, mi, k=4)
        inset(B, (s * 2.08, -0.35, 7.3), (s, 0, 0.27), (0, 0, 1), 1.2, 0.6, mi)
        inset(B, (s * 1.0, -1.77, 4.0), (0, -1, 0), (0, 0, 1), 1.5, 0.75, mi)                      # gear bay doors
        plate(B, (s * 1.0, -1.77, 4.0), (0, -1, 0), (0, 0, 1), 0.06, 0.8, HAZ_Y, mi, t=0.012, off=0.04)
        petals(B, (s * 1.2, 0.3, -10.1), 0.82, 12, 0.5, mi)
        cylz(B, (s * 10.95, 0.4, -1.1), 0.3, 0.3, 2.0, 8, BLACK_LT, mi)                           # wingtip sensor pod
        cylz(B, (s * 10.95, 0.4, 0.9), 0.3, 0.18, 0.35, 8, GUN_DK, mi)
        cylz(B, (s * 10.95, 0.4, 1.25), 0.15, 0.15, 0.03, 8, GLASS_HI, mi)
        seg(B, (s * 10.95, 0.1, -0.6), (s * 10.85, -0.05, -0.1), 0.08, 0.3, GUN, mi)
        for z in (3.25, 3.6, 3.95):
            cylz(B, (s * 4.2, -1.05, z), 0.22, 0.22, 0.12, 8, GUN_DK, mi, cap=False)               # gun cooling jacket
        feed = [(s * 3.6, -0.85, 2.4), (s * 3.2, -0.7, 2.0), (s * 2.85, -0.62, 1.4)]
        tube(B, feed, 0.11, STEEL, mi, k=6)                                                          # ammo chute
        for p in feed: cylz(B, (p[0], p[1], p[2] - 0.04), 0.14, 0.14, 0.08, 6, GUN_DK, mi, cap=False)
        cab = [(s * 0.36, 1.47, -8.2), (s * 0.31, 1.36, -10.5), (s * 0.26, 1.27, -12.5), (s * 0.2, 1.17, -15.0)]
        tube(B, cab, 0.07, RUBBER, mi, k=5); clamps(B, cab, 0.07, mi, every=1)
        for z in (-6.0, -2.0, 2.6):
            rivets(B, (s * 2.74, -0.95, z - 0.9), (s * 2.74, -0.95, z + 0.9), 6, mi, s=0.06)
    inset(B, (0, 1.84, -4.2), (0, 1, 0), (0, 0, 1), 1.6, 1.0, mi)                                    # roof maintenance hatch
    seg(B, (-0.7, 1.9, -4.75), (0.7, 1.9, -4.75), 0.08, 0.08, CHROME, mi)                            # its hinge
    inset(B, (0, -1.77, -2.0), (0, -1, 0), (0, 0, 1), 2.0, 1.4, mi)
    inset(B, (0, -1.77, 1.0), (0, -1, 0), (0, 0, 1), 1.0, 0.9, mi)
    vent_y(B, 0, 1.86, -6.6, 1.0, 1.0, 5, mi)
    B.finish("lib_craft_gunship_x_cpc2", ao=0.3, top=0.3)


@model
def lib_craft_gunship_brk_cpc2():
    B = Builder(); mi = vc(B, "gunb2")
    for z, h in ((-1.0, 1.05), (-3.5, 0.8)):   # swept dorsal blade antennas
        seg(B, (0, 1.84, z), (0, 1.84 + h, z - 0.5), 0.06, 0.34, GUN_DK, mi, side=(1, 0, 0))
        box(B, (0, 1.86, z - 0.05), (0.2, 0.06, 0.5), GUN, mi)
    seg(B, (0, -0.05, 12.0), (0, -0.05, 13.7), 0.07, 0.07, CHROME, mi)                               # the pitot boom
    seg(B, (0, -0.05, 12.8), (0, -0.05, 13.0), 0.14, 0.14, RED, mi)
    cyly(B, (0, 1.84, -5.8), 0.42, 0.25, 0.3, 12, WHITE, mi)                                         # the satcom dome
    seg(B, (0.15, 1.27, -11.2), (0.25, 2.7, -12.0), 0.04, 0.04, STEEL, mi)                            # the boom whip
    B.finish("lib_craft_gunship_brk_cpc2", ao=0.3, top=0.3)


@model
def lib_craft_gunship_xg_cpc2():
    B = Builder(); mi = vc(B, "gunxg2")
    box(B, (0, 2.9, -1.5), (0.08, 0.08, 0.12), NAV_R, mi)
    box(B, (0.25, 2.72, -12.0), (0.09, 0.09, 0.09), STROBE, mi)
    for s in (-1, 1):
        cylz(B, (s * 10.95, 0.4, 1.27), 0.08, 0.08, 0.03, 8, NAV_R, mi)
    B.finish("lib_craft_gunship_xg_cpc2", ao=0.0, top=0.0)


# ---- the jet boat --------------------------------------------------------------------------------------------------------
@model
def lib_craft_boat_x_cpc2():
    B = Builder(); mi = vc(B, "boatx2")
    for s in (-1, 1):
        st = [(s * 2.36, 1.18, -6.5), (s * 2.56, 1.23, -3.0), (s * 2.56, 1.28, 1.5), (s * 2.16, 1.43, 5.0), (s * 1.26, 1.68, 7.6)]
        tube(B, st, 0.11, RUBBER, mi, k=6)                                                         # rubbing strake
        inset(B, (s * 0.95, 1.46, -4.4), (0, 1, 0), (0, 0, 1), 0.9, 1.2, mi)
        for z in (6.0, -6.0):
            p = (s * (1.75 if z > 0 else 2.0), 1.62 if z > 0 else 1.46, z)
            seg(B, add3(p, (0, 0, -0.18)), add3(p, (0, 0, 0.18)), 0.08, 0.06, STEEL, mi)            # cleats
            seg(B, add3(p, (0, -0.06, -0.05)), add3(p, (0, -0.06, 0.05)), 0.12, 0.1, STEEL, mi)
        plate(B, (s * 1.7, -0.08, -6.85), (0, 1, 0), (0, 0, 1), 0.5, 0.9, GUN, mi, t=0.05)          # trim tabs
        cylz(B, (s * 1.2, 0.9, -7.78), 0.15, 0.15, 0.08, 8, GRILLE, mi)                              # outboard exhaust ports
        cylz(B, (s * 1.2, 0.9, -7.8), 0.2, 0.2, 0.05, 8, STEEL, mi, cap=False)
        for k in range(5):   # non-slip strips
            plate(B, (s * 2.0, 1.47, -5.45 + k * 0.5), (0, 1, 0), (0, 0, 1), 0.3, 0.18, BLACK_LT, mi, t=0.02)
    inset(B, (0, 1.56, 2.3), (0, 1, 0), (0, 0, 1), 1.2, 0.9, mi)                                      # fore-deck hatch
    cylx(B, (-0.7, 3.98, -2.1), 0.25, 0.25, 1.4, 10, WHITE, mi)                                       # life-raft canister
    for x in (-0.45, 0.45): box(B, (x, 3.98, -2.1), (0.08, 0.56, 0.56), RED, mi)
    cab = [(1.36, 3.62, 0.42), (1.36, 2.6, 0.42), (1.2, 2.15, 0.35)]
    tube(B, cab, 0.04, RUBBER, mi, k=4); clamps(B, cab, 0.04, mi, every=1)
    box(B, (0.75, 1.92, 4.9), (0.5, 0.4, 0.62), GUN_DK, mi)                                           # ammo box + feed
    box(B, (0.75, 2.14, 4.9), (0.3, 0.06, 0.08), STEEL, mi)
    tube(B, [(0.6, 2.05, 5.1), (0.3, 2.45, 5.4), (0.1, 2.55, 5.6)], 0.07, STEEL, mi, k=5)
    for z in (6.0, 6.5, 7.0):
        cylz(B, (0, 2.6, z), 0.33, 0.33, 0.12, 8, GUN_DK, mi, cap=False)
    B.finish("lib_craft_boat_x_cpc2", ao=0.3, top=0.3)


@model
def lib_craft_boat_brk_cpc2():
    B = Builder(); mi = vc(B, "boatb2")
    for s in (-1, 1):
        seg(B, (s * 1.55, 3.78, -2.9), (s * 1.75, 6.6, -3.6), 0.05, 0.05, WHITE, mi)
        cylz(B, (s * 1.55, 3.86, -3.05), 0.1, 0.1, 0.3, 6, GUN_DK, mi)
    seg(B, (0, 3.78, -2.6), (0, 4.6, -2.6), 0.07, 0.07, STEEL, mi)                                   # nav-light mast
    B.finish("lib_craft_boat_brk_cpc2", ao=0.3, top=0.3)


@model
def lib_craft_boat_xg_cpc2():
    B = Builder(); mi = vc(B, "boatxg2")
    box(B, (0, 4.65, -2.6), (0.14, 0.12, 0.14), STROBE, mi)
    for s in (-1, 1): box(B, (s * 1.75, 6.62, -3.6), (0.08, 0.08, 0.08), NAV_R, mi)
    B.finish("lib_craft_boat_xg_cpc2", ao=0.0, top=0.0)


# ---- the pursuit sub -----------------------------------------------------------------------------------------------------
SUB_R = ((-9.0, 0.4), (-7.5, 1.4), (-4.0, 2.2), (2.0, 2.4), (6.0, 2.1), (8.4, 1.3), (9.4, 0.3))


def sub_r(z):
    for (z0, r0), (z1, r1) in zip(SUB_R[:-1], SUB_R[1:]):
        if z0 <= z <= z1: return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return 0.3


def sub_pt(a, z, out=0.0):
    r = sub_r(z) + out
    return (r * math.cos(a), 0.9 * r * math.sin(a), z), nrm3((math.cos(a), math.sin(a) / 0.9, 0.0))


@model
def lib_craft_sub_x_cpc2():
    B = Builder(); mi = vc(B, "subx2")
    for s in (-1, 1):
        A = (lambda a: a) if s > 0 else (lambda a: math.pi - a)
        for k in range(14):   # limber holes (free-flood slots) along the lower flank
            p, n = sub_pt(A(-0.35), -5.0 + k * 0.68)
            plate(B, p, n, (0, 0, 1), 0.42, 0.12, SOOT, mi, t=0.02)
        p, n = sub_pt(A(-0.75), -3.5, 0.18)                                                         # flank sonar array
        cylz(B, p, 0.22, 0.22, 7.0, 8, BLACK_LT, mi)
        cylz(B, add3(p, (0, 0, -0.5)), 0.05, 0.22, 0.5, 8, GUN_DK, mi)
        cylz(B, add3(p, (0, 0, 7.0)), 0.22, 0.05, 0.5, 8, GUN_DK, mi)
        for z in (-2.5, 3.0):
            p, n = sub_pt(A(0.45), z)
            inset(B, p, n, (0, 0, 1), 1.4, 0.8, mi)
        for z in (-6.5, -2.0, 2.5):   # sacrificial anodes
            p, n = sub_pt(A(-1.05), z)
            plate(B, p, n, (0, 0, 1), 0.5, 0.22, CHROME, mi, t=0.07)
        for k in range(5):   # the bow sonar window
            p, n = sub_pt(A(-0.5 + k * 0.25), 7.6)
            plate(B, p, n, (0, 0, 1), 0.8, 0.32, GRILLE, mi, t=0.02)
        p, n = sub_pt(A(0.9), -5.8)
        seg(B, add3(p, n, 0.05), add3(add3(p, n, 0.05), (0, 0, 1), 1.0), 0.08, 0.08, CHROME, mi)    # grab rail
    pts = []
    for z in (-1.7, -3.0, -4.5, -6.0, -7.2):
        r = sub_r(z)
        pts.append((0.45, 0.9 * math.sqrt(max(0.0, r * r - 0.45 * 0.45)) + 0.06, z))
    tube(B, pts, 0.07, RUBBER, mi, k=5); clamps(B, pts, 0.07, mi, every=1)                            # the spine conduit
    for x in (-0.4, 0.4):   # hatch grab handles
        seg(B, (x, 2.32, 3.0), (x, 2.32, 4.0), 0.05, 0.05, CHROME, mi)
    seg(B, (0, 2.0, 7.4), (0, 1.55, 8.2), 0.1, 0.1, STEEL, mi)                                        # towing eye
    B.finish("lib_craft_sub_x_cpc2", ao=0.3, top=0.3)


@model
def lib_craft_sub_brk_cpc2():
    B = Builder(); mi = vc(B, "subb2")
    seg(B, (-0.35, 4.31, 1.6), (-0.35, 5.6, 1.6), 0.09, 0.09, STEEL, mi)                             # radar mast
    box(B, (-0.35, 5.6, 1.6), (0.9, 0.08, 0.16), GUN_DK, mi)
    seg(B, (0.35, 4.31, -1.0), (0.35, 5.2, -1.0), 0.14, 0.14, GUN_DK, mi)                            # snorkel
    box(B, (0.35, 5.3, -1.05), (0.26, 0.26, 0.4), BLACK_LT, mi)
    B.finish("lib_craft_sub_brk_cpc2", ao=0.3, top=0.3)


@model
def lib_craft_sub_xg_cpc2():
    B = Builder(); mi = vc(B, "subxg2")
    box(B, (-0.35, 5.68, 1.6), (0.08, 0.08, 0.08), NAV_R, mi)
    box(B, (0.35, 5.45, -0.84), (0.1, 0.06, 0.04), CYAN, mi)
    B.finish("lib_craft_sub_xg_cpc2", ao=0.0, top=0.0)


# ---- the hunter drone ----------------------------------------------------------------------------------------------------
@model
def lib_craft_drone_x_cpc2():
    B = Builder(); mi = vc(B, "dronex2")
    for s in (-1, 1):
        tube(B, [(s * 1.08, 0.69, -3.4), (s * 1.7, 1.1, -1.5), (s * 1.7, 1.1, 1.5), (s * 1.17, 0.77, 3.2), (s * 0.59, 0.44, 4.1)], 0.04, TRIM, mi, k=4)
        tube(B, [(s * 1.08, -0.69, -3.4), (s * 1.7, -1.1, -1.5), (s * 1.7, -1.1, 1.5), (s * 1.17, -0.77, 3.2), (s * 0.59, -0.44, 4.1)], 0.04, GUN, mi, k=4)
        inset(B, (s * 2.03, 0.0, -1.6), (s, 0, 0), (0, 0, 1), 0.8, 0.45, mi)
        box(B, (s * 0.85, -0.35, 3.75), (0.3, 0.3, 0.8), GUN_DK, mi)                                 # micro-gun housing + barrel
        cylz(B, (s * 0.85, -0.35, 4.1), 0.08, 0.08, 1.1, 6, STEEL, mi)
        muzzle(B, (s * 0.85, -0.35, 5.15), 0.08, mi)
    for a in range(DR_ARMS):
        ang = a * math.pi / 2 + math.pi / 4
        ca, sa = math.cos(ang), math.sin(ang)
        cx, cz = ca * DR_R, sa * DR_R
        perp = (-sa, 0, ca)
        cab = [add3((ca * 2.2, 0.49, sa * 2.2), perp, 0.18), add3((ca * 3.6, 0.49, sa * 3.6), perp, 0.18), add3((ca * 4.9, 0.49, sa * 4.9), perp, 0.18)]
        tube(B, cab, 0.045, RUBBER, mi, k=4); clamps(B, cab, 0.045, mi, every=1)
        inset(B, (ca * 3.4, 0.425, sa * 3.4), (0, 1, 0), (ca, 0, sa), 1.1, 0.34, mi, bolts=False)
        hub = (cx, 0.66, cz)
        cyly(B, add3(hub, (0, -0.03, 0)), 0.3, 0.3, 0.07, 8, GUN_DK, mi)                             # duct guard hub
        for k in range(6):   # duct guard spokes
            b = k * math.pi / 3 + 0.2
            seg(B, add3(hub, (math.cos(b) * 0.3, 0, math.sin(b) * 0.3)), add3(hub, (math.cos(b) * 2.1, 0, math.sin(b) * 2.1)), 0.05, 0.05, STEEL, mi, side=(0, 1, 0))
        plate(B, (cx, -2.52, cz), (0, -1, 0), (1, 0, 0), 0.6, 0.6, RUBBER, mi, t=0.08)              # landing pad
        seg(B, (cx, -1.0, cz), (cx * 0.8, -2.3, cz * 0.8), 0.06, 0.06, CHROME, mi)                  # brace / damper
        seg(B, (cx * 0.96, -1.2, cz * 0.96), (cx * 0.86, -1.85, cz * 0.86), 0.12, 0.12, GUN_DK, mi)
    cyly(B, (0, -1.72, -2.4), 0.4, 0.45, 0.32, 10, BLACK_LT, mi)                                    # belly sensor blister
    cyly(B, (0, -1.76, -2.4), 0.2, 0.2, 0.04, 8, GLASS_HI, mi)
    B.finish("lib_craft_drone_x_cpc2", ao=0.3, top=0.3)


@model
def lib_craft_drone_brk_cpc2():
    B = Builder(); mi = vc(B, "droneb2")
    seg(B, (0.8, 1.6, -1.6), (0.95, 3.4, -2.4), 0.05, 0.05, STEEL, mi)
    seg(B, (-0.8, 1.6, -1.6), (-0.95, 3.0, -2.2), 0.05, 0.05, STEEL, mi)
    cyly(B, (0, 1.6, -1.2), 0.3, 0.18, 0.14, 10, WHITE, mi)
    B.finish("lib_craft_drone_brk_cpc2", ao=0.3, top=0.3)


@model
def lib_craft_drone_xg_cpc2():
    B = Builder(); mi = vc(B, "dronexg2")
    box(B, (0.95, 3.42, -2.4), (0.08, 0.08, 0.08), NAV_R, mi)
    box(B, (-0.95, 3.02, -2.2), (0.08, 0.08, 0.08), NAV_G, mi)
    cyly(B, (0, -1.79, -2.4), 0.1, 0.1, 0.03, 8, NAV_R, mi)
    B.finish("lib_craft_drone_xg_cpc2", ao=0.0, top=0.0)


@model
def lib_craft_drone_lod2_cpc2():
    """the far swarm drone, richer: the lofted pod, top plate, stripe, arms, open ducts with rims, skids, sensor"""
    B = Builder(); mi = vc(B, "dronel2")
    loft(B, [(-3.4, prof(2.6, 1.8, -0.9, 0.5)), (-1.5, prof(4.0, 2.8, -1.4, 0.45)), (1.5, prof(4.0, 2.8, -1.4, 0.45)),
             (3.2, prof(2.8, 2.0, -1.0, 0.5)), (4.1, prof(1.4, 1.1, -0.55, 0.5))], BLACK, mi)
    box(B, (0, 1.45, 0.0), (2.6, 0.2, 4.2), GUN, mi)
    box(B, (0, 1.58, 0.0), (0.6, 0.08, 4.0), RED, mi)
    for s in (-1, 1): box(B, (s * 2.02, 0.0, 0.0), (0.06, 0.4, 3.2), RED, mi)
    for a in range(DR_ARMS):
        ang = a * math.pi / 2 + math.pi / 4
        cx, cz = math.cos(ang) * DR_R, math.sin(ang) * DR_R
        box(B, (math.cos(ang) * DR_R * 0.55, 0.2, math.sin(ang) * DR_R * 0.55), (DR_R * 0.75, 0.45, 0.7), GUN_DK, mi, yaw=-ang)
        cyly(B, (cx, -0.5, cz), 2.25, 2.25, 1.0, 10, GUN, mi, cap=False)
        cyly(B, (cx, -0.5, cz), 1.95, 1.95, 1.0, 10, BLACK, mi, cap=False)
        cyly(B, (cx, 0.5, cz), 2.3, 1.9, 0.12, 10, RED if a % 2 == 0 else STEEL, mi, cap=False)
        box(B, (cx, -1.6, cz), (0.14, 1.8, 0.14), STEEL, mi)
    box(B, (0, -2.5, 0.0), (DR_R * 2.0, 0.12, 0.18), STEEL, mi)
    box(B, (0, -2.5, 0.0), (0.18, 0.12, DR_R * 2.0), STEEL, mi)
    cylz(B, (0, 0.1, 4.0), 0.55, 0.45, 0.55, 8, BLACK_LT, mi)
    B.finish("lib_craft_drone_lod2_cpc2", ao=0.25, top=0.3, bounce=0.1)


@model
def lib_craft_drone_lod2_glow_cpc2():
    B = Builder(); mi = vc(B, "dronel2g")
    for a in range(DR_ARMS):
        ang = a * math.pi / 2 + math.pi / 4
        cyly(B, (math.cos(ang) * DR_R, 0.0, math.sin(ang) * DR_R), 1.8, 1.8, 0.04, 10, CYAN_DK, mi)
    cylz(B, (0, 0.1, 4.56), 0.3, 0.3, 0.05, 8, NAV_R, mi)
    B.finish("lib_craft_drone_lod2_glow_cpc2", ao=0.0, top=0.0)


for _k in ("bike", "gunship", "boat", "sub", "drone"):
    MODELS["lib_craft_%s_dmg_cpc2" % _k] = (lambda k: (lambda: dmg_part(k)))(_k)
    MODELS["lib_craft_%s_emb_cpc2" % _k] = (lambda k: (lambda: emb_part(k)))(_k)


# ---- run -----------------------------------------------------------------------------------------------------------------
LIMIT = 60000


def export_parts(name):
    p, tris = export(name)
    size = os.path.getsize(p)
    if size <= LIMIT:
        return [(name, p, tris)]
    os.remove(p)
    src = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    n = len(src.data.polygons)
    k = int(math.ceil(size / (LIMIT * 0.88)))
    out = []
    for i in range(k):
        a, b = n * i // k, n * (i + 1) // k
        bm = bmesh.new(); bm.from_mesh(src.data); bm.faces.ensure_lookup_table()
        bmesh.ops.delete(bm, geom=[f for j, f in enumerate(bm.faces) if j < a or j >= b], context="FACES_ONLY")
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
        nm = name if i == 0 else name.replace("_cpc2", "_%s_cpc2" % "bcdefg"[i - 1])
        me = bpy.data.meshes.new(nm); bm.to_mesh(me); bm.free()
        for m in src.data.materials: me.materials.append(m)
        ob = bpy.data.objects.new(nm, me); bpy.context.scene.collection.objects.link(ob)
        for o in bpy.context.scene.objects: o.select_set(o == ob)
        path = os.path.join(OUT, nm + ".glb")
        kw = dict(filepath=path, export_format="GLB", export_yup=True, export_apply=True, export_animations=False, export_skins=False,
                  export_extras=False, export_cameras=False, export_lights=False, export_materials="EXPORT", export_texcoords=False, use_selection=True)
        try:
            bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", **kw)
        except TypeError:
            bpy.ops.export_scene.gltf(export_colors=True, **kw)
        print("EXPORTED", nm, os.path.getsize(path), "bytes", b - a, "faces (part)")
        out.append((nm, path, b - a))
    return out


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpcraft2.py", "seed": SEED,
            "units": "code units of the cinematic, +Z forward (same origins as the cpintro12 craft)", "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    fn()
    for nm, p, tris in export_parts(name):
        manifest["assets"][nm] = {"faces": tris, "bytes": os.path.getsize(p)}
with open(os.path.join(OUT, "library_cpcraft2_manifest.json"), "w") as f:
    json.dump(manifest, f, indent=1)
print("DONE")
