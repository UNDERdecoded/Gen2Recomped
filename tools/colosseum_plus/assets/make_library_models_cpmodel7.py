# HEART OF ORRE asset library (CPLUS-MODELS-7, 2026-12-29, tag "-- cpmodel7"): RE-MADE, the last of the ranking by size on the screen
# (kit models7, RANKING6.tsv): the burst tube dais of the AERIE and its detail piece, the debris field and its detail piece, the eight statue
# pedestals the rooms use, the roads' scrub patch, rock scatter, dead tree and broadleaf tree.
# A piece keeps its library id, its origin and the older file's bounds; files are <old stem>_cpm7.glb, PlusModelImport.CPMODEL7 points back at
# the older ones. Far versions <old stem>_lod_cpm7.glb (same pictures, plainer shape; assets/PieceLod swaps them).
# One picture and one part a piece (the broadleaf tree two, as before): no piece costs more draws than the older one.
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_cpmodel7.py -- <outdir> [name,name,...]
import os
_here7 = os.path.dirname(os.path.abspath(__file__))
_S6M = open(os.path.join(_here7, "make_library_models_cpmodel6.py"), encoding="utf-8").read()
exec(_S6M[:_S6M.index("# ---- AERIE II ---")])                         # the earlier rounds' painted maps, shapes, bake
_X6 = _S6M[_S6M.index("_export5 = export"):_S6M.index("LEAN6 = {")]     # and the sixth round's packed export + thin()
exec(_X6)
MODELS.clear()
SEED7 = 29127
DUNE, DUNE_DK = (0.93, 0.78, 0.55, 1), (0.74, 0.60, 0.42, 1)

# ---- painted maps ----------------------------------------------------------------------------------------------------------------
def tex_wreck7(name, seed):
    """a pale, even skin that takes any colour: soft blotches, fine grit, thin scratches, a few pits (weathered plate and blown sand alike)"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n].astype(float); m = fbm(n, seed, 3, 4); f = fbm(n, seed + 1, 22, 2); s = fbm(n, seed + 2, 3, 3, (1, 9)); k = 0.90 + 0.26 * (m - 0.5) + 0.12 * (f - 0.5)
    k[np.abs(s - 0.5) < 0.006] *= 0.80; k[np.abs(s - 0.62) < 0.004] *= 1.10; k[f > 0.74] *= 0.78; rgb = np.stack([k, k * 0.992, k * 0.975], -1); return _img(name, np.clip(rgb, 0, 1))
def tex_verd7(name, seed):
    """old bronze: warm brown, rubbed bright in places, verdigris run down in streaks and pooled in blots"""
    n = TEXN; m = fbm(n, seed, 3, 5); f = fbm(n, seed + 1, 18, 2); s = fbm(n, seed + 2, 5, 4, (9, 1)); k = 0.86 + 0.34 * (m - 0.5) + 0.12 * (f - 0.5); rgb = _col((0.80, 0.54, 0.29)) * k[:, :, None]; hi = np.clip((m - 0.60) * 5, 0, 1)[:, :, None]; rgb = rgb * (1 - 0.35 * hi) + _col((1.0, 0.74, 0.42)) * 0.35 * hi
    w = np.clip((s + 0.5 * (m - 0.5) - 0.62) * 6, 0, 1)[:, :, None] * 0.72; rgb = rgb * (1 - w) + _col((0.42, 0.66, 0.54)) * (0.84 + 0.4 * (f - 0.5))[:, :, None] * w; return _img(name, np.clip(rgb, 0, 1))
def tex_frost7(name, seed):
    """clear ice: deep blue under a pale skin, long white cracks, clouds of frost"""
    n = TEXN; m = fbm(n, seed, 3, 5); c = fbm(n, seed + 1, 4, 4); d = fbm(n, seed + 2, 6, 3); f = fbm(n, seed + 3, 24, 2); k = 0.86 + 0.40 * (m - 0.5); rgb = _col((0.70, 0.87, 0.99)) * k[:, :, None]; q = np.clip((m - 0.52) * 5, 0, 1)[:, :, None]; rgb = rgb * (1 - 0.55 * q) + _col((0.95, 0.98, 1.0)) * (0.94 + 0.2 * (f - 0.5))[:, :, None] * 0.55 * q
    for z, a, w in ((c, 0.5, 0.006), (d, 0.40, 0.003)): q = np.abs(z - a) < w; rgb[q] = rgb[q] * 0.55 + np.array((0.97, 0.99, 1.0)) * 0.45
    return _img(name, np.clip(rgb, 0, 1))
def tex_violet7(name, seed):
    """cut crystal: broad slanting planes of light and dark, bright hairline edges between them"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n].astype(float); m = fbm(n, seed, 3, 4); rs = np.random.RandomState(seed); P = [(rs.uniform(0, n), rs.uniform(0, n), rs.uniform(0.74, 1.12)) for _ in range(17)]; D = []
    for x, y, _ in P: dx = np.abs(xx - x); dx = np.minimum(dx, n - dx); dy = np.abs(yy - y); dy = np.minimum(dy, n - dy); D.append(np.abs(dx + 0.35 * dy) + 0.55 * dy)
    D = np.array(D); o = np.sort(D, 0); i = np.argmin(D, 0); k = np.array([p[2] for p in P])[i] * (0.94 + 0.24 * (m - 0.5)); rgb = _col((0.76, 0.60, 0.98)) * k[:, :, None]; e = o[1] - o[0]; rgb[e < 0.8] = (0.90, 0.80, 1.0); rgb[(e >= 0.8) & (e < 3)] *= 1.08; return _img(name, np.clip(rgb, 0, 1))
def tex_leaf7(name, seed):
    """a crown of leaves from a little way off: small pointed dabs laid over one another, dark between, a few caught by the sun"""
    n = TEXN; rs = np.random.RandomState(seed); yy, xx = np.mgrid[0:n, 0:n].astype(float); rgb = np.ones((n, n, 3)) * np.array((0.10, 0.17, 0.07))
    for i in range(620):
        x, y, a = rs.uniform(0, n), rs.uniform(0, n), rs.uniform(0.5, 2.6); L, W = rs.uniform(4.5, 8), rs.uniform(1.8, 3.0); dx = (xx - x + n / 2) % n - n / 2; dy = (yy - y + n / 2) % n - n / 2; u = dx * math.cos(a) + dy * math.sin(a); v = -dx * math.sin(a) + dy * math.cos(a)
        t = 0.34 + 0.66 * i / 620; c = np.array(((0.36, 0.55, 0.20), (0.42, 0.62, 0.22), (0.32, 0.50, 0.21), (0.52, 0.66, 0.26))[i % 4]) * t * rs.uniform(0.85, 1.2); q = np.abs(u) / L + np.abs(v) / W < 1; rgb[q] = c; rgb[q & (np.abs(v) < 0.5)] = c * 1.22
    return _img(name, np.clip(rgb, 0, 1))
def mk7(kind):
    if kind in TEX: return TEX[kind]
    f = {"wreck": lambda: tex_wreck7("cpm7_stone_wreck", SEED7 + 1), "verd": lambda: tex_verd7("cpm7_metal_verdigris", SEED7 + 2), "frost": lambda: tex_frost7("cpm7_stone_ice", SEED7 + 3), "violet": lambda: tex_violet7("cpm7_crystal_violet", SEED7 + 4),
         "leaf7": lambda: tex_leaf7("cpm7_leaf_crown", SEED7 + 5), "alloy": lambda: tex_plate("cpm7_metal_alloy", SEED7 + 6, base=(0.80, 0.85, 0.92)), "ped": lambda: tex_limestone("cpm7_stone_marble", SEED7 + 7, base=(0.97, 0.95, 0.91)),
         "granite7": lambda: tex_rock9("cpm7_stone_granite", SEED7 + 8, base=(0.78, 0.77, 0.74), strata=0.02), "sand7": lambda: tex_rock9("cpm7_stone_sandstone", SEED7 + 9, base=(0.97, 0.83, 0.62), strata=0.09)}.get(kind)
    if f is None: return mk6(kind)
    TEX[kind] = material("cpm7_mat_" + kind, f()); return TEX[kind]

# ---- shapes ------------------------------------------------------------------------------------------------------------------------
def nz(x, y, s=0.0, k=0.1): return noise.noise(Vector((x * k + s, y * k - s, s * 0.7)))
def dune(B, m, c, rx, ry, h, seed, col=DUNE, n=14, back=0.0, keep=None):
    """blown sand: a wind-shaped heap that thins to nothing at its rim, steep on the lee side; keep(x, y) -> the lowest z it may show at (it lies on things)"""
    if FAR[0]: n = 9
    R = (1.0, 0.80, 0.55, 0.28); G = []; c = V3(c)
    for i, r in enumerate(R):
        row = []
        for k in range(n):
            a = k / n * TAU; w = 1 + 0.16 * math.sin(a * 2 + seed) + 0.10 * math.sin(a * 3 - seed * 2); x, y = c.x + math.cos(a) * rx * r * w + back * (1 - r), c.y + math.sin(a) * ry * r * w; z = c.z - 0.25 if i == 0 else c.z + h * (0, 0.26, 0.66, 0.95)[i] * (1 + 0.30 * nz(x, y, seed, 0.13))
            row.append(Vector((x, y, max(z, keep(x, y)) if keep and i else z)))
        G.append(row)
    vs, fs = sheet(B, G, m, col, lambda i, j, p: (p.x / 30, p.y / 30), closed=True); t = Vector((c.x + back, c.y, c.z + h * (1 + 0.2 * nz(c.x, c.y, seed)))); t.z = max(t.z, keep(t.x, t.y)) if keep else t.z; tv = B.bm.verts.new(t)
    for j in range(n):
        f = B.bm.faces.new((vs[3][j], vs[3][(j + 1) % n], tv)); f.material_index = m; f.smooth = True; B.facecol[f] = col
        for l in f.loops: l[B.uv].uv = (l.vert.co.x / 30, l.vert.co.y / 30)
    for i, q in enumerate((0.84, 0.93, 1.0, 1.05)): [tint(B, v, (q, q, q)) for v in vs[i]]
