# COLOSSEUM+ asset library (OC1, 2026-12-31; user: "revamp the oceans ... Make new models and revamp some of the ones we have already to go
# with the underwater and sea areas"): ORIGINAL sea-side models (no disc data, no game art; every shape and texture generated here).
#   NEW (z = 0 is the water's level; what floats or stands in the sea reaches below it):
#     dive_buoy, channel_marker, sea_stack, sea_arch, sea_rocks, reef_top, sandbar, fishing_boat, raft, drift_crates, net_floats,
#     beacon, gull_post, drift_log, kelp_mat
#   REMADE (same ids, origin, footprint and height as the old ones): rowboat, harbour_lamp, coast_cliff,
#     reeds, shore_life, dry_grass, the Isles' rock_stack, rock_arch, reef_rock, driftwood, tide_pool_rock, shells (barnacle_rock, coral_rock, anchor: make_library_models_uw1.py)
# Helpers = make_library_models_rt1.py's and _fos1.py's (carve, tex_rock, lathe, log, tube, preview). Fronts face -Y.
#   blender.exe -b --factory-startup --python make_library_models_oc1.py -- <outdir> [name,name,...]
import os, sys
_h3 = os.path.dirname(os.path.abspath(__file__))
_s3 = open(os.path.join(_h3, "make_library_models_fos1.py"), encoding="utf-8").read()
exec(_s3.split("def shell(B, c, nrm")[0].replace("make_library_models_fos1.py", "make_library_models_oc1.py"))
_RUN = _s2.split("# ---- run ---", 1)[1].split("\n", 1)[1].replace("make_library_models_rt1.py", "make_library_models_oc1.py").replace("library_rt1_manifest", "library_oc1_manifest")
MODELS.clear()
SEEDRT = 9301
STONE, STONE2, STONE3 = hx("#C2A17E"), hx("#96765A"), hx("#D9BE9C")
WEED, WEED2, WET = (0.30, 0.36, 0.16, 1), (0.20, 0.27, 0.13, 1), (0.42, 0.40, 0.36, 1)
GUANO = (1.35, 1.38, 1.40, 1)
WOODC, WOODD, ROPE, IRON = hx("#A88A68"), hx("#6A5442"), hx("#C9B083"), hx("#4C4A4A")
REDP, ORANGE, CREAM, TEAL = hx("#B8452E"), hx("#D8702E"), hx("#E8DCC0"), hx("#3E8C8A")


# carve() lays beds of one height: on a tall stack they read like stacked discs. carve_v: the beds swell from 4 to 17 u, tilt a little, fade
# in and out round the rock, and upright joints and a few real ledges break them.
_cv = _s2[_s2.index("def carve("):_s2.index("def add(B, V, F")].replace("def carve(", "def carve_v(")
_a = _cv.index("        w = noise.noise(p * 0.035"); _b = _cv.index("        big = noise.noise(p * 0.055", _a)
_cv = _cv[:_a] + """        w = noise.noise(p * 0.030 + Vector((seed, 0, 0))) * 7 + 0.10 * p.x - 0.05 * p.y
        zz = p.z + w; bed = zz / 10.5 + 1.15 * noise.noise(Vector((seed * 1.7, 0.3, zz * 0.040))) + 0.40 * noise.noise(Vector((3.1, seed, zz * 0.105)))
        fr = bed - math.floor(bed); kb = math.floor(bed)
        here = max(0.0, min(1.25, 0.55 + 1.5 * noise.noise(Vector((p.x * 0.040 + kb * 3.7, p.y * 0.040, seed + kb * 1.3)))))
        ledge = ((0.5 - fr) * 1.5 if fr > 0.12 else 1.2 * fr / 0.12 - 0.4) * here
        shelf = 7.0 * max(0.0, noise.noise(Vector((p.x * 0.028 + 9, p.y * 0.028, zz * 0.05 + seed))) - 0.22)
        ledge += shelf * (0.6 if fr > 0.5 else 0.2)
""" + _cv[_b:]
_cv = _cv.replace("cr = -2.2 * max(0.0, 1 - abs(crack) / 0.07)", "cr = -4.2 * max(0.0, 1 - abs(crack) / 0.10) * (0.5 + 0.5 * math.sin(p.z * 0.09 + seed + crack * 20) ** 2)").replace("p.y * 0.11, p.z * 0.02 + seed", "p.y * 0.11, p.z * 0.008 + seed")
exec(_cv)


def lerp4(a, b, t): return tuple(a[k] * (1 - t) + b[k] * t for k in range(4))


def shore_shade(top=1e9, wl=0.0, h=7.0, guano=True, k0=0.0):
    """the sea's marks on a rock: drowned and dark, a ragged olive weed line, a pale salt band, birds' white on the crown"""
    def f(p, n):
        w = 1.6 * noise.noise(Vector((p.x * 0.16 + k0, p.y * 0.16, p.z * 0.1))) + 0.8 * noise.noise(Vector((p.x * 0.5, p.y * 0.5, k0)))
        z = p.z - wl + w * h * 0.22
        if z < 0: return (0.24, 0.27, 0.24, 1)
        if z < h * 0.55: return lerp4(WEED2, WEED, max(0.0, min(1.0, z / (h * 0.5))))
        if z < h: return lerp4(WET, (0.72, 0.70, 0.66, 1), (z / h - 0.55) / 0.45)
        if guano and n.z > 0.55 and p.z > top * 0.72 + w * 2: return GUANO
        g = 1.0 + 0.10 * w * 0.5
        return (g, g, g, 1)
    return f


def rock_mass(B, blobs, s, tris, seed, mi, shade, voxel=2.0, disp=1.0, floor=None, uvs=0.03, off=(0, 0, 0)):
    """carve() works on big rock: small ones are carved s times as large and shrunk"""
    V, F = carve([((c[0] * s, c[1] * s, c[2] * s), (r[0] * s, r[1] * s, r[2] * s)) for c, r in blobs], voxel, tris, disp, None, seed, (floor if floor is not None else -1e4) * s + 5)
    return add(B, [Vector((v.x / s + off[0], v.y / s + off[1], v.z / s + off[2])) for v in V], F, mi, shade, uvs)


def barnacles(B, fs, n, rnd, mi, z0, z1, r=(0.25, 0.6), col=hx("#E6DCCB")):
    pick = [f for f in fs if f.is_valid and z0 < f.calc_center_median().z < z1 and f.normal.z > -0.3]
    if not pick: return
    for _ in range(n):
        f = rnd.choice(pick); p = f.calc_center_median(); q = Vector((0, 0, 1)).rotation_difference(f.normal); R = rnd.uniform(*r); H = R * rnd.uniform(0.7, 1.2)
        jx, jy = rnd.uniform(-1, 1) * R * 2, rnd.uniform(-1, 1) * R * 2
        lo = [B.bm.verts.new(p + q @ Vector((jx + math.cos(i / 6 * tau) * R, jy + math.sin(i / 6 * tau) * R, -0.1 * R))) for i in range(6)]
        hi = [B.bm.verts.new(p + q @ Vector((jx + math.cos(i / 6 * tau) * R * 0.45, jy + math.sin(i / 6 * tau) * R * 0.45, H))) for i in range(6)]
        for i in range(6):
            g = B.bm.faces.new([lo[i], lo[(i + 1) % 6], hi[(i + 1) % 6], hi[i]]); g.material_index = mi; B.facecol[g] = col if i % 2 else lerp4(col, WOODD, 0.18)
            for l in g.loops: l[B.uv].uv = (0.5, 0.5)
        g = B.bm.faces.new(hi); g.material_index = mi; B.facecol[g] = hx("#4A4038")
        for l in g.loops: l[B.uv].uv = (0.5, 0.5)


def ribbon(B, pts, w, col, mi, up=Vector((0, 0, 1))):
    """a two-sided strip along pts, width w(t)"""
    prev = None; n = len(pts)
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized(); s = d.cross(up)
        s = s.normalized() if s.length > 1e-3 else Vector((1, 0, 0)); ww = w(i / (n - 1)) if callable(w) else w
        a, b = p + s * ww, p - s * ww
        if prev:
            for q in ([prev[0], prev[1], b, a], [a, b, prev[1], prev[0]]):
                f = B.quad([tuple(v) for v in q], col(i / (n - 1)) if callable(col) else col, mi); f.smooth = True
        prev = (a, b)


def weed_strands(B, n, rnd, place, mi, L=(3, 7), w=0.7):
    for _ in range(n):
        p, out = place(); l = rnd.uniform(*L); g = rnd.uniform(0.7, 1.15); c0 = (0.36 * g, 0.40 * g, 0.16 * g, 1); c1 = (0.18 * g, 0.24 * g, 0.10 * g, 1); k = rnd.uniform(0, 9)
        pts = [p + out * (0.4 + 0.5 * math.sin(t * 3 + k)) + Vector((math.sin(t * 5 + k) * 0.5, math.cos(t * 4 + k) * 0.4, -l * t)) for t in (0, 0.25, 0.5, 0.75, 1.0)]
        ribbon(B, pts, lambda t: w * (1 - 0.75 * t), lambda t: lerp4(c0, c1, t), mi, up=out)


def rope(B, pts, r, mi, col=ROPE, seg=5): tube(B, [Vector(p) for p in pts], [r] * len(pts), seg, lambda i: col if i % 2 else lerp4(col, WOODD, 0.28), mi)


def tex_grain(name, a, b, c, seed, w=128, h=128):
    """weathered drift wood: long wavering fibres, silver on the ridges, dark splits and knots"""
    img = bpy.data.images.new(name, w, h, alpha=False); px = [0.0] * (w * h * 4); rnd = random.Random(seed); kn = [(rnd.random(), rnd.random(), rnd.uniform(0.03, 0.06)) for _ in range(5)]
    for y in range(h):
        for x in range(w):
            u, v = x / w, y / h; q = 0.0; dark = 0.0
            for kx, ky, kr in kn:
                dx = min(abs(u - kx), 1 - abs(u - kx)); dy = min(abs(v - ky), 1 - abs(v - ky)) * 0.45; d = math.hypot(dx, dy); q += 0.9 * math.exp(-(d / kr) ** 2); dark = max(dark, 1 - d / (kr * 0.45))
            cu, su, cv, sv = math.cos(u * tau), math.sin(u * tau), math.cos(v * tau), math.sin(v * tau)
            n0 = noise.noise(Vector((cu * 1.1 + sv * 0.5, su * 1.1, cv * 0.5 + seed))); n1 = noise.noise(Vector((cu * 7.5 + q + sv * 0.45, su * 7.5 + n0, cv * 0.45 + seed))); n2 = noise.noise(Vector((cu * 19 + q * 2, su * 19, cv * 0.8 + sv * 0.8 + seed)))
            t = max(0.0, min(1.0, 0.5 + 0.9 * n1 + 0.35 * n2)); m = 0.25 * max(0, n0); split = max(0.0, 1 - abs(n1 + 0.12 * n0) / 0.05) * (1 if n0 > -0.05 else 0.25)
            g = (1 - 0.62 * split) * (1 - 0.55 * max(0.0, dark)) * (0.94 + 0.16 * n2); i = (y * w + x) * 4
            for k in range(3): px[i + k] = max(0.0, min(1.0, ((a[k] * t + b[k] * (1 - t)) * (1 - m) + c[k] * m) * g))
            px[i + 3] = 1.0
    img.pixels = px; img.pack(); return img


