# COLOSSEUM+ asset library (CPLUS-CUTMODELS-1, 2026-12-29, "-- cpcmod1"): THE CUTSCENE KIT, PASS 9 - ORIGINAL models for the
# post-credits montage's worst-scoring props (scored in their real shots): the last code-built hero props and one kit prop.
# USER 2026-12-29: "also lets make sure the models in the cutscene are revamped as well".
#   lib_netlauncher   (+glow, +lod)  the hunters' net launcher: outriggers with rams, turntable, yoke, vented barrel, net drum, sensor
#   lib_carrier       (+trim, +glow, +lod)  the hunters' carrier over the beats: plated hull, ribs, trench, nacelles, bay collar, cannon
#   lib_telescope     the observatory's pier telescope (same pier, pivot and aim as lib_telescope_cpw4)
#   lib_vaultdoor     the REGI vaults' portal (neutral grey, tinted per vault; the lit glyph dots stay where the code draws them)
#   lib_vaultplinth   the REGI vaults' plinth (r 28, top y 8)
#   lib_summitgate / lib_summitbanner_a, _b / lib_stonelantern (+glow) / lib_summitstage   Ho-Oh's summit
# Suffix _cpw9 = the montage kit's own naming rule (parts _b.., _glow, _lod: CpcWorld.libParts). Same axes, origins and sizes as
# the pieces they stand in for. Vertex-coloured, seeded, original geometry, no disc data; montage units, +Y up.
#   blender.exe -b --factory-startup --python make_library_models_cpcmod1.py -- <outdir> [name,name,...]
import os, sys, json
_here = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(_here, "make_library_models_cpworld3.py"), encoding="utf-8").read().split("# ==== houses / lights")[0])
_tail = open(os.path.join(_here, "make_library_models_cpworld4.py"), encoding="utf-8").read()
exec("LIMIT = 48000\n" + _tail.split("LIMIT = 60000")[1].split("manifest = ")[0])   # export_parts (files under 64 KB)
import random
MODELS.clear()
SEED = 2912
TAU = math.tau

GUN, GUN_LT, GUN_DK = hx("#474B55"), hx("#5C616D"), hx("#33363E")
DARK, ARM, ARM_SH = hx("#1D1F25"), hx("#D9DBE0"), hx("#B4B7BF")
GOLD, GOLD_DK, VIO, VIO_LT = hx("#C89B45"), hx("#8E6A2C"), hx("#6A3A98"), hx("#8A5AB8")
STEEL, BRASS, BRASS_DK = hx("#9AA0A9"), hx("#B08A44"), hx("#7A5E30")
HAZ, RUBBER = hx("#D0A030"), hx("#17181B")
N1, N2, N3, N4 = hx("#A8A6A2"), hx("#918F8B"), hx("#BCBAB5"), hx("#64625F")
LQ, LQ_DK, LQ_LT = hx("#B03020"), hx("#7C2016"), hx("#C64632")
ST1, ST2, ST3, ST4 = hx("#8C7E6C"), hx("#776A5A"), hx("#A09280"), hx("#4C4238")
ROPE, ROPE_DK = hx("#D8C89A"), hx("#A8966A")


def var(rnd, c, a=0.07):
    k = 1.0 + rnd.uniform(-a, a)
    return (min(1, c[0] * k), min(1, c[1] * k), min(1, c[2] * k), c[3] if len(c) > 3 else 1.0)


class B9(B3):
    """keeps the normals of the faces that know which way they face; smooth faces share one shade per vertex"""
    def finish(self, name, ao=0.45, top=0.25, sun=(0.35, -0.45, 0.82), bounce=0.0):
        known = getattr(self, "known", set())
        bmesh.ops.recalc_face_normals(self.bm, faces=[f for f in self.bm.faces if f not in known])
        o = Builder.finish(self, name, ao=ao, top=top, sun=sun, bounce=bounce)
        me = o.data; ca = me.color_attributes[0]; acc = {}
        lp = [(l, me.loops[l].vertex_index) for p in me.polygons if p.use_smooth for l in p.loop_indices]
        for l, v in lp:
            c = ca.data[l].color; a = acc.setdefault(v, [0, 0, 0, 0]); a[3] += 1
            for j in range(3): a[j] += c[j]
        for l, v in lp: a = acc[v]; ca.data[l].color = (a[0] / a[3], a[1] / a[3], a[2] / a[3], 1)
        return o


class Pair9:
    def __init__(self, name, low, which):
        self.S = {k: B9() for k in ("B", "T", "E")}
        self.B, self.T, self.E = self.S["B"], self.S["T"], self.S["E"]
        for b in self.S.values(): b.mat(material(name + "_vc"))
        self.low, self.which = low, which


def model9(stem, parts=("B",), lod=False, ao=0.4, top=0.28):
    suf = {"B": "", "T": "_trim", "E": "_glow"}
    def deco(fn):
        for low in ((False, True) if lod else (False,)):
            for w in parts:
                nm = stem + ("_lod" if low else "") + suf[w] + "_cpw9"
                def run(nm=nm, low=low, w=w):
                    P = Pair9(nm, low, w); fn(P)
                    for k, b in P.S.items():
                        if k != w: b.bm.free()
                    P.S[w].finish(nm, ao=0.0 if w == "E" else ao, top=0.0 if w == "E" else top, bounce=0.42 if w == "E" else 0.0)
                MODELS[nm] = run
        return fn
    return deco


def basis(d):
    d = Vector(d).normalized()
    t = Vector((0, 1, 0)) if abs(d.y) < 0.95 else Vector((1, 0, 0))
    u = d.cross(t).normalized()
    return d, u, d.cross(u)


def turn(B, o, d, prof, seg, col, colf=None, cap0=False, cap1=False, a0=0.0, arc=1.0, rf=None):
    """a turned part: prof = [(r, t)] along d from o; round the axis it is smooth, every profile step keeps a crisp edge"""
    o = Vector(o); d, u, w = basis(d)
    known = B.__dict__.setdefault("known", set())
    n = seg if arc >= 1.0 else seg + 1
    def ringv(r, t):
        out = []
        for k in range(n):
            a = a0 + k / seg * TAU * arc; q = r * (rf(k) if rf else 1.0)
            out.append(B.bm.verts.new(M(*(o + d * t + (u * math.cos(a) + w * math.sin(a)) * q))))
        return out
    for i in range(len(prof) - 1):
        (r0, t0), (r1, t1) = prof[i], prof[i + 1]
        if abs(r0 - r1) < 1e-6 and abs(t0 - t1) < 1e-6: continue
        R0, R1 = ringv(max(r0, 1e-4), t0), ringv(max(r1, 1e-4), t1)
        for k in range(seg):
            k1 = (k + 1) % n
            f = B.bm.faces.new((R0[k], R0[k1], R1[k1], R1[k]))
            am = a0 + (k + 0.5) / seg * TAU * arc
            out = (u * math.cos(am) + w * math.sin(am)) * (t1 - t0) - d * (r1 - r0)   # the profile runs with the outside on its right
            f.normal_update()
            if f.normal.dot(M(*out)) < 0: f.normal_flip()
            B.tag([f], colf(i, k) if colf else col, 0); f.smooth = True; known.add(f)
    for on, (r, t) in ((cap0, prof[0]), (cap1, prof[-1])):
        if on:
            f = B.bm.faces.new(ringv(r, t)); f.normal_update()
            if f.normal.dot(M(*(d if t == prof[-1][1] and on is cap1 and (r, t) == prof[-1] else -d))) < 0: f.normal_flip()
            B.tag([f], colf(-1, 0) if colf else col, 0); f.smooth = False; known.add(f)


def at(o, d, u, w, a, r, t): return Vector(o) + d * t + (u * math.cos(a) + w * math.sin(a)) * r


def bolts(B, o, d, r, t, n, s, h, col, a0=0.0):
    d, u, w = basis(d)
    for k in range(n):
        p = at(o, d, u, w, a0 + k / n * TAU, r, t)
        turn(B, p, d, [(s, 0), (s * 0.75, h)], 5, col, cap1=True)


def bbox(B, x0, y0, z0, x1, y1, z1, col, bv=0.15):
    """a chamfered box: top and bottom bands step in by bv (reads as a machined edge)"""
    def rect(y, i): return [(x0 + i, y, z0 + i), (x1 - i, y, z0 + i), (x1 - i, y, z1 - i), (x0 + i, y, z1 - i)]
    def rc(y, i):
        c = min(bv, (x1 - x0) / 3, (z1 - z0) / 3)
        return [(x0 + i + c, y, z0 + i), (x1 - i - c, y, z0 + i), (x1 - i, y, z0 + i + c), (x1 - i, y, z1 - i - c), (x1 - i - c, y, z1 - i), (x0 + i + c, y, z1 - i), (x0 + i, y, z1 - i - c), (x0 + i, y, z0 + i + c)]
    lt = tuple(min(1, c * 1.18) for c in col[:3]) + (1.0,)
    loft(B, [rc(y0, bv), rc(y0 + bv, 0), rc(y1 - bv, 0), rc(y1, bv)], lambda i, j, c: lt if i == 2 else col, 0)