def curved(B, m, M, w, d, r, col, inn, seed, nu=6, nv=4, th=0.7, torn=0.22, seams=True):
    """a bent hull plate: w along the bend's axis, d round it (radius r), its far edge and sides torn; plating seams, a dark inside, a bright broken rim"""
    if FAR[0]: nu, nv = 4, 2
    def at(u, v, o):
        U = u + torn * (0.5 * nz(v * 9, u * 3, seed, 1.0)) * (1 if u in (0, 1) else 0); V = v + (torn * nz(u * 11, 5, seed, 1.0) if v == 1 else 0); a = (V - 0.5) * d / r; return M @ Vector(((U - 0.5) * w, math.sin(a) * (r + o), math.cos(a) * (r + o) - r))
    O, I = ([[at(j / nu, i / nv, o) for j in range(nu + 1)] for i in range(nv + 1)] for o in (0, -th)); uv = lambda i, j, p: (j / nu * w / 26, i / nv * d / 26)
    vo, fo = sheet(B, O, m, lambda i, j: mul(col, 0.90 + 0.10 * ((i * 3 + j * 5) % 4) / 1.5), uv, flip=False); vi, fi = sheet(B, I, m, inn, uv, flip=True)
    for i in range(nv + 1):
        for j in range(nu + 1): q = 0.86 + 0.24 * i / nv; tint(B, vo[i][j], (q, q, q))
    ed = [(0, j) for j in range(nu + 1)] + [(i, nu) for i in range(1, nv + 1)] + [(nv, j) for j in range(nu - 1, -1, -1)] + [(i, 0) for i in range(nv - 1, 0, -1)]
    for a, b in zip(ed, ed[1:] + ed[:1]): B.quad([tuple(I[a[0]][a[1]]), tuple(I[b[0]][b[1]]), tuple(O[b[0]][b[1]]), tuple(O[a[0]][a[1]])], mul(col, 1.18), m, uvs=[(0, 0), (0.2, 0), (0.2, 0.03), (0, 0.03)])
    if not FAR[0]:
        for u in (0.25, 0.75): tube(B, [at(u, v, -th - 0.5) for v in (0.04, 0.35, 0.65, 0.93)], 0.75, m, mul(inn, 0.8), seg=3, caps=False)
        if seams:
            for v in (0.33, 0.66): tube(B, [at(u, v, 0.05) for u in (0.03, 0.35, 0.68, 0.97)], 0.24, m, mul(col, 0.62), seg=3, caps=False)
            for u in (0.10, 0.30, 0.50, 0.70, 0.90): p = at(u, 0.16, 0); nut(B, p, (p - at(u, 0.16, -1)), m, 0.42, mul(col, 0.8))
def ibeam(B, a, b, h, w, m, col, up=(0, 0, 1)):
    """a rolled girder: web and two flanges, light on the flange edges"""
    a, b = V3(a), V3(b); d = (b - a).normalized(); s = d.cross(V3(up)).normalized(); u = s.cross(d); P = [(-w, h, 1.12), (w, h, 1.12), (w, h * 0.74, 0.8), (w * 0.2, h * 0.66, 0.62), (w * 0.2, -h * 0.66, 0.62), (w, -h * 0.74, 0.8), (w, -h, 0.9), (-w, -h, 0.9), (-w, -h * 0.74, 0.8), (-w * 0.2, -h * 0.66, 0.62), (-w * 0.2, h * 0.66, 0.62), (-w, h * 0.74, 0.8)]
    if FAR[0]: P = [P[0], P[1], P[6], P[7]]
    L = (b - a).length; vs, fs = sheet(B, [[p + s * x + u * z for x, z, _ in P] for p in (a, b)], m, lambda i, j: mul(col, P[j][2]), lambda i, j, p: (i * L / 24, j * 0.12), smooth=False, closed=True); [tri_fan(B, [v.co.copy() for v in (r if e else r[::-1])], m, mul(col, 1.2)) for r, e in ((vs[0], False), (vs[1], True))]
def glass7(B, m, p, a, L, W, col, lean=0.0, th=0.35):
    """a splinter lying flat: a long uneven piece with a bright edge"""
    x, y = Vector((math.cos(a), math.sin(a), lean)), Vector((-math.sin(a), math.cos(a), 0)); p = V3(p) + Vector((0, 0, th)); q = [p - x * L * 0.5 - y * W * 0.3, p - x * L * 0.1 - y * W * 0.55, p + x * L * 0.5 + y * W * 0.1, p - x * L * 0.2 + y * W * 0.5]; e = [v - Vector((0, 0, th)) for v in q]
    B.quad([tuple(v) for v in q], col, m); [B.quad([tuple(e[i]), tuple(e[(i + 1) % 4]), tuple(q[(i + 1) % 4]), tuple(q[i])], mul(col, 1.5), m) for i in range(4)] if not FAR[0] else None
def blade(B, m, p, d, h, w, col, bend=0.5):
    """a blade of dry grass or a sage leaf: broad low down, bent over, thin at the tip"""
    p = V3(p); o = Vector((math.cos(d), math.sin(d), 0)); t = Vector((-o.y, o.x, 0)) * w; a, b = [B.bm.verts.new(p + s * t) for s in (-1, 1)]; q = p + o * h * bend * 0.32 + Vector((0, 0, h * 0.62)); e = B.bm.verts.new(p + o * h * bend + Vector((0, 0, h)))
    if FAR[0]: F = [(a, b, e)]
    else: c, g = B.bm.verts.new(q - t * 0.72), B.bm.verts.new(q + t * 0.72); F = [(a, b, g, c), (c, g, e)]; [tint(B, v, (1.0, 1.0, 0.98)) for v in (c, g)]
    [tint(B, v, (0.55, 0.55, 0.50)) for v in (a, b)]; tint(B, e, (1.28, 1.25, 1.12))
    for f in F:
        f = B.bm.faces.new(f); f.material_index = m; f.smooth = True; B.facecol[f] = col
        for l in f.loops: v = l.vert.co; l[B.uv].uv = (((v - p).dot(t.normalized()) + p.x) / 9, v.z / 9)
def dust(B, fs, z0, z1, col=(1.16, 1.06, 0.88)):
    """sand lying on the low parts and tops of stones"""
    for v in {v for f in fs for v in f.verts}: k = max(0.0, min(1.0, (z1 - v.co.z) / (z1 - z0))); tint(B, v, tuple(1 + (c * (0.92 if k > 0.9 else 1) - 1) * k for c in col))