def trunk(B, pts, rad, seg, mi, seed=0, per=26.0, steps=7):
    """a bole along pts: bent, grooved along its length, swollen at knots, the grain wound a little round it; its ends broken off"""
    P = [Vector(p) for p in pts]; C, R = [], []
    for i in range(len(P) - 1):
        p0, p1, p2, p3 = P[max(0, i - 1)], P[i], P[i + 1], P[min(len(P) - 1, i + 2)]
        for k in range(steps):
            t = k / steps; C.append(0.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3)); R.append(rad[i] + (rad[i + 1] - rad[i]) * t)
    C.append(P[-1]); R.append(rad[-1]); rings = []; L = 0.0; lens = []; up = Vector((0.11, 0.23, 0.97))
    for i, p in enumerate(C):
        d = (C[min(i + 1, len(C) - 1)] - C[max(i - 1, 0)]).normalized(); a = d.cross(up)
        a = a.normalized() if a.length > 0.05 else d.cross(Vector((1, 0, 0))).normalized()
        b = d.cross(a).normalized(); L += (p - C[i - 1]).length if i else 0; lens.append(L); ring = []
        for k in range(seg):
            an = k / seg * tau; tw = an + L * 0.018
            gv = 1 + 0.13 * noise.noise(Vector((math.cos(tw) * 2.2 + seed, math.sin(tw) * 2.2, L * 0.035))) + 0.10 * noise.noise(Vector((math.cos(an) * 1.1, math.sin(an) * 1.1 + seed, L * 0.16))) - 0.16 * max(0.0, 1 - abs(noise.noise(Vector((math.cos(tw) * 1.7, math.sin(tw) * 1.7 + seed, L * 0.012)))) / 0.09)
            j = 0.35 * R[i] * noise.noise(Vector((k * 0.9 + seed, i, 1))) if i in (0, len(C) - 1) else 0.0
            ring.append(B.bm.verts.new(p + (a * math.cos(an) + b * math.sin(an)) * R[i] * gv + d * j))
        rings.append(ring)
    for i in range(len(rings) - 1):
        for k in range(seg):
            f = B.bm.faces.new([rings[i][k], rings[i][(k + 1) % seg], rings[i + 1][(k + 1) % seg], rings[i + 1][k]]); f.smooth = True; f.material_index = mi; B.facecol[f] = WHITE
            for l, (u, v) in zip(f.loops, ((k, i), (k + 1, i), (k + 1, i + 1), (k, i + 1))): l[B.uv].uv = (u / seg, lens[v] / per)
    for ring, c in ((rings[0][::-1], C[0]), (rings[-1], C[-1])):
        f = B.bm.faces.new(ring); f.material_index = mi; B.facecol[f] = (0.62, 0.56, 0.48, 1)
        for l in f.loops: l[B.uv].uv = (0.5 + (l.vert.co.y - c.y) * 0.02, 0.5 + (l.vert.co.z - c.z) * 0.02)


def coil(B, c, R, r, turns, mi, rise=0.0, inner=0.0, seg=6, n=22, col=ROPE):
    N = int(turns * n); pts = []
    for i in range(N + 1):
        t = i / N; a = t * turns * tau; rr = R + (inner - R) * t if inner else R + 0.10 * r * math.sin(a * 2.3)
        pts.append((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr, c[2] + rise * t + r * 0.12 * math.sin(a * 3)))
    rope(B, pts, r, mi, col, seg)


def lamp(B, c, s, mi, glow=hx("#FFD890")):
    x, y, z = c
    lathe(B, [(1.5 * s, 0), (1.6 * s, 0.35 * s), (1.2 * s, 0.6 * s)], 10, IRON, mi, c=c)
    lathe(B, [(0.0, 0.5 * s), (0.85 * s, 0.6 * s), (1.0 * s, 1.5 * s), (0.75 * s, 2.5 * s), (0.0, 2.7 * s)], 10, glow, mi, c=c)
    for i in range(6): a = i / 6 * tau; rod(B, (x + math.cos(a) * 1.25 * s, y + math.sin(a) * 1.25 * s, z + 0.5 * s), (x + math.cos(a) * 1.25 * s, y + math.sin(a) * 1.25 * s, z + 2.8 * s), 0.11 * s, 4, IRON, mi)
    torus(B, (x, y, z + 1.7 * s), 1.27 * s, 0.10 * s, 12, 4, IRON, mi)
    lathe(B, [(1.6 * s, 2.75 * s), (1.7 * s, 2.9 * s), (0.9 * s, 3.5 * s), (0.25 * s, 3.8 * s), (0.0, 4.2 * s)], 10, REDP, mi, c=c)


def mats(B, name, rock=False, planks=False, seed=11, tint=None):
    out = []
    if rock: out.append(B.mat(material(name + "_rock", tex_rock(name + "_rock", STONE, STONE2, STONE3, seed))))
    if planks: out.append(B.mat(material(name + "_wood", tex_planks(name + "_wood", hx("#B79A78"), hx("#5C4836"), seed=seed, boards=4))))
    out.append(B.mat(material(name + "_vc"))); return out


# ---- new: what floats --------------------------------------------------------------------------------------------------------
@model
def lib_dive_buoy_oc1():
    """a divers' buoy: a rust-red float with a white band, a bumper of rope, a cage lamp on a lattice, a rag of a dive flag"""
    B = Builder(); (mi,) = mats(B, "oc1_dbuoy"); rnd = random.Random(1)
    def paint(i, k):
        g = 0.88 + 0.16 * noise.noise(Vector((i * 0.8, k * 1.3, 2)))
        c = CREAM if k in (4, 5) else REDP
        if k < 2: c = lerp4(WEED, REDP, 0.25)
        if noise.noise(Vector((i * 1.7, k * 0.9, 7))) > 0.33: c = lerp4(c, hx("#7A4A30"), 0.55)
        return tuple(c[j] * g for j in range(3)) + (1,)
    lathe(B, [(0, -5.5), (2.6, -5.2), (4.6, -3.0), (5.4, -0.2), (5.5, 1.6), (5.3, 3.0), (4.7, 4.2), (3.4, 5.0), (0, 5.3)], 20, paint, mi)
    torus(B, (0, 0, 0.9), 5.55, 0.42, 24, 6, ROPE, mi)
    for i in range(8): a = i / 8 * tau; torus(B, tuple(pol(a, 5.6, 0.9)), 0.52, 0.16, 7, 4, IRON, mi, axis=tuple(Vector((-math.sin(a), math.cos(a), 0))))
    for i in range(4):   # the lattice
        a = i / 4 * tau + 0.4; b = (i + 1) / 4 * tau + 0.4
        rod(B, pol(a, 3.0, 4.8), pol(a, 1.3, 19), 0.26, 5, IRON, mi)
        for z0, z1 in ((6, 10), (10, 14), (14, 18)):
            r0, r1 = 3.0 - 1.7 * (z0 - 4.8) / 14.2, 3.0 - 1.7 * (z1 - 4.8) / 14.2
            rod(B, pol(a, r0, z0), pol(b, r1, z1), 0.13, 4, IRON, mi)
    for z, r in ((10, 2.4), (18.6, 1.5)): torus(B, (0, 0, z), r, 0.17, 14, 4, IRON, mi)
    lathe(B, [(0, 19.0), (2.0, 19.0), (2.0, 19.5), (0, 19.5)], 12, IRON, mi)
    lamp(B, (0, 0, 19.4), 1.35, mi)
    rod(B, (1.7, 0, 11), (3.4, 0, 23.5), 0.17, 5, WOODC, mi)   # the flag: red, a pale slash, torn at its end
    n = 14
    def FP(u, v): return (3.0 + 0.4 * v + u * 8.2, math.sin(u * 4.2 + v) * 0.9 * u, 17.2 + v * 5.6 - 0.9 * u * u)
    for i in range(n):   # one clean pale band from the top of the pole to the far lower corner
        u0, u1 = i / n, (i + 1) / n; cut = lambda u: (max(0.0, min(1.0, 0.86 - u)), max(0.0, min(1.0, 1.14 - u)))
        (a0, b0), (a1, b1) = cut(u0), cut(u1)
        for lo0, hi0, lo1, hi1, c in ((0, a0, 0, a1, REDP), (a0, b0, a1, b1, CREAM), (b0, 1, b1, 1, REDP)):
            if (hi0 - lo0) + (hi1 - lo1) < 1e-4: continue
            for k in range(3):
                q = [FP(u0, lo0 + (hi0 - lo0) * k / 3), FP(u1, lo1 + (hi1 - lo1) * k / 3), FP(u1, lo1 + (hi1 - lo1) * (k + 1) / 3), FP(u0, lo0 + (hi0 - lo0) * (k + 1) / 3)]
                for o in (q, q[::-1]): B.quad(o, c, mi).smooth = True
    weed_strands(B, 16, rnd, lambda: (lambda a: (pol(a, 5.1, -0.8), Vector((math.cos(a), math.sin(a), 0))))(rnd.uniform(0, tau)), mi, (2, 4), 0.5)
    B.finish("lib_dive_buoy_oc1", ao=0.18, top=0.25)