def zbox(B, x0, y0, z0, x1, y1, z1, col, bv=0.15):
    """a dressed block seen from +z: its front face steps in by bv; no back (18 triangles)"""
    r = lambda z, i: [(x0 + i, y0 + i, z), (x1 - i, y0 + i, z), (x1 - i, y1 - i, z), (x0 + i, y1 - i, z)]
    bv = min(bv, (x1 - x0) / 3, (y1 - y0) / 3)
    lt = tuple(min(1, c * 1.14) for c in col[:3]) + (1.0,)
    loft(B, [r(z0, 0), r(z1 - bv, 0), r(z1, bv)], lambda i, j, c: lt if (i == 1 and j == 2) else col, 0, caps=(False, True))


def cable(B, pts, r, col, seg=5, n=4):
    """a slack cable: a smooth curve through the points"""
    P = [Vector(p) for p in pts]; out = []
    for i in range(len(P) - 1):
        a, b = P[max(i - 1, 0)], P[min(i + 2, len(P) - 1)]
        for k in range(n):
            t = k / n; p0, p1 = P[i], P[i + 1]
            m0, m1 = (p1 - a) * 0.5, (b - p0) * 0.5
            out.append(p0 * (2 * t ** 3 - 3 * t * t + 1) + m0 * (t ** 3 - 2 * t * t + t) + p1 * (3 * t * t - 2 * t ** 3) + m1 * (t ** 3 - t * t))
    out.append(P[-1])
    pipe(B, [tuple(p) for p in out], [r] * len(out), seg, col, 0)