# ---- the AERIE's wreck --------------------------------------------------------------------------------------------------------------------
HUL, HUL_LT, GUN7, GUN7_DK = (0.80, 0.83, 0.86, 1), (0.98, 1.0, 1.02, 1), (0.40, 0.43, 0.49, 1), (0.19, 0.21, 0.25, 1)
SOOT, GLS, GLS_DK, GLD = (0.30, 0.26, 0.23, 1), (0.46, 0.82, 0.86, 1), (0.24, 0.50, 0.56, 1), (0.86, 0.62, 0.26, 1)
@model
def lib_aerie_dais_ci4():
    B = Builder(); m = B.mat(mk7("wreck")); far = FAR[0]; rnd = random.Random(SEED7 + 10); S = 24
    # two steps, their treads plated: the plates differ, a few have lost their paint; a gold line under the upper rim
    lathe(B, [(37.0, -4.9), (37.0, 0.9), (36.2, 1.8), (35.6, 2.6)], S, m, GUN7, caps=(False, False)); fs, rg = lathe(B, [(35.6, 2.6), (32.0, 2.9)], S, m, HUL, smooth=False, caps=(False, False)); n = len(rg[0])
    lathe(B, [(32.0, 2.9), (32.0, 3.6), (31.4, 4.1), (31.4, 4.7)], S, m, GUN7_DK, caps=(False, False)); lathe(B, [(31.7, 4.6), (32.2, 5.0), (31.8, 5.5)], S, m, GLD, caps=(False, False)); f2, _ = lathe(B, [(31.8, 5.5), (30.6, 6.0), (27.4, 6.0), (0.01, 6.0)], S, m, HUL, smooth=False, caps=(False, False))
    for i, f in enumerate(fs + f2): B.facecol[f] = mul(HUL, (1.0, 0.90, 0.95, 0.84, 1.03, 0.92, 0.70)[(i * 5 + i // n * 3) % 7])
    if not far:
        for k in range(12): a = (k + 0.5) / 12 * TAU; nut(B, (math.cos(a) * 34, math.sin(a) * 34, 2.75), (0, 0, 1), m, 0.6, GUN7)
    for s, x in enumerate((-15.0, 15.0)):
        T7 = Matrix.Translation(Vector((x, 0, 0)))
        lathe(B, [(12.4, 6.0), (12.4, 7.2), (11.4, 7.8), (11.4, 9.0), (10.9, 9.7), (9.1, 9.7), (8.9, 9.0), (8.9, 7.0)], 20, m, GUN7, T7, caps=(False, False)); lathe(B, [(11.5, 8.1), (11.9, 8.4), (11.5, 8.8)], 20, m, GLD if s else (0.42, 0.80, 0.86, 1), T7, caps=(False, False))
        lathe(B, [(8.9, 7.1), (0.01, 7.3)], 14, m, GUN7_DK if s == 0 else DUNE, T7, caps=(False, False)); lathe(B, [(5.2, 7.35), (4.6, 7.9), (3.0, 7.9), (0, 7.5)], 10, m, GUN7, T7, caps=(False, False)) if s == 0 else None
        # the tube's stump: one thick wall of glass broken off all round, tall behind and low in front, its rim bright
        K = 18 if not far else 10; H = [0.8 + max(0.0, 5.0 + 4.6 * math.sin(k / K * TAU + 0.5 + s) + (4.2 if k % 2 else -1.8) * rnd.uniform(0.5, 1)) for k in range(K)]; A = [k / K * TAU for k in range(K)]
        ring = lambda r, z: [V3((x + math.cos(a) * r, math.sin(a) * r, z(k))) for k, a in enumerate(A)]; vs, _ = sheet(B, [ring(10.3, lambda k: 9.3), ring(10.3, lambda k: 9.7 + H[k] * 0.5), ring(10.25, lambda k: 9.7 + H[k])], m, GLS, lambda i, j, p: (j * 0.12, i * 0.2), closed=True, smooth=False); vi, _ = sheet(B, [ring(9.7, lambda k: 9.3), ring(9.7, lambda k: 9.7 + H[k])], m, GLS_DK, lambda i, j, p: (j * 0.12, i * 0.3), closed=True, smooth=False, flip=True)
        sheet(B, [ring(10.25, lambda k: 9.7 + H[k]), ring(9.7, lambda k: 9.7 + H[k])], m, (0.86, 1.25, 1.28, 1), lambda i, j, p: (j * 0.12, i * 0.05), closed=True, smooth=False)
        for j in range(K): tint(B, vs[0][j], (0.55, 0.60, 0.62)); tint(B, vs[2][j], (1.25, 1.18, 1.16))
        if not far:
            for p, d in around(5, 11.2, 9.2, 0.3 + s): slab(B, p + d * 0.5, (2.2, 2.0, 1.8), m, GUN7_DK, bev=0.3, segs=1, rot=math.atan2(d.y, d.x)); nut(B, p + d * 0.6 + Vector((0, 0, 0.9)), (0, 0, 1), m, 0.45, HUL_LT)
        for k in range(3 if s == 0 else 2):                              # feed lines bent over the edge, their ends open
            a = k * 2.2 + 0.7 + s; o = Vector((math.cos(a), math.sin(a), 0)); b = V3((x, 0, 0)) + o * 5.8; P = [b + Vector((0, 0, 7)), b + Vector((0, 0, 11.5)) - o * 0.6, b + o * 1.6 + Vector((0, 0, 14.6 - k)), b + o * 5.2 + Vector((0, 0, 15.0 - 2 * k))]; tube(B, P, [1.0, 0.95, 0.9, 1.0], m, (GUN7, (0.60, 0.36, 0.24, 1), GUN7_DK)[k], seg=6); lathe(B, [(1.0, -0.6), (1.35, -0.4), (1.35, 0.3), (0.7, 0.3), (0.5, -0.8)], 7, m, GLD, frame(P[3], P[3] - P[2]), caps=(False, False)) if not far else None
    # the tube's cap, thrown clear: a domed lid on its edge against the step, its clamp ring outward
    M = frame((30.5, -26.5, 7.6), (0.34, -1.0, 0.30)); lathe(B, [(0, -6.0), (6.0, -5.2), (9.6, -3.2), (11.2, -0.8), (11.6, 0.2), (11.6, 2.0), (10.8, 2.6), (9.6, 2.6), (9.4, 1.4), (0, 1.1)], 20, m, HUL, M, caps=(False, False)); lathe(B, [(11.6, 0.5), (12.1, 1.0), (11.6, 1.6)], 20, m, GLD, M, caps=(False, False)); lathe(B, [(5.6, 1.35), (5.2, 2.2), (3.8, 2.2), (3.4, 1.4)], 12, m, GUN7_DK, M, caps=(False, False))
    if not far: [nut(B, M @ Vector((math.cos(k * TAU / 8) * 10.2, math.sin(k * TAU / 8) * 10.2, 2.6)), M.to_3x3() @ Vector((0, 0, 1)), m, 0.6, GUN7) for k in range(8)]
    dune(B, m, (-10, 30, -1.0), 38, 15.5, 11.0, 1.7, n=18, back=4); dune(B, m, (29, 19, -1.0), 15, 17, 8.0, 4.1); dune(B, m, (34, -29, -1.2), 12, 7, 3.2, 2.2, n=10); dune(B, m, (17, 5, 6.8), 9, 8, 3.0, 5.0, n=10)
    fit(B, (-48.65, -4.95, -45.42), (44.21, 21.58, 37.00)); B.finish("t", ao=0.30, reach=7.0, rays=0.5)

@model
def lib_aerie_dais_det_ci5():
    B = Builder(); m = B.mat(mk7("wreck")); far = FAR[0]; rnd = random.Random(SEED7 + 11)
    # the tube's glass: one big curved piece on the step, splinters fanned out from both stumps
    curved(B, m, T(3.0, -19.5, 8.3) @ RZ(0.35) @ Matrix.Rotation(-0.10, 4, "X"), 11.0, 10.0, 10.3, GLS, GLS_DK, 3.1, nu=5, nv=4, th=0.6, torn=0.5, seams=False)
    for k in range(26 if not far else 14):
        a = k * 2.4 + rnd.uniform(-0.3, 0.3); r = 15 + 21 * ((k * 7) % 26) / 26; x, y = math.cos(a) * r, math.sin(a) * r * 0.9; q = math.hypot(x, y)
        if (abs(x) - 15) ** 2 + y * y < 160: continue
        glass7(B, m, (x, y, 6.02 if q < 30 else (2.95 if q < 35 else 0.1)), rnd.uniform(0, TAU), rnd.uniform(2.6, 5.4), rnd.uniform(1.4, 2.8), GLS if k % 3 else (0.66, 0.96, 1.0, 1), rnd.uniform(-0.05, 0.12))
    # five conduits from the foot of the dais into the floor, clamped, one torn open with its leads out
    for k, a in enumerate((-2.55, -1.95, -0.95, 0.12, 2.95)):
        o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0)); L = (56, 50, 47, 56.4, 55.6)[k]; P = [o * 35.4 + Vector((0, 0, 2.2)), o * 39 + Vector((0, 0, 1.3)) + t * 0.6, o * (L * 0.5 + 21) + t * 2.0 * (1 if k % 2 else -1) + Vector((0, 0, 0.7)), o * L + Vector((0, 0, -1.6 if k % 2 else 0.6))]
        tube(B, P, 1.05 if k % 2 else 0.85, m, (GUN7_DK, (0.55, 0.34, 0.24, 1))[k % 2], seg=6); lathe(B, [(1.7, -0.7), (1.9, 0), (1.7, 0.7)], 7, m, GLD if k == 2 else GUN7, frame(P[1], P[2] - P[1]), caps=(True, True))
        if not far and k in (0, 2): [tube(B, [P[3], P[3] + o * 2 + t * j + Vector((0, 0, 0.9)), P[3] + o * 3.4 + t * j * 2.2 + Vector((0, 0, -0.4))], 0.22, m, ((0.9, 0.34, 0.2, 1), GLS, GLD)[j + 1], seg=3, caps=False) for j in (-1, 0, 1)]
    # the control stub in front: a leaning post, a cracked slanting desk with keys and two dead dials
    M = T(-4.0, -38.6, 0) @ RZ(0.22) @ Matrix.Rotation(0.10, 4, "Y"); slab(B, (0, 0, 0.5), (7.0, 4.6, 1.0), m, GUN7_DK, bev=0.25, segs=1, M=M); slab(B, (0, 0.5, 3.4), (3.2, 2.2, 5.4), m, GUN7, bev=0.3, segs=1, M=M); D = M @ T(0, -0.2, 6.6) @ Matrix.Rotation(0.55, 4, "X"); slab(B, (0, 0, 0), (8.0, 5.2, 1.3), m, HUL, bev=0.3, segs=1, M=D)
    q = lambda x0, y0, x1, y1, z, c: B.quad([tuple(D @ Vector(p)) for p in ((x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z))], c, m); q(-3.4, 0.0, 1.0, 2.1, 0.67, (0.16, 0.42, 0.48, 1)); q(-3.0, 0.9, -0.4, 1.1, 0.70, GLS); q(1.6, -2.0, 3.5, 2.1, 0.67, GUN7_DK)
    if not far: [q(-3.4 + i * 1.5, -2.0, -2.3 + i * 1.5, -0.9, 0.70, (GLD, HUL_LT, (0.8, 0.28, 0.2, 1))[i]) for i in range(3)]; [lathe(B, [(0.7, 0.66), (0.6, 0.95), (0, 0.9)], 7, m, c, D @ T(2.55, y), caps=(False, False)) for y, c in ((1.1, HUL_LT), (-0.9, GLD))]
    # cracked paving: slabs lifted at the rim, soot fanned out, a few bolts and clamps
    for k in range(9 if not far else 5): a = k * 0.72 + 0.4; o = Vector((math.cos(a), math.sin(a), 0)); slab(B, o * rnd.uniform(38.5, 41) + Vector((0, 0, 0.4)), (rnd.uniform(3, 6), rnd.uniform(2, 4), 1.2), m, mul(GUN7 if k % 3 else HUL, rnd.uniform(0.8, 1.05)), bev=0.2, segs=1, rot=a + rnd.uniform(-0.6, 0.6), M=Matrix.Rotation(rnd.uniform(-0.02, 0.02), 4, "X"))
    dune(B, m, (0, 40, -0.6), 26, 6, 2.4, 3.3, n=12); dune(B, m, (44, 14, -0.8), 9, 10, 2.0, 1.3, n=10); dune(B, m, (-44, -16, -0.8), 9, 8, 1.8, 6.3, n=10)
    fit(B, (-56.75, -2.00, -40.84), (56.75, 9.00, 41.75)); B.finish("t", ao=0.26, reach=4.0, rays=0.55)

@model
def lib_aerie_debris_ci4():
    B = Builder(); m = B.mat(mk7("wreck")); far = FAR[0]; rnd = random.Random(SEED7 + 12)
    curved(B, m, T(-36, -8, 6.0) @ RZ(0.42) @ Matrix.Rotation(-0.30, 4, "Y") @ Matrix.Rotation(0.16, 4, "X"), 35, 25, 17, HUL, GUN7_DK, 1.0, nu=7, nv=5, th=0.9)
    curved(B, m, T(6, 19, 3.4) @ RZ(-0.7) @ Matrix.Rotation(math.pi - 0.25, 4, "X"), 29, 19, 13, mul(HUL, 0.82), (0.44, 0.40, 0.38, 1), 2.0, nu=6, nv=4, th=0.8, torn=0.3)
    curved(B, m, T(34, -16, 4.2) @ RZ(1.3) @ Matrix.Rotation(0.22, 4, "Y"), 22, 14, 11, HUL_LT, GUN7_DK, 5.0, nu=5, nv=4, th=0.8)
    # a rib of the frame snapped in two: a lattice girder, one half lying, one jutting up
    ibeam(B, (-20, -23, 0.6), (-3, -22, 2.2), 2.0, 1.4, m, GUN7); ibeam(B, (-4, -22.5, 1.0), (24, -20.5, 15.6), 2.0, 1.4, m, GUN7)
    if not far:
        for k in range(4): p = V3((-4, -22.5, 1.0)).lerp(V3((24, -20.5, 15.6)), (k + 0.5) / 4.3); nut(B, p + Vector((0, -0.5, 0)), (0, -1, 0), m, 0.7, GLD); tube(B, [p + Vector((-3, -1.5, -3.0)), p + Vector((2.0, -1.5, 1.4))], 0.45, m, GUN7_DK, seg=4)
    # an engine pod half under the sand: banded can, gold ring, a finned mouth with a dead blue throat
    M = frame((56, 9.6, 5.6), (-0.74, 0.60, -0.20)); S = 18; fs, rg = lathe(B, [(0, -4.6), (5.6, -4.0), (8.8, -1.4), (10.4, 2.4), (10.9, 8.0), (10.9, 17.0), (10.2, 22.0), (9.2, 25.6), (8.0, 26.6), (7.6, 24.6), (3.0, 22.6), (0, 24.6)], S, m, HUL, M, caps=(False, False)); n = len(rg[0])
    for i, f in enumerate(fs): r = i // n; B.facecol[f] = mul((HUL, HUL, HUL, HUL, GUN7, HUL, GUN7, GUN7, GUN7_DK, GUN7_DK, GLS_DK)[r], 0.90 + 0.12 * ((i * 3) % 4) / 2)
    for z, r, c in ((2.4, 10.4, GUN7_DK), (8.0, 10.9, GLD), (17.0, 10.9, GUN7_DK)): lathe(B, [(r, z - 0.9), (r + 0.8, z - 0.3), (r + 0.8, z + 0.5), (r, z + 0.9)], S, m, c, M, caps=(False, False))
    if not far:
        for k in range(8): a = k / 8 * TAU; o = Vector((math.cos(a), math.sin(a), 0)); B.quad([tuple(M @ (o * r + Vector((0, 0, z)))) for r, z in ((3.0, 22.8), (7.7, 24.8), (7.7, 26.2), (3.4, 25.0))], HUL, m)
        for k in range(5): a = k / 5 * TAU; o = Vector((math.cos(a), math.sin(a), 0)); d = M.to_3x3() @ o; plate_at = M @ (o * 11.0 + Vector((0, 0, 12.5))); slab(B, (0, 0, 0), (5.0, 3.2, 0.7), m, mul(HUL, 0.86), bev=0.2, segs=1, M=frame(plate_at, d, up=M.to_3x3() @ Vector((0, 0, 1))))
    for k in range(9 if not far else 5):                                  # loose blocks: torn boxes and plate scraps, sunk at an angle
        x, y = rnd.uniform(-60, 62), rnd.uniform(-29, 29); slab(B, (0, 0, 0.6), (rnd.uniform(3, 7), rnd.uniform(2, 4.5), rnd.uniform(0.8, 2.6)), m, (GUN7, SOOT, HUL)[k % 3], bev=0.25, segs=1, jit=0.7, rnd=rnd, M=T(x, y, 0) @ RZ(rnd.uniform(0, 3)) @ Matrix.Rotation(rnd.uniform(-0.3, 0.3), 4, "X"))
    dune(B, m, (-43, 4, -1.0), 24, 12, 5.4, 1.0, n=12); dune(B, m, (6, 26, -1.2), 20, 9, 4.6, 3.0, n=12); dune(B, m, (53, 19, -1.4), 19, 13, 7.0, 2.4, n=14, back=3); dune(B, m, (35, -24, -1.2), 14, 8, 3.2, 5.5, n=10); dune(B, m, (-14, -27, -1.0), 15, 6, 2.6, 0.4, n=10)
    fit(B, (-67.80, -6.95, -35.27), (71.70, 18.81, 36.13)); B.finish("t", ao=0.30, reach=6.0, rays=0.5)

@model
def lib_aerie_debris_det_ci5():
    B = Builder(); m = B.mat(mk7("wreck")); far = FAR[0]; rnd = random.Random(SEED7 + 13)
    # a girder end with its braces, two tail fins stood in the sand, a nozzle ring, cables, rods, plate scraps and glass
    ibeam(B, (-36, 19, 0.8), (-12, 24, 6.4), 1.9, 1.5, m, GUN7); [tube(B, [(-30 + k * 8, 20.6 + k * 1.4, 2.4 + k * 1.8), (-31 + k * 9, 14.5 + k, 0.2)], 0.6, m, (0.52, 0.34, 0.25, 1), seg=5) for k in range(3)]
    for x, y, a, h, lean in ((42, 27, 0.9, 20.5, 0.10), (55, 0, 0.35, 15.0, -0.24)):
        M = T(x, y, -1.5) @ RZ(a) @ Matrix.Rotation(lean, 4, "X"); P = [(-7, 0), (6, 0), (3.6, h * 0.9), (1.2, h + 1.0), (-2.4, h * 0.94)]; t = 0.75
        for s in (-1, 1): tri_fan(B, [M @ Vector((px, s * t * (1 - 0.6 * pz / h), pz)) for px, pz in (P if s < 0 else P[::-1])], m, mul(HUL, 1.0 if s < 0 else 0.86), 20)
        for i in range(5): p, q = P[i], P[(i + 1) % 5]; w = lambda e, s: M @ Vector((e[0], s * t * (1 - 0.6 * e[1] / h), e[1])); B.quad([tuple(w(q, -1)), tuple(w(p, -1)), tuple(w(p, 1)), tuple(w(q, 1))], GLD if i in (2, 3) else GUN7, m)
        if not far:
            for s in (-1, 1):
                for z in (0.30, 0.60): tube(B, [M @ Vector((-5.6 + z * 4, s * (t + 0.05) * (1 - 0.6 * z), h * z)), M @ Vector((5.2 - z * 2.6, s * (t + 0.05) * (1 - 0.6 * z), h * z))], 0.24, m, GUN7_DK, seg=3, caps=False)
                [nut(B, M @ Vector((-4 + 2.6 * j, s * t * 0.96, 2.6)), M.to_3x3() @ Vector((0, s, 0)), m, 0.42, GUN7) for j in range(4)]
    M = T(30, 14, 1.4) @ Matrix.Rotation(0.30, 4, "Y"); lathe(B, [(7.0, -1.2), (8.4, -0.8), (8.6, 0.8), (7.6, 1.6), (6.4, 1.3), (6.2, -0.8), (7.0, -1.2)], 18, m, GUN7, M, caps=(False, False)); lathe(B, [(8.55, -0.5), (9.0, 0), (8.55, 0.5)], 18, m, GLD, M, caps=(False, False))
    for k in range(5 if not far else 3):                                  # cables
        x, y, a = (-44, 18, 6, 34, -20)[k], (-14, -8, 4, -26, -2)[k], (0.4, -0.5, 1.2, 0.2, -1.1)[k]; o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0)); tube(B, [V3((x, y, 0.4)) + o * (i * 3.6 - 9) + t * 2.6 * math.sin(i * 1.4 + k) + Vector((0, 0, 1.6 * (i == 2))) for i in range(6)], 0.55, m, (GUN7_DK, (0.72, 0.30, 0.20, 1))[k % 2], seg=5)
    for k in range(12 if not far else 6):                                 # scraps of skin, curled
        a = k * 2.4; r = 12 + 38 * ((k * 5) % 12) / 12; curved(B, m, T(math.cos(a) * r, math.sin(a) * r * 0.56, 0.5) @ RZ(a * 1.7) @ Matrix.Rotation(rnd.uniform(-0.3, 0.3), 4, "X"), rnd.uniform(4, 8), rnd.uniform(3, 5.5), rnd.uniform(3, 6), mul(HUL if k % 3 else SOOT, rnd.uniform(0.85, 1.1)), GUN7_DK, k * 1.7, nu=2, nv=2, th=0.35, torn=0.6, seams=False) if k % 2 == 0 else slab(B, (0, 0, 0.4), (rnd.uniform(1.6, 3.4), rnd.uniform(1.2, 2.2), 0.9), m, GUN7 if k % 3 else GLD, bev=0.15, segs=1, M=T(math.cos(a) * r, math.sin(a) * r * 0.56, 0) @ RZ(a))
    for k in range(10 if not far else 5): glass7(B, m, (rnd.uniform(-46, 48), rnd.uniform(-26, 26), 0.1), rnd.uniform(0, TAU), rnd.uniform(2, 4), rnd.uniform(1, 2), GLS)
    for k in range(4): x, y, a = rnd.uniform(-46, 40), rnd.uniform(-28, 26), rnd.uniform(0, 3); tube(B, [(x, y, 0.5), (x + math.cos(a) * 8, y + math.sin(a) * 8, 1.4)], 0.42, m, GUN7, seg=5)
    dune(B, m, (44, 24, -1.4), 11, 6, 2.6, 1.9, n=10); dune(B, m, (54, 1, -1.4), 5.5, 7, 2.2, 0.8, n=10); dune(B, m, (-34, 17, -1.2), 11, 6, 2.2, 2.8, n=10)
    fit(B, (-51.69, -6.61, -33.89), (59.53, 21.30, 30.08)); B.finish("t", ao=0.26, reach=4.0, rays=0.55)