@model
def lib_channel_marker_oc1():
    """a channel marker: four braced timber piles, a railed grating, a striped post with a ball and a lamp"""
    B = Builder(); wood, mi = mats(B, "oc1_marker", planks=True, seed=5); rnd = random.Random(2)
    for sx in (-1, 1):
        for sy in (-1, 1):
            log(B, (sx * 7.5, sy * 7.5, -16), (sx * 5.2, sy * 5.2, 19), 1.35, wood, rnd, 8, (0.9, 0.88, 0.85, 1))
            lathe(B, [(1.62, -3), (1.75, 0.8), (1.60, 3.2)], 9, WEED2, mi, c=(sx * 6.55, sy * 6.55, 0))
            torus(B, (sx * 5.75, sy * 5.75, 11), 1.5, 0.25, 9, 4, IRON, mi)
    for s in (-1, 1):
        for a, b in (((-6.4, s * 6.4, 2), (5.6, s * 5.6, 14)), ((6.4, s * 6.4, 2), (-5.6, s * 5.6, 14)), ((s * 6.4, -6.4, 3), (s * 5.6, 5.6, 15))): log(B, a, b, 0.6, wood, rnd, 6)
    for i in range(7): bx(B, (0, -6.6 + i * 2.2, 19.6), (15, 1.9, 0.9), (0.95, 0.95, 0.95, 1), wood, bevel=0.15, rot=rnd.uniform(-0.03, 0.03), uvs=0.5)
    P = [(-7, -7), (7, -7), (7, 7), (-7, 7)]
    for x, y in P: rod(B, (x, y, 19.8), (x, y, 26.5), 0.35, 6, IRON, mi)
    for i in range(4):
        if i == 0: continue
        a, b = P[i], P[(i + 1) % 4]; rope(B, [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 26 - 1.3 * math.sin(math.pi * t)) for t in (0, .2, .4, .6, .8, 1)], 0.22, mi)
    lathe(B, [(1.5, 20), (1.4, 26), (1.36, 26), (1.3, 32), (1.26, 32), (1.2, 38), (1.15, 38), (1.1, 43)], 10, lambda i, k: (REDP if (k // 2) % 2 == 0 else CREAM), mi)
    B.blob((0, 0, 42.6), (2.5, 2.5, 2.5), 3, 1.0, REDP, mi, rnd, amp=0.02, flat_bottom=False)
    lamp(B, (0, 0, 46.2), 1.2, mi)
    for k in range(9): rod(B, (-0.9, -8.9 + 0.1 * k, 1.5 + k * 2.1), (0.9, -8.9 + 0.1 * k, 1.5 + k * 2.1), 0.17, 4, IRON, mi)
    for s in (-1, 1): rod(B, (s * 1.0, -9.1, -3), (s * 1.0, -7.4, 22), 0.2, 5, IRON, mi)
    weed_strands(B, 18, rnd, lambda: (lambda s, a: (Vector((s[0] * 6.55, s[1] * 6.55, 1.0)) + pol(a, 1.5, 0), Vector((math.cos(a), math.sin(a), 0))))(rnd.choice(((-1, -1), (1, -1), (1, 1), (-1, 1))), rnd.uniform(0, tau)), mi, (2, 4), 0.5)
    B.finish("lib_channel_marker_oc1", ao=0.22, top=0.25)


# ---- new: rock ---------------------------------------------------------------------------------------------------------------
@model
def lib_sea_stack_oc1():
    """a tall leaning stack, ~118 u over the water: beds and cracks, a smaller brother, a weed line, white crowns with gulls"""
    B = Builder(); rock, mi = mats(B, "oc1_stack", rock=True, seed=21); rnd = random.Random(3)
    bl = [((0, 0, -6), (34, 29, 24)), ((-2, 1, 22), (27, 23, 26)), ((3, 2, 50), (22, 19, 26)), ((6, 0, 78), (19, 17, 22)), ((3, 3, 100), (15, 13, 14)), ((-6, -6, 40), (15, 13, 22)),
          ((38, 12, -4), (17, 14, 18)), ((40, 13, 18), (12, 10, 20)), ((-32, -10, -5), (15, 13, 11)), ((14, -24, -5), (13, 11, 10)), ((-14, 24, -4), (18, 13, 14))]
    V, F = carve_v(bl, 2.3, 3600, 1.05, None, 31, -9)
    fs = add(B, V, F, rock, shore_shade(116, 0, 9, True, 1.0), 0.014)
    barnacles(B, fs, 90, rnd, mi, 1.0, 7.0, (0.4, 0.9))
    for x, y, r in ((-52, 14, 5), (24, -38, 6), (54, -6, 4.5), (-22, -34, 3.5)):
        fs2 = rock_mass(B, [((x, y, -1), (r, r * 0.8, r * 0.8)), ((x + r * 0.7, y + 1, -2), (r * 0.7, r * 0.7, r * 0.5))], 4, 190, int(x) % 90, rock, shore_shade(1e9, 0, 3, False, x), 2.6, 0.8, -5, 0.05)
    B.finish("lib_sea_stack_oc1", ao=0.26, top=0.32)


@model
def lib_sea_arch_oc1():
    """a sea arch: two legs and a worn bridge of rock, ~84 u high, wide enough to ride under"""
    B = Builder(); rock, mi = mats(B, "oc1_arch", rock=True, seed=33); rnd = random.Random(4)
    bl = [((-58, 0, -4), (27, 25, 24)), ((-54, 2, 22), (22, 20, 24)), ((-46, 0, 46), (22, 18, 20)), ((60, 2, -5), (22, 21, 20)), ((56, 0, 18), (17, 16, 22)), ((48, 1, 42), (18, 16, 20)),
          ((-24, 1, 62), (24, 17, 13)), ((4, 0, 69), (24, 16, 11)), ((30, 1, 61), (22, 16, 13)), ((-40, 2, 68), (17, 14, 12)), ((-84, 8, -4), (15, 13, 14)), ((82, -9, -6), (13, 12, 11)), ((-56, -24, -6), (16, 12, 11))]
    V, F = carve_v(bl, 2.4, 4000, 1.05, None, 47, -9)
    fs = add(B, V, F, rock, shore_shade(84, 0, 9, True, 2.0), 0.014)
    barnacles(B, fs, 80, rnd, mi, 1.0, 7.0, (0.4, 0.9))
    B.finish("lib_sea_arch_oc1", ao=0.24, top=0.32)


@model
def lib_sea_rocks_oc1():
    """a cluster of low rocks the swell breaks on, slabs tilted one way, a weed skirt"""
    B = Builder(); rock, mi = mats(B, "oc1_rocks", rock=True, seed=45); rnd = random.Random(5); fs = []
    for i, (x, y, rx, ry, rz) in enumerate(((0, 0, 13, 10, 13), (12, 6, 9, 8, 7), (-14, 5, 9, 7, 8), (-4, -12, 8, 6, 5), (22, -6, 7, 6, 6), (-26, -4, 6, 5, 4), (6, 18, 7, 5, 4), (30, 8, 4, 4, 3))):
        fs += rock_mass(B, [((x, y, -1), (rx, ry, rz)), ((x + rx * 0.4, y - ry * 0.3, rz * 0.35), (rx * 0.55, ry * 0.6, rz * 0.65)), ((x - rx * 0.5, y + ry * 0.4, -2), (rx * 0.6, ry * 0.6, rz * 0.5))], 3, 620 if i < 3 else 260, 60 + i, rock, shore_shade(13, 0, 4.5, i == 0, i * 3.1), 2.4, 0.85, -6, 0.035)
    barnacles(B, fs, 90, rnd, mi, 0.6, 4.5, (0.3, 0.7))
    B.finish("lib_sea_rocks_oc1", ao=0.22, top=0.32)


@model
def lib_reef_top_oc1():
    """a reef's crown just out of the water: a pitted limestone table, brain and branching coral, weed, a tide pool"""
    B = Builder(); rock, mi = mats(B, "oc1_reef", rock=True, seed=57); rnd = random.Random(6)
    fs = rock_mass(B, [((0, 0, -2.5), (30, 20, 5.2)), ((-16, 8, -2.4), (17, 13, 4.6)), ((19, -7, -2.4), (16, 11, 4.9)), ((4, -14, -3), (14, 9, 4)), ((-26, -8, -3), (10, 8, 3.6))], 2.2, 2000, 71, rock, shore_shade(1e9, 0, 2.6, False, 5), 2.3, 0.7, -6, 0.03)
    CP = [hx("#D88A78"), hx("#E0B070"), hx("#B07AA0"), hx("#C8C08A"), hx("#D86A5A")]
    for i in range(22):
        f = rnd.choice([q for q in fs if q.normal.z > 0.6]); p = f.calc_center_median(); r = rnd.uniform(1.1, 2.7); c = CP[i % 5]
        if i % 3 == 0:
            for v in B.blob((p.x, p.y, p.z - r * 0.4), (r, r * 0.9, r * 0.8), 2, 1.0, c, mi, rnd, amp=0.35): pass
        elif i % 3 == 1:
            for k in range(7):
                a = k / 7 * tau + rnd.uniform(-0.3, 0.3); l = r * rnd.uniform(1.0, 1.7); d = Vector((math.cos(a) * 0.55, math.sin(a) * 0.55, 1)).normalized()
                tube(B, [p, p + d * l * 0.5, p + d * l + Vector((math.cos(a) * 0.4, math.sin(a) * 0.4, 0.2))], [0.42, 0.34, 0.26], 5, lambda i2, c=c: c if i2 < 1 else lerp4(c, WHITE, 0.45), mi)
        else:
            for k in range(3): lathe(B, [(0.3, 0), (r * (0.7 + 0.25 * k), 0.5 + 0.55 * k), (r * (0.75 + 0.25 * k), 0.75 + 0.55 * k), (0.2, 0.55 + 0.55 * k)], 9, c, mi, c=(p.x, p.y, p.z))
    weed_strands(B, 40, rnd, lambda: (lambda a: (Vector((math.cos(a) * rnd.uniform(24, 32), math.sin(a) * rnd.uniform(15, 21), 0.8)), Vector((math.cos(a), math.sin(a), 0))))(rnd.uniform(0, tau)), mi, (2, 5), 0.8)
    barnacles(B, fs, 70, rnd, mi, 0.4, 2.6, (0.25, 0.55))
    B.finish("lib_reef_top_oc1", ao=0.16, top=0.32)


@model
def lib_sandbar_oc1():
    """a sandbar: one long low back of pale sand, wet at its hem, ripples, a drift line of wrack and shells, a stranded trunk"""
    B = Builder(); rnd = random.Random(7); name = "oc1_bar"
    sand = B.mat(material(name + "_sand", tex_rock(name + "_sand", hx("#E6CFA4"), hx("#DCC296"), hx("#F0DEBA"), 13))); wood, mi = mats(B, name, planks=True, seed=9)
    X, Y = 78.0, 34.0; SEG, RG = 56, 17; prev = None
    def H(x, y):
        yy = y - 7 * math.sin(x * 0.035); d = math.hypot(x / X, yy / Y) + 0.10 * noise.noise(Vector((x * 0.03, y * 0.05, 4)))
        h = 6.2 * max(-1.3, 1 - d * d * 1.28); return h + 0.28 * math.sin((x * 0.5 + yy * 0.9) + 2 * noise.noise(Vector((x * 0.05, y * 0.05, 1)))) * max(0, min(1, h)) + 0.8 * noise.noise(Vector((x * 0.04, y * 0.07, 9)))
    for r in range(RG + 1):   # rings from the crown out to well under the water: a round, soft hem
        t = r / RG * 1.34; ring = []
        for q in range(1 if r == 0 else SEG):
            an = q / SEG * tau; w = 1 + 0.07 * noise.noise(Vector((math.cos(an) * 1.6, math.sin(an) * 1.6, 3))) * min(1, t); x = math.cos(an) * X * t * w; y = math.sin(an) * Y * t * w + 7 * math.sin(x * 0.035)
            ring.append(B.bm.verts.new((x, y, H(x, y) - 13 * max(0, t - 1.0) ** 2)))
        if prev:
            for q in range(SEG):
                fv = [prev[0], ring[q], ring[(q + 1) % SEG]] if len(prev) == 1 else [prev[q], ring[q], ring[(q + 1) % SEG], prev[(q + 1) % SEG]]
                f = B.bm.faces.new(fv); f.smooth = True; f.material_index = sand; z = f.calc_center_median().z; ww = max(0.0, min(1.0, (z + 0.3) / 2.0)); B.facecol[f] = lerp4((0.62, 0.55, 0.45, 1), (1.04, 1.03, 1.0, 1), ww)
                for l in f.loops: l[B.uv].uv = (l.vert.co.x * 0.022, l.vert.co.y * 0.022)
        prev = ring
    for i in range(60):   # the wrack line
        a = rnd.uniform(0, tau); x, y = math.cos(a) * X * 0.66, math.sin(a) * Y * 0.66 + 7 * math.sin(math.cos(a) * X * 0.66 * 0.035); z = H(x, y) + 0.1; r = rnd.uniform(0.5, 1.5); gg = rnd.uniform(0.6, 1.1)
        if i % 4 == 0: B.blob((x, y, z - 0.3), (r * 0.7, r * 0.55, r * 0.4), 1, 1.0, hx("#F0E4D2"), mi, rnd, amp=0.3)
        else: B.blob((x, y, z - 0.25), (r * 1.7, r * 0.8, 0.35), 1, 1.0, (0.32 * gg, 0.30 * gg, 0.14 * gg, 1), mi, rnd, amp=0.6)
    log(B, (-24, 4, H(-24, 4) + 0.9), (6, -5, H(6, -5) + 1.4), 2.0, wood, rnd, 9, (1.0, 0.97, 0.92, 1)); log(B, (-6, -1, 7), (-2, 7, 12), 0.8, wood, rnd, 7, (1, 0.97, 0.92, 1)); log(B, (-14, 1.5, 7), (-20, 8, 11), 0.7, wood, rnd, 6, (1, 0.97, 0.92, 1))
    B.finish("lib_sandbar_oc1", ao=0.10, top=0.32)


# ---- new: boats and drift ----------------------------------------------------------------------------------------------------
def hull(B, sec, L, wood, mi, col, inside, strakes=6, thick=0.7):
    """a planked hull: sec(t) -> (half width, sheer z, keel z), t = 0 stern .. 1 bow, along x; built inside and out"""
    n = 18; out, inn = [], []
    for i in range(n + 1):
        t = i / n; hw, zs, zk = sec(t); x = (t - 0.5) * L; ro, ri = [], []
        for k in range(-strakes, strakes + 1):
            u = abs(k) / strakes; y = (1 if k > 0 else -1) * hw * (math.sin(u * math.pi / 2) ** 0.72) if k else 0; z = zk + (zs - zk) * (u ** 1.9)
            lap = 0.10 * (abs(k) % 2)
            ro.append((x + (2.0 * (zs - zk) / 10 * (u - 0.2) if t > 0.9 else 0), y * (1 + lap * 0.12), z)); ri.append((x, y * max(0.05, 1 - thick / max(hw, 0.8)), min(zs, z + thick)))
        out.append([B.bm.verts.new(p) for p in ro]); inn.append([B.bm.verts.new(p) for p in ri])
    def sheet(R, c, flip):
        for i in range(n):
            for k in range(2 * strakes):
                q = [R[i][k], R[i + 1][k], R[i + 1][k + 1], R[i][k + 1]]
                try: f = B.bm.faces.new(q[::-1] if flip else q)
                except ValueError: continue
                f.material_index = wood; f.smooth = False; kk = abs(k + 0.5 - strakes); B.facecol[f] = c(i / n, kk / strakes)
                for l, (a, b) in zip(f.loops, ((i, k), (i + 1, k), (i + 1, k + 1), (i, k + 1)) if not flip else ((i, k + 1), (i + 1, k + 1), (i + 1, k), (i, k))): l[B.uv].uv = (a * 0.33, b * 0.25)
    sheet(out, col, False); sheet(inn, inside, True)
    for k0 in (0, 2 * strakes):
        for i in range(n):
            q = [out[i][k0], out[i + 1][k0], inn[i + 1][k0], inn[i][k0]]
            f = B.bm.faces.new(q if k0 else q[::-1]); f.material_index = wood; B.facecol[f] = WOODD
            for l in f.loops: l[B.uv].uv = (0.5, 0.5)
    for R, fl in ((out[0], False),):
        f = B.bm.faces.new(R if fl else R[::-1]); f.material_index = wood; B.facecol[f] = col(0, 0.5)
        for l in f.loops: l[B.uv].uv = (l.vert.co.y * 0.03, l.vert.co.z * 0.03)
        f = B.bm.faces.new(inn[0]); f.material_index = wood; B.facecol[f] = inside(0, 0.5)
        for l in f.loops: l[B.uv].uv = (l.vert.co.y * 0.03, l.vert.co.z * 0.03)
    for s in (-1, 1): tube(B, [Vector((out[i][0 if s < 0 else -1].co.x, out[i][0 if s < 0 else -1].co.y, out[i][0].co.z + 0.15)) for i in range(n + 1)], [0.42 * min(1, thick * 1.2)] * (n + 1), 5, WOODD, mi)


@model
def lib_fishing_boat_oc1():
    """a small Orre fishing boat, ~66 u: planked hull in worn teal, a wheelhouse, a mast and boom with nets, tyres, floats, crates"""
    B = Builder(); wood, mi = mats(B, "oc1_boat", planks=True, seed=17); rnd = random.Random(8); L = 66
    def sec(t):
        w = 10.5 * (math.sin(math.pi * min(1, 0.30 + t * 0.70)) ** 0.62) if t < 0.97 else 0.9
        return max(0.7, w), 7.2 + 7.5 * max(0, t - 0.45) ** 1.6 * 2.2 + 1.4 * (0.5 - t if t < 0.5 else 0), -5.5 + 5.0 * max(0, t - 0.72) ** 1.4 * 4
    def paint(t, u):
        c = (0.46, 0.78, 0.74, 1) if u > 0.50 else (0.80, 0.42, 0.32, 1)
        if u > 0.86: c = (1.05, 1.0, 0.88, 1)
        if noise.noise(Vector((t * 14, u * 5, 2))) > 0.28: c = lerp4(c, (0.72, 0.62, 0.50, 1), 0.7)
        return c
    hull(B, sec, L, wood, mi, paint, lambda t, u: (0.62, 0.56, 0.48, 1), 7, 0.8)
    for i in range(20):   # the deck
        t0 = (i + 0.2) / 21; hw = sec(t0)[0] - 1.0; bx(B, ((t0 - 0.5) * L, 0, 4.0), (L / 21 - 0.12, hw * 2, 0.6), (0.94, 0.90, 0.84, 1), wood, bevel=0.08, uvs=0.4)
    def pane(x0, x1, y0, y1, z0, z1, c):
        bx(B, ((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, y1 - y0, z1 - z0), c, mi, bevel=0.12)
    CR = (1.0, 0.95, 0.84, 1)
    bx(B, (-10, 0, 8.6), (17, 11.5, 9), CR, wood, bevel=0.5, uvs=0.5); bx(B, (-9, 0, 17.4), (14.5, 10.6, 9), CR, wood, bevel=0.5, uvs=0.5)
    GL = hx("#2C4A56")
    for y in (-3.3, 0, 3.3): pane(-1.95, -1.5, y - 1.35, y + 1.35, 15.4, 20.0, GL)
    for s in (-1, 1):
        for x in (-13.0, -7.6, -3.6): pane(x - 1.5, x + 1.5, s * 5.2 - 0.25, s * 5.2 + 0.25, 15.4, 19.8, GL)
        lathe(B, [(0, 0), (1.35, 0.0), (1.35, 0.4), (0, 0.4)], 12, GL, mi, c=(-12, 0, 0)) if False else None
    pane(-18.7, -18.2, -1.6, 1.8, 4.6, 12.2, hx("#7A5038"))
    bx(B, (-9, 0, 22.4), (17, 13, 0.9), hx("#B8452E"), mi, bevel=0.3); bx(B, (-9, 0, 23.0), (13, 9, 0.6), hx("#9C3A28"), mi, bevel=0.2)
    lathe(B, [(1.3, 0), (1.25, 6), (1.6, 6.2), (1.6, 7.4), (1.1, 7.5), (1.0, 6.4)], 10, lambda i, k: hx("#2E2C2C") if k >= 2 else REDP, mi, c=(-14, 3.2, 23.2))
    log(B, (6, 0, 4), (6, 0, 46), 0.95, wood, rnd, 9); log(B, (6.4, 0, 11), (28, 0, 30), 0.6, wood, rnd, 7); log(B, (6, -6, 35), (6, 6, 35), 0.45, wood, rnd, 6)
    lamp(B, (6, 0, 46), 1.1, mi)
    for a, b in (((6, 0, 44), (31, 0, 14)), ((6, 0, 44), (-30, 0, 9)), ((6, 0, 40), (28, 0, 30)), ((6, 6, 35), (2, 9.6, 8)), ((6, -6, 35), (2, -9.6, 8))): rod(B, a, b, 0.13, 4, hx("#6A6258"), mi)
    N = 9   # the net hung from the boom: a mesh you can see through
    def NP(i, k): x = 9 + 17 * i / N; zt = 11 + (x - 6.4) / 21.6 * 19; u = k / 7; return Vector((x + 0.6 * math.sin(k * 1.3), 1.6 * math.sin(i * 1.1 + k * 0.7) * u, zt - u * (zt - 7.2) * (0.86 + 0.12 * math.sin(i * 2))))
    for i in range(N + 1): tube(B, [NP(i, k) for k in range(8)], [0.10] * 8, 3, hx("#5F7A62"), mi)
    for k in range(1, 8): tube(B, [NP(i, k) for i in range(N + 1)], [0.10] * (N + 1), 3, hx("#5F7A62"), mi)
    for i in range(N + 1): B.blob(tuple(NP(i, 7) - Vector((0, 0, 0.6))), (0.75, 0.75, 0.75), 1, 1.0, ORANGE, mi, rnd, amp=0.05, flat_bottom=False)
    for s in (-1, 1):
        for x in (-20, -6, 9): torus(B, (x, s * (sec(x / L + 0.5)[0] + 0.7), 4.0), 1.9, 0.72, 12, 6, hx("#2A2A2C"), mi, axis=(0, 1, 0))
    bx(B, (-25, 3.6, 6.2), (6, 4.6, 3.8), (1, 1, 1, 1), wood, bevel=0.2, rot=0.15, uvs=0.4); bx(B, (-26, -3.4, 5.9), (5.2, 4.4, 3.2), (0.9, 0.95, 1, 1), wood, bevel=0.2, rot=-0.2, uvs=0.4)
    coil(B, (17, -3.0, 4.7), 2.1, 0.36, 3.6, mi, rise=1.0)
    lathe(B, [(1.7, 0), (2.0, 1.2), (2.0, 3.2), (1.7, 4.4), (0, 4.4)], 12, lambda i, k: TEAL if k != 1 else IRON, mi, c=(15, 3.6, 4.3))
    B.finish("lib_fishing_boat_oc1", ao=0.18, top=0.26)


@model
def lib_raft_oc1():
    """a castaway's raft: seven lashed trunks, cross poles, a patched sail, a cask, a lantern"""
    B = Builder(); wood, mi = mats(B, "oc1_raft", planks=True, seed=23); rnd = random.Random(9)
    for i in range(7): y = (i - 3) * 3.6; e = rnd.uniform(-2, 2); log(B, (-15 + e, y, -0.2 + rnd.uniform(-0.2, 0.2)), (15 + e * 0.4, y + rnd.uniform(-0.4, 0.4), -0.2), 1.95, wood, rnd, 9, (1, 0.96, 0.9, 1))
    for x in (-10, 0, 10): log(B, (x, -13, 2.1), (x + 0.4, 13, 2.1), 0.9, wood, rnd, 7, (0.9, 0.86, 0.8, 1))
    for x in (-10, 0, 10):
        for i in range(7): torus(B, (x + 0.2, (i - 3) * 3.6 + 0.9, 1.7), 1.45, 0.24, 8, 4, ROPE, mi, axis=(0.3, 1, 0))
    log(B, (0, 0, 1), (0.8, 0, 31), 0.8, wood, rnd, 8); log(B, (0.7, -9.5, 27), (0.7, 9.5, 28), 0.5, wood, rnd, 6)
    n = 8
    def S(u, v): return (1.2 + 3.4 * math.sin(math.pi * v) * (0.6 + 0.4 * math.sin(math.pi * u)), (u - 0.5) * 17, 27.4 + 1.0 * u - v * (17 + 1.5 * math.sin(u * 9)))
    for i in range(n):
        for k in range(n):
            pts = [S(i / n, k / n), S((i + 1) / n, k / n), S((i + 1) / n, (k + 1) / n), S(i / n, (k + 1) / n)]; patch = (i, k) in ((2, 3), (2, 4), (3, 3), (3, 4), (6, 5), (6, 6))
            c = hx("#B8603A") if patch else lerp4(hx("#E4D6B6"), hx("#BFA982"), 0.5 + 0.5 * noise.noise(Vector((i * 0.7, k * 0.7, 3))))
            for q in (pts, pts[::-1]): B.quad(q, c, mi).smooth = True
    for a, b in (((0.6, 0, 30), (-14, 0, 2)), ((0.6, 0, 30), (14, 10, 2)), ((1.0, -8.5, 10), (11, -11, 2.4)), ((1.0, 8.5, 10), (11, 11, 2.4))): rod(B, a, b, 0.14, 4, ROPE, mi)
    lathe(B, [(1.6, 0), (2.1, 1.6), (2.1, 3.6), (1.6, 5.2), (0, 5.2)], 12, lambda i, k: hx("#7A5638") if k != 1 else IRON, mi, c=(-7, -6, 2.4)); lamp(B, (-8, 6, 2.6), 1.0, mi); coil(B, (8, 5, 2.7), 2.0, 0.34, 3, mi, rise=0.9)
    B.finish("lib_raft_oc1", ao=0.16, top=0.28)


@model
def lib_drift_crates_oc1():
    """lost cargo adrift: two slatted crates awash and tilted, a cask, a plank, a net dragging its floats"""
    B = Builder(); wood, mi = mats(B, "oc1_crates", planks=True, seed=29); rnd = random.Random(10)
    def crate(c, s, tilt, yaw, k):
        q = Matrix.Rotation(yaw, 4, "Z") @ Matrix.Rotation(tilt[0], 4, "X") @ Matrix.Rotation(tilt[1], 4, "Y"); i0 = len(B.bm.verts); B.bm.verts.ensure_lookup_table(); old = set(B.bm.verts)
        for a in range(4):
            for sd in (-1, 1):
                o = (-0.75 + a * 0.5) * s
                bx(B, (o, sd * s, 0), (0.46 * s, 0.14 * s, 2 * s), (1, 1, 1, 1), wood, bevel=0.05, uvs=0.3); bx(B, (sd * s, o, 0), (0.14 * s, 0.46 * s, 2 * s), (0.93, 0.93, 0.93, 1), wood, bevel=0.05, uvs=0.3); bx(B, (o, 0, sd * s), (0.46 * s, 2 * s, 0.14 * s), (1, 1, 1, 1), wood, bevel=0.05, uvs=0.3)
        for sx in (-1, 1):
            for sy in (-1, 1): bx(B, (sx * s, sy * s, 0), (0.3 * s, 0.3 * s, 2.2 * s), (0.72, 0.7, 0.68, 1), wood, bevel=0.06, uvs=0.3)
            for sz in (-1, 1): bx(B, (sx * s, 0, sz * s), (0.3 * s, 2.1 * s, 0.3 * s), (0.72, 0.7, 0.68, 1), wood, bevel=0.06, uvs=0.3); bx(B, (0, sx * s, sz * s), (2.1 * s, 0.3 * s, 0.3 * s), (0.72, 0.7, 0.68, 1), wood, bevel=0.06, uvs=0.3)
        for v in B.bm.verts:
            if v not in old: v.co = (q @ v.co.to_4d()).to_3d() + Vector(c)
    crate((-7, 1, 0.8), 3.9, (0.32, 0.18), 0.4, 1); crate((6.5, -4.5, -0.4), 3.2, (-0.25, 0.42), 1.1, 2)
    old = set(B.bm.verts); lathe(B, [(0, -4), (1.9, -4), (2.6, -2), (2.75, 0), (2.6, 2), (1.9, 4), (0, 4)], 14, lambda i, k: IRON if k in (1, 4) else hx("#8A6038"), mi)
    for v in B.bm.verts:
        if v not in old: p = v.co.copy(); v.co = Vector((p.z + 5, p.y + 7, p.x + 0.5))
    log(B, (-14, -8, 0.4), (2, -11, 0.5), 0.8, wood, rnd, 7)
    for i in range(9): a = i / 9 * 2.4 - 0.3; p = (math.cos(a) * 13 + 2, math.sin(a) * 11 + 1, 0.2); B.blob(p, (0.95, 0.95, 0.95), 2, 1.0, ORANGE if i % 3 else CREAM, mi, rnd, amp=0.03, flat_bottom=False)
    rope(B, [(math.cos(i / 24 * 2.6 - 0.4) * 13 + 2, math.sin(i / 24 * 2.6 - 0.4) * 11 + 1, 0.4) for i in range(25)], 0.2, mi)
    B.finish("lib_drift_crates_oc1", ao=0.16, top=0.3)


@model
def lib_net_floats_oc1():
    """a set net: a long bowed line of cork floats between two flagged end floats, mesh just under the water"""
    B = Builder(); (mi,) = mats(B, "oc1_floats"); rnd = random.Random(11); X = 62
    P = lambda t: Vector(((t - 0.5) * 2 * X, 13 * math.sin(math.pi * t) + 2.5 * math.sin(t * 9), 0.3))
    for i in range(23): t = (i + 1) / 24; B.blob(tuple(P(t) - Vector((0, 0, 0.35))), (1.6, 1.15, 1.05), 2, 1.0, (ORANGE, CREAM, REDP)[i % 3], mi, rnd, amp=0.05, flat_bottom=False)
    rope(B, [P(i / 60) + Vector((0, 0, 0.35)) for i in range(61)], 0.24, mi)
    for i in range(31): t = i / 30; tube(B, [P(t), P(t) + Vector((0.6, 0.8, -3)), P(t) + Vector((0.2, 1.6, -6.5))], [0.08] * 3, 3, hx("#4E6A5A"), mi)
    for k in (-2.2, -4.4, -6.4): tube(B, [P(i / 30) + Vector((0.3, -k * 0.24, k)) for i in range(31)], [0.08] * 31, 3, hx("#4E6A5A"), mi)
    for t, c in ((0, REDP), (1, hx("#2E6E8E"))):
        p = P(t); lathe(B, [(0, -2.6), (2.0, -2.2), (3.0, -0.4), (2.9, 1.2), (1.8, 2.5), (0, 2.8)], 14, lambda i, k: CREAM if k == 2 else c, mi, c=tuple(p)); rod(B, p + Vector((0, 0, 2)), p + Vector((0.8, 0, 17)), 0.2, 5, WOODC, mi)
        for i in range(5):
            f = lambda u, v: tuple(p + Vector((0.8 + u * 5.4, math.sin(u * 4) * 0.6, 16.6 - v * 3.8 * (1 - 0.55 * u))))
            pts = [f(i / 5, 0), f((i + 1) / 5, 0), f((i + 1) / 5, 1), f(i / 5, 1)]
            for q in (pts, pts[::-1]): B.quad(q, c, mi).smooth = True
    B.finish("lib_net_floats_oc1", ao=0.12, top=0.3)


@model
def lib_beacon_oc1():
    """a small light on a rock, ~96 u: a coursed round tower in cream and rust, a gallery, a glass lantern under a dome, steps, a store hut"""
    B = Builder(); rock, mi = mats(B, "oc1_beacon", rock=True, seed=61); rnd = random.Random(12)
    V, F = carve_v([((0, 0, -4), (40, 34, 17)), ((-22, 10, -3), (22, 18, 13)), ((24, -8, -4), (22, 18, 13)), ((2, -26, -5), (20, 14, 11)), ((30, 16, -5), (14, 12, 11))], 2.3, 3000, 0.9, None, 91, -8)
    fs = add(B, V, F, rock, shore_shade(1e9, 0, 7, False, 8), 0.016); barnacles(B, fs, 60, rnd, mi, 0.8, 6, (0.4, 0.8))
    z0 = 11.0
    prof = [(17, -4), (17, 2), (15.4, 3)] + [(13.4 - 4.0 * k / 8, 3 + k * 7.0) for k in range(9)] + [(9.6, 60), (12.6, 61), (12.8, 63), (0, 63)]
    def tow(i, k):
        c = REDP if 5 <= k <= 6 or 9 <= k <= 9 else CREAM; g = 0.94 + 0.09 * (((i * 7 + k * 5) % 5) / 4); g *= 0.92 + 0.16 * noise.noise(Vector((i * 0.7, k * 0.8, 3)))
        if k < 2: c = hx("#A89880")
        return tuple(c[j] * g for j in range(3)) + (1,)
    lathe(B, prof, 24, tow, mi, c=(0, 0, z0), smooth=True)
    for k in range(9): torus(B, (0, 0, z0 + 3 + k * 7.0), 13.45 - 0.5 * k, 0.17, 24, 4, hx("#B8A68A"), mi)
    for i in range(16): a = i / 16 * tau; rod(B, pol(a, 12.0, z0 + 63), pol(a, 12.0, z0 + 68.5), 0.22, 4, IRON, mi)
    for z in (65.8, 68.5): torus(B, (0, 0, z0 + z), 12.0, 0.24, 28, 4, IRON, mi)
    lathe(B, [(6.8, 63), (6.8, 65.5), (6.4, 66)], 16, REDP, mi, c=(0, 0, z0)); lathe(B, [(6.0, 66), (6.0, 76)], 12, hx("#FFE2A0"), mi, c=(0, 0, z0), smooth=False)
    for i in range(12): a = i / 12 * tau; rod(B, pol(a, 6.2, z0 + 65.6), pol(a, 6.2, z0 + 76.2), 0.26, 4, IRON, mi)
    torus(B, (0, 0, z0 + 71), 6.2, 0.2, 24, 4, IRON, mi)
    lathe(B, [(7.6, 76), (7.8, 77), (6.4, 79.6), (3.8, 82.2), (1.2, 83.6), (1.1, 85), (0.3, 85.6), (0.25, 89), (0, 89)], 16, REDP, mi, c=(0, 0, z0))
    def door(a, w, h, z, r, c):
        p = pol(a, r, z); t = Vector((-math.sin(a), math.cos(a), 0)); o = Vector((math.cos(a), math.sin(a), 0)); pts = [p - t * w, p + t * w, p + t * w + Vector((0, 0, h))] + [p + t * (w * math.cos(q)) + Vector((0, 0, h + w * math.sin(q))) for q in (0.6, 1.2, 1.9, 2.5)] + [p - t * w + Vector((0, 0, h))]
        for s, d, cc in ((1.28, 0.2, hx("#A89880")), (1.0, 0.5, c)): f = B.bm.faces.new([B.bm.verts.new(p + (v - p) * s + o * d) for v in pts]); f.material_index = mi; B.facecol[f] = cc
    door(-math.pi / 2, 2.6, 7, z0 + 3.2, 13.5, hx("#5E4030"))
    for k, a in enumerate((-math.pi / 2, 0.3, -math.pi * 0.9, -math.pi / 2)): door(a, 1.2, 3.2, z0 + 20 + k * 11, 12.4 - k * 0.79 - 0.35, hx("#24323A"))
    for i in range(7): bx(B, (0, -16 - i * 2.4, z0 + 1.8 - i * 1.55), (8, 2.8, 1.7), hx("#B8A68A"), mi, bevel=0.2)
    bx(B, (24, 8, z0 + 3.4), (15, 12, 9), CREAM, mi, bevel=0.5); 
    for s in (-1, 1): B.quad([(15.4, 8 + s * 7.4, z0 + 7.2), (32.6, 8 + s * 7.4, z0 + 7.2), (32.6, 8, z0 + 12.6), (15.4, 8, z0 + 12.6)][::s], REDP, mi); B.quad([(15.4, 8 + s * 7.4, z0 + 6.8), (32.6, 8 + s * 7.4, z0 + 6.8), (32.6, 8, z0 + 12.2), (15.4, 8, z0 + 12.2)][::-s], hx("#6E3024"), mi)
    for x in (16.6, 31.4): f = B.bm.faces.new([B.bm.verts.new(p) for p in ((x, 2.2, z0 + 7.6), (x, 13.8, z0 + 7.6), (x, 8, z0 + 12.2))]); f.material_index = mi; B.facecol[f] = CREAM
    bx(B, (21, 1.8, z0 + 2.6), (3.6, 0.5, 6.6), hx("#5E4030"), mi, bevel=0.1); bx(B, (28, 1.8, z0 + 4.4), (3, 0.5, 2.8), hx("#24323A"), mi, bevel=0.1)
    B.finish("lib_beacon_oc1", ao=0.18, top=0.28)


@model
def lib_gull_post_oc1():
    """a mooring post out in the water: three trunks leaning together, bound with chain, gulls on top"""
    B = Builder(); wood, mi = mats(B, "oc1_post", planks=True, seed=37); rnd = random.Random(13); tops = []
    for i in range(3):
        a = i / 3 * tau + 0.5; h = (25, 21, 23)[i]; log(B, pol(a, 6.2, -15), pol(a, 1.7, h), 1.75, wood, rnd, 9, (0.92, 0.9, 0.86, 1)); tops.append(pol(a, 1.7, h)); c = pol(a, 4.3, 0)
        lathe(B, [(2.0, -3), (2.15, 0.6), (1.95, 3.6)], 9, WEED2, mi, c=tuple(c))
    for z, r in ((14, 4.0), (15.1, 3.95), (17.6, 3.75)): torus(B, (0, 0, z), r, 0.42, 22, 5, IRON, mi)
    log(B, (-6.5, -1.5, 9), (6.2, 2.2, 10.5), 0.95, wood, rnd, 7); torus(B, (0, -5.0, 6), 2.4, 0.85, 14, 6, hx("#2A2A2C"), mi, axis=(0, 1, 0.1)); rod(B, (0, -4.6, 8), (0, -3.4, 14), 0.16, 4, ROPE, mi)
    weed_strands(B, 18, rnd, lambda: (lambda i, a: (pol(i / 3 * tau + 0.5, 4.3, 1.4) + pol(a, 1.9, 0), Vector((math.cos(a), math.sin(a), 0))))(rnd.randrange(3), rnd.uniform(0, tau)), mi, (2, 4.5), 0.55)
    fs = [f for f in B.bm.faces if f.is_valid and f.material_index == wood]; barnacles(B, fs, 40, rnd, mi, 0.2, 4.5, (0.25, 0.5))
    B.finish("lib_gull_post_oc1", ao=0.2, top=0.28)


@model
def lib_drift_log_oc1():
    """a bleached trunk adrift: root plate, broken limbs, weed trailing from it"""
    B = Builder(); (mi,) = mats(B, "oc1_log"); gr = B.mat(material("oc1_log_grain", tex_grain("oc1_log_grain", hx("#D8CCB6"), hx("#8A7862"), hx("#B9A27E"), 7))); rnd = random.Random(14); c = (1.08, 1.04, 0.98, 1)
    trunk(B, [(-22, 3.0, 0.2), (-14, 0.6, 0.9), (-4, -1.6, 1.0), (6, -1.0, 0.7), (15, 1.4, 0.5), (22, 3.0, 1.0)], [1.0, 1.75, 2.2, 2.5, 2.8, 3.6], 14, gr, 3)
    for i in range(10): a = i / 10 * tau + rnd.uniform(-0.2, 0.2); l = rnd.uniform(4, 8); d = Vector((0.55, math.cos(a), math.sin(a))); p = Vector((21.5, 2.4, 1.0)); trunk(B, [p, p + d * l * 0.45, p + d * l * 0.8 + Vector((1, rnd.uniform(-1, 1), rnd.uniform(-1, 1))), p + d * l + Vector((0.4, rnd.uniform(-1.6, 1.6), rnd.uniform(-1.6, 1.6)))], [1.25, 0.8, 0.45, 0.14], 6, gr, i, 14, 2)
    for x, a, l in ((-8, 0.9, 9), (-1, 2.0, 7), (-15, 1.6, 6), (8, 1.2, 5)): p = Vector((x, -0.4, 1.0)); d = Vector((-0.35, math.cos(a), math.sin(a))); trunk(B, [p, p + d * l * 0.5, p + d * l + Vector((-1.4, 0.9, 0.8))], [1.05, 0.62, 0.2], 7, gr, x, 14, 3)
    for i in range(26): x = rnd.uniform(-18, 16); s = rnd.choice((-1, 1)); g = rnd.uniform(0.7, 1.1); pts = [Vector((x, s * 1.5, 0.9)), Vector((x - 1, s * 3.0, 0.25)), Vector((x - 3, s * 5.0, 0.12)), Vector((x - 5.5, s * 6.2 + rnd.uniform(-1, 1), 0.1))]; ribbon(B, pts, lambda t: 0.75 * (1 - 0.6 * t), (0.34 * g, 0.38 * g, 0.15 * g, 1), mi)
    B.finish("lib_drift_log_oc1", ao=0.12, top=0.3)


@model
def lib_kelp_mat_oc1():
    """a mat of drifting kelp: long wavy fronds fanned over the water, bladders, a few tips standing out of it"""
    B = Builder(); (mi,) = mats(B, "oc1_kelp"); rnd = random.Random(15)
    for i in range(46):
        a = rnd.uniform(0, tau); r = rnd.uniform(0, 9); L = rnd.uniform(12, 25); k = rnd.uniform(0, 9); g = rnd.uniform(0.75, 1.25); d = Vector((math.cos(a + 0.7), math.sin(a + 0.7), 0)); s = Vector((-d.y, d.x, 0)); p = Vector((math.cos(a) * r, math.sin(a) * r, 0)); n = 9; up = rnd.random() < 0.25
        pts = [p + d * L * t + s * 2.2 * math.sin(t * 6 + k) + Vector((0, 0, 0.35 + 0.22 * math.sin(t * 11 + k) + (2.6 * max(0, t - 0.6) if up else 0))) for t in [j / n for j in range(n + 1)]]
        ribbon(B, pts, lambda t: (0.5 + 1.25 * math.sin(math.pi * min(1, t * 1.05))) , lambda t: lerp4((0.42 * g, 0.40 * g, 0.12 * g, 1), (0.62 * g, 0.55 * g, 0.18 * g, 1), t), mi)
        if i % 2 == 0: B.blob(tuple(pts[2] + Vector((0, 0, 0.1))), (0.7, 0.7, 0.6), 1, 1.0, hx("#8E7A2C"), mi, rnd, amp=0.1, flat_bottom=False)
    B.finish("lib_kelp_mat_oc1", ao=0.05, top=0.35)


# ---- remade ------------------------------------------------------------------------------------------------------------------
def fit(B, lo, hi):
    """the old piece's box: the footprint and height the rooms were laid out for"""
    vs = list(B.bm.verts); a = [min(v.co[k] for v in vs) for k in range(3)]; b = [max(v.co[k] for v in vs) for k in range(3)]
    for v in vs: v.co = Vector([lo[k] + (v.co[k] - a[k]) / (b[k] - a[k]) * (hi[k] - lo[k]) for k in range(3)])


@model
def lib_harbour_lamp_oc1():
    B = Builder(); (mi,) = mats(B, "oc1_hlamp"); IR = lambda i, k: lerp4(hx("#2F4A48"), hx("#7A5638"), max(0, min(1, 0.9 * noise.noise(Vector((i * 0.9, k * 0.7, 3))) + 0.1)))
    lathe(B, [(2.35, 0), (2.4, 0.6), (2.1, 0.9), (2.1, 1.3), (1.5, 1.9), (1.15, 2.6), (1.0, 3.8), (1.25, 4.2), (1.25, 4.6), (0.75, 5.1), (0.62, 12), (0.85, 12.3), (0.85, 12.9), (0.55, 13.3), (0.48, 20.6), (0.9, 21.0), (0.9, 21.5), (0.55, 21.9), (0.55, 22.6)], 14, IR, mi)
    for i in range(8): a = i / 8 * tau; rod(B, pol(a, 1.18, 2.5), pol(a, 0.70, 5.0), 0.12, 4, hx("#2F4A48"), mi)
    for s in (-1, 1):  # scrolled brackets under the lantern, a bar for the ladder
        tube(B, [Vector((s * 0.5, 0, 18.4)), Vector((s * 1.4, 0, 18.7)), Vector((s * 1.9, 0, 19.6)), Vector((s * 1.6, 0, 20.5)), Vector((s * 1.0, 0, 20.4)), Vector((s * 1.05, 0, 19.8))], [0.17] * 6, 5, hx("#2F4A48"), mi)
        tube(B, [Vector((0, 0, 16.8)), Vector((s * 2.1, 0, 16.8))], [0.15, 0.15], 5, hx("#2F4A48"), mi); B.blob((s * 2.1, 0, 16.6), (0.27, 0.27, 0.27), 1, 1.0, BRASS, mi, None, amp=0, flat_bottom=False)
    lathe(B, [(0.6, 22.5), (1.5, 22.9), (1.65, 23.3), (1.3, 23.4)], 12, hx("#2F4A48"), mi); lathe(B, [(1.05, 23.4), (1.55, 26.4)], 6, hx("#FFDF9A"), mi, smooth=False)
    for i in range(6): a = i / 6 * tau; rod(B, pol(a, 1.15, 23.3), pol(a, 1.68, 26.5), 0.13, 4, hx("#2F4A48"), mi)
    lathe(B, [(1.95, 26.4), (2.05, 26.8), (1.5, 27.5), (0.8, 28.1), (0.5, 28.2), (0.45, 28.6), (0.16, 28.8), (0, 29.2)], 12, hx("#2F4A48"), mi)
    torus(B, (0, 0, 15.2), 0.72, 0.16, 12, 5, ROPE, mi); torus(B, (0, 0, 15.55), 0.70, 0.16, 12, 5, ROPE, mi)
    fit(B, (-2.4, -2.3, 0), (2.4, 2.4, 29.2)); B.finish("lib_harbour_lamp_oc1", ao=0.2, top=0.25)


@model
def lib_coast_cliff_oc1():
    """a stretch of sea cliff, 120 wide: leaning beds, two buttresses, a gully, fallen blocks at the foot, a weed line, tufts on the brink"""
    B = Builder(); rock, mi = mats(B, "oc1_cliff", rock=True, seed=93); rnd = random.Random(31)
    bl = [((-44, 14, 22), (22, 16, 34)), ((-12, 17, 24), (24, 14, 34)), ((20, 15, 21), (22, 15, 34)), ((46, 16, 23), (20, 15, 33)), ((-30, 6, 10), (13, 11, 24)), ((33, 5, 8), (14, 11, 22)), ((4, 6, 2), (16, 10, 12)), ((-54, 4, 2), (12, 10, 12)), ((55, 4, 2), (11, 9, 14))]
    V, F = carve_v(bl, 2.2, 2600, 1.0, None, 97, 4)
    V = [Vector((max(-60, min(60, v.x)), min(30, v.y), v.z)) for v in V]
    def sh(p, n):
        c = shore_shade(1e9, 0.5, 8, False, 6)(p, n)
        if n.z > 0.62 and p.z > 44: return lerp4((0.86, 0.88, 0.56, 1), (1.06, 0.98, 0.78, 1), 0.5 + 0.5 * noise.noise(p * 0.12))
        return c
    fs = add(B, V, F, rock, sh, 0.040); barnacles(B, fs, 60, rnd, mi, 1.0, 7.0, (0.35, 0.8))
    for i in range(11):
        x = -56 + i * 11 + rnd.uniform(-3, 3); r = rnd.uniform(2.2, 5.2); rock_mass(B, [((x, -4 + rnd.uniform(-3, 4), 0.6), (r, r * 0.8, r * 0.75))], 5, 110, 200 + i, rock, shore_shade(1e9, 0.5, 5, False, i), 2.6, 0.8, -1, 0.06)
    top = [f for f in fs if f.is_valid and f.normal.z > 0.6 and f.calc_center_median().z > 46]
    for i in range(34):
        p = rnd.choice(top).calc_center_median(); h = rnd.uniform(1.6, 3.6)
        for k in range(5): a = rnd.uniform(0, tau); d = Vector((math.cos(a), math.sin(a), 0)); g = rnd.uniform(0.8, 1.2); ribbon(B, [p, p + d * h * 0.2 + Vector((0, 0, h * 0.6)), p + d * h * 0.6 + Vector((0, 0, h * 0.95))], lambda t: 0.28 * (1 - 0.9 * t), (0.66 * g, 0.60 * g, 0.32 * g, 1), mi)
    fit(B, (-60, -11.8, 0), (60, 30, 57.7)); B.finish("lib_coast_cliff_oc1", ao=0.26, top=0.32)


@model
def lib_reeds_oc1():
    """a clump of reeds: arching blades from one foot, brown heads, a few dead stalks, a ring of mud"""
    B = Builder(); (mi,) = mats(B, "oc1_reeds"); rnd = random.Random(32)
    for i in range(34):
        a = rnd.uniform(0, tau); r = rnd.uniform(0, 2.4); h = rnd.uniform(7, 14.5); d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((math.cos(a) * r, math.sin(a) * r, -0.5)); g = rnd.uniform(0.75, 1.2); lean = rnd.uniform(0.05, 0.30); droop = rnd.uniform(0, 1.6) * (i % 3 == 0)
        pts = [p + d * h * lean * t * t + Vector((0, 0, h * t - droop * max(0, t - 0.6) ** 2 * 9)) for t in (0, 0.2, 0.4, 0.6, 0.8, 0.92, 1)]; dead = i % 7 == 3
        c0, c1 = ((0.44 * g, 0.36 * g, 0.20 * g, 1), (0.74 * g, 0.62 * g, 0.36 * g, 1)) if dead else ((0.20 * g, 0.32 * g, 0.12 * g, 1), (0.50 * g, 0.62 * g, 0.24 * g, 1))
        ribbon(B, pts, lambda t: 0.36 * (1 - 0.92 * t * t), lambda t: lerp4(c0, c1, t), mi, up=Vector((-d.y, d.x, 0.2)))
    for i in range(7):
        a = i / 7 * tau + 0.3; r = rnd.uniform(0.4, 2.0); h = rnd.uniform(11, 15); p = Vector((math.cos(a) * r, math.sin(a) * r, -0.5)); q = p + Vector((math.cos(a) * h * 0.12, math.sin(a) * h * 0.12, h - 1.5)); d = (q - p).normalized()
        tube(B, [p, p + d * h * 0.5, q], [0.16, 0.13, 0.10], 5, hx("#7E8A48"), mi); tube(B, [q - d * 2.6, q - d * 2.4, q - d * 1.2, q, q + d * 0.2], [0.12, 0.42, 0.48, 0.38, 0.08], 7, lambda k: hx("#6E4528") if k % 2 else hx("#5C3820"), mi); tube(B, [q, q + d * 1.4], [0.09, 0.02], 4, hx("#B89A5A"), mi)
    B.blob((0, 0, -0.9), (3.6, 3.2, 1.0), 2, 1.0, hx("#6A583E"), mi, rnd, amp=0.4)
    fit(B, (-5.1, -4.5, -0.5), (5.6, 4.4, 14.9)); B.finish("lib_reeds_oc1", ao=0.45, top=0.25)


@model
def lib_shore_life_oc1():
    """what the tide leaves: a scallop, a whelk, starfish, an urchin, anemones on a pebble bed"""
    B = Builder(); rock, mi = mats(B, "oc1_shore", rock=True, seed=95); rnd = random.Random(33)
    for i in range(30): a = rnd.uniform(0, tau); q = rnd.uniform(0.1, 1); r = rnd.uniform(0.8, 2.6); g = rnd.uniform(0.7, 1.2); B.blob((math.cos(a) * 14.5 * q, math.sin(a) * 10.5 * q, -0.4), (r, r * rnd.uniform(0.6, 0.9), r * 0.55), 2, 1.0, (g, g * 0.97, g * 0.92, 1), rock, rnd, amp=0.35, uvs=0.3)
    for x, y, R, c in ((-8, -5, 3.6, hx("#E0733E")), (9.5, 4, 3.0, hx("#C8506A")), (2, 8, 2.3, hx("#E0A04A"))):
        z = 0.9
        for k in range(5): a = k / 5 * tau + x; d = Vector((math.cos(a), math.sin(a), 0)); tube(B, [Vector((x, y, z)), Vector((x, y, z)) + d * R * 0.4 + Vector((0, 0, 0.1)), Vector((x, y, z)) + d * R * 0.75, Vector((x, y, z)) + d * R + Vector((0, 0, -0.3))], [0.95, 0.75, 0.48, 0.12], 7, lambda i, c=c: c if i % 2 == 0 else lerp4(c, WHITE, 0.25), mi)
    n = 11   # the scallop: a ribbed fan leaning on a pebble
    c0 = Vector((4.2, -6.0, 0.4)); q = Matrix.Rotation(-0.95, 3, "X")
    for i in range(n):
        for s in (0, 1):
            pass
        a0, a1 = math.pi * (0.12 + 0.76 * i / n), math.pi * (0.12 + 0.76 * (i + 1) / n); am = (a0 + a1) / 2
        P = lambda a, r, z: tuple(c0 + q @ Vector((math.cos(a) * r, math.sin(a) * r, z)))
        for r0, r1 in ((0.4, 2.2), (2.2, 3.7), (3.7, 4.6)):
            zf = lambda r: 0.9 * math.sin(min(1, r / 4.6) * math.pi * 0.8); col = lerp4(hx("#F0D8C0"), hx("#D07A58"), (r0 / 4.6) if i % 2 else 0.15 + r0 / 9)
            for A, C in ((a0, am), (am, a1)):
                h0, h1 = (0, 0.3) if A == a0 else (0.3, 0); pts = [P(A, r0, zf(r0) + h0 * r0 / 4.6), P(A, r1, zf(r1) + h0 * r1 / 4.6), P(C, r1, zf(r1) + h1 * r1 / 4.6), P(C, r0, zf(r0) + h1 * r0 / 4.6)]
                for o in (pts, pts[::-1]): B.quad(o, col, mi).smooth = True
    w = [Vector((-3 + t * 5.4, 3.4 + 0.5 * math.sin(t * 6), 1.0 + 0.3 * t)) for t in [k / 9 for k in range(10)]]; tube(B, w, [0.15, 0.85, 1.35, 1.45, 1.2, 0.98, 0.72, 0.50, 0.30, 0.08], 9, lambda i: hx("#E8D2B0") if i % 2 else hx("#B4825A"), mi)
    u = Vector((-11.5, 4.5, 1.0)); B.blob(tuple(u), (1.6, 1.6, 1.3), 2, 1.0, hx("#3A2A4A"), mi, rnd, amp=0.03)
    for i in range(46): z = rnd.uniform(-0.1, 1); a = rnd.uniform(0, tau); d = Vector((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z)); p = u + Vector((0, 0, 0.45)) + d * 1.3; tube(B, [p, p + d * rnd.uniform(1.0, 1.7)], [0.12, 0.02], 3, hx("#5A3E72"), mi)
    for x, y, c in ((12.5, -4.5, hx("#D86A8A")), (10.6, -6.4, hx("#7AB08A")), (-1.5, -9.0, hx("#E09A5A"))):
        lathe(B, [(0.9, 0), (0.75, 0.9), (0.95, 1.5), (0.4, 1.6), (0, 1.5)], 9, lerp4(c, WOODD, 0.35), mi, c=(x, y, 0.2))
        for k in range(14): a = k / 14 * tau; r = 0.8 if k % 2 else 0.5; d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((x, y, 1.7)) + d * r; tube(B, [p, p + d * 0.5 + Vector((0, 0, 0.6)), p + d * 1.0 + Vector((0, 0, 0.7))], [0.15, 0.13, 0.06], 4, lambda i, c=c: c if i < 1 else lerp4(c, WHITE, 0.5), mi)
    fit(B, (-17.4, -11.9, -0.3), (15.3, 12.9, 4.0)); B.finish("lib_shore_life_oc1", ao=0.22, top=0.3)


@model
def lib_rock_stack_k16_oc1():
    """the Isles' rock stack: a leaning column of beds with a nest ledge, weed at its foot"""
    B = Builder(); rock, mi = mats(B, "oc1_kstack", rock=True, seed=101); rnd = random.Random(41)
    V, F = carve_v([((0, 0, 4), (20, 15, 16)), ((-2, 0, 26), (13, 12, 22)), ((1, 1, 50), (11.5, 10.5, 20)), ((3, 1, 72), (9.5, 9, 18)), ((9, -7, 38), (8, 7, 5)), ((-14, 8, 4), (8, 8, 11)), ((14, 6, 3), (8, 8, 9))], 1.7, 2400, 0.8, None, 103, 4)
    fs = add(B, V, F, rock, shore_shade(91, 2, 8, True, 3), 0.022); barnacles(B, fs, 60, rnd, mi, 2, 9, (0.3, 0.7))
    fit(B, (-22.8, -18.5, -1.0), (23.2, 17.3, 91.2)); B.finish("lib_rock_stack_k16_oc1", ao=0.28, top=0.32)


@model
def lib_rock_arch_k16_oc1():
    """the Isles' arch: two worn legs, a thin bridge of rock, a nest on top (the way through as wide as before)"""
    B = Builder(); rock, mi = mats(B, "oc1_karch", rock=True, seed=107); rnd = random.Random(42)
    V, F = carve_v([((-24, 0, 6), (9.0, 8.6, 15)), ((-24, 0, 28), (8.2, 7.6, 16)), ((-21, 0, 46), (8.8, 7.4, 9)), ((25, 0, 6), (9.4, 8.8, 15)), ((25, 0, 28), (8.6, 7.8, 16)), ((22, 0, 46), (9, 7.4, 9)), ((-10, 0, 54), (10, 6.4, 5.5)), ((2, 0, 57), (10, 6, 5)), ((13, 0, 54), (9, 6.4, 5.5))], 1.6, 2200, 0.7, None, 109, 4)
    fs = add(B, V, F, rock, shore_shade(62, 1, 7, True, 5), 0.022); barnacles(B, fs, 50, rnd, mi, 1.5, 8, (0.3, 0.65))
    fit(B, (-33.7, -10.9, -0.6), (35.1, 9.6, 62.8)); B.finish("lib_rock_arch_k16_oc1", ao=0.28, top=0.32)


def coral_bush(B, p, h, c, rnd, mi, r=0.55):
    for b in range(5):
        a = b / 5 * tau + rnd.uniform(-0.3, 0.3); d = Vector((math.cos(a) * 0.42, math.sin(a) * 0.42, 1)).normalized(); m = p + d * h * 0.5; e = p + d * h
        tube(B, [p, m, e], [r, r * 0.8, r * 0.45], 6, lambda i, c=c: c if i < 1 else lerp4(c, WHITE, 0.45), mi)
        for s in (-1, 1): q = Vector((math.cos(a + s * 1.0) * 0.7, math.sin(a + s * 1.0) * 0.7, 0.9)).normalized(); tube(B, [m, m + q * h * 0.24, m + q * h * 0.40], [r * 0.7, r * 0.55, r * 0.3], 5, lerp4(c, WHITE, 0.3), mi)


@model
def lib_reef_rock_k16_oc1():
    """a reef rock: a dark pitted boulder grown over with branching, brain and tube coral"""
    B = Builder(); rock, mi = mats(B, "oc1_kreef", rock=True, seed=113); rnd = random.Random(43)
    fs = rock_mass(B, [((0, 0, 1), (7.6, 6.4, 5.2)), ((-4, 3, 0.4), (5, 4.6, 3.8)), ((5, -2, 0.4), (4.4, 4.4, 4.2))], 6, 1000, 115, rock, lambda p, n: (0.62, 0.56, 0.54, 1) if n.z > 0.4 else (0.38, 0.37, 0.38, 1), 2.3, 0.8, -2, 0.06)
    up = lambda x, y: max((f.calc_center_median() for f in fs if f.is_valid and (f.calc_center_median().x - x) ** 2 + (f.calc_center_median().y - y) ** 2 < 5), key=lambda v: v.z, default=Vector((x, y, 4)))
    for x, y, h, c in ((-2.5, -2, 9.5, "#D86A6E"), (3.2, 1, 9.0, "#E8A24A"), (5.4, -2.6, 6.5, "#C87E9E"), (-5, 3, 6, "#E8C27A")): coral_bush(B, up(x, y) - Vector((0, 0, 0.6)), h, hx(c), rnd, mi)
    for x, y, r, c in ((0.5, -4.4, 1.9, "#D8A06A"), (-6, -1, 1.6, "#B87AA0"), (2, 4, 2.0, "#C8C08A")): p = up(x, y); B.blob((p.x, p.y, p.z - r * 0.6), (r, r, r * 0.8), 3, 1.0, hx(c), mi, rnd, amp=0.32)
    barnacles(B, fs, 40, rnd, mi, -0.5, 5, (0.25, 0.55)); fit(B, (-9.8, -8.4, -2.0), (10.2, 8.8, 14.5)); B.finish("lib_reef_rock_k16_oc1", ao=0.26, top=0.32)


@model
def lib_driftwood_k16_oc1():
    """a stranded trunk, silver grey: a twisted bole, a root plate, snapped limbs, sand banked against it"""
    B = Builder(); sand = B.mat(material("oc1_kdrift_sand", tex_rock("oc1_kdrift_sand", hx("#E6CFA4"), hx("#DCC296"), hx("#F0DEBA"), 17))); gr = B.mat(material("oc1_kdrift_grain", tex_grain("oc1_kdrift_grain", hx("#D4CCBE"), hx("#7E7466"), hx("#AFA38E"), 11))); rnd = random.Random(44)
    trunk(B, ((-15, 0.2, 2.6), (-9, -1.3, 2.3), (-2, 0.9, 1.7), (5, 1.6, 1.4), (12, 0.6, 1.5), (18, 2.8, 2.4)), [2.9, 2.2, 1.95, 1.6, 1.2, 0.45], 14, gr, 5)
    for i in range(11): a = i / 11 * tau; l = rnd.uniform(3.5, 7); d = Vector((-0.6, math.cos(a), math.sin(a) * 0.8)); p = Vector((-14.5, 0.5, 2.4)); trunk(B, [p, p + d * l * 0.4, p + d * l * 0.75 + Vector((-0.5, rnd.uniform(-0.8, 0.8), 0.4)), p + d * l + Vector((0.3, rnd.uniform(-1.2, 1.2), 0.2))], [1.15, 0.75, 0.4, 0.12], 6, gr, i, 14, 2)
    for x, a, l in ((-4, 1.1, 5), (3, 2.2, 4), (8, 0.6, 4.5), (0, 3.6, 3)): p = Vector((x, 0.4, 1.8)); d = Vector((0.35, math.cos(a), math.sin(a))); trunk(B, [p, p + d * l * 0.55, p + d * l + Vector((0.6, 0.3, 0.2))], [0.9, 0.55, 0.16], 7, gr, x, 14, 3)
    for f in B.blob((1, -1.5, -1.6), (17, 5.2, 2.6), 3, 1.0, WHITE, sand, rnd, amp=0.35, uvs=0.9): pass
    fit(B, (-22.0, -6.4, -2.4), (18.1, 5.7, 6.4)); B.finish("lib_driftwood_k16_oc1", ao=0.24, top=0.32)


@model
def lib_tide_pool_rock_k16_oc1():
    """a tide pool: a ring of weathered stones round clear water, anemones and a starfish on its sand"""
    B = Builder(); rock, mi = mats(B, "oc1_kpool", rock=True, seed=119); rnd = random.Random(45)
    for i in range(15): a = i / 15 * tau + rnd.uniform(-0.12, 0.12); r = rnd.uniform(2.0, 3.4); R = rnd.uniform(9.8, 11.2); rock_mass(B, [((math.cos(a) * R, math.sin(a) * R * 0.92, 0), (r, r * 0.85, r * rnd.uniform(0.55, 0.8)))], 8, 120, 300 + i, rock, lambda p, n: (1, 1, 1, 1) if n.z > 0.45 else (0.55, 0.56, 0.48, 1), 2.6, 0.7, -0.6, 0.07)
    lathe(B, [(0, 0.55), (4, 0.62), (7.2, 0.80), (9.6, 0.95), (10.8, 0.95)], 26, lambda i, k: lerp4(hx("#2F8E8E"), hx("#7ACFC0"), k / 3.0), mi)
    lathe(B, [(9.1, 1.0), (9.5, 1.02), (9.9, 0.98)], 26, hx("#E6F6F2"), mi)
    for x, y, c in ((-4, 2, "#D86A8A"), (3.6, -3.2, "#E09A5A"), (5, 3.4, "#9A7AC0"), (-2, -5, "#7AB08A")):
        c = hx(c); lathe(B, [(0.9, 0.3), (0.8, 1.2), (1.0, 1.8), (0.4, 1.9), (0, 1.8)], 9, lerp4(c, WOODD, 0.35), mi, c=(x, y, 0))
        for k in range(12): a = k / 12 * tau; d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((x, y, 1.85)) + d * 0.7; tube(B, [p, p + d * 0.5 + Vector((0, 0, 0.45)), p + d * 1.0 + Vector((0, 0, 0.5))], [0.16, 0.14, 0.06], 4, lambda i, c=c: c if i < 1 else lerp4(c, WHITE, 0.5), mi)
    for k in range(5): a = k / 5 * tau; d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((0.6, 0.6, 0.95)); tube(B, [p, p + d * 1.2, p + d * 2.4 + Vector((0, 0, -0.15))], [0.65, 0.45, 0.1], 6, hx("#E0733E"), mi)
    fit(B, (-14.4, -11.8, -0.6), (14.1, 13.1, 2.8)); B.finish("lib_tide_pool_rock_k16_oc1", ao=0.2, top=0.32)


@model
def lib_shells_k16_oc1():
    """shells on the sand: ribbed fans, whorled whelks, a starfish"""
    B = Builder(); (mi,) = mats(B, "oc1_kshell"); rnd = random.Random(46)
    def fan(c, R, yaw, tilt, c0, c1):
        n = 9; q = Matrix.Rotation(yaw, 3, "Z") @ Matrix.Rotation(tilt, 3, "X"); P = lambda a, r, z: tuple(Vector(c) + q @ Vector((math.cos(a) * r, math.sin(a) * r, z)))
        for i in range(n):
            a0, a1 = math.pi * (0.10 + 0.80 * i / n), math.pi * (0.10 + 0.80 * (i + 1) / n); am = (a0 + a1) / 2; z = lambda r: 0.30 * R * math.sin(min(1, r / R) * math.pi * 0.75)
            for r0, r1 in ((0.08 * R, 0.45 * R), (0.45 * R, 0.8 * R), (0.8 * R, R)):
                for A, C, h0, h1 in ((a0, am, 0, 0.1), (am, a1, 0.1, 0)):
                    pts = [P(A, r0, z(r0) + h0 * r0), P(A, r1, z(r1) + h0 * r1), P(C, r1, z(r1) + h1 * r1), P(C, r0, z(r0) + h1 * r0)]
                    for o in (pts, pts[::-1]): B.quad(o, lerp4(c0, c1, r1 / R if i % 2 else 0.5 * r1 / R), mi).smooth = True
    def whelk(c, L, yaw, c0, c1):
        n = 11; d = Vector((math.cos(yaw), math.sin(yaw), 0.08)); s = Vector((-d.y, d.x, 0)); w = [0.10, 0.62, 0.95, 1.0, 0.72, 0.80, 0.55, 0.60, 0.36, 0.38, 0.18, 0.03]
        tube(B, [Vector(c) + d * L * i / n + s * 0.06 * L * math.sin(i * 1.6) + Vector((0, 0, 0.24 * L)) for i in range(n + 1)], [0.26 * L * k for k in w], 10, lambda i: c0 if i % 2 else c1, mi)
    fan((-3.2, 1.0, -0.2), 2.6, 0.5, 0.30, hx("#F2DCCB"), hx("#D88A78")); fan((-1.0, -3.4, -0.2), 2.2, -0.6, 0.25, hx("#F6ECDC"), hx("#C9A07A")); fan((4.4, 2.8, -0.2), 1.9, 2.4, 0.3, hx("#F0D0C8"), hx("#B86A7A")); fan((0.4, 4.4, -0.2), 1.6, 1.2, 0.35, hx("#FBF3E4"), hx("#E0B890"))
    whelk((0.8, -0.6, -0.3), 5.2, -0.5, hx("#F2E2C4"), hx("#C08A5E")); whelk((-5.0, -2.0, -0.3), 3.0, 1.9, hx("#E8DCD0"), hx("#A08878"))
    for k in range(5): a = k / 5 * tau; d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((-3.4, 4.6, 0.2)); tube(B, [p, p + d * 1.0, p + d * 2.0 - Vector((0, 0, 0.2))], [0.55, 0.4, 0.08], 6, hx("#E0733E"), mi)
    fit(B, (-6.0, -6.8, -1.2), (6.9, 5.2, 1.6)); B.finish("lib_shells_k16_oc1", ao=0.18, top=0.3)


@model
def lib_dry_grass_oc1():
    """a clump of dry shore grass: many thin arching blades, seed heads"""
    B = Builder(); (mi,) = mats(B, "oc1_grass"); rnd = random.Random(47)
    for i in range(52):
        a = rnd.uniform(0, tau); r = rnd.uniform(0, 1.5) ** 1.2; h = rnd.uniform(4.5, 9.0); d = Vector((math.cos(a), math.sin(a), 0)); p = Vector((math.cos(a) * r, math.sin(a) * r, -0.5)); g = rnd.uniform(0.8, 1.2); L = rnd.uniform(0.15, 0.75)
        pts = [p + d * h * L * t ** 1.8 + Vector((0, 0, h * (t - 0.42 * L * t ** 3))) for t in (0, 0.25, 0.5, 0.75, 1.0)]; c0, c1 = (0.44 * g, 0.38 * g, 0.18 * g, 1), (0.84 * g, 0.72 * g, 0.42 * g, 1)
        ribbon(B, pts, lambda t: 0.20 * (1 - 0.9 * t * t), lambda t: lerp4(c0, c1, t), mi, up=Vector((-d.y, d.x, 0.3)))
        if i % 6 == 0: q = pts[-1]; e = (pts[-1] - pts[-2]).normalized(); tube(B, [q - e * 0.3, q + e * 0.4, q + e * 1.2, q + e * 1.7], [0.05, 0.22, 0.16, 0.02], 5, hx("#C8A868"), mi)
    fit(B, (-5.8, -6.4, -0.6), (5.9, 6.5, 9.1)); B.finish("lib_dry_grass_oc1", ao=0.4, top=0.25)


@model
def lib_rowboat_oc1():
    """the fishing boat's little sister: clinker planks in worn teal and rust, a pointed bow, ribs, thwarts, oars, a coil and a float"""
    B = Builder(); wood, mi = mats(B, "oc1_rowboat", planks=True, seed=17); rnd = random.Random(24); L = 27.0
    def sec(t): return max(0.12, 5.6 * math.sin(math.pi * (0.24 + 0.76 * t)) ** 0.62 if t < 0.999 else 0.12), 4.7 + 2.3 * max(0, t - 0.45) ** 1.7 * 3.2 + 0.9 * max(0, 0.4 - t), 0.1 + 3.4 * max(0, t - 0.74) ** 1.5 * 4
    def paint(t, u):
        c = (0.46, 0.78, 0.74, 1) if u > 0.45 else (0.80, 0.42, 0.32, 1)
        if u > 0.86: c = (1.05, 1.0, 0.88, 1)
        return lerp4(c, (0.72, 0.62, 0.50, 1), 0.7) if noise.noise(Vector((t * 11, u * 4, 5))) > 0.27 else c
    hull(B, sec, L, wood, mi, paint, lambda t, u: (0.80, 0.72, 0.62, 1), 6, 0.42)
    for t in (0.13, 0.40, 0.66): bx(B, ((t - 0.5) * L, 0, 3.4 + 0.3 * t), (2.5, 2 * sec(t)[0] - 0.9, 0.42), (1, 0.96, 0.9, 1), wood, bevel=0.1, uvs=0.25)
    for i in range(8): t = 0.10 + i * 0.10; hw = sec(t)[0] - 0.5; tube(B, [Vector(((t - 0.5) * L, y * hw, 0.95 + (sec(t)[1] - 1.0) * abs(y) ** 1.9)) for y in (-1, -0.75, -0.45, 0, 0.45, 0.75, 1)], [0.17] * 7, 4, WOODD, mi)
    for i in range(3): bx(B, (-1, -1.4 + 1.4 * i, 0.95), (16, 1.1, 0.2), (0.86, 0.80, 0.72, 1), wood, bevel=0.04, uvs=0.25)
    for s in (-1, 1):
        x = 0.4; hw = sec(x / L + 0.5)[0]; torus(B, (x, s * hw, 5.4), 0.42, 0.12, 8, 4, IRON, mi, axis=(1, 0, 0)); tube(B, [Vector((-9.5, s * 1.5, 4.4)), Vector((2, s * 1.9, 4.7)), Vector((6.4, s * 1.9, 4.9))], [0.22, 0.24, 0.20], 6, WOODC, mi)
        n = 5
        for k in range(n):   # the oar's blade: a long oval, a pale tip
            w = lambda t: 0.25 + 0.62 * math.sin(math.pi * min(1, 0.12 + t * 0.80)); t0, t1 = k / n, (k + 1) / n; q = [(6.2 + 3.6 * t0, s * 1.9 - w(t0), 4.95), (6.2 + 3.6 * t1, s * 1.9 - w(t1), 4.98), (6.2 + 3.6 * t1, s * 1.9 + w(t1), 4.98), (6.2 + 3.6 * t0, s * 1.9 + w(t0), 4.95)]
            c = CREAM if k == n - 1 else REDP; B.quad(q, c, mi); B.quad([(a, b, c2 - 0.16) for a, b, c2 in q[::-1]], c, mi)
    coil(B, (9.0, 0, 2.6), 0.95, 0.2, 3, mi, rise=0.6); B.blob((-11.4, 1.2, 1.4), (1.1, 1.1, 1.1), 2, 1.0, ORANGE, mi, rnd, amp=0.03, flat_bottom=False)
    fit(B, (-14, -5.8, 0), (14, 5.8, 7.1)); B.finish("lib_rowboat_oc1", ao=0.2, top=0.28)


exec(_RUN)