# ==== the hunters' net launcher (front -z; muzzle lens at (0, 7.6, -6.2), violet base ring y 0.8..1.1, feet at r 7.4) ================
@model9("lib_netlauncher", ("B", "E"), lod=True)
def netlauncher(P):
    B, E, low = P.B, P.E, P.low
    rnd = random.Random(SEED + 1)
    sg = 12 if low else 24
    turn_ = globals()["turn"]
    def turn(b, o, d, prof, seg, *a, **k): return turn_(b, o, d, prof, 18 if seg >= 24 else seg if seg <= 12 else 12, *a, **k)
    Y = (0, 1, 0)
    turn(B, (0, 0, 0), Y, [(5.2, -0.3), (5.2, 0.0), (4.95, 0.25), (4.3, 0.25), (4.3, 0.75)], sg, GUN_DK, colf=lambda i, k: (GUN_DK, GUN, GUN_LT, DARK)[max(0, i) % 4])
    turn(B, (0, 0, 0), Y, [(4.3, 1.15), (4.3, 1.5), (4.0, 1.8), (3.1, 1.8), (3.1, 2.15), (2.7, 2.3)], sg, GUN, colf=lambda i, k: (GUN_LT, GOLD, GUN, DARK, STEEL)[max(0, i) % 5], cap1=True)
    turn(E, (0, 0, 0), Y, [(4.12, 0.82), (4.12, 1.08)], sg, hx("#5A2A8C"))
    if not low:
        bolts(B, (0, 0, 0), Y, 4.62, 0.25, 12, 0.16, 0.14, STEEL)
        bolts(B, (0, 0, 0), Y, 3.55, 1.8, 10, 0.13, 0.12, STEEL)
    for i in range(4):   # outriggers: box beam, ram, hinge, hazard tip, foot
        a = i * math.pi / 2 + math.pi / 4; c, s = math.cos(a), math.sin(a)
        def pt(r, y, q): return (c * r - s * q, y, s * r + c * q)
        def beam(r0, y0, h0, w0, r1, y1, h1, w1, col):
            hexa(B, [pt(r0, y0, -w0), pt(r1, y1, -w1), pt(r1, y1, w1), pt(r0, y0, w0), pt(r0, y0 + h0, -w0), pt(r1, y1 + h1, -w1), pt(r1, y1 + h1, w1), pt(r0, y0 + h0, w0)], col, 0)
        beam(4.2, 0.15, 1.0, 0.62, 6.3, 0.05, 0.62, 0.45, ARM)
        beam(6.3, 0.05, 0.62, 0.45, 6.75, 0.03, 0.58, 0.43, HAZ); beam(6.75, 0.03, 0.58, 0.43, 7.15, 0.02, 0.54, 0.41, DARK)
        f = pt(7.4, 0, 0)
        turn(B, (f[0], -0.4, f[2]), Y, [(1.25, 0), (1.25, 0.16), (0.95, 0.38), (0.45, 0.42), (0.32, 0.9)], 8 if low else 14, RUBBER, colf=lambda i, k: (RUBBER, GUN, GUN_LT, STEEL)[max(0, i) % 4], cap1=True)
        if not low:
            beam(4.35, 1.15, 0.1, 0.42, 6.1, 0.67, 0.1, 0.3, ARM_SH)   # the top wear plate
            pipe(B, [pt(3.9, 1.65, 0), pt(5.0, 1.3, 0)], [0.24, 0.24], 8, GUN_LT, 0); pipe(B, [pt(5.0, 1.3, 0), pt(6.0, 0.85, 0)], [0.13, 0.13], 6, STEEL, 0)
            for q in (-1, 1): pipe(B, [pt(4.7, 0.62, q * 0.6), pt(4.7, 0.62, q * 0.78)], [0.24, 0.2], 8, GOLD_DK, 0)
    # yoke: two cheeks (a cut plate profile), trunnion caps, a cross plate
    prof = [(-1.9, 2.2), (1.9, 2.2), (2.05, 3.0), (1.35, 4.9), (0.75, 5.45), (-0.95, 5.45), (-1.5, 4.8), (-2.05, 3.0)]
    for s in (-1, 1):
        x0, x1 = s * 2.0, s * 2.65
        secs = [[(x0, y, z) for z, y in prof], [(x1 - s * 0.14, y, z) for z, y in prof], [(x1, 3.75 + (y - 3.75) * 0.9, z * 0.9) for z, y in prof]]
        loft(B, secs, lambda i, j, c: ARM_SH if i == 1 else ARM, 0)
        turn(B, (x1, 4.45, -0.35), (s, 0, 0), [(0.95, -0.05), (0.95, 0.18), (0.75, 0.32), (0.4, 0.32), (0.4, 0.5)], 10 if low else 18, GOLD, colf=lambda i, k: (GOLD, GOLD, GUN, STEEL)[max(0, i) % 4], cap1=True)
        if not low:
            bolts(B, (x1, 4.45, -0.35), (s, 0, 0), 0.58, 0.32, 6, 0.09, 0.08, DARK)
            for z in (-1.25, 1.25): turn(B, (x1 - s * 0.02, 2.95, z), (s, 0, 0), [(0.2, 0), (0.15, 0.12)], 6, STEEL, cap1=True)
            hexa(B, [(x1 + s * 0.01, 3.3, -1.1), (x1 + s * 0.01, 3.3, 1.1), (x1 + s * 0.05, 3.3, 1.1), (x1 + s * 0.05, 3.3, -1.1), (x1 + s * 0.01, 3.52, -1.0), (x1 + s * 0.01, 3.52, 1.0), (x1 + s * 0.05, 3.52, 1.0), (x1 + s * 0.05, 3.52, -1.0)], VIO, 0)
    bbox(B, -2.0, 2.2, -1.7, 2.0, 2.75, 1.7, GUN, 0.12)
    # barrel along (0, 3.5, -6): breech block, shroud with fins, vents, muzzle bell, dark bore
    o, d = Vector((0, 4.0, 0)), Vector((0, 3.5, -6.0)); L = d.length; d, u, w = basis(d)
    pr = [(0.7, -1.75), (1.25, -1.6), (1.5, -1.25), (1.5, 0.55), (1.3, 0.8), (1.3, 1.0)]
    turn(B, o, d, pr, 10 if low else 24, GUN, colf=lambda i, k: (DARK, GUN_LT, ARM if (k // 3) % 4 else VIO, GUN_LT, DARK)[max(0, i) % 5], cap0=True)
    nr = 3 if low else 5
    for k in range(nr):
        t0 = 1.0 + k * (3.6 / nr); st = 3.6 / nr
        turn(B, o, d, [(1.18, t0), (1.18, t0 + st * 0.45), (1.42, t0 + st * 0.5), (1.42, t0 + st * 0.92), (1.18, t0 + st)], 10 if low else 24, GUN, colf=lambda i, k: (DARK, GUN_LT, GUN, GUN_DK)[max(0, i) % 4])
    turn(B, o, d, [(1.18, 4.6), (1.5, 4.75), (1.5, 5.15), (1.3, 5.25), (1.3, 5.6), (1.75, 6.05), (1.95, 6.75), (1.95, L + 0.05), (1.62, L + 0.05), (1.4, 6.1), (0.6, 5.9)], 12 if low else 24, ARM,
         colf=lambda i, k: (GOLD_DK, GOLD, GOLD_DK, DARK, ARM_SH, ARM if (k // 2) % 7 else DARK, GOLD, GUN_LT, RUBBER, RUBBER)[max(0, i) % 10], cap1=True)
    turn(E, o, d, [(0.9, 6.05), (0.55, 6.4), (0.0, 6.5)], 8 if low else 16, CYAN)
    if not low:
        for k in range(8):   # the bell's stiffening ribs + the shroud's long rails
            a = k / 8 * TAU + 0.2
            pipe(B, [tuple(at(o, d, u, w, a, 1.42, 5.65)), tuple(at(o, d, u, w, a, 1.86, 6.1)), tuple(at(o, d, u, w, a, 2.05, 6.8))], [0.1, 0.12, 0.08], 4, GUN, 0)
        for a in (0.9, 2.24, 4.04, 5.38):
            pipe(B, [tuple(at(o, d, u, w, a, 1.5, 0.9)), tuple(at(o, d, u, w, a, 1.5, 4.7))], [0.13, 0.13], 5, STEEL, 0)
        turn(E, o, d, [(1.72, L + 0.08), (1.84, L + 0.08)], 28, CYAN)
    pipe(B, [(0, 2.9, -1.3), (0, 4.0, -2.55)], [0.42, 0.42], 6 if low else 12, GUN_LT, 0); pipe(B, [(0, 4.0, -2.55), (0, 4.75, -3.4)], [0.24, 0.24], 5 if low else 10, STEEL, 0)
    # the net drum on the right (axis x), wound with cord, its guard and the feed chute
    dx = 2.75
    turn(B, (dx, 4.0, 1.9), (1, 0, 0), [(0.5, -0.1), (1.6, 0.0), (1.6, 0.22), (1.15, 0.24), (1.15, 1.66), (1.6, 1.68), (1.6, 1.9), (1.3, 2.0), (0.45, 2.0), (0.45, 2.2)], 10 if low else 24, VIO,
         colf=lambda i, k: (GUN, GUN_LT, GUN, ROPE if k % 2 else ROPE_DK, GUN, GUN_LT, VIO, VIO if (k // 3) % 2 else DARK, GOLD)[max(0, i) % 9], cap1=True)
    hexa(B, [(2.6, 2.4, 1.3), (4.7, 2.4, 1.3), (4.7, 2.4, 2.5), (2.6, 2.4, 2.5), (3.4, 3.2, 1.6), (3.9, 3.2, 1.6), (3.9, 3.2, 2.2), (3.4, 3.2, 2.2)], GUN, 0)
    if not low:
        for k in range(4): turn(B, (dx + 0.34 + k * 0.36, 4.0, 1.9), (1, 0, 0), [(1.2, 0), (1.27, 0.1), (1.2, 0.2)], 24, ROPE)
        cable(B, [(3.4, 5.15, 1.7), (2.6, 5.9, 1.1), (1.2, 5.3, 0.9)], 0.16, ROPE_DK, 5, 5)
        bolts(B, (dx, 4.0, 1.9), (1, 0, 0), 0.9, 2.0, 6, 0.12, 0.1, STEEL)
    # the power box on the left with its status bars, vents and cables
    bbox(B, -4.5, 2.5, 0.2, -2.7, 5.0, 2.9, GUN, 0.18)
    bbox(B, -4.62, 2.9, 0.55, -4.45, 4.6, 2.55, ARM, 0.05)
    for k in range(3): mbox(E, -4.68, 3.3 + k * 0.4, 0.85, -4.6, 3.42 + k * 0.4, 1.35 + 0.2 * (2 - k), hx("#1C6678") if k else hx("#1E7A48"), 0)
    if not low:
        for k in range(5): mbox(B, -4.4, 5.0, 0.5 + k * 0.46, -2.8, 5.12, 0.72 + k * 0.46, DARK, 0)
        cable(B, [(-3.6, 2.6, 0.3), (-3.3, 1.9, -1.4), (-2.6, 1.95, -2.0), (-1.2, 2.5, -1.5)], 0.17, RUBBER)
        cable(B, [(-3.2, 4.9, 2.4), (-2.4, 5.8, 2.6), (-0.8, 5.0, 1.8), (-0.4, 4.0, 1.4)], 0.15, VIO)
        pipe(B, [(-4.2, 5.0, 2.6), (-4.2, 8.4, 2.9)], [0.07, 0.04], 4, STEEL, 0)
    # the sensor head over the breech: hood, lens ring, side lamps
    bbox(B, -1.1, 5.55, -0.55, 1.1, 6.75, 1.5, ARM, 0.16)
    bbox(B, -0.5, 5.0, 0.0, 0.5, 5.6, 1.0, GUN, 0.08)
    turn(B, (0, 6.15, -0.45), (0, 0, -1), [(0.66, 0), (0.66, 0.35), (0.5, 0.35), (0.42, 0.12)], 8 if low else 16, DARK)
    turn(E, (0, 6.15, -0.45), (0, 0, -1), [(0.44, 0.1), (0.25, 0.26), (0.0, 0.3)], 8 if low else 12, REDL)
    if not low:
        slab(B, (-1.15, 6.78, -0.7), (1.15, 6.78, -0.7), (1.0, 6.78, 1.2), (-1.0, 6.78, 1.2), (0, 1, 0), 0.1, VIO, 0)
        mbox(B, -1.0, 6.65, -1.0, 1.0, 6.78, -0.5, GUN_DK, 0)
        for s in (-1, 1): mbox(B, s * 1.12 - 0.05, 5.85, 0.0, s * 1.12 + 0.05, 6.4, 1.0, DARK, 0)


# ==== the hunters' carrier (front -z, radius 44; engines r 36 at 45 deg, y -9; bay r 10 at y -12; cannon to (0, -5, -64)) =============
@model9("lib_carrier", ("B", "T", "E"), lod=True, ao=0.18, top=0.2)
def carrier(P):
    B, T, E, low = P.B, P.T, P.E, P.low
    rnd = random.Random(SEED + 2)
    sg = 24 if low else 48
    Y = (0, 1, 0)
    pal = [var(rnd, c, 0.1) for c in (GUN, GUN, GUN_LT, GUN_DK) for _ in range(8)]
    pal2 = [var(rnd, c, 0.05) for c in (ARM, ARM, ARM_SH) for _ in range(8)]
    tab = [[rnd.randrange(999) for _ in range(64)] for _ in range(40)]
    def plate(p): return lambda i, k: p[tab[max(0, i) % 40][(k // (1 if low else 2)) % 64] % len(p)]
    # belly: stepped rings of plating with a dark lit trench; the profile runs from the bay out to the rim
    belly = [(9.4, -13.0), (13.0, -12.7), (13.3, -12.2), (20.0, -11.1), (20.3, -10.7), (27.5, -8.9), (27.9, -8.0), (30.6, -7.3), (31.0, -8.0), (36.5, -6.2), (36.9, -5.7), (41.8, -3.4), (43.6, -2.2)]
    pb = plate(pal)
    turn(B, (0, 0, 0), Y, belly, sg, GUN, colf=lambda i, k: DARK if i in (1, 3, 5, 6, 7, 9) else pb(i, k))
    turn(E, (0, 0, 0), Y, [(28.6, -7.95), (29.9, -7.6)], sg, CYAN, colf=lambda i, k: CYAN if k % 4 else hx("#1A3A48"))
    nrib = 8 if low else 16
    for k in range(nrib):   # radial keels, thick at the bay and thin at the rim
        a = (k + 0.5) / nrib * TAU; c, s = math.cos(a), math.sin(a)
        def pt(r, y, q): return (c * r - s * q, y, s * r + c * q)
        for (r0, y0), (r1, y1) in (((13.4, -12.9), (20.2, -11.6)), ((20.4, -11.4), (27.6, -9.5)), ((31.1, -8.5), (41.6, -4.0))):
            hexa(B, [pt(r0, y0, -0.55), pt(r1, y1, -0.42), pt(r1, y1, 0.42), pt(r0, y0, 0.55), pt(r0, y0 + 1.2, -0.85), pt(r1, y1 + 1.2, -0.7), pt(r1, y1 + 1.2, 0.7), pt(r0, y0 + 1.2, 0.85)], GUN_DK if k % 2 else GUN_LT, 0)
    if not low:
        for k in range(16):   # hatches, vents and pods between the keels
            a = k / 16 * TAU; c, s = math.cos(a), math.sin(a)
            def pt(r, y, q): return (c * r - s * q, y, s * r + c * q)
            def pan(r0, y0, r1, y1, w0, th, col):
                hexa(B, [pt(r0, y0 - th, -w0), pt(r1, y1 - th, -w0), pt(r1, y1 - th, w0), pt(r0, y0 - th, w0), pt(r0, y0 + 0.3, -w0 * 1.12), pt(r1, y1 + 0.3, -w0 * 1.12), pt(r1, y1 + 0.3, w0 * 1.12), pt(r0, y0 + 0.3, w0 * 1.12)], col, 0)
            j = k % 4
            if j == 0: pan(15, -11.95, 18.6, -11.35, 1.5, 0.35, ARM_SH)
            elif j == 1:
                for q in range(3): pan(21.6 + q * 1.8, -10.4 + q * 0.45, 22.6 + q * 1.8, -10.15 + q * 0.45, 2.0, 0.3, DARK)
            elif j == 2: pan(22.0, -10.3, 26.4, -9.2, 1.4, 0.4, VIO if k % 8 == 2 else GUN_LT)
            else:
                p = pt(24.0, -9.8, 0); turn(B, p, (0, -1, 0), [(1.5, 0), (1.5, 0.5), (1.1, 0.9), (0.5, 1.5)], 12, GUN_LT, colf=lambda i, kk: (GUN_LT, STEEL, DARK)[max(0, i) % 3], cap1=True)
            pan(33.2, -7.3, 35.6, -6.5, 1.8 if k % 2 else 1.1, 0.3, GUN_LT if k % 2 else DARK)
    # rim: a dark waist between two gold bands, armour blocks with lit slots
    turn(B, (0, 0, 0), Y, [(43.6, -2.2), (45.2, -1.6), (45.2, 1.6), (43.4, 2.4)], sg, DARK, colf=lambda i, k: (GUN_DK, DARK, GUN_DK)[max(0, i) % 3])
    turn(T, (0, 0, 0), Y, [(44.0, -2.75), (45.9, -2.3), (45.9, -1.5), (45.1, -1.5)], sg, GOLD, colf=lambda i, k: (GOLD_DK, GOLD, GOLD_DK)[max(0, i) % 3])
    turn(T, (0, 0, 0), Y, [(45.1, 1.5), (45.9, 1.5), (45.9, 2.2), (44.0, 2.7)], sg, GOLD, colf=lambda i, k: (GOLD_DK, GOLD, GOLD)[max(0, i) % 3])
    nb = 16
    for k in range(nb):
        a = (k + 0.5) / nb * TAU; c, s = math.cos(a), math.sin(a)
        def pt(r, y, q): return (c * r - s * q, y, s * r + c * q)
        w = 5.4
        hexa(T, [pt(44.4, -1.35, -w), pt(46.0, -1.35, -w * 0.9), pt(46.0, -1.35, w * 0.9), pt(44.4, -1.35, w), pt(44.4, 1.35, -w), pt(46.0, 1.35, -w * 0.9), pt(46.0, 1.35, w * 0.9), pt(44.4, 1.35, w)], ARM if k % 4 else VIO, 0)
        for q in ((0,) if low else (-3.0, -1.0, 1.0, 3.0)):
            hw = 3.4 if low else 0.7
            hexa(E, [pt(45.9, -0.3, q - hw), pt(46.12, -0.3, q - hw), pt(46.12, -0.3, q + hw), pt(45.9, -0.3, q + hw), pt(45.9, 0.35, q - hw), pt(46.12, 0.35, q - hw), pt(46.12, 0.35, q + hw), pt(45.9, 0.35, q + hw)], WARM, 0)
        a2 = k / nb * TAU   # the running lamps where the old ones were
        turn(E, (math.cos(a2) * 45.6, 0, math.sin(a2) * 45.6), (math.cos(a2), 0, math.sin(a2)), [(0.95, 0), (0.7, 0.7), (0, 1.05)], 6 if low else 10, REDL if k % 2 == 0 else GREEN_G)
    # engine nacelles: pylon, cowling, recessed nozzle with petals
    for i in range(4):
        a = i * math.pi / 2 + math.pi / 4; x, z = math.cos(a) * 36, math.sin(a) * 36
        es = 12 if low else 28
        turn(T, (x, 0, z), Y, [(4.4, 6.6), (6.2, 5.4), (7.2, 2.0), (7.2, -5.0), (7.5, -5.2), (7.5, -6.6), (6.9, -8.6), (6.3, -9.2), (5.5, -9.0), (4.9, -7.0)][::-1], es, GUN,
             colf=lambda i, k: (RUBBER, GUN_DK, GOLD, GUN_LT, GOLD, GOLD_DK, GUN if (k // 4) % 3 else ARM_SH, GUN_LT, DARK)[max(0, i) % 9], cap1=True)
        turn(E, (x, 0, z), (0, -1, 0), [(5.3, 8.5), (3.2, 8.7), (0.0, 8.8)], es, CYAN, colf=lambda i, k: (hx("#46B8D8"), hx("#B8F4FF"))[max(0, i) % 2])
        if not low:
            for k in range(8):
                b = k / 8 * TAU; p0 = Vector((x + math.cos(b) * 6.9, -8.4, z + math.sin(b) * 6.9)); p1 = Vector((x + math.cos(b) * 5.9, -10.6, z + math.sin(b) * 5.9))
                t = Vector((-math.sin(b), 0, math.cos(b)))
                slab(T, tuple(p0 - t * 1.9), tuple(p0 + t * 1.9), tuple(p1 + t * 1.25), tuple(p1 - t * 1.25), (math.cos(b), 0.3, math.sin(b)), 0.3, GUN_LT if k % 2 else STEEL, 0)
            turn(T, (x, 0, z), (0, -1, 0), [(1.6, 7.3), (1.4, 8.6), (0.3, 9.6)], 12, STEEL)
    # the bay: collar, clamp teeth, two doors ajar, its lamp ring
    turn(T, (0, 0, 0), (0, -1, 0), [(12.6, 12.4), (12.6, 13.4), (11.9, 14.0), (9.8, 14.0), (9.2, 13.4), (9.2, 9.0)], sg, GUN_LT, colf=lambda i, k: (GOLD if (k // 2) % 3 else DARK, GUN_LT, GUN, DARK, RUBBER)[max(0, i) % 5])
    turn(B, (0, 0, 0), (0, -1, 0), [(9.2, 9.0), (0.0, 9.0)], sg, RUBBER)
    turn(E, (0, 0, 0), (0, -1, 0), [(9.9, 14.08), (11.0, 14.08)], sg, CYAN)
    for k in range(6 if low else 12):
        a = k / (6 if low else 12) * TAU; c, s = math.cos(a), math.sin(a)
        def pt(r, y, q): return (c * r - s * q, y, s * r + c * q)
        hexa(T, [pt(10.9, -15.2, -0.5), pt(12.4, -14.6, -0.8), pt(12.4, -14.6, 0.8), pt(10.9, -15.2, 0.5), pt(10.9, -13.7, -0.8), pt(12.6, -13.3, -1.0), pt(12.6, -13.3, 1.0), pt(10.9, -13.7, 0.8)], ARM if k % 2 else HAZ, 0)
    # the cannon: ball mount, sleeve, twin rails, coils, the lens
    turn(T, (0, -4.4, -39), (0, -0.04, -1), [(3.0, -4), (5.4, -2.6), (6.0, 0.4), (5.2, 3.0), (4.6, 3.2), (4.6, 7.2), (3.6, 7.8), (3.0, 8.0), (2.8, 20.4), (3.6, 21.0), (3.6, 24.0), (2.7, 24.4), (2.1, 23.0)], 12 if low else 24, GUN,
         colf=lambda i, k: (GUN, GUN_LT, ARM, GOLD_DK, GOLD, GOLD_DK, DARK, GUN if (k // 3) % 2 else GUN_DK, GUN_LT, ARM_SH, GOLD, RUBBER)[max(0, i) % 12])
    turn(E, (0, -5.35, -62), (0, -0.04, -1), [(2.1, 0), (1.5, 1.6), (0, 2.6)], 10 if low else 16, CYAN)
    if not low:
        for q in range(4): turn(T, (0, -4.72, -48.5 - q * 2.6), (0, -0.04, -1), [(2.9, 0), (3.5, 0.2), (3.5, 0.9), (2.9, 1.1)], 24, STEEL, colf=lambda i, k: (GUN_DK, STEEL, GUN_DK)[max(0, i) % 3])
        for s in (-1, 1): pipe(T, [(s * 3.5, -4.4, -46), (s * 3.5, -5.2, -60.5)], [0.45, 0.45], 6, ARM_SH, 0)
    # the deck: stepped plating, two tiers, the canopy, mast, fins, turrets
    pd = plate(pal2)
    turn(B, (0, 0, 0), Y, [(43.4, 2.4), (39.5, 4.2), (39.1, 3.9), (31.0, 6.4), (30.6, 6.9), (23.5, 8.4)], sg, ARM, colf=lambda i, k: (GUN if i == 0 else DARK if i in (1, 3) else pd(i, k)))
    turn(B, (0, 0, 6), Y, [(22.8, 7.6), (22.8, 9.8), (20.6, 11.2), (20.6, 13.2), (18.4, 14.6), (11.0, 16.8), (3.0, 17.8)], sg, ARM, colf=lambda i, k: (GUN_LT, ARM_SH, DARK, ARM_SH, pd(i, k), pd(i, k))[max(0, i) % 6], cap1=True)
    turn(E, (0, 0, 6), Y, [(20.75, 11.6), (20.75, 12.8)], sg, WARM, colf=lambda i, k: WARM if k % 4 else hx("#2A2C34"))
    turn(E, (0, 14.4, -6), Y, [(7.8, 0), (7.0, 2.4), (5.0, 4.0), (0, 4.9)], 12 if low else 20, hx("#80CCFF"), colf=lambda i, k: hx("#80CCFF") if k % 3 else hx("#4A86B8"))
    for s in (-1, 1):
        hexa(T, [(s * 8 - 1.3, 9, 20), (s * 8 + 1.3, 9, 20), (s * 8 + 1.0, 9, 40), (s * 8 - 1.0, 9, 40), (s * 9 - 0.5, 23, 30), (s * 9 + 0.5, 23, 30), (s * 9 + 0.5, 22, 41), (s * 9 - 0.5, 22, 41)], GUN_LT, 0)
        hexa(T, [(s * 9 - 0.7, 20.4, 29), (s * 9 + 0.7, 20.4, 29), (s * 9 + 0.7, 20.4, 41.2), (s * 9 - 0.7, 20.4, 41.2), (s * 9 - 0.6, 22.0, 30), (s * 9 + 0.6, 22.0, 30), (s * 9 + 0.6, 21.6, 41.4), (s * 9 - 0.6, 21.6, 41.4)], VIO, 0)
        if not low:
            turn(T, (s * 26, 6.2, 8), Y, [(3.6, 0), (3.6, 1.2), (2.9, 2.4), (1.2, 2.8)], 16, GUN, colf=lambda i, k: (GUN_DK, ARM_SH, GUN_LT)[max(0, i) % 3], cap1=True)
            for q in (-0.7, 0.7): pipe(T, [(s * 26 + q, 7.8, 6), (s * 26 + q, 8.6, -1.2)], [0.45, 0.35], 6, DARK, 0)
            turn(E, (s * 26, 8.0, 5.2), (0, 0.1, -1), [(0.5, 0), (0, 0.5)], 8, REDL)
    if not low:
        pipe(T, [(0, 17.4, 14), (0, 26, 16), (0, 34, 18)], [0.7, 0.45, 0.25], 6, GUN_LT, 0)
        for y, r in ((24, 2.6), (28, 1.8)): turn(T, (0, y, 14 + (y - 17.4) * 0.24), Y, [(r, 0), (r, 0.5)], 12, STEEL, cap0=True, cap1=True)
        turn(E, (0, 34, 18.1), Y, [(0.8, 0), (0.8, 0.8), (0, 1.3)], 8, REDL)


# ==== the pier telescope (same pier, pivot and 42 deg aim along +x as lib_telescope_cpw4) =============================================
@model9("lib_telescope", ("B",), lod=True, ao=0.4, top=0.3)
def telescope9(P):
    B = P.B
    Y = (0, 1, 0)
    turn_ = globals()["turn"]
    low = P.low
    def turn(b, o, d, prof, seg, *a, **k):   # four stand in one place: a tight budget (the lod drops the small parts' roundness)
        if low: return turn_(b, o, d, prof if len(prof) < 9 else prof[::2] + prof[-1:], 4 if seg <= 12 else 6 if seg < 20 else 9, *a, **k)
        return turn_(b, o, d, prof, 5 if seg <= 10 else 6 if seg < 16 else 8 if seg < 20 else 13, *a, **k)
    def cable(b, pts, r, col): return globals()["cable"](b, pts, r, col, 3, 3)
    IRN, IRL, TUBE, TUBE2 = hx("#33373F"), hx("#565C68"), hx("#DCDAD0"), hx("#C4C2B8")
    turn(B, (0, 0, 0), Y, [(2.65, 0), (2.65, 0.5), (2.35, 0.85), (2.0, 0.95), (1.75, 1.35), (1.45, 1.6), (1.25, 5.2), (1.2, 7.6), (1.5, 7.9), (1.5, 8.5), (1.75, 8.6), (1.75, 9.1)], 16, CONC9,
         colf=lambda i, k: (CONC_DK9, CONC9, CONC9, CONC_DK9, CONC9, CONC9, CONC9, IRL, IRN, IRL, IRN)[max(0, i) % 11], cap1=True)
    if not low: bolts(B, (0, 0, 0), Y, 2.18, 0.86, 6, 0.16, 0.22, STEEL)
    lat = math.radians(38.0); ax = Vector((-math.cos(lat), math.sin(lat), 0)); base = Vector((0, 9.6, 0))
    turn(B, base - ax * 1.4, ax, [(0.8, 0), (1.05, 0.2), (1.05, 2.4), (1.45, 2.5), (1.45, 3.0), (1.05, 3.1), (1.05, 3.6)], 16, IRN, colf=lambda i, k: (IRL, IRN, BRASS_DK, BRASS, BRASS_DK, IRN)[max(0, i) % 6], cap0=True, cap1=True)
    pivot = base + ax * 2.2; dec = Vector((0, 0, 1))
    turn(B, pivot - dec * 1.0, dec, [(0.6, 0), (0.78, 0.15), (0.78, 1.7), (1.25, 1.8), (1.25, 2.15), (0.85, 2.3), (0.85, 2.7)], 16, IRN, colf=lambda i, k: (IRL, IRN, BRASS_DK, BRASS if k % 2 else BRASS_DK, BRASS_DK, IRN)[max(0, i) % 6], cap0=True, cap1=True)
    cw = pivot - dec * 1.0
    turn(B, cw, -dec, [(0.24, 0), (0.24, 4.5), (0.4, 4.5), (0.4, 4.75)], 8, STEEL, cap1=True)
    for t, r in ((2.2, 1.12), (3.3, 0.95)): turn(B, cw - dec * t, -dec, [(r * 0.8, 0), (r, 0.15), (r, 0.72), (r * 0.8, 0.88), (0.4, 0.88)], 16, IRL, colf=lambda i, k: (IRL, IRN, IRL, BRASS_DK)[max(0, i) % 4], cap0=True)
    el = math.radians(42.0); d = Vector((math.cos(el), math.sin(el), 0)); back = pivot + dec * 2.0 - d * 5.0
    # tube: cell, banded barrel, flared dew shield, the glass
    turn(B, back, d, [(1.5, -0.6), (1.95, -0.35), (1.95, 0.9), (1.8, 1.05), (1.8, 4.3), (2.02, 4.35), (2.02, 5.0), (1.8, 5.05), (1.76, 8.9), (1.98, 8.95), (1.98, 9.5), (1.76, 9.55), (1.74, 11.9), (2.0, 12.0), (2.0, 12.35), (1.95, 12.4), (2.12, 14.5), (2.12, 14.6), (1.95, 14.6), (1.7, 12.2)], 22, TUBE,
         colf=lambda i, k: (IRN, IRL, BRASS, TUBE, BRASS_DK, BRASS, BRASS_DK, TUBE if k % 11 else TUBE2, BRASS_DK, BRASS, BRASS_DK, TUBE, BRASS_DK, BRASS, BRASS_DK, IRN, IRL, IRL, RUBBER)[max(0, i) % 19], cap0=True)
    turn(B, back, d, [(1.72, 12.35), (1.0, 12.6), (0, 12.7)], 22, hx("#38587A"), colf=lambda i, k: (hx("#2C4664"), hx("#5E86AE"))[max(0, i) % 2])
    up = Vector((-d.y, d.x, 0))
    for t in (4.68, 9.2):   # the ring clamps' lugs on the saddle
        p = back + d * t - dec * 1.95; mbox_c(B, p.x, p.y, p.z, 0.8, 0.8, 0.5, IRL, 0)
    s0, s1 = back + d * 4.2 - dec * 2.1, back + d * 9.8 - dec * 2.1
    slab(B, tuple(s0 - up * 0.45), tuple(s1 - up * 0.45), tuple(s1 + up * 0.45), tuple(s0 + up * 0.45), (0, 0, -1), 0.28, IRN, 0)
    # focuser, star diagonal, eyepiece, its two brass knobs
    turn(B, back - d * 0.6, -d, [(0.95, 0), (0.95, 0.3), (0.62, 0.45), (0.62, 1.2), (0.72, 1.25), (0.72, 1.6), (0.45, 1.65), (0.45, 2.4)], 14, IRL, colf=lambda i, k: (BRASS, BRASS_DK, STEEL, IRN, IRN, IRL, IRL)[max(0, i) % 7], cap1=True)
    e0 = back - d * 2.9
    turn(B, e0 - up * -0.35, -up, [(0.52, -0.2), (0.52, 0.9), (0.4, 1.0), (0.4, 1.5), (0.55, 1.6), (0.55, 1.95)][::1], 12, IRN, colf=lambda i, k: (IRN, BRASS, IRL, IRN, RUBBER)[max(0, i) % 5], cap0=True, cap1=True)
    for s in (-1, 1): turn(B, back - d * 1.25 + dec * s * 0.6, dec * s, [(0.12, 0), (0.12, 0.4), (0.4, 0.42), (0.4, 0.7)], 10, BRASS, cap1=True)
    # the finder on two brackets, a slewing handle with a wheel, the drive box and its cable
    f0 = back + d * 2.2 + up * 2.75
    turn(B, f0, d, [(0.36, -0.5), (0.3, 0), (0.42, 0.1), (0.42, 3.7), (0.56, 3.9), (0.56, 4.8), (0.44, 4.8)], 12, IRN, colf=lambda i, k: (RUBBER, IRL, TUBE2, BRASS, IRN, RUBBER)[max(0, i) % 6], cap0=True, cap1=True)
    for t in (3.1, 5.4): p = back + d * t; pipe(B, [tuple(p + up * 1.7), tuple(p + up * 2.4)], [0.26, 0.2], 6, BRASS_DK, 0)
    if low:
        mbox(B, 1.2, 3.9, -0.95, 2.1, 6.4, 0.95, IRN, 0); return
    pipe(B, [tuple(base + Vector((0.9, 0, 0))), tuple(base + Vector((2.5, -0.9, 0)))], [0.14, 0.14], 6, STEEL, 0)
    turn(B, (2.45, 8.7, 0), (1, 0, 0), [(0.5, 0.0), (0.85, 0.0), (0.85, 0.25), (0.5, 0.25)], 16, BRASS, colf=lambda i, k: BRASS if k % 3 else BRASS_DK)
    mbox(B, 1.2, 3.9, -0.95, 2.1, 6.4, 0.95, IRN, 0); mbox(B, 2.1, 5.2, -0.6, 2.16, 6.0, 0.6, hx("#2E5A54"), 0)
    cable(B, [(1.5, 6.35, 0.3), (1.8, 7.4, 0.9), (0.9, 8.8, 1.2), (0.2, 9.6, 0.9)], 0.12, RUBBER)
CONC9, CONC_DK9 = hx("#A09C94"), hx("#7C7870")


# ==== the REGI vaults: portal (x -26..26, y 0..70, z -84..-73; dots at x -12 + 6c, y 14 + 10r, z -72.6) + plinth =====================
@model9("lib_vaultdoor", ("B",), lod=True, ao=0.35, top=0.25)
def vaultdoor(P):
    B, low = P.B, P.low
    bbox_ = globals()["bbox"]
    def bbox(b, *a): return mbox(b, *a[:7], 0) if low else bbox_(b, *a)
    rnd = random.Random(SEED + 4)
    mbox(B, -25, 0, -84, 25, 69, -79, N4, 0)
    # jambs: bonded courses that step in as they rise, each block chamfered
    y = 0.0; row = 0
    while y < 56:
        h = 11.2 if low else 7.0 if row % 2 == 0 else 5.0; h = min(h, 56 - y)
        ins = 0.0 if y < 14 else 1.0 if y < 35 else 2.0
        for s in (-1, 1):
            xs = [16.8, 21.6, 26.0 - ins] if row % 2 == 0 and not low else [16.8, 26.0 - ins]
            for a, b in zip(xs, xs[1:]):
                z1 = -73.4 - ins * 0.7 + rnd.uniform(-0.25, 0.25)
                zbox(B, min(s * a, s * b) + 0.12, y + 0.1, -80, max(s * a, s * b) - 0.12, y + h - 0.1, z1, var(rnd, (N1, N2, N3)[rnd.randrange(3)], 0.05), 0.45)
        y += h; row += 1
    # lintel: three voussoir blocks + the keystone, a carved band, the cornice
    for a, b in ((-25, -9), (-8.6, 8.6), (9, 25)):
        zbox(B, a, 56.2, -81, b, 63.6, -73.2 + (0.8 if a == -8.6 else 0), var(rnd, N3 if a == -8.6 else N1, 0.04), 0.6)
    for k in range(4, 7) if low else range(11):   # a chevron band
        x = -22.5 + k * 4.5
        triprism(B, (x - 1.7, 58.2, -73.3), (x + 1.7, 58.2, -73.3), (x, 61.8, -73.3), (0, 0, 0.55 if abs(x) > 8.6 else 1.2), N4 if k % 2 else N2, 0)
    bbox(B, -26, 63.8, -84, 26, 66.6, -73.4, N2, 0.5); bbox(B, -24.5, 66.8, -84, 24.5, 70, -74.6, N1, 0.7)
    # the two leaves: a dark field, a raised frame, ribs, a socket ring round every lit dot, the seam
    mbox(B, -17, 0, -79.5, 17, 56, -74.6, hx("#3A3937"), 0)
    for s in (-1, 1):
        for (x0, y0, x1, y1) in ((0.35, 0.6, 1.5, 55.6),) if low else ((15.2, 0.6, 16.7, 55.6), (0.35, 0.6, 1.5, 55.6), (1.5, 0.6, 15.2, 3.4), (1.5, 52.4, 15.2, 55.6)):
            zbox(B, min(s * x0, s * x1), y0, -75, max(s * x0, s * x1), y1, -73.5, var(rnd, N2, 0.05), 0.3)
        for k in range(0 if low else 3): zbox(B, min(s * 1.5, s * 15.2), 18.4 + k * 10 - 0.35, -75, max(s * 1.5, s * 15.2), 18.4 + k * 10 + 0.35, -74.1, N4, 0.15)
        for y in () if low else (6.4, 9.0): zbox(B, min(s * 3, s * 13.8), y - 0.8, -75, max(s * 3, s * 13.8), y + 0.8, -74.0, N4, 0.2)
        for y in () if low else (8, 28, 48): turn(B, (s * 16.0, y, -73.7), (0, 0, 1), [(1.15, 0), (1.15, 0.3), (0.7, 0.75)], 12, N3, cap1=True)
    for r in range(4):
        for c in range(5):
            if (r * 3 + c) % 4 != 1 and not low:
                turn(B, (-12 + c * 6, 14 + r * 10, -74.6), (0, 0, 1), [(2.75, 0), (2.6, 1.0), (1.75, 1.25), (1.55, 0.5)], 7, N2, colf=lambda i, k: (N4, N3, hx("#24231F"))[max(0, i) % 3])
    # worn steps and fallen chips at the foot
    bbox(B, -21, -1, -74, 21, 1.5, -69.5, var(rnd, N2, 0.05), 0.4); bbox(B, -24, -1, -70, 24, 0.7, -66, var(rnd, N1, 0.05), 0.35)
    for k in range(0 if low else 7):
        x = (-1) ** k * rnd.uniform(18, 27); z = rnd.uniform(-72, -64); r = rnd.uniform(0.5, 1.3)
        msphere(B, x, r * 0.3, z, r, var(rnd, N2, 0.1), 0, sub=1, sq=0.7, rnd=rnd, amp=0.3)


@model9("lib_vaultplinth", ("B",), lod=True, ao=0.42, top=0.3)
def vaultplinth(P):
    B, low = P.B, P.low
    rnd = random.Random(SEED + 5)
    Y = (0, 1, 0); sg = 14 if low else 32
    if low: turn(B, (0, 0, 0), Y, [(28.6, 0), (28.6, 1.3), (26.2, 1.7), (25.8, 6.0), (26.9, 6.5), (26.4, 7.96)], sg, N2, colf=lambda i, k: (N2, N1, hx("#55534F"), N4, N3)[max(0, i) % 5])
    else: turn(B, (0, 0, 0), Y, [(28.6, 0), (28.6, 1.1), (27.9, 1.6), (26.6, 1.7), (26.2, 2.1), (25.6, 5.9), (26.4, 6.2), (26.9, 6.5), (26.9, 7.5), (26.4, 7.96)], sg, N2,
         colf=lambda i, k: (N2, N3, N1, N4, N4 if i < 0 else hx("#55534F"), N4, N3, N1 if (k // 3) % 2 else N2, N3)[max(0, i) % 9])
    # the top: three rings of fitted slabs with dark joints between them (top y 8 as before)
    rings = ((0.0, 7.6, 1), (8.0, 15.6, 8), (16.0, 22.8, 12), (25.2, 26.4, 16)) if not low else ((16.0, 22.8, 8),)
    if low: turn(B, (0, 0, 0), Y, [(15.6, 8.0), (0.0, 8.0)], sg, N1); turn(B, (0, 0, 0), Y, [(26.4, 8.0), (25.2, 8.0)], sg, N3)
    turn(B, (0, 0, 0), Y, [(26.4, 7.7), (0.0, 7.7)], sg, hx("#2E2D2B"))
    turn(B, (0, 0, 0), Y, [(25.2, 8.0), (22.8, 8.0)], sg, hx("#474540"))
    for r0, r1, n in rings:
        q = max(2, sg // n)
        for s in range(n):
            g = 0.0 if n == 1 else 0.22 / max(r1, 1)
            a0, a1 = s / n * TAU + g, (s + 1) / n * TAU - g
            c = var(rnd, (N1, N2, N3)[(s + n) % 3], 0.06)
            pt = lambda r, a, y: (math.cos(a) * r, y, math.sin(a) * r)
            A = [a0 + (a1 - a0) * k / q for k in range(q + 1)]
            loft(B, [[pt(max(r0, 0.01), a, 7.7), pt(max(r0, 0.01), a, 8.0), pt(r1, a, 8.0), pt(r1, a, 7.7)] for a in A], lambda i, j, cc, c=c: c, 0, closed=False, caps=(False, False))
    for k in range(0 if low else 16):   # buttress blocks round the drum, a carved slot in each second bay
        a = k / (8 if low else 16) * TAU; c, s = math.cos(a), math.sin(a)
        def pt(r, y, q): return (c * r - s * q, y, s * r + c * q)
        w = 1.5
        hexa(B, [pt(25.5, 1.6, -w), pt(27.7, 1.6, -w), pt(27.7, 1.6, w), pt(25.5, 1.6, w), pt(25.0, 6.2, -w * 0.85), pt(26.7, 6.2, -w * 0.85), pt(26.7, 6.2, w * 0.85), pt(25.0, 6.2, w * 0.85)], var(rnd, N1, 0.07), 0)
        if not low:
            b = (k + 0.5) / 16 * TAU; c, s = math.cos(b), math.sin(b)
            for q in (-1.2, 1.2): hexa(B, [pt(25.6, 3.0, q - 0.35), pt(26.5, 3.0, q - 0.35), pt(26.5, 3.0, q + 0.35), pt(25.6, 3.0, q + 0.35), pt(25.4, 5.2, q - 0.35), pt(26.15, 5.2, q - 0.35), pt(26.15, 5.2, q + 0.35), pt(25.4, 5.2, q + 0.35)], N3, 0)


# ==== Ho-Oh's summit: gate (posts x +-30, z -96; bars y 44..57), banners, stone lanterns, the stage (r 70, top y 2) ====================
@model9("lib_summitgate", ("B",), lod=True, ao=0.25, top=0.3)
def summitgate(P):
    B, low = P.B, P.low
    Y = (0, 1, 0); sg = 10 if low else 18
    for s in (-1, 1):
        o = (s * 30, 0, -96)
        turn(B, o, Y, [(6.2, -2), (6.2, 0.8), (5.4, 1.6), (4.7, 1.8), (4.7, 3.6), (4.0, 4.4), (3.35, 4.5), (3.35, 9.0), (3.1, 9.2), (2.7, 43.4)], sg, LQ,
             colf=lambda i, k: (ST2, ST3, ST1, ST2, ST3, DARK, DARK, GOLD_DK, LQ if (k * 7) % 5 else LQ_LT)[max(0, i) % 9])
        turn(B, o, Y, [(2.7, 43.4), (3.2, 43.8), (3.2, 44.6), (2.65, 45.0), (2.65, 51.6)], sg, GOLD, colf=lambda i, k: (GOLD_DK, GOLD, GOLD_DK, LQ)[max(0, i) % 4])
        if not low: turn(B, (s * 30, 24, -96), Y, [(2.95, 0), (3.12, 0.15), (3.12, 1.1), (2.95, 1.25)], sg, DARK, colf=lambda i, k: (DARK, GOLD_DK, DARK)[max(0, i) % 3])
        for z in (-1, 1):   # the wedges through the tie bar
            if not low: hexa(B, [(s * 30 - 0.9, 47.0, -96 + z * 3.4), (s * 30 + 0.9, 47.0, -96 + z * 3.4), (s * 30 + 0.9, 47.0, -96 + z * 2.0), (s * 30 - 0.9, 47.0, -96 + z * 2.0), (s * 30 - 0.9, 48.4, -96 + z * 3.0), (s * 30 + 0.9, 48.4, -96 + z * 3.0), (s * 30 + 0.9, 48.4, -96 + z * 2.0), (s * 30 - 0.9, 48.4, -96 + z * 2.0)], DARK, 0)
    bbox(B, -37.5, 44.4, -97.6, 37.5, 47.6, -94.4, LQ, 0.35)
    for s in (-1, 1): bbox(B, min(s * 37.4, s * 38.4), 44.2, -97.9, max(s * 37.4, s * 38.4), 47.8, -94.1, GOLD, 0.2)
    # the top beam: a rising curve in sections, a gold edge, a tiled cap with rolls and end caps
    n = 8 if low else 14
    def cy(x): return 51.4 + 4.2 * (abs(x) / 44.0) ** 2.6
    X = [-43.5 + 87.0 * k / n for k in range(n + 1)]
    def bar(y0, y1, zh0, zh1, col, ext=1.0):
        loft(B, [[(x * ext, cy(x) + y0, -96 - zh0), (x * ext, cy(x) + y1, -96 - zh1), (x * ext, cy(x) + y1, -96 + zh1), (x * ext, cy(x) + y0, -96 + zh0)] for x in X], lambda i, j, c: col, 0)
    bar(0.0, 3.0, 2.2, 2.4, LQ); bar(3.0, 3.7, 2.9, 3.0, GOLD, 1.01)
    bar(3.7, 4.5, 4.6, 4.4, hx("#3A3430"), 1.04)
    loft(B, [[(x * 1.04, cy(x) + 4.5, -96 - 4.4), (x * 1.04, cy(x) + 6.9, -96), (x * 1.04, cy(x) + 4.5, -96 + 4.4)] for x in X], lambda i, j, c: hx("#4A4640") if i % 2 else hx("#403C38"), 0)
    if not low:
        for k in range(21):
            x = -44.6 + 89.2 * k / 20
            for z in (-1, 1): pipe(B, [(x, cy(x / 1.04) + 4.7, -96 + z * 4.7), (x, cy(x / 1.04) + 7.1, -96 + z * 0.3)], [0.42, 0.42], 4, hx("#58534C"), 0, cap=False)
        pipe(B, [(x * 1.05, cy(x) + 7.2, -96) for x in X], [0.8] * len(X), 6, hx("#37322E"), 0)
        for s in (-1, 1): turn(B, (s * 45.6, cy(44) + 7.0, -96), (s, 0, 0), [(1.3, 0), (1.3, 0.6), (0.7, 0.9)], 12, GOLD, cap0=True, cap1=True)
        for k in range(9): mbox(B, -28 + k * 7 - 0.5, 47.5, -96.8, -28 + k * 7 + 0.5, cy(-28 + k * 7) + 0.1, -95.2, LQ_DK, 0)
    # the plaque: a gold-framed board with a sun disc of our own (a ring of eight rays)
    bbox(B, -4.6, 46.6, -94.6, 4.6, 53.4, -93.4, GOLD, 0.3); bbox(B, -3.8, 47.3, -93.9, 3.8, 52.7, -93.1, hx("#2A2420"), 0.15)
    turn(B, (0, 50, -93.2), (0, 0, 1), [(1.1, 0), (1.1, 0.25), (0.8, 0.4)], 10 if low else 16, GOLD, cap1=True)
    if not low:
        for k in range(8):
            a = k / 8 * TAU; c, s = math.cos(a), math.sin(a)
            triprism(B, (c * 1.4 - s * 0.4, 50 + s * 1.4 + c * 0.4, -93.15), (c * 1.4 + s * 0.4, 50 + s * 1.4 - c * 0.4, -93.15), (c * 2.3, 50 + s * 2.3, -93.15), (0, 0, 0.25), GOLD, 0)
    # the twisted rope the paper streamers hang from (the same curve the code hangs them on), with tassels
    m = 10 if low else 34
    pt = lambda t: Vector((-30 + 60 * t, 50 - math.sin(t * math.pi) * 6 + 0.5, -95.5 + 2.6))
    for ph in ((0,) if low else (0, math.pi)):
        w = 0.0 if low else 0.48
        pipe(B, [tuple(pt(k / m) + Vector((0, math.cos(k * 1.25 + ph) * w, math.sin(k * 1.25 + ph) * w))) for k in range(m + 1)], [0.95 if low else (0.55 + 0.35 * math.sin(k / m * math.pi)) for k in range(m + 1)], 4, ROPE if ph == 0 else ROPE_DK, 0)
    for t in (0.25, 0.5, 0.75):
        p = pt(t); turn(B, tuple(p), (0, -1, 0), [(0.5, 0.3), (0.9, 1.0), (0.6, 1.5), (1.3, 5.0)], 6 if low else 12, ROPE, colf=lambda i, k: (GOLD, GOLD_DK, ROPE if k % 2 else ROPE_DK)[max(0, i) % 3], cap1=True)


def banner(P, c1, c2):
    B, low = P.B, P.low
    turn_, pipe_ = globals()["turn"], globals()["pipe"]
    def turn(b, o, d, prof, seg, *a, **k): return turn_(b, o, d, prof, 4 if low else 6, *a, **k)   # eight stand round the stage
    def pipe(b, pts, r, seg, *a, **k): return None if low and r[0] < 0.3 else pipe_(b, pts, r, 3 if low else seg, *a, **k)
    rnd = random.Random(SEED + 7)
    Y = (0, 1, 0); W1, W1D = hx("#6A4A32"), hx("#4A3222")
    turn(B, (0, 0, 0), Y, [(3.0, -1), (3.0, 0.9), (2.5, 1.4), (1.7, 1.5), (1.7, 2.6), (1.25, 2.9)], 10, ST1, colf=lambda i, k: (ST2, ST3, ST1, ST2, DARK)[max(0, i) % 5])
    turn(B, (0, 0, 0), Y, [(1.1, 2.9), (1.0, 14.0), (1.2, 14.1), (1.2, 14.9), (0.98, 15.0), (0.85, 47.4), (1.1, 47.6), (1.1, 48.2), (0.5, 48.6), (1.0, 49.4), (0.0, 51.6)], 10, W1, colf=lambda i, k: (W1, GOLD_DK, GOLD, GOLD_DK, W1 if k % 3 else W1D, GOLD_DK, GOLD, GOLD_DK, GOLD, GOLD)[max(0, i) % 10])
    pipe(B, [(-1.6, 46.4, 0), (8.0, 46.4, 0)], [0.38, 0.38], 6, W1D, 0)
    for x in (-1.7, 8.1): turn(B, (x, 46.4, 0), (1 if x > 0 else -1, 0, 0), [(0.62, 0), (0.62, 0.3), (0.2, 0.8)], 8, GOLD, cap0=True, cap1=True)
    pipe(B, [(0, 47.9, 0), (7.6, 46.6, 0)], [0.1, 0.1], 3, ROPE_DK, 0)
    nx, ny = 6, 12   # (the pattern below is written for 18 rows: rows are scaled to it)
    def cl(i, j):
        u, v = i / nx, j / ny
        z = math.sin(v * 7.5 + u * 1.4) * 0.75 * v + math.sin(u * math.pi * 2 + v * 3) * 0.35
        return (0.9 + 6.6 * u + math.sin(v * 4.0) * 0.5 * v, 45.9 - 29.9 * v - 0.4 * math.sin(u * math.pi) * (1 - v), z)
    hem = tuple(min(1, c * 0.78) for c in c1[:3]) + (1.0,)
    def colf(i, j, c):   # i = down, j = across: hems, two bars, a stepped diamond of our own
        if j in (0, nx - 1): return c2
        if i in (0, ny - 1): return c2
        if i in (2, ny - 3): return hem
        dd = abs(j - 2.5) + abs(i - 5.5) * 0.93
        if dd < 1.35: return c2
        if dd < 2.4: return hem
        return var(rnd, c1, 0.04)
    fs = loft(B, [[cl(i, j) for i in range(nx + 1)] for j in range(ny + 1)], colf, 0, closed=False, caps=(False, False))
    for k in range(0 if low else 5): x = 1.3 + k * 1.45; mbox_c(B, x, 46.2, 0, 0.5, 1.3, 1.0, GOLD, 0)
    for k in range(6): p = cl(k + 0.5, ny); pipe(B, [p, (p[0], p[1] - 1.7, p[2])], [0.16, 0.3], 3, GOLD, 0)


@model9("lib_summitbanner_a", ("B",), lod=True, ao=0.2, top=0.2)
def banner_a(P): banner(P, hx("#B82E1E"), hx("#D8A840"))
@model9("lib_summitbanner_b", ("B",), lod=True, ao=0.2, top=0.2)
def banner_b(P): banner(P, hx("#D8A034"), hx("#9C2A1C"))


@model9("lib_stonelantern", ("B", "E"), lod=True, ao=0.4, top=0.3)
def stonelantern(P):
    B, E, low = P.B, P.E, P.low
    turn_, pipe_ = globals()["turn"], globals()["pipe"]
    def turn(b, o, d, prof, seg, *a, **k): return turn_(b, o, d, prof, 6 if low else min(seg, 9), *a, **k)
    def pipe(b, pts, r, seg, *a, **k): return None if low else pipe_(b, pts, r, seg, *a, **k)
    Y = (0, 1, 0)
    turn(B, (0, 0, 0), Y, [(5.2, -1.5), (5.2, 0.9), (4.5, 1.5), (4.2, 1.6), (3.4, 3.0), (2.2, 3.3)], 6, ST1, colf=lambda i, k: (ST2, ST3, ST2, ST1, ST2)[max(0, i) % 5])
    turn(B, (0, 0, 0), Y, [(2.0, 3.2), (1.6, 5.0), (1.5, 7.2), (1.85, 7.3), (1.85, 8.0), (1.5, 8.1), (1.55, 10.4), (2.6, 11.4), (4.2, 11.8), (4.4, 12.2), (4.4, 13.0)], 12, ST1, colf=lambda i, k: (ST1, ST1, ST2, ST3, ST2, ST1, ST2, ST1, ST3, ST2)[max(0, i) % 10], cap1=True)
    for k in range(6):   # the fire box: six posts, lit panes behind a cross bar
        a, b = k / 6 * TAU, (k + 1) / 6 * TAU
        p = (math.cos(a) * 3.5, 0, math.sin(a) * 3.5)
        pipe(B, [(p[0], 12.9, p[2]), (p[0], 18.0, p[2])], [0.5, 0.5], 4, ST2, 0)
        q0, q1 = Vector((math.cos(a) * 3.1, 13.0, math.sin(a) * 3.1)), Vector((math.cos(b) * 3.1, 13.0, math.sin(b) * 3.1))
        n = (q0 + q1); n.y = 0
        slab(E, tuple(q0), tuple(q1), tuple(q1 + Vector((0, 4.9, 0))), tuple(q0 + Vector((0, 4.9, 0))), tuple(n), 0.06, hx("#FFC060") if k % 2 else hx("#FFD890"), 0)
        m0, m1 = q0 * 1.05, q1 * 1.05
        pipe(B, [(m0.x, 15.5, m0.z), (m1.x, 15.5, m1.z)], [0.17, 0.17], 4, ST4, 0)
    turn(B, (0, 0, 0), Y, [(4.2, 17.7), (4.2, 18.3), (6.9, 18.6), (7.0, 19.1), (5.0, 20.4), (2.9, 21.5), (1.5, 21.9)], 6, ST2, colf=lambda i, k: (ST4, ST4, ST3, ST1, ST2, ST1)[max(0, i) % 6], rf=None)
    for k in range(6): a = k / 6 * TAU; pipe(B, [(math.cos(a) * 1.6, 21.9, math.sin(a) * 1.6), (math.cos(a) * 5.0, 20.5, math.sin(a) * 5.0), (math.cos(a) * 7.3, 19.6, math.sin(a) * 7.3)], [0.3, 0.38, 0.5], 5, ST2, 0)
    turn(B, (0, 0, 0), Y, [(1.5, 21.8), (1.7, 22.3), (1.0, 22.7), (1.4, 23.6), (1.0, 24.6), (0, 25.6)], 10, ST3, colf=lambda i, k: (ST2, ST3, ST1, ST3, ST3)[max(0, i) % 5])


@model9("lib_summitstage", ("B",), lod=True, ao=0.2, top=0.3)
def summitstage(P):
    B, low = P.B, P.low
    rnd = random.Random(SEED + 9)
    Y = (0, 1, 0); sg = 24 if low else 48
    turn(B, (0, 0, 0), Y, [(74.5, -3), (74.5, -0.7), (73.6, -0.2), (71.6, -0.1), (71.6, 1.2), (70.6, 1.95)], sg, ST2, colf=lambda i, k: (ST1 if (k // 3) % 2 else ST2, ST3, ST2, ST4, ST3)[max(0, i) % 5])
    turn(B, (0, 0, 0), Y, [(70.6, 1.55), (0.0, 1.55)], sg, ST4)
    pt = lambda r, a, y: (math.cos(a) * r, y, math.sin(a) * r)
    def sect(r0, r1, a0, a1, q, c, y=2.0):
        A = [a0 + (a1 - a0) * k / q for k in range(q + 1)]
        b = 0.28
        lt = tuple(min(1, v * 1.12) for v in c[:3]) + (1.0,)
        loft(B, [[pt(max(r0, 0.02), a, 1.55), pt(r0 + b, a, y), pt(r1 - b, a, y), pt(r1, a, 1.55)] for a in A], lambda i, j, cc: c if j == 1 else lt, 0, closed=False, caps=(False, False))
    rows = ((13.2, 27.6, 8), (28.2, 43.4, 12), (44.0, 57.6, 16), (62.6, 70.5, 24)) if not low else ((13.2, 43.4, 8), (44.0, 57.6, 8), (62.6, 70.5, 12))
    for i, (r0, r1, n) in enumerate(rows):
        for s in range(n):
            g = 0.3 / r1; off = (i % 2) * 0.5
            sect(r0, r1, (s + off) / n * TAU + g, (s + 1 + off) / n * TAU - g, max(1, sg // n // (1 if not low else 1)), var(rnd, (ST1, ST2, ST1, ST3)[rnd.randrange(4)], 0.06))
    # the inlaid band (gold-brown wedges) and the centre: a sun disc with sixteen rays, set flush
    for s in range(12 if low else 24): sect(58.2, 62.0, s / (12 if low else 24) * TAU + 0.006, (s + 1) / (12 if low else 24) * TAU - 0.006, 2, hx("#8A5A34") if s % 2 else hx("#B08A54"))
    sect(0.0, 6.2, 0, TAU, 12 if low else 24, hx("#B08A54"))
    n = 8 if low else 16
    for s in range(n):
        a = s / n * TAU; h = TAU / n
        sect(6.5, 12.8, a + 0.012, a + h - 0.012, 2, hx("#9A4A2C") if s % 2 else ST3)


manifest = {"tool": "blender " + bpy.app.version_string, "script": "tools/colosseum_plus/assets/make_library_models_cpcmod1.py", "seed": SEED, "assets": {}}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    reset()
    try: fn()
    except Exception as ex:
        import traceback; traceback.print_exc(); print("FAILED", name, ex); continue
    for nm, p, tris in export_parts(name): manifest["assets"][nm] = {"faces": tris, "bytes": os.path.getsize(p)}
print("DONE", len(manifest["assets"]), "files,", sum(a["bytes"] for a in manifest["assets"].values()) // 1024, "KB")