# ---- the statues' pedestals --------------------------------------------------------------------------------------------------------------
GILT, GILT_DK = (1.10, 0.80, 0.34, 1), (0.66, 0.46, 0.20, 1)
def nameplate(B, m, y, z0, z1, w, rim, face, ink, lean=0.0):
    """the name plate: a bevelled frame standing off the stone, a sunk field with two cut lines, a stud in each corner"""
    zc, h = (z0 + z1) / 2, z1 - z0; slab(B, (0, y + 0.3, zc), (w + 1.5, 2.6, h + 1.5), m, rim, bev=0.35, segs=1); q = lambda x0, a, x1, b, d, c: B.quad([(x0, y + d, a), (x1, y + d, a), (x1, y + d, b), (x0, y + d, b)], c, m)
    q(-w / 2, z0, w / 2, z1, -1.02, mul(face, 0.62)); q(-w / 2 + 0.25, z0 + 0.25, w / 2 - 0.05, z1 - 0.05, -1.05, face); q(-w * 0.37, zc + h * 0.10, w * 0.37, zc + h * 0.24, -1.09, ink); q(-w * 0.25, zc - h * 0.22, w * 0.25, zc - h * 0.12, -1.09, ink)
    if not FAR[0]: [nut(B, (x * (w / 2 + 0.38), y - 1.0, zc + s * (h / 2 + 0.38)), (0, -1, 0), m, 0.26, mul(rim, 1.35)) for x in (-1, 1) for s in (-1, 1)]
def shades(B, rg, ks):
    for i, k in enumerate(ks): [tint(B, v, (k, k, k)) for v in rg[i]]
def topring(B, m, r, z, seg, c, line, smooth=False):
    """the seat the statue stands on: a polished field, a let-in line round it"""
    lathe(B, [(r, z), (r - 0.9, z), (r - 1.05, z - 0.12), (r - 1.45, z - 0.12), (r - 1.6, z)], seg, m, c, smooth=smooth, caps=(False, False)); fs, _ = lathe(B, [(r - 1.6, z), (0.01, z)], seg, m, c, smooth=False, caps=(False, False)); return fs
def frame4(B, m, r, z0, z1, w, col, field, k0=0, th=0.5):
    """a sunk panel on each side of a square shaft (half width r), a raised moulding round it; the front (k 0) is left to the name plate when k0 = 1"""
    for k in range(k0, 4):
        M = RZ(k * TAU / 4); q = [M @ Vector(p) for p in ((-w, -r - 0.03, z0), (w, -r - 0.03, z0), (w, -r - 0.03, z1), (-w, -r - 0.03, z1))]; board(B, q, m, field); o = M.to_3x3() @ Vector((0, -1, 0))
        for i in range(4): a, b = q[i], q[(i + 1) % 4]; mould(B, [(0, -0.5), (th, -0.2), (th, 0.25), (0, 0.55)], a, b, o, m, col, up=o.cross(b - a).normalized(), T=16)
@model
def lib_cps1_marble_round():
    B = Builder(); m = B.mat(mk7("ped")); far = FAR[0]; MA, SH = (1.0, 0.98, 0.95, 1), (0.82, 0.79, 0.76, 1); S = 28
    fs, rg = lathe(B, [(10.5, 0), (10.5, 1.5), (10.1, 1.9), (9.7, 1.9), (10.0, 2.7), (9.5, 3.5), (8.7, 3.6), (8.2, 4.1), (8.3, 4.5), (7.9, 5.0)], S, m, MA, caps=(False, False)); shades(B, rg, (0.80, 1.06, 1.04, 0.62, 1.0, 1.06, 0.66, 0.74, 1.05, 0.90))
    N = round(32 / SEGK[0]) if not far else 14; f, r2 = lathe(B, [(7.5, 5.0), (7.2, 5.6), (7.0, 14.0), (7.3, 14.6)], N, m, MA, rf=lambda k, i: 1.0 if k % 2 == 0 or i in (0, 3) or far else 0.925, caps=(False, False))
    for i in (1, 2):
        for k, v in enumerate(r2[i]): q = 1.08 if k % 2 == 0 else 0.66; tint(B, v, (q, q, q * 0.99))
    fs, rg = lathe(B, [(7.3, 14.6), (7.9, 14.8), (7.6, 15.3), (8.3, 15.6), (9.1, 16.3), (9.5, 16.5), (9.5, 17.5), (9.1, 18.0)], S, m, MA, caps=(False, False)); shades(B, rg, (0.72, 1.05, 0.68, 0.84, 0.98, 1.08, 1.06, 1.10))
    for z, r, h in ((3.4, 9.5, 0.55), (14.45, 7.35, 0.5), (16.75, 9.5, 0.5)): hoop(B, r, z, h, m, GILT, S, 0.28)
    topring(B, m, 9.1, 18.0, S, MA, GILT); hoop(B, 7.5, 17.86, 0.12, m, GILT, S if not far else 10, -0.35)
    nameplate(B, m, -7.2, 6.8, 11.2, 7.0, GILT, (1.16, 0.92, 0.50, 1), (0.26, 0.18, 0.12, 1)); fit(B, (-10.5, 0, -10.5), (10.5, 18, 10.5)); B.finish("t", ao=0.30, reach=3.0, rays=0.55)

@model
def lib_cps1_ice_round():
    B = Builder(); m = B.mat(mk7("frost")); far = FAR[0]; rnd = random.Random(SEED7 + 21); IC, DP, SN = (0.94, 0.98, 1.02, 1), (0.52, 0.72, 0.94, 1), (1.22, 1.16, 1.10, 1); S = 16
    w = lambda k, i: 1 + 0.05 * math.sin(k * 2.3) + 0.04 * math.sin(k * 5.1 + 1)
    fs, rg = lathe(B, [(10.3, 0), (10.2, 1.5), (9.2, 2.6), (8.7, 3.8)], S, m, IC, rf=w, smooth=False, caps=(False, False)); shades(B, rg, (0.70, 1.0, 1.08, 0.80)); lathe(B, [(9.0, 3.65), (6.6, 4.3)], S, m, SN, caps=(False, False)); f2, rg = lathe(B, [(8.0, 3.7), (6.9, 6.0), (6.7, 10.0), (7.0, 13.4), (8.0, 15.2)], 11, m, DP, rf=lambda k, i: 1 + 0.06 * math.sin(k * 3.7), smooth=False, caps=(False, False), a0=0.28); shades(B, rg, (0.62, 0.95, 1.12, 1.12, 0.80))
    for i, f in enumerate(fs + f2): B.facecol[f] = mul(B.facecol[f], 0.86 + 0.09 * ((i * 5) % 5))
    lathe(B, [(8.0, 15.2), (9.3, 15.7), (9.6, 16.4), (9.5, 17.3)], S, m, IC, rf=w, smooth=False, caps=(False, False)); f, rg = lathe(B, [(9.6, 16.9), (9.9, 17.2), (9.5, 17.8), (8.2, 18.0), (0.01, 18.0)], S, m, SN, rf=lambda k, i: 1 + (0.05 * math.sin(k * 1.9) if i < 2 else 0), caps=(False, False)); [v.co.__setitem__(2, v.co.z - 0.55 * abs(math.sin(k * 1.3))) for k, v in enumerate(rg[0])]
    for k in range(17 if not far else 9):                                 # icicles, long and short, under the lip
        a = k / (17 if not far else 9) * TAU + rnd.uniform(-0.1, 0.1); L = (1.4, 3.4, 2.2, 1.0, 4.2)[k % 5] * rnd.uniform(0.8, 1.1)
        if abs(a - 1.5 * math.pi) < 0.55: L = min(L, 1.5)
        lathe(B, [(0.05, -L), (0.24, -L * 0.5), (0.52, 0.3)], 5, m, IC, T(math.cos(a) * 9.1, math.sin(a) * 9.1, 16.2), caps=(False, False))
    for a, n in ((0.7, 4), (2.5, 3), (4.0, 3), (5.45, 4)):                # crystals grown up round the foot
        for k in range(n if not far else 2): o = Vector((math.cos(a + k * 0.16 - 0.2), math.sin(a + k * 0.16 - 0.2), 0)); spike(B, o * (9.4 + 0.5 * (k % 2)) + Vector((0, 0, -0.3)), o * rnd.uniform(0.25, 0.6) + Vector((0, 0, 1)), rnd.uniform(3.0, 5.6) * (1.2 if k == 1 else 0.8), rnd.uniform(0.7, 1.1), m, IC if k % 2 else DP, seg=5)
    lathe(B, [(11.2, -0.6), (10.9, 0.3), (9.6, 1.7)], S, m, SN, rf=lambda k, i: 1 + 0.05 * math.sin(k * 2.7), caps=(False, False)); nameplate(B, m, -7.0, 6.8, 11.2, 7.0, (0.62, 0.80, 0.98, 1), (1.10, 0.90, 0.56, 1), (0.16, 0.20, 0.30, 1))
    fit(B, (-10.67, -0.6, -12.01 + 0.9), (11.44, 18.0, 11.05)); B.finish("t", ao=0.28, reach=3.0, rays=0.55)

@model
def lib_cps1_crystal_tiered():
    B = Builder(); m = B.mat(mk7("violet")); far = FAR[0]; rnd = random.Random(SEED7 + 22); VI, DK7, LT = (0.86, 0.80, 0.96, 1), (0.52, 0.44, 0.72, 1), (1.20, 1.16, 1.24, 1); a0 = TAU / 16
    PR = [(10.6, 0), (10.6, 2.6), (9.9, 3.6), (9.0, 3.8), (8.9, 7.2), (8.3, 8.2), (7.3, 8.5), (7.0, 17.0), (7.4, 17.8), (8.4, 18.5), (8.4, 19.4), (7.9, 20.0)]
    fs, rg = lathe(B, PR, 8, m, VI, smooth=False, caps=(False, False), a0=a0)
    for i, f in enumerate(fs): r = i // len(rg[0]); B.facecol[f] = mul(LT if r in (1, 4, 8, 10) else (DK7 if r in (2, 5) else VI), 0.80 + 0.10 * ((i * 5 + r) % 5))
    f = topring(B, m, 7.9, 20.0, 8, LT, VI) if False else lathe(B, [(7.9, 20.0), (5.4, 20.0), (0.01, 20.0)], 8, m, LT, smooth=False, caps=(False, False), a0=a0)[0]; [B.facecol.__setitem__(g, mul(LT, 0.84 + 0.07 * ((i * 3) % 5))) for i, g in enumerate(f)]
    if not far:                                                          # each side of the shaft cut with a long facet
        for k in range(8):
            if k == 6: continue
            a = a0 + (k + 0.5) / 8 * TAU; o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0)); R = lambda z: (7.3 - 0.3 * (z - 8.5) / 8.5) * math.cos(TAU / 16); q = [o * R(z) + t * w + Vector((0, 0, z)) for z, w in ((9.4, 0.0), (11.4, 1.9), (14.6, 1.9), (16.4, 0.0), (14.6, -1.9), (11.4, -1.9))]; c = o * (R(13) + 0.75) + Vector((0, 0, 13))
            for i in range(6): f = tri_fan(B, [q[i], q[(i + 1) % 6], c], m, mul(LT, (0.72, 0.95, 1.12, 1.18, 1.0, 0.78)[i]), 9)
    for k in range(4):                                                   # clusters grown out of the corners
        a = k * TAU / 4 + TAU / 8; o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0))
        for j in range(5 if not far else 3): gem(B, o * (9.7 - 0.3 * j) + t * (j - 2) * 1.1 + Vector((0, 0, -0.6)), o * rnd.uniform(0.15, 0.45) + t * (j - 2) * 0.16 + Vector((0, 0, 1)), (3.4, 5.4, 8.2, 6.0, 3.0)[j] * rnd.uniform(0.85, 1.1), (0.7, 0.9, 1.2, 1.0, 0.7)[j], m, (VI, LT, (0.92, 0.66, 1.0, 1), VI, DK7)[j], seg=5 if not far else 4)
    nameplate(B, m, -7.0, 11.4, 15.6, 5.6, (0.92, 0.80, 0.42, 1), (1.12, 1.06, 0.54, 1), (0.22, 0.12, 0.30, 1)); fit(B, (-10.16, -0.73, -10.18), (11.11, 20.0, 10.16)); B.finish("t", ao=0.26, reach=3.0, rays=0.55)

def bronze(shape):
    B = Builder(); m = B.mat(mk7("verd")); far = FAR[0]; BR, BD, BL = (1.0, 0.98, 0.94, 1), (0.60, 0.58, 0.56, 1), (1.32, 1.22, 1.06, 1); S = 26; bv = 0.35
    if shape == "round":
        fs, rg = lathe(B, [(10.5, 0), (10.5, 1.3), (10.0, 1.8), (9.5, 1.9), (9.9, 2.6), (9.5, 3.4), (8.6, 3.6), (7.7, 4.4), (7.2, 5.0), (7.1, 14.4), (7.7, 15.0), (8.8, 15.8), (9.5, 16.3), (9.5, 17.4), (9.1, 18.0)], S, m, BR, caps=(False, False)); shades(B, rg, (0.70, 1.08, 1.04, 0.58, 1.0, 1.08, 0.60, 0.72, 0.84, 0.86, 0.70, 0.92, 1.08, 1.12, 1.16))
        topring(B, m, 9.1, 18.0, S, BR, BL)
        for k in range(8):                                               # cast ribs with a leaf at the head of each
            a = (k + 0.5) / 8 * TAU; M = RZ(a) @ T(7.1, 0, 0) @ RZ(TAU / 4)
            if far: continue
            tube(B, [M @ Vector((0, 0, 4.7)), M @ Vector((0, -0.25, 6.2)), M @ Vector((0, -0.25, 13.0)), M @ Vector((0, -0.6, 14.6)), M @ Vector((0, -1.9, 15.9))], [0.8, 0.5, 0.5, 0.75, 0.4], m, BL, seg=5); lathe(B, [(1.15, 0), (0.95, 0.5), (0, 0.8)], 7, m, BL, frame(M @ Vector((0, -0.2, 13.4)), M.to_3x3() @ Vector((0, -1, 0))), caps=(False, False))
        for z in (5.6, 13.9): hoop(B, 7.1, z, 0.7, m, BL, S, 0.35)
        if not far: [nut(B, p, (0, 0, 1), m, 0.42, BL) for p, d in around(12, 9.0, 3.5, 0.13)]
    else:
        for z, a, h, c in ((0.9, 20.9, 1.8, BR), (2.6, 18.8, 1.6, BR), (3.9, 16.4, 1.0, BD), (9.7, 13.8, 10.8, BR), (15.4, 15.8, 0.9, BD), (16.9, 18.8, 2.2, BR)): slab(B, (0, 0, z), (a, a, h), m, c, bev=0 if far else bv, segs=1)
        frame4(B, m, 6.9, 5.8, 13.6, 4.9, BL, (0.72, 0.72, 0.70, 1), 1); q = 8.4; board(B, [(-q, -q, 18.0), (q, -q, 18.0), (q, q, 18.0), (-q, q, 18.0)], m, mul(BR, 0.92)); [mould(B, [(0, -0.35), (0.14, 0), (0, 0.35)], RZ(k * TAU / 4) @ Vector((-7.6, -7.6, 18.0)), RZ(k * TAU / 4) @ Vector((7.6, -7.6, 18.0)), (0, 0, 1), m, BL, up=RZ(k * TAU / 4).to_3x3() @ Vector((0, 1, 0))) for k in range(4)]
        for k in range(4):
            M = RZ(k * TAU / 4)
            if far: continue
            tube(B, [M @ Vector((6.9, -6.9, 4.4)), M @ Vector((6.9, -6.9, 15.2))], 0.75, m, BL, seg=6, caps=False); lathe(B, [(1.6, 0), (1.3, 0.9), (0.9, 1.3), (0.9, 1.8)], 8, m, BL, M @ T(6.9, -6.9, 4.3), caps=(False, False)); [nut(B, M @ Vector((x, -10.45, 0.95)), M.to_3x3() @ Vector((0, -1, 0)), m, 0.45, BL) for x in (-8, -4, 0, 4, 8)]; [nut(B, M @ Vector((x, -9.4, 16.9)), M.to_3x3() @ Vector((0, -1, 0)), m, 0.42, BL) for x in (-7.5, -2.5, 2.5, 7.5)]
            if k: lathe(B, [(2.5, 0), (2.7, 0.5), (2.2, 0.8), (1.6, 0.5), (0.8, 1.0), (0, 1.1)], 12, m, BL, frame(M @ Vector((0, -6.95, 9.7)), M.to_3x3() @ Vector((0, -1, 0))), caps=(False, False))        # a boss in each panel
    nameplate(B, m, -7.0, 6.9, 11.7, 7.0, BL, (1.42, 1.32, 1.02, 1), (0.22, 0.20, 0.18, 1)); r = 10.5 if shape == "round" else 10.48; fit(B, (-r, 0, -r), (r, 18, r)); B.finish("t", ao=0.30, reach=3.0, rays=0.55)
@model
def lib_cps1_bronze_round(): bronze("round")
@model
def lib_cps1_bronze_square(): bronze("square")

@model
def lib_cps1_alloy_tiered():
    B = Builder(); m = B.mat(mk7("alloy")); far = FAR[0]; AL, AD, AT, CY = (0.50, 0.55, 0.64, 1), (0.21, 0.24, 0.30, 1), (0.92, 0.98, 1.06, 1), (0.35, 1.25, 1.35, 1)
    def tier(r, z0, z1, c, cut, top=True, lip=0.5):                       # a block with cut corners: eight sides, a chamfer all round the top
        def pts(q, z): e = q - cut; return [Vector(p + (z,)) for p in ((-e, -q), (e, -q), (q, -e), (q, e), (e, q), (-e, q), (-q, e), (-q, -e))]
        vs, fs = sheet(B, [pts(r, z0), pts(r, z1 - lip), pts(r - lip, z1)], m, c, lambda i, j, p: (((p.x if j in (0, 1, 4, 5) else p.y)) / 16, p.z / 16), closed=True, smooth=False); [B.facecol.__setitem__(f, mul(c, 1.35)) for f in fs[8:]]
        if top: f = B.bm.faces.new([B.bm.verts.new(v.co) for v in vs[2]]); f.material_index = m; B.facecol[f] = mul(c, 1.08); [l[B.uv].__setattr__("uv", (l.vert.co.x / 16, l.vert.co.y / 16)) for l in f.loops]
    tier(10.98, 0, 3.4, AL, 2.4); tier(9.7, 3.4, 4.0, AD, 2.2, False, 0.1); tier(9.7, 4.0, 4.5, CY, 2.2, False, 0.1); tier(9.6, 4.5, 8.2, AL, 2.2); tier(7.4, 8.2, 9.0, AD, 1.8, False, 0.1); tier(7.4, 9.0, 17.6, AL, 1.8, False, 0.1); tier(7.8, 17.0, 17.4, CY, 1.9, False, 0.1); tier(8.5, 17.4, 20.0, AL, 2.0)
    q = 6.0; board(B, [(-q, -q, 20.02), (q, -q, 20.02), (q, q, 20.02), (-q, q, 20.02)], m, AT); q = 5.6; board(B, [(-q, -q, 20.0), (q, -q, 20.0), (q, q, 20.0), (-q, q, 20.0)], m, AD) if False else None
    for k in range(4):
        M = RZ(k * TAU / 4); N7 = M.to_3x3() @ Vector((0, -1, 0)); P = lambda x, y, z: tuple(M @ Vector((x, y, z)))
        for x0, x1 in ((-7.6, -0.4), (0.4, 7.6)): plate(B, [P(x0, -10.98, 0.5), P(x1, -10.98, 0.5), P(x1, -10.98, 2.6), P(x0, -10.98, 2.6)], 0.3, 0.3, m, mul(AL, 1.18))
        plate(B, [P(-6.4, -9.6, 5.0), P(6.4, -9.6, 5.0), P(6.4, -9.6, 7.3), P(-6.4, -9.6, 7.3)], 0.3, 0.3, m, mul(AL, 1.10))
        if k == 0: continue
        plate(B, [P(-4.6, -7.4, 9.8), P(4.6, -7.4, 9.8), P(4.6, -7.4, 16.2), P(-4.6, -7.4, 16.2)], 0.4, 0.5, m, AD)
        if far: continue
        if k == 2: [B.quad([P(-3.6, -7.86, z), P(3.6, -7.86, z), P(3.6, -8.3, z + 0.55), P(-3.6, -8.3, z + 0.55)], AT, m) for z in (10.8, 12.0, 13.2, 14.4)]                                  # louvres behind
        else: lathe(B, [(2.5, 0.35), (2.7, 0.9), (2.1, 1.1), (1.8, 0.7)], 12, m, AT, frame(P(0, -7.4, 13), N7), caps=(False, False)); lathe(B, [(1.8, 0.75), (0, 0.95)], 12, m, CY, frame(P(0, -7.4, 13), N7), caps=(False, False))        # a port glowing on each side
        [nut(B, P(x, -7.45, z), N7, m, 0.35, AT) for x in (-5.2, 5.2) for z in (10.0, 16.0)]
    if not far: [tube(B, [(s * 7.0, 6.6, 8.2), (s * 7.6, 7.2, 10.0), (s * 7.4, 7.0, 15.4), (s * 6.4, 6.4, 17.2)], 0.5, m, AD, seg=5, caps=False) for s in (-1, 1)]
    nameplate(B, m, -7.4, 11.2, 15.6, 6.6, AT, (0.12, 0.20, 0.26, 1), CY); fit(B, (-10.98, 0, -10.98), (10.98, 20.0, 10.98)); B.finish("t", ao=0.28, reach=3.0, rays=0.55)

def ruin(kind, lo, hi, seed, base, dark, moss_c):
    """a pedestal of laid blocks gone to ruin: courses with open joints, a corner of the cap broken off and lying at the foot, a crack through the slab"""
    B = Builder(); m = B.mat(mk7(kind)); far = FAR[0]; rnd = random.Random(seed); bv = 0.5
    def course(r, z0, z1, n, off, skip=()):                               # one course: blocks along each side, turning the corner in bond
        t = 3.2
        for k in range(4):
            M = RZ(k * TAU / 4); L = 2 * r - t; w = [rnd.uniform(0.8, 1.2) for _ in range(n)]; s = sum(w); x = -r + (t if off else 0)
            for i in range(n):
                W = w[i] / s * L; b = (k, i) in skip
                if not b:
                    fs = stone6(B, (x + W / 2, -r + t / 2 + rnd.uniform(-0.12, 0.10), (z0 + z1) / 2), (W - 0.14, t, z1 - z0 - 0.10), m, base, rnd, bev=bv if k == 0 or (z0 < 1 and k != 2) else 0, M=M @ RZ(rnd.uniform(-0.012, 0.012)), jit=0.13); B.bm.normal_update(); o = M.to_3x3() @ Vector((0, 1, 0))
                    bmesh.ops.delete(B.bm, geom=[f for f in fs if f.normal.dot(o) > 0.9 or f.normal.z < -0.9], context="FACES")      # (the side turned to the core and the bed never show)
                x += W
    q = 9.6; B.box((0, 0, 7.9), (12.6, 12.6, 15.4), dark, m)            # what shows in the joints
    course(10.2, 0, 2.6, 3, 0, ((1, 2),)); course(9.1, 2.6, 4.4, 2, 1); course(7.1, 4.4, 8.0, 2, 0); course(7.0, 8.0, 11.4, 2, 1); course(7.1, 11.4, 14.6, 2, 0, ((1, 1),)); course(8.0, 14.6, 15.8, 2, 1, ((1, 1),))
    # the cap: one slab cracked across, its back right corner gone
    for poly, z, c in (([(-9.4, -9.4), (3.0, -9.4), (0.4, -2.0), (1.6, 3.2), (-0.4, 9.4), (-9.4, 9.4)], 18.0, 1.05), ([(3.3, -9.4), (9.4, -9.4), (9.4, 2.4), (7.2, 3.6), (6.0, 6.2), (3.6, 7.0), (2.6, 9.4), (-0.1, 9.4), (1.9, 3.2), (0.7, -2.0)], 17.9, 0.98)):
        cx, cy = sum(p[0] for p in poly) / len(poly), sum(p[1] for p in poly) / len(poly); s = lambda p, d: Vector((cx + (p[0] - cx) * d, cy + (p[1] - cy) * d, 0)); u = lambda i, j, p: ((p.x + p.y * 0.3) / 16, (p.z + p.y * 0.8) / 16)
        vs, fs = sheet(B, [[s(p, 0.985) + Vector((0, 0, 15.8)) for p in poly], [s(p, 1.0) + Vector((0, 0, 16.2 + 0.2 * nz(p[0], p[1], 2, 0.6))) for p in poly], [s(p, 1.0) + Vector((0, 0, z - 0.5)) for p in poly], [s(p, 0.95) + Vector((0, 0, z)) for p in poly]], m, mul(base, c), u, closed=True); shades(B, vs, (0.62, 0.96, 1.05, 1.12)); f = B.bm.faces.new([B.bm.verts.new(v.co) for v in vs[3]]); f.material_index = m; B.facecol[f] = mul(base, c * 1.06)
        for l in f.loops: l[B.uv].uv = (l.vert.co.x / 16, l.vert.co.y / 16)
    stone6(B, (0, 0, 0), (5.2, 4.4, 2.2), m, base, rnd, bev=0.4, M=T(9.0, 10.0, 1.5) @ RZ(0.7) @ Matrix.Rotation(0.42, 4, "Y"), jit=0.7); stone6(B, (0, 0, 0), (3.4, 2.6, 2.0), m, base, rnd, bev=0.35, M=T(10.6, 3.6, 0.8) @ RZ(0.2) @ Matrix.Rotation(-0.3, 4, "X"), jit=0.5)
    for k in range(5 if not far else 3): a = rnd.uniform(-0.5, 2.6); p = (math.cos(a) * rnd.uniform(9.8, 11.6), math.sin(a) * rnd.uniform(9.8, 11.6), -0.2); pebble(B, p, (rnd.uniform(0.5, 1.1), rnd.uniform(0.5, 0.9)), rnd.uniform(0.5, 1.0), m, mul(base, rnd.uniform(0.8, 1.05)), rnd, sub=0, amp=0.4)
    if kind == "sand7": dune(B, m, (-6.4, -3.2, -0.6), 5.6, 9.4, 2.8, 1.1, col=(1.06, 1.02, 0.92, 1), n=12); dune(B, m, (5.0, 9.0, -0.6), 7.6, 4.8, 2.0, 2.9, col=(1.06, 1.02, 0.92, 1), n=10)
    B.bm.normal_update(); fs = [f for f in B.bm.faces]; moss(B, fs, *moss_c); nameplate(B, m, -7.05, 6.6, 11.2, 6.8, mul(dark, 1.5), (1.16, 0.92, 0.52, 1) if kind != "sand7" else (0.92, 0.78, 0.50, 1), (0.20, 0.15, 0.11, 1)); fit(B, lo, hi); B.finish("t", ao=0.32, reach=3.0, rays=0.5)
@model
def lib_cps1_sand_ruin(): ruin("sand7", (-11.63, -0.80, -13.09), (12.17, 18.0, 10.44), SEED7 + 31, (1.0, 0.98, 0.95, 1), (0.40, 0.31, 0.24, 1), (0.10, 3.0, (1.10, 1.04, 0.92)))
@model
def lib_cps1_stone_ruin(): ruin("granite7", (-11.45, -0.30, -13.09), (12.68, 18.0, 12.70), SEED7 + 32, (0.94, 0.95, 0.97, 1), (0.28, 0.28, 0.29, 1), (0.10, 5.0, (0.68, 0.84, 0.48)))

# ---- the roads ------------------------------------------------------------------------------------------------------------------------------
@model
def lib_or1_scrub_patch():
    B = Builder(); m = B.mat(mk7("wreck")); far = FAR[0]; rnd = random.Random(SEED7 + 41); SAGE = ((0.70, 0.74, 0.46, 1), (0.58, 0.66, 0.40, 1), (0.84, 0.84, 0.56, 1)); STRAW = ((0.84, 0.72, 0.42, 1), (0.72, 0.60, 0.36, 1), (0.92, 0.82, 0.54, 1), (0.62, 0.58, 0.34, 1))
    for i in range(5):                                                    # sagebrush: woody stems, leaves in sprays round a low dome
        a = i * 2.51 + 0.4; r = (6, 15, 20, 12, 22)[i]; x, y, R = math.cos(a) * r, math.sin(a) * r, (4.6, 3.6, 4.2, 3.2, 3.6)[i]; n = 26 if not far else 12
        for k in range(4 if not far else 0): b = k * 1.7 + i; tube(B, [(x, y, -0.2), (x + math.cos(b) * R * 0.32, y + math.sin(b) * R * 0.32, R * 0.42), (x + math.cos(b) * R * 0.62, y + math.sin(b) * R * 0.62, R * 0.92)], [0.24, 0.17, 0.09], m, (0.52, 0.42, 0.34, 1), seg=3, caps=False)
        for k in range(0, 26, 1 if not far else 2):                       # (the far version keeps every other spray where it stands: nothing jumps at the change-over)
            rnd = random.Random(SEED7 + 1000 + i * 40 + k); t = (k + 0.5) / 26; h = math.sqrt(t) * R * 0.86; b = k * 2.39996 + i; o = Vector((math.cos(b), math.sin(b), 0)); blade(B, m, (x + o.x * h, y + o.y * h, max(0.0, (R - h) * 0.62) - 0.1), b + rnd.uniform(-0.5, 0.5), R * rnd.uniform(0.42, 0.72), R * (0.17 if not far else 0.28), SAGE[k % 3], bend=0.25 + 0.75 * t)
    for i in range(14):                                                   # bunch grass
        rnd = random.Random(SEED7 + 2000 + i); a, r = i * 2.4 + rnd.uniform(-0.3, 0.3), 4 + 22 * math.sqrt((i + 0.5) / 14); x, y = math.cos(a) * r, math.sin(a) * r; H = rnd.uniform(3.4, 7.0)
        for k in range(9 if not far else 4): blade(B, m, (x + rnd.uniform(-0.6, 0.6), y + rnd.uniform(-0.6, 0.6), -0.1), rnd.uniform(0, TAU), H * rnd.uniform(0.6, 1.0), 0.17 if not far else 0.32, STRAW[(i + k) % 4], bend=rnd.uniform(0.25, 0.75))
    for i in range(11 if not far else 7):
        rnd = random.Random(SEED7 + 3000 + i); a, r = i * 1.93 + 1, 5 + 21 * ((i * 4) % 11) / 11; s = (1.7, 0.8, 1.2, 0.7)[i % 4]; pebble(B, (math.cos(a) * r, math.sin(a) * r, -0.35), (s * rnd.uniform(0.9, 1.3), s), s * 0.75, m, mul(((0.80, 0.64, 0.48, 1), (0.66, 0.54, 0.44, 1), (0.88, 0.76, 0.60, 1))[i % 3], rnd.uniform(0.9, 1.1)), rnd, sub=0, amp=0.35)
    fit(B, (-29.75, -0.40, -26.05), (23.43, 7.48, 26.19)); B.finish("t", ao=0.18, reach=2.5, rays=0.6)

@model
def lib_or1_rock_scatter():
    B = Builder(); m = B.mat(mk7("mesa")); far = FAR[0]; rnd = random.Random(SEED7 + 42); RD = (0.92, 0.80, 0.72, 1)
    def rock(x, y, s, w, h, rot, n, lay):                                 # a bedded lump: uneven slabs one on another, each set back, broken faces, a worn flat top
        G = []; z = -1.6; j = rnd.uniform(-0.07, 0.07); L = [(1.0, 0.0), (1.0, 0.34 + j), (0.90, 0.40 + j), (0.84, 0.72 + j), (0.70, 0.84), (0.42, 1.0)] if lay else [(1.0, 0), (0.96, 0.42), (0.74, 0.84), (0.40, 1.0)]; tl, ta = 0.16 if lay else 0.28, rnd.uniform(0, TAU)      # (the whole lump lies tilted, its beds with it)
        if far: L = [L[0], L[1], L[-2], L[-1]]
        for i, (r, t) in enumerate(L):
            row = []
            for k in range(n): a = rot + k / n * TAU; q = r * (1 + 0.42 * nz(k * 3.1, i // 2 * 0.8, x + 1, 1.0) + (0.10 if (k + i // 2) % 3 == 0 else 0)); px, py = math.cos(a) * s * q, math.sin(a) * w * q; row.append(Vector((x + px, y + py, z + (h + 1.6) * t * (1 + 0.16 * nz(k, i, 3, 1.0)) + (px * math.cos(ta) + py * math.sin(ta)) * tl * t)))
            G.append(row)
        vs, fs = sheet(B, G, m, lambda i, j: mul(RD, (0.96, 0.86, 1.04, 0.98, 1.10, 1.12)[i % 6] * (0.92 + 0.05 * ((j * 3) % 4))), lambda i, j, p: (j / n * max(1, round(TAU * s / 18)), p.z / 18), closed=True, smooth=False); c = sum((v.co for v in vs[-1]), Vector()) / n; tv = B.bm.verts.new(c + Vector((0, 0, h * 0.04))); top = []
        for j in range(n): f = B.bm.faces.new((vs[-1][j], vs[-1][(j + 1) % n], tv)); f.material_index = m; B.facecol[f] = mul(RD, 1.10 + 0.04 * (j % 3)); top.append(f); [l[B.uv].__setattr__("uv", (l.vert.co.x / 18, l.vert.co.y / 18)) for l in f.loops]
        dust(B, fs, -0.8, h * 0.35, (1.10, 1.02, 0.86))
    for x, y, s, w, h, rot, n, lay in ((-2, 1, 11.5, 8.5, 7.2, 0.3, 11, 1), (11, 9, 7.6, 6.2, 5.2, 1.2, 10, 1), (-15, 8, 7.0, 5.0, 3.6, 2.2, 9, 1), (8, -11, 8.2, 5.6, 4.2, 0.7, 10, 1), (-13, -11, 5.4, 4.4, 3.0, 0.1, 8, 0), (19, -3, 4.0, 3.2, 2.4, 1.9, 7, 0), (-22, -2, 3.6, 3.0, 2.0, 2.7, 7, 0), (0, 18, 4.2, 3.0, 2.4, 0.5, 7, 0), (-6, -20, 3.4, 2.8, 1.8, 1.4, 7, 0)): rock(x, y, s, w, h, rot, n, lay)
    for i in range(10 if not far else 5): a, r = i * 2.4, 8 + 19 * ((i * 7) % 18) / 18; s = (1.4, 0.7, 1.0, 0.6)[i % 4]; pebble(B, (math.cos(a) * r, math.sin(a) * r * 0.9, -0.3), (s * 1.2, s), s * 0.8, m, mul(RD, rnd.uniform(0.85, 1.12)), rnd, sub=0, amp=0.4)
    fit(B, (-28.70, -3.50, -25.32), (22.84, 7.26, 23.60)); B.finish("t", ao=0.30, reach=4.0, rays=0.55)

@model
def lib_or1_dead_tree():
    B = Builder(); m = B.mat(mk7("bark")); far = FAR[0]; rnd = random.Random(SEED7 + 43); GY, PL = (1.62, 1.54, 1.42, 1), (2.2, 2.0, 1.7, 1)
    def limb(p, d, L, r, dep, bend):                                      # one limb: bends as it goes, thins toward its forks
        n = 4 if r > 1.2 and not far else (3 if not far else 2); P, R = [V3(p)], [r]; d = V3(d).normalized()
        for i in range(n): d = (d + V3(bend) * 0.16 + Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-0.3, 0.6))) * 0.15).normalized(); P.append(P[-1] + d * L / n); R.append(r * (1 - 0.42 * (i + 1) / n) if dep else r * max(0.10, 1 - (i + 1) / n))
        tube(B, P, R, m, mul(GY, 0.94 + 0.07 * (dep % 2)), seg=(7 if r > 1.6 else 5 if r > 0.7 else 3), ulen=12, caps=False, swap=True)
        if dep == 0 or (far and dep == 1 and r < 0.45): return
        a = rnd.uniform(0, TAU)
        for k in range(2 + (dep == 3)): o = Vector((math.cos(a + k * 2.3), math.sin(a + k * 2.3), 0.35)); limb(P[-1] if k < 2 else P[len(P) // 2], d * (0.80 if k == 0 else 0.45) + o * (0.45 if k == 0 else 0.85), L * rnd.uniform(0.58, 0.74), R[-1] * (0.92 if k == 0 else 0.66), dep - 1, o)
    # the trunk: a flared, furrowed foot on its roots, a twist up to the fork, a knot hole, a snapped limb with pale wood showing
    N = 9 if not far else 6; H = (-1.3, 0.8, 3.2, 8.0, 14.0, 20.0, 24.5); W = (5.4, 4.6, 3.5, 2.9, 2.6, 2.5, 2.3); G = [[Vector((0.9 * math.sin(z * 0.13) + math.cos(k / N * TAU + z * 0.045) * w * (1 + (0.24 if i < 2 else 0.11) * math.sin(k * (4 if not far else 2) / N * TAU + i * 0.5)), 0.7 * math.sin(z * 0.17 + 1) - 0.6 + math.sin(k / N * TAU + z * 0.045) * w * 0.9 * (1 + 0.10 * math.cos(k * 2.0)), z)) for k in range(N)] for i, (z, w) in enumerate(zip(H, W))]
    vs, fs = sheet(B, G, m, GY, lambda i, j, p: (j / N * 2, H[i] / 12), closed=True); [tint(B, v, (0.62, 0.60, 0.58)) for i, r in enumerate(vs) for k, v in enumerate(r) if (k + i // 2) % 3 == 0]
    for k in range(6): a = k * TAU / 6 + rnd.uniform(-0.25, 0.25); o = Vector((math.cos(a), math.sin(a), 0)); tube(B, [o * 2.6 + Vector((0, 0, 3.4)), o * 5.6 + Vector((0, 0, 1.2)), o * rnd.uniform(8.0, 9.6) + Vector((0, 0, -0.9))], [1.5, 0.95, 0.35], m, mul(GY, 0.9), seg=5, ulen=12, caps=False, swap=True)
    c = sum((v.co for v in vs[-1]), Vector()) / N; limb(c - Vector((0, 0, 1.2)), (-0.55, 0.15, 1), 15, 2.0, 3, (-0.6, 0.3, 0.2)); limb(c - Vector((0, 0, 1.0)), (0.60, -0.1, 0.95), 16, 1.9, 3, (0.8, 0.2, 0.0))
    s = V3((-1.4, 0.2, 12.0)); d = Vector((-0.86, 0.15, 0.55)); tube(B, [s, s + d * 4.5, s + d * 7.6], [1.35, 1.1, 0.95], m, GY, seg=6, ulen=12, caps=False, swap=True); lathe(B, [(0.95, 0), (0.75, 0.5), (0.55, 1.9), (0, 0.9)], 6, m, PL, frame(s + d * 7.5, d), smooth=False, caps=(False, False), rf=lambda k, i: 1 + 0.4 * math.sin(k * 2.6 + i))
    if not far: lathe(B, [(1.5, 0), (1.35, 0.55), (0.85, 0.35), (0.5, -0.6), (0, -0.7)], 8, m, (0.62, 0.55, 0.48, 1), frame((0.5, -2.75, 16.0), (0.1, -1, 0.1)), caps=(False, False), sy=1.4)
    fit(B, (-15.64, -1.30, -8.95), (24.99, 59.58, 18.86)); B.finish("t", ao=0.24, reach=4.0, rays=0.55)

@model
def lib_orre_oak():
    B = Builder(); m = B.mat(mk7("bark")); l7 = B.mat(mk7("leaf7")); far = FAR[0]; rnd = random.Random(SEED7 + 44); BK, LF = (0.96, 0.84, 0.72, 1), (1.18, 1.18, 1.10, 1)
    tube(B, [(0, 0, -0.9), (0.1, 0, 0.6), (0.2, 0.1, 3.0), (0.0, 0.2, 9.0), (0.3, 0, 14.5)], [3.9, 2.9, 2.1, 1.75, 1.6], m, BK, seg=9, ulen=12, caps=False, swap=True)
    for k in range(5): a = k * TAU / 5 + 0.3; o = Vector((math.cos(a), math.sin(a), 0)); tube(B, [o * 1.6 + Vector((0, 0, 1.8)), o * 3.6 + Vector((0, 0, 0.4)), o * 5.2 + Vector((0, 0, -0.8))], [0.9, 0.6, 0.25], m, mul(BK, 0.9), seg=4, ulen=12, caps=False, swap=True) if not far else None
    C = [((-1, 0, 31.5), 10.5, 8.6), ((-9.6, 1.5, 24.0), 8.4, 6.6), ((8.8, 2.4, 25.4), 8.2, 6.6), ((-3.0, -6.0, 22.6), 7.6, 6.0), ((4.8, -4.6, 21.0), 6.6, 5.4), ((1.0, 6.2, 23.4), 7.4, 6.4)]
    for c, r, h in C:
        if c[2] < 31: tube(B, [(0.2, 0, 12.6), (c[0] * 0.45, c[1] * 0.45, 16.6), (c[0] * 0.8, c[1] * 0.8, c[2] - h * 0.5)], [1.1, 0.8, 0.45], m, BK, seg=5, ulen=12, caps=False, swap=True)
        n = 11 if not far else 8; Z = (-0.92, -0.55, 0.0, 0.50, 0.86) if not far else (-0.9, -0.2, 0.62); G = []; s = c[0] * 1.3 + c[1]
        for i, z in enumerate(Z): q = math.sqrt(1 - z * z); G.append([Vector((c[0] + math.cos(k / n * TAU + i * 0.28) * r * q * (1.02 + 0.24 * nz(k * 2.1, i * 1.7, s, 1.0) + 0.07 * (k % 2)), c[1] + math.sin(k / n * TAU + i * 0.28) * r * q * (1.02 + 0.24 * nz(k * 1.7, i * 2.3, s + 4, 1.0) + 0.07 * (k % 2)), c[2] + h * z * (1 + 0.16 * nz(k * 1.3, i, s, 1.0)))) for k in range(n)])
        vs, fs = sheet(B, G, l7, LF, lambda i, j, p: (j / n * 3, p.z / 13), closed=True); f, _ = None, None
        for r2, z, q in ((vs[-1], c[2] + h * 1.02, 1.26), (vs[0][::-1], c[2] - h * 0.86, 0.44)):
            tv = B.bm.verts.new((c[0], c[1], z)); tint(B, tv, (q, q, q))
            for j in range(n): f = B.bm.faces.new((r2[j], r2[(j + 1) % n], tv)); f.material_index = l7; f.smooth = True; B.facecol[f] = LF; [l[B.uv].__setattr__("uv", (l.vert.co.x / 13, l.vert.co.y / 13)) for l in f.loops]
        for i, r3 in enumerate(vs):
            for v in r3: q = 0.50 + 0.72 * (i / (len(vs) - 1)) ** 0.8 + 0.10 * nz(v.co.x, v.co.y, 1, 0.5); tint(B, v, (q * 1.02, q, q * 0.86))
        if not far:                                                      # sprays of leaves standing out of the outline
            for k in range(13):
                a, e = k * 2.4 + s, (-0.35, 0.1, 0.5, 0.8)[k % 4]; q = math.sqrt(1 - e * e); o = Vector((math.cos(a) * q, math.sin(a) * q, e)); p = V3(c) + Vector((o.x * r * 0.94, o.y * r * 0.94, o.z * h * 0.94)); t = o.cross(Vector((0.2, 0.1, 1))).normalized(); L = rnd.uniform(2.0, 3.2); w = o * 0.5 + Vector((0, 0, 0.35))
                for u in (-0.7, 0.7): f = tri_fan(B, [p - t * 0.8, p + t * 0.8, p + w * L + t * u * L], l7, mul(LF, 0.72 + 0.34 * (e + 0.4)), 13)
    fit(B, (-18.27, -0.89, -11.82), (16.32, 40.15, 13.04)); B.finish("t", ao=0.22, reach=5.0, rays=0.6)

# ---- run -------------------------------------------------------------------------------------------------------------------------------
LOD7 = {"lib_or1_dead_tree": 0.42, "lib_aerie_dais_ci4": 0.42, "lib_aerie_debris_ci4": 0.8, "lib_cps1_marble_round": 0.62, "lib_cps1_bronze_round": 0.8}      # how far a far version is thinned on top of its own plainer build
TRIM7 = {"lib_aerie_dais_ci4": 0.52, "lib_aerie_debris_ci4": 0.70, "lib_aerie_debris_det_ci5": 0.94, "lib_cps1_marble_round": 0.93, "lib_cps1_bronze_round": 0.95, "lib_cps1_sand_ruin": 0.90}
LEAN7 = {"lib_aerie_dais_ci4": 0.4, "lib_aerie_debris_ci4": 0.4, "lib_aerie_debris_det_ci5": 0.2, "lib_aerie_dais_det_ci5": 0.2}
SEG7 = {"lib_aerie_dais_ci4": 0.72, "lib_aerie_debris_ci4": 0.72, "lib_aerie_debris_det_ci5": 0.8, "lib_aerie_dais_det_ci5": 0.8, "lib_cps1_marble_round": 0.80, "lib_cps1_bronze_round": 0.78}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    print("  for", name); FAR[0] = False; LEAN[0] = LEAN7.get(name, 0.0); SEGK[0] = SEG7.get(name, 1.0); reset(); TEX.clear(); fn(); thin(TRIM7.get(name, 1.0)); export(name + "_cpm7")
    FAR[0] = name != "lib_or1_dead_tree"; SEGK[0] = 1.0; reset();       # (the dead tree's far version is the full one thinned: its twigs stay where they are)
    TEX.clear(); fn(); FAR[0] = False; thin(LOD7.get(name, 1.0)); export(name + "_lod_cpm7")
print("DONE")
