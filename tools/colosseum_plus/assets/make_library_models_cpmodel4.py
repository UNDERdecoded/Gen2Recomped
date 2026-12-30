# HEART OF ORRE asset library (CPLUS-MODELS-4, 2026-12-29, tag "-- cpmodel4"): RE-MADE: the salvage caves' strata ledge, the storm cloud and
# the coast's lights on the ridge, AERIE II's cradle, the stone sledge, the dragon's spine and roost, the League Hall, the fallen star's
# core, the quarry's spoil heap, the outpost lantern post, the CELLS board (its old words painted over), and the most-placed plain ones:
# deck rail, seaweed, kelp, mine timbers, mine lantern, fulgurite, gulch bank, mesa spur, the mine's gold crystals.
# A piece keeps its library id, its origin and the older file's bounds; files are lib_<name>_cpm4.glb, PlusModelImport.CPMODEL4 points back
# at the older ones. Far versions lib_<name>_lod_cpm4.glb (same pictures, plainer shape; assets/PieceLod swaps them).
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_cpmodel4.py -- <outdir> [name,name,...]
import os
_here4 = os.path.dirname(os.path.abspath(__file__))
_S3C = open(os.path.join(_here4, "make_library_models_cpmodel3.py"), encoding="utf-8").read()
exec(_S3C[:_S3C.index("# ---- the crawler ------")])     # the earlier rounds' painted maps, shapes, bake and export
MODELS.clear()
SEED4 = 29124
BARK, WOODC, WOODD, ROPEC = (0.92, 0.80, 0.68, 1), (1.0, 0.94, 0.84, 1), (0.66, 0.58, 0.50, 1), (1.0, 0.94, 0.80, 1)
T = lambda x, y, z=0.0: Matrix.Translation(Vector((x, y, z)))

# ---- painted maps ----------------------------------------------------------------------------------------------------------------
def tex_cloud4(name, seed):
    """cloud: soft billows inside billows, lit from above"""
    n = TEXN; m = fbm(n, seed, 3, 5); f = fbm(n, seed + 1, 7, 4); b = 1 - np.abs(2 * m - 1); c = 1 - np.abs(2 * f - 1); k = 0.66 + 0.24 * b + 0.16 * (c - 0.5) + 0.10 * (np.roll(m, 5, 0) - m) * 4
    return _img(name, _col((0.94, 0.96, 1.0)) * np.clip(k, 0, 1)[:, :, None])

def tex_town4(name, seed):
    """a town wall far off at night: rows of windows, most lit, some dark, a few cool; plaster barely seen between them (a tile = 4 x 4 windows)"""
    n = TEXN; rs = np.random.RandomState(seed); m = fbm(n, seed, 4, 4); rgb = _col((0.10, 0.115, 0.16)) * (0.7 + 0.6 * m)[:, :, None]
    for i in range(4):
        for j in range(4):
            x, y = i * 32 + 9, j * 32 + 10; c = rs.rand(); w, h = rs.randint(10, 15), rs.randint(11, 15); L = (1.0, 0.82, 0.46) if c < 0.56 else ((0.70, 0.90, 1.0) if c < 0.66 else (0.055, 0.065, 0.095))
            if c < 0.66: rgb[max(0, y - 3):y + h + 3, max(0, x - 3):x + w + 3] += _col(L) * 0.10
            g = np.linspace(1.0, 0.72, h)[:, None, None]; rgb[y:y + h, x:x + w] = _col(L) * g; rgb[y:y + h, x + w // 2] *= 0.45; rgb[y + h // 2, x:x + w] *= 0.55
    return _img(name, np.clip(rgb, 0, 1))

def tex_kelp4(name, seed):
    """a frond, u across (a pale rib in the middle), v along: veins running out to the edge, blotches, a few holes' brown rims"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n] / n; m = fbm(n, seed, 3, 4); f = fbm(n, seed + 1, 12, 3); d = np.abs(xx - 0.5) * 2
    v = 0.5 + 0.5 * np.cos((yy * 10 + d * 1.6 + 0.3 * m) * TAU); k = 0.66 + 0.20 * (m - 0.4) + 0.12 * v * (1 - 0.4 * d) + 0.12 * (f - 0.5)
    rgb = _col((0.62, 0.86, 0.50)) * k[:, :, None]; rgb = np.where((d < 0.10)[:, :, None], rgb * 1.32, rgb); rgb[(d > 0.90)] *= 1.18
    s = np.clip((fbm(n, seed + 4, 7, 3) - 0.62) * 7, 0, 1)[:, :, None]; return _img(name, np.clip(rgb * (1 - 0.6 * s) + _col((0.50, 0.42, 0.20)) * 0.6 * s, 0, 1))

def tex_facade4(name, seed):
    """the League Hall's picture, 256 x 256. Upper 7/8: a tall arched window (mapped once; left half) and a carved wall panel (right half).
    Lowest eighth: the frieze, one repeat across - terracotta, cream wave scroll, roundels"""
    N = 256; rgb = np.zeros((N, N, 3)); m = np.tile(fbm(128, seed, 3, 4), (2, 2)); f = np.tile(fbm(128, seed + 1, 12, 3), (2, 2)); yy, xx = np.mgrid[0:N, 0:N].astype(float)
    stone = _col((0.90, 0.86, 0.78)) * (0.84 + 0.18 * m + 0.03 * (f - 0.5))[:, :, None]; rgb[:] = stone
    H = 222.0; cx = 63.5; r = 50.0; inside = (np.abs(xx - cx) < r) & (yy > 8 + r) & (yy < H - 6) | (np.sqrt((xx - cx) ** 2 + (yy - 8 - r) ** 2) < r)
    e = np.sqrt((xx - cx) ** 2 + np.minimum(yy - 8 - r, 0) ** 2); fr = (e >= r) & (e < r + 6) & (yy < H - 2); rgb[fr] = stone[fr] * 0.70; rgb[(e >= r + 6) & (e < r + 8) & (xx < 128)] *= 0.55
    g = np.clip(1 - yy / H, 0, 1)[:, :, None]; sk = np.clip((np.roll(m, 40, 1) - 0.52) * 4, 0, 1)[:, :, None]; gl = _col((0.10, 0.34, 0.40)) * (1 - g) + _col((0.34, 0.66, 0.70)) * g; gl = gl * (1 - 0.4 * sk) + _col((0.78, 0.92, 0.92)) * 0.4 * sk
    pan = (((xx - cx + 200) // 16.7).astype(int) * 7 + (yy // 27).astype(int) * 5) % 5; gl = gl * (0.88 + 0.06 * pan)[:, :, None]; rgb[inside] = gl[inside]; BZ = _col((0.46, 0.34, 0.16))
    for b in (np.abs((xx - cx + 8.35 + 167) % 16.7 - 8.35) < 1.1, np.abs((yy - 8 - r) % 27 - 13.5) > 12.5): q = b & inside; rgb[q] = BZ
    q = inside & (np.abs(yy - 8 - r) < 3.0); rgb[q] = BZ * 1.35; q = inside & (np.abs(xx - cx) < 2.4); rgb[q] = BZ * 1.25
    px, py = xx - 192, yy - 111; box = lambda a, b, w: (np.maximum(np.abs(px) - a, np.abs(py) - b) > 0) & (np.maximum(np.abs(px) - a, np.abs(py) - b) < w); rt = xx >= 128          # the panel: two sunk frames, a sun disc over dune lines
    for a, b, w, k in ((54, 100, 3, 0.62), (50, 96, 2, 1.10), (44, 88, 2.4, 0.70)): q = rt & box(a, b, w); rgb[q] = stone[q] * k
    d = np.sqrt(px ** 2 + (py + 34) ** 2); q = rt & (d < 26); rgb[q] = (_col((0.86, 0.64, 0.30)) * (0.8 + 0.3 * m)[:, :, None])[q]; rgb[rt & (np.abs(d - 27.5) < 1.8)] *= 0.55; a = np.arctan2(py + 34, px); q = rt & (d > 31) & (d < 40) & (np.cos(a * 16) > 0.2); rgb[q] = stone[q] * 0.72
    for k in range(5): q = rt & (np.abs(py - 22 - k * 13 - 5 * np.sin((px / 44 + k * 0.3) * math.pi)) < 1.8) & (np.abs(px) < 42); rgb[q] = stone[q] * 0.66
    t = yy >= 224; v = yy - 224; c4 = _col((0.72, 0.36, 0.24)) * (0.82 + 0.3 * m)[:, :, None]; rgb[t] = c4[t]; cr = _col((0.94, 0.86, 0.70)); rgb[t & ((v < 3) | (v > 28))] = cr * 0.92; x32 = xx % 64
    q = t & (np.abs(v - 16 - 6 * np.sin(xx / 32 * math.pi)) < 1.9); rgb[q] = cr; d = np.sqrt((x32 - 32) ** 2 + (v - 16) ** 2); rgb[t & (d < 9)] = _col((0.16, 0.44, 0.46)); rgb[t & (np.abs(d - 9) < 1.5)] = cr; rgb[t & (d < 3)] = _col((0.88, 0.66, 0.28))
    st = np.clip((np.tile(fbm(128, seed + 5, 6, 3, (1, 6)), (2, 2)) - 0.62) * 4, 0, 1)[:, :, None] * 0.25; return _img3(name, np.clip(rgb * (1 - st) + _col((0.45, 0.36, 0.28)) * st, 0, 1))

def tex_crys4(name, seed):
    """light crystal: growth lines across the faces, clear veils, bright breaks inside"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n] / n; m = fbm(n, seed, 3, 4); w = fbm(n, seed + 1, 4, 4, (1, 5)); k = 0.84 + 0.05 * np.sin((yy * 5 + 0.8 * m) * TAU) * w + 0.26 * (m - 0.45); rgb = _col((1.0, 1.0, 1.0)) * k[:, :, None]
    crk = np.abs(fbm(n, seed + 5, 4, 3) - 0.5) < 0.012; rgb[crk] = (1, 1, 1); v = np.clip((fbm(n, seed + 7, 3, 3) - 0.55) * 4, 0, 1)[:, :, None]; return _img(name, np.clip(rgb + 0.22 * v, 0, 1))

def tex_fulg4(name, seed):
    """lightning glass: a sandy skin blistered open, dark glass and bright beads showing through"""
    n = TEXN; m = fbm(n, seed, 4, 5); f = fbm(n, seed + 1, 14, 3); q = fbm(n, seed + 2, 7, 3); rgb = _col((0.94, 0.80, 0.60)) * (0.74 + 0.34 * (m - 0.3) + 0.22 * (f - 0.5))[:, :, None]
    h = q > 0.60; rgb[(q > 0.57) & ~h] *= 0.62; rgb[h] = (_col((0.16, 0.34, 0.38)) * (0.7 + 0.8 * f)[:, :, None])[h]; rgb[h & (f > 0.62)] = (0.80, 0.98, 0.96); rgb[f < 0.30] *= 0.76; return _img(name, np.clip(rgb, 0, 1))

_STROKE.update({"P": [(0.08, 0.98), (0.08, 0.02), (0.66, 0.03), (0.92, 0.18), (0.92, 0.38), (0.66, 0.54), (0.08, 0.54)], "U": [(0.06, 0.02), (0.06, 0.72), (0.26, 0.96), (0.74, 0.96), (0.94, 0.72), (0.94, 0.02)], "N": [(0.08, 0.98), (0.08, 0.02), (0.92, 0.98), (0.92, 0.02)], "-": [(0.1, 0.52), (0.9, 0.52)], ".": [(0.3, 0.95), (0.4, 0.95)]})
def tex_cells4(name, seed):
    """the old store's board (mapped once, 256 x 128), as its text says: HOLDING STORE under a quick coat of grey, fresh red letters KEEP OUT - C. over it"""
    H, W = 128, 256; yy, xx = np.mgrid[0:H, 0:W].astype(float); m = np.concatenate([fbm(H, seed, 3, 4), fbm(H, seed, 3, 4)[:, ::-1]], 1); f = np.tile(fbm(H, seed + 1, 12, 3), (1, 2)); b = np.tile(fbm(H, seed + 2, 5, 4, (12, 1)).T, (1, 2)); rgb = _col((0.90, 0.92, 0.88)) * (0.86 + 0.18 * m + 0.05 * (f - 0.5))[:, :, None]; pen = _penner(rgb); INK = (0.12, 0.17, 0.22)
    def word(w, x, y, cw, h, r, col, jit=0.0, rough=None):
        rs = np.random.RandomState(seed + len(w))
        for i, ch in enumerate(w):
            if ch == " ": continue
            dx, dy = rs.uniform(-jit, jit), rs.uniform(-jit, jit); pen([(x + i * cw + a * cw * 0.74 + dx, y + c * h + dy) for a, c in _STROKE[ch]], r, col, rough)
    word("HOLDING", 28, 16, 30, 36, 3.0, INK); word("STORE", 58, 62, 30, 36, 3.0, INK)
    s = yy > 107; rgb[s] = np.where((((xx[s] + yy[s]) // 12) % 2 == 0)[:, None], (0.90, 0.68, 0.18), (0.14, 0.16, 0.19)); rgb[(yy > 104) & (yy <= 107)] = INK
    k = np.clip((102 + 9 * (b - 0.5) - yy) / 3, 0, 1) * np.clip((yy - 8 - 8 * (np.roll(b, 60, 1) - 0.5)) / 3, 0, 1) * np.clip((xx - 12 - 16 * (np.roll(b, 31, 0) - 0.4)) / 4, 0, 1) * np.clip((246 - 16 * (np.roll(b, 77, 0) - 0.4) - xx) / 4, 0, 1)
    k = (k * np.clip(0.80 + 0.5 * (b - 0.35), 0, 0.93))[:, :, None]; rgb[:] = rgb * (1 - k) + (_col((0.50, 0.53, 0.54)) * (0.90 + 0.22 * (b - 0.5))[:, :, None]) * k
    RD = (0.80, 0.13, 0.10); ro = np.clip(0.72 + 1.0 * (b - 0.3), 0, 1); word("KEEP OUT", 32, 22, 25, 42, 4.0, RD, 1.6, ro); word("- C.", 152, 74, 19, 24, 2.7, RD, 1.0, ro)
    for x, y0, y1 in ((52, 62, 84), (109, 60, 74), (184, 62, 92), (208, 60, 70)): pen([(x, y0), (x + 0.6, y1)], 1.0, RD, ro)
    st = np.clip((np.tile(fbm(H, seed + 4, 2, 4, (9, 1)), (1, 2)) - 0.60) * 4, 0, 1)[:, :, None]; rgb = rgb * (1 - 0.35 * st) + _col((0.48, 0.38, 0.28)) * 0.35 * st; rgb[np.tile(fbm(H, seed + 3, 14, 3), (1, 2)) + 0.12 * np.clip((yy - 64) / 64, -1, 1) > 0.79] = (0.50, 0.42, 0.36)
    return _img3(name, rgb)

def mk4(kind):
    if kind in TEX: return TEX[kind]
    f = {"cloud": lambda: tex_cloud4("cpm4_cloud", SEED4 + 1), "town": lambda: tex_town4("cpm4_town", SEED4 + 2), "kelp": lambda: tex_kelp4("cpm4_leaf_kelp", SEED4 + 3), "facade": lambda: tex_facade4("cpm4_stone_facade", SEED4 + 4),
         "crys": lambda: tex_crys4("cpm4_crystal", SEED4 + 5), "fulg": lambda: tex_fulg4("cpm4_stone_fulg", SEED4 + 6), "cells4": lambda: tex_cells4("cpm4_metal_sign_cells", SEED4 + 7),
         "ashlar": lambda: tex_ashlar9("cpm4_stone_ashlar", SEED4 + 8, base=(0.92, 0.78, 0.58), rows=4, wmin=34, wmax=58, mortar_c=(0.74, 0.61, 0.45), mortar=1),
         "marble": lambda: tex_limestone("cpm4_stone_marble", SEED4 + 9, base=(0.96, 0.92, 0.84)), "strat": lambda: tex_strata("cpm4_stone_strata", SEED4 + 10, (0.98, 0.76, 0.58))}.get(kind)
    if f is None: return mk3(kind)
    TEX[kind] = material("cpm4_mat_" + kind, f()); return TEX[kind]

# ---- shapes ------------------------------------------------------------------------------------------------------------------------
def beds(B, m, LAY, plan, N, seed, cols, topc, blk=4, hard=0.05, jut=0.07, gul=(), zj=0.9, bot=0.70):
    """a standing rock of layered beds: hard beds stand out as ledges, soft ones sit back, each bed broken into blocks, gullies run
    down. plan(z) -> (cx, cy, rx, ry, power). Every bed has its own corners, so ledges stay crisp and faces shade softly"""
    rnd = random.Random(seed); K = {}; H = LAY[-1]; g = lambda k, lo=-1.0: K.setdefault(k, rnd.uniform(lo, 1.0)); off = [rnd.randrange(blk) for _ in LAY]
    def ring(i, z, top):
        cx, cy, rx, ry, p = plan(z); o = []
        for k in range(N):
            a = k / N * TAU; c, s = math.cos(a), math.sin(a); r = (abs(c) ** p + abs(s) ** p) ** (-1.0 / p); q = g((i, ((k + off[i]) % N) // blk)); d = (hard if i % 2 else -hard * 0.6) + jut * q + 0.03 * noise.noise(Vector((c * 3 + seed, s * 3, z * 0.12))) + (0.012 if top else 0.0)
            for ga, gw, gd in gul: e = (a - ga + math.pi) % TAU - math.pi; d -= gd * math.exp(-(e / gw) ** 2) * (1 + 0.4 * noise.noise(Vector((z * 0.1, ga, seed))))
            j = i + 1 if top else i; dz = 0 if j == 0 or j == len(LAY) - 1 else zj * g(("z", j, ((k + off[j]) % N) // (blk + 1)))
            o.append(Vector((cx + c * r * rx * (1 + d), cy + s * r * ry * (1 + d), z + dz)))
        return o
    P = [(ring(i, LAY[i], False), ring(i, LAY[i + 1], True)) for i in range(len(LAY) - 1)]; _, _, rx, ry, _ = plan(H * 0.4); nu = max(1, round(math.pi * (rx + ry) / 32)); v = 0.0; last = None
    def strip(a, b, v0, v1, col, ta, tb):
        vs, fs = sheet(B, [a, b], m, lambda i, j: mul(col, 0.94 + 0.12 * (noise.noise(Vector((j * 0.7, v0 * 5, seed))) + 0.5)), lambda i, j, p: (j / N * nu, v0 if i == 0 else v1), closed=True)
        for q in vs[0]: tint(B, q, ta)
        for q in vs[1]: tint(B, q, tb)
    for i, (a, b) in enumerate(P):
        if last: out = sum((x - y).length * (1 if x.xy.length > y.xy.length else -1) for x, y in zip(last, a)); strip(last, a, v, v + 0.06, mul(cols[i % len(cols)], 1.02 if out > 0 else 0.62), (1.10, 1.08, 1.02), (0.72, 0.70, 0.68)); v += 0.06
        dv = (LAY[i + 1] - LAY[i]) / 32; strip(a, b, v, v + dv, cols[i % len(cols)], (bot, bot * 0.98, bot * 0.96), (1.07, 1.05, 1.02)); v += dv; last = b
    cx, cy, rx, ry, _ = plan(H); G = [last]
    for q in (0.72, 0.36, 0.02): G.append([Vector((cx + (p.x - cx) * q, cy + (p.y - cy) * q, H + 0.5 * noise.noise(Vector((p.x * q * 0.2, p.y * q * 0.2, seed))) + 0.4 * (1 - q))) for p in last])
    sheet(B, G, m, topc, lambda i, j, p: (p.x / 32, p.y / 32), closed=True)
def crystal4(B, m, base, d, L, r, col, seg=6, a0=0.3, sharp=0.74):
    """a light crystal: a stout prism, each face its own shade, a many-sided point; deep amber at the foot, light gathering upward"""
    fs, rg = lathe(B, [(r * 0.78, 0), (r, L * 0.20), (r * 0.94, L * sharp), (r * 0.42, L * 0.92), (r * 0.03, L)], seg, m, col, frame(base, d), smooth=False, caps=(False, False), a0=a0, tile=max(6.0, r * 3))
    for i, f in enumerate(fs): B.facecol[f] = mul(col, 0.80 + 0.09 * ((i * 5 + i // seg * 2) % 6))
    for i, k in enumerate(((0.52, 0.36, 0.20), (0.94, 0.78, 0.50), (1.10, 1.10, 1.45), (1.25, 1.42, 3.2), (1.3, 1.6, 4.6))): [tint(B, v, k) for v in rg[i]]
def ribbon(B, pts, wd, m, col, side=(1, 0, 0), ruf=0.0, seed=0.0, cup=0.25, tile=14.0):
    """a frond: three points across, a cupped rib, ruffled edges; pts its middle line, wd its widths"""
    G = []; S = Vector(side).normalized(); L = [0.0]; P = [V3(p) for p in pts]
    for a, b in zip(P, P[1:]): L.append(L[-1] + (b - a).length)
    for i, p in enumerate(P):
        t = (P[min(len(P) - 1, i + 1)] - P[max(0, i - 1)]).normalized(); s = (S - t * S.dot(t)).normalized(); n = t.cross(s); w = wd[i] / 2; e = ruf * w
        G.append([p - s * w + n * (cup * w + e * math.sin(i * 2.3 + seed)), p, p + s * w + n * (cup * w + e * math.cos(i * 2.7 + seed))])
    vs, fs = sheet(B, G, m, col, lambda i, j, p: ((0.02, 0.5, 0.98)[j], L[i] / tile))
    for i, r in enumerate(vs): q = 0.58 + 0.60 * i / (len(vs) - 1); [tint(B, v, (q, q * 1.02, q * 0.92)) for v in r]
def chunk(B, c, r, m, col, rnd, sub=1): return rock_mass(B, c, (r * rnd.uniform(0.9, 1.35), r * rnd.uniform(0.75, 1.1)), r * rnd.uniform(0.6, 0.95), m, mul(col, rnd.uniform(0.82, 1.1)), rnd, sub=sub, amp=0.38, facet=True)
def wallq(B, q, m, col, k=32.0):
    """a flat wall quad, its picture laid at k units a tile"""
    q = [V3(p) for p in q]; u = (q[1] - q[0]).normalized(); w = q[3] - q[0]; v = (w - u * w.dot(u)).normalized(); f = lambda p: ((p.x if abs(u.x) > 0.5 else p.y) / k, (p.z if abs(v.z) > 0.5 else p.y) / k); return B.quad([tuple(p) for p in q], col, m, uvs=[f(p) for p in q])

# ---- rock --------------------------------------------------------------------------------------------------------------------------------
@model
def lib_salv_strata_cps3():
    B = Builder(); m = B.mat(mk4("strat")); r = random.Random(SEED4 + 20); C = [(1.0, 0.93, 0.86, 1), (0.84, 0.72, 0.66, 1), (1.08, 1.0, 0.90, 1), (0.92, 0.80, 0.72, 1)]
    beds(B, m, [0, 4.4, 8.0, 13.8, 17.2, 23.4, 27.0, 31.2, 35.0], lambda z: (0.6 * math.sin(z * 0.2), -10.0 * (z / 35) ** 1.6, 27.5 - 1.5 * abs(z / 35 - 0.55), 9.6 + 3.4 * (z / 35) ** 1.4, 2.7), 18 if FAR[0] else 28, 4, C, (1.12, 1.06, 0.96, 1), blk=4, hard=0.055, jut=0.05, gul=((4.3, 0.10, 0.16), (5.3, 0.07, 0.12), (1.9, 0.12, 0.12)))
    for k in range(4 if FAR[0] else 9): x = -24 + 48 * (k + r.uniform(0.1, 0.9)) / 9 if not FAR[0] else -20 + k * 13; chunk(B, (x, -13.5 - r.uniform(0, 7) - (4 if k % 3 == 0 else 0), -0.3), r.uniform(1.5, 3.9), m, C[k % 4], r)
    fit(B, (-30.04, 0, -11.55), (29.12, 35.14, 24.98)); B.finish("lib_salv_strata_cps3", ao=0.34, reach=7.0, rays=0.7)

@model
def lib_mesa_spur():
    B = Builder(); m = B.mat(mk2("mesa")); r = random.Random(SEED4 + 21); C = [(0.90, 0.82, 0.78, 1), (1.05, 1.0, 0.94, 1), (0.98, 0.86, 0.80, 1), (1.12, 1.06, 0.98, 1)]
    beds(B, m, [0, 6.5, 11, 20, 25, 35, 40, 51, 56, 64, 68.6], lambda z: (1.5 + 2.0 * math.sin(z * 0.045), 2.0 - 1.4 * math.sin(z * 0.06), 22.5 - 9.5 * (z / 69) ** 0.8, 18.6 - 7.2 * (z / 69) ** 0.8, 2.35), 15 if FAR[0] else 24, 9, C, (1.08, 1.0, 0.86, 1), blk=3, hard=0.05, jut=0.10, gul=((4.45, 0.16, 0.20), (5.7, 0.10, 0.16), (3.4, 0.10, 0.14), (1.4, 0.2, 0.16)), zj=1.6)
    for k, (x, y, q) in enumerate(((-19, -13, 4.6), (-12, -16.5, 2.7), (14, -14, 3.8), (3, 1.5, 3.0))): chunk(B, (x, y, 68.0 if k > 2 else -0.4), q, m, C[k % 4], r)
    fit(B, (-23.8, 0, -22.8), (26.78, 69.6, 18.4)); B.finish("lib_mesa_spur", ao=0.30, reach=8.0, rays=0.75)

@model
def lib_gulch_bank_pg17():
    B = Builder(); m = B.mat(mk4("strat")); r = random.Random(SEED4 + 22); far = FAR[0]; X = [-70 + 140 * i / (13 if far else 22) for i in range(14 if far else 23)]; LAY = [0, 5, 19, 23, 32, 44, 49, 61, 70]
    top = lambda x: 72 + 5 * noise.noise(Vector((x * 0.04, 3.1, 0.7))) - 8 * (abs(x) / 70.0) ** 3; K = {}; g = lambda k: K.setdefault(k, r.uniform(-1, 1)); C = [(0.74, 0.50, 0.42, 1), (0.98, 0.66, 0.52, 1), (0.86, 0.56, 0.46, 1), (1.08, 0.80, 0.64, 1)]
    gx = [(-44, 3.4, 8.0), (-11, 4.2, 10.0), (36, 3.6, 9.0)]; W = lambda x: min(1.0, (70 - abs(x)) / 9)
    def y_at(i, x, z): return 0.30 * z + (1.8 if i % 2 == 0 else -2.4) + W(x) * (3.0 * g((i,int((x + 90 + 7 * i) // 17))) + 2.2 * g(("b", int((x + 83) // 26))) + 2.0 * noise.noise(Vector((x * 0.07, z * 0.09, 1.3))) + sum(d * math.exp(-((x - c + 0.08 * z) / w) ** 2) for c, w, d in gx))
    def zz(j, x): return LAY[j] * top(x) / 72 + (0 if j in (0, len(LAY) - 1) else W(x) * 2.5 * g(("z", j,int((x + 90 + 5 * j) // 21))))
    def strip(a, b, col, ta, tb, v0, v1):
        vs, _ = sheet(B, [a, b], m, lambda i, j: mul(col, 0.94 + 0.14 * noise.noise(Vector((j * 0.6, v0 * 3, 2)))), lambda i, j, p: (p.x / 40, v0 if i == 0 else v1)); [tint(B, q, ta) for q in vs[0]]; [tint(B, q, tb) for q in vs[1]]
    last, v, prof = None, 0.0, {0: [], len(X) - 1: []}
    for i in range(len(LAY) - 1):
        lip = -4.5 if i == len(LAY) - 2 else 0.0; a = [Vector((x, y_at(i, x, LAY[i]) + lip, zz(i, x))) for x in X]; b = [Vector((x, y_at(i, x, LAY[i + 1]) + lip + 0.4, zz(i + 1, x))) for x in X]; c = C[i % 4]
        if last: out = last[5].y > a[5].y; strip(last, a, mul(c, 0.55 if out else 1.06), (1.08, 1.05, 1.0), (0.66, 0.62, 0.60), v, v + 0.08); v += 0.08
        dv = (LAY[i + 1] - LAY[i]) / 40; strip(a, b, c, (0.70, 0.67, 0.66), (1.06, 1.04, 1.02), v, v + dv); v += dv; last = b
        for k in prof: prof[k] += [a[k], b[k]]
    bk = [[p + Vector((0, 6, 0.8 * noise.noise(Vector((p.x * 0.1, 2, 0))))) for p in last], [p + Vector((0, 12, -6)) for p in last], [Vector((p.x, p.y + 22 + 3 * noise.noise(Vector((p.x * 0.06, 5.5, 0.4))), -2.0)) for p in last]]; sheet(B, [last] + bk, m, (1.02, 0.78, 0.62, 1), lambda i, j, p: (p.x / 40, (p.y + p.z) / 40))       # a short rounded lip, then its back straight down (as the older file: no sheet over the land)
    for k, sg in ((0, -1), (len(X) - 1, 1)):                          # both ends closed
        P = prof[k] + [q[k] for q in bk]; c = sum(P, Vector()) / len(P); ring = P + [P[0]]
        for a, b in zip(ring, ring[1:]):
            if (a - b).length > 0.05: q = [c, a, b] if (a - c).cross(b - c).x * sg > 0 else [c, b, a]; f = tri_fan(B, q, m, mul(C[1], 0.80)); [setattr(l[B.uv], "uv", (l.vert.co.y / 40, l.vert.co.z / 40)) for l in f.loops]
    for k in range(4 if far else 7): x = -58 + 116 * (k + r.uniform(0.2, 0.8)) / (4 if far else 7); chunk(B, (x, -r.uniform(5, 15), -0.8), r.uniform(3.4, 7.4), m, C[k % 4], r)
    for x, y in ((-27, -20), (38, -19)): slab(B, (x, y, 3.2), (12, 9, 8), m, C[3] if x < 0 else C[1], bev=1.0, segs=1, rot=0.4 if x > 0 else -0.5, jit=1.2, rnd=r)
    fit(B, (-70, -2, -38.44), (70, 74.73, 26.75)); B.finish("lib_gulch_bank_pg17", ao=0.26, reach=9.0, rays=0.75)

@model
def lib_j1_spoil():
    B = Builder(); m = B.mat(matc("sandst")); r = random.Random(SEED4 + 23); C = [(1.0, 0.94, 0.84, 1), (0.88, 0.80, 0.70, 1), (1.10, 1.04, 0.94, 1)]
    G = [[Vector((math.cos(k / 16 * TAU) * q * 13.4 * (1 + 0.10 * math.sin(k * 2.3)), math.sin(k / 16 * TAU) * q * 8.8 * (1 + 0.10 * math.cos(k * 1.7)), z + 0.5 * math.sin(k * 3.1 + q * 5) * (0 < z < 5))) for k in range(16)] for q, z in ((1.0, -0.2), (0.82, 1.5), (0.55, 3.6), (0.26, 5.0), (0.02, 5.3))]
    vs, _ = sheet(B, G, m, (0.80, 0.72, 0.62, 1), lambda i, j, p: (p.x / 22, p.y / 22), closed=True); [tint(B, v, (0.72, 0.70, 0.68)) for v in vs[0]]
    n = 0
    for k in range(60):                                               # broken stone lying on it, big ones low, small ones to the top
        if n >= (8 if FAR[0] else 19): break
        a, q = r.uniform(0, TAU), r.uniform(0.1, 1.08); x, y = math.cos(a) * 13 * q, math.sin(a) * 8.6 * q; s = r.uniform(1.2, 2.3) + 0.9 * q; chunk(B, (x, y, max(0, 5.2 * (1 - q * q * 0.95)) - 0.5), s, m, C[k % 3], r, sub=1); n += 1
    for (x, y, z, w, d, h, a, t) in ((-7.5, -5.6, 0.9, 5.6, 4.0, 3.2, 0.35, 0.30), (6.4, -5.4, 1.2, 4.6, 4.0, 3.2, -0.6, -0.42), (1.6, 1.0, 4.9, 4.4, 3.2, 2.6, 0.9, 0.5)):      # cut offcuts, the wedge holes of the split still along one edge
        M = T(x, y, z) @ Matrix.Rotation(a, 4, "Z") @ Matrix.Rotation(t, 4, "X"); slab(B, (0, 0, 0), (w, d, h), m, C[2], bev=0.28, segs=1, M=M, jit=0.15, rnd=r)
        if not FAR[0]: [B.quad([M @ Vector((u + p, -d / 2 - 0.03, v)) for p, v in ((-0.10, -h * 0.1), (0.10, -h * 0.1), (0.13, h / 2 - 0.2), (-0.13, h / 2 - 0.2))], (0.62, 0.52, 0.42, 1), m) for u in [w * (j + 0.5) / 6 - w / 2 for j in range(6)]]
    fit(B, (-14.95, 0, -9.35 - 1.39), (14.96, 7.81, 9.35)); B.finish("lib_j1_spoil", ao=0.36, reach=3.0, rays=0.6)

@model
def lib_meteor_core_pg11():
    from mathutils.bvhtree import BVHTree
    B = Builder(); m = B.mat(mk2("meteor")); ms = B.mat(matc("sandst")); mg = B.mat(material("cpm4_glass_fused", alpha=0.88)); r = random.Random(SEED4 + 24); far = FAR[0]; S = 16 if far else 26; HOT, WARM = (0.62, 1.9, 1.9, 1), (0.35, 1.0, 1.25, 1)
    G = [[Vector((math.cos(k / S * TAU) * (q + 2.0 * math.sin(k * 1.9 + i)) , 3 + math.sin(k / S * TAU) * (q * 0.95 + 2.0 * math.cos(k * 2.3 + i)), z + (0.9 * noise.noise(Vector((k * 0.8, i, 4))) if 0 < i < 3 else 0))) for k in range(S)] for i, (q, z) in enumerate(((41, -2.0), (35, 3.4), (30, 4.4), (24, 0.4), (19, -4.0)))]
    vs, _ = sheet(B, G, ms, lambda i, j: (0.98, 0.82, 0.62, 1) if i < 2 else (0.60, 0.50, 0.42, 1), lambda i, j, p: (p.x / 32, p.y / 32), closed=True); [tint(B, v, (0.62, 0.60, 0.62)) for v in vs[4]]; [tint(B, v, (0.84, 0.84, 0.86)) for v in vs[3]]                      # the thrown-up sand rim
    sheet(B, [[p * 1.0 + Vector((0, 0, 0.5 - 0.35 * i)) for p in g] for i, g in enumerate([[Vector((v.x * k, 3 + (v.y - 3) * k, 2.6 - 3.4 * i + 1.2 * math.sin(j * 2.7))) for j, v in enumerate(G[3])] for i, k in enumerate((1.16, 0.98, 0.80))])], mg, lambda i, j: (0.14, 0.34, 0.38, 1) if (j * 3 + i) % 4 else (0.30, 0.66, 0.68, 1), lambda i, j, p: (0, 0), closed=True, smooth=False)      # fused sand round the stone
    fs = rock_mass(B, (1, 1, -13), (24, 21.5), 28, m, (1.7, 1.6, 1.65, 1), r, sub=2, amp=0.36, facet=True); fs += [f for f in rock_mass(B, (-13, 9, -9), (12.5, 11), 17, m, (1.35, 1.25, 1.3, 1), r, sub=1, amp=0.4, facet=True)]
    B.bm.verts.index_update(); V = list({v for f in fs for v in f.verts}); ix = {v: i for i, v in enumerate(V)}; Tr = BVHTree.FromPolygons([v.co.copy() for v in V], [[ix[v] for v in f.verts] for f in fs])
    for i in range(7):                                                # glowing cracks laid on the crust: they start wide near the ground and thin out, branching, toward the top
        a = i * TAU / 7 + 0.35; el = 0.06; pts = []
        for j in range(6): d = Vector((math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el))); h = Tr.ray_cast(Vector((1, 1, -4)) + d * 70, -d); pts.append((h[0] + h[1] * 0.18, h[1])) if h[0] else None; a += r.uniform(-0.24, 0.24); el += 0.21
        W = [1.0, 1.35, 1.1, 0.8, 0.5, 0.1]; ab = []
        for j, (p, n) in enumerate(pts): t = (pts[min(len(pts) - 1, j + 1)][0] - pts[max(0, j - 1)][0]); s = t.cross(n).normalized() * W[j] * (0.8 if i % 2 else 1.1); ab.append((p - s, p + s))
        for (a0, a1), (b0, b1) in zip(ab, ab[1:]): B.quad([a0, a1, b1, b0], HOT if i % 2 else WARM, mg)
    for i in range(6 if far else 12): a = i * TAU / (6 if far else 12) + r.uniform(-0.2, 0.2); q = r.uniform(28, 37); spike(B, (math.cos(a) * q, 3 + math.sin(a) * q, 1.0), (math.cos(a) * 0.6, math.sin(a) * 0.6, 1), r.uniform(6, 13), r.uniform(1.2, 2.2), mg, (0.44, 0.86, 0.90, 1), seg=5)
    fit(B, (-43.7, -10, -46.38), (37.6, 21.31, 39.73)); B.finish("lib_meteor_core_pg11", ao=0.32, reach=6.0, rays=0.6, bounce=0.08)

# ---- the ridge's far view ------------------------------------------------------------------------------------------------------------------
@model
def lib_storm_cloud():
    B = Builder(); m = B.mat(mk4("cloud")); mr = B.mat(material("cpm4_rain", alpha=0.34)); N = 34; r = random.Random(SEED4 + 25)
    P = [(30, 0), (60, 2), (66, 9), (64, 18), (60, 27), (57, 36), (54, 45), (52, 54), (49, 63), (46, 72), (44, 81), (42, 90), (41, 99), (41, 108), (48, 116), (58, 124), (68, 132), (78, 140), (86, 149), (80, 159), (56, 166), (2, 170)]
    G, C = [], []; heads = []                                         # the billows: round heads crowded on the tower; every point of the surface lies on the outermost one
    for k in range(26): a = k * 2.399; R = r.uniform(15, 25); heads.append((Vector((math.cos(a) * (84 - R), math.sin(a) * (84 - R), r.uniform(136, 152))), R))
    for k in range(80): h = r.uniform(4, 124); a = k * 2.399; R = r.uniform(11, 23) * (1.12 - h / 300); w = 78 - 0.24 * h; heads.append((Vector((math.cos(a) * (w - R * 0.55), math.sin(a) * (w - R * 0.55), h)), R))
    for i, (q, z) in enumerate(P):
        row = []; cr = []
        for k in range(N):
            a = k / N * TAU; d = Vector((math.cos(a), math.sin(a), 0)); an = max(0.0, min(0.78, (z - 112) / 44)); o = Vector((0, 0, z)); best, w = q * 0.72, -0.35
            for c, R in heads:
                e = c - o; b = e.dot(d); D = R * R - (e.dot(e) - b * b)
                if D > 0 and b + D ** 0.5 > best: best = b + D ** 0.5; w = (z - c.z) / R * 0.55 + 0.25
            f = noise.noise(Vector((math.cos(a) * 2.2, math.sin(a) * 2.2, 3))) + 0.6 * noise.noise(Vector((math.cos(a) * 5.5, math.sin(a) * 5.5, 9))); k_ = (best if i else q) * (1 - an) + an * q * (1 + 0.24 * f + 0.10 * noise.noise(Vector((a * 3.0, z * 0.09, 2)))); w = w * (1 - an) + an * (0.25 + 0.6 * f * (0.4 + (k % 2) * 0.6))      # billows below, a torn, wind-drawn anvil above
            row.append(Vector((d.x * k_ * (1 + 0.16 * an) + 12 * an, d.y * k_ * (0.62 - 0.14 * an), z + an * 5 * f * (i < 19)))); cr.append(w)
        G.append(row); C.append(cr)
    vs, fs = sheet(B, G, m, WHITE, lambda i, j, p: (j / N * 3, p.z / 62), closed=True)
    for i, rw in enumerate(vs):
        for k, v in enumerate(rw):
            h = P[i][1] / 170; q = 0.20 + 0.34 * h + 0.44 * max(-0.35, min(0.8, C[i][k])) * (0.6 + 0.4 * h); lit = max(0.0, 1 - abs(k - 27) / 4.5) * max(0.0, 1 - abs(P[i][1] - 26) / 30); tint(B, v, (q * 0.90 + 0.42 * lit, q * 0.93 + 0.40 * lit, q * 1.08 + 0.66 * lit))      # dark under, lit crests, a flash glowing inside it low on the seaward side
    B.quad([(-46, -22, 2), (46, -22, 2), (50, 24, 2), (-50, 24, 2)], (0.17, 0.18, 0.23, 1), m)
    for k in range(7):                                                # rain: slanting sheets, torn off at different heights
        x, w, y = -46 + k * 15 + r.uniform(-4, 4), r.uniform(13, 21), -14 + 5 * (k % 3); z = (-44, -34, -45, -28, -41, -45, -30)[k]; B.quad([(x - w / 2 - 9, y, z), (x + w / 2 - 12, y, z + r.uniform(3, 9)), (x + w / 2, y, 6), (x - w / 2, y, 6)], (0.42, 0.47, 0.60, 1), mr)
    fit(B, (-107.46, -45, -51.49), (100.82, 169.88, 46.37)); B.finish("lib_storm_cloud", ao=0.10, reach=30.0, rays=0.5)

@model
def lib_coast_lights():
    B = Builder(); m = B.mat(mk4("town")); mv = B.mat(material("cpm4_lamps")); r = random.Random(SEED4 + 26); DK, RF, W_, CO = (0.075, 0.085, 0.12, 1), (0.13, 0.12, 0.15, 1), (1.6, 1.32, 0.76, 1), (0.95, 1.25, 1.45, 1)
    def house(x, y, w, d, h, roof, c=1.0):
        u0 = r.randrange(4) * 0.25; q = lambda a, b, L: B.quad([(a[0], a[1], 0), (b[0], b[1], 0), (b[0], b[1], h), (a[0], a[1], h)], (c, c, c, 1), m, uvs=[(u0, 0.02), (u0 + round(L / 4) * 0.25, 0.02), (u0 + round(L / 4) * 0.25, 0.02 + h / 16), (u0, 0.02 + h / 16)])
        x0, x1, y0, y1 = x - w / 2, x + w / 2, y - d / 2, y + d / 2; q((x0, y0), (x1, y0), w); q((x1, y0), (x1, y1), d); q((x0, y1), (x0, y0), d)
        if roof == "gable": B.quad([(x0 - .5, y0 - .6, h), (x1 + .5, y0 - .6, h), (x1 + .5, y, h + 3.2), (x0 - .5, y, h + 3.2)], RF, mv); B.quad([(x1 + .5, y1 + .6, h), (x0 - .5, y1 + .6, h), (x0 - .5, y, h + 3.2), (x1 + .5, y, h + 3.2)], RF, mv); [tri_fan(B, [(a, y0, h), (a, y1, h), (a, y, h + 3.0)], mv, DK) for a in (x0, x1)]
        elif roof == "dome": lathe(B, [(w * 0.50, h), (w * 0.46, h + w * 0.22), (w * 0.28, h + w * 0.42), (0.02, h + w * 0.5)], 9, mv, RF, T(x, y), caps=(False, False)); B.box((x, y, h), (w + 1, d + 1, 0.8), DK, mv)
        else: B.box((x, y, h + 0.3), (w + 0.8, d + 0.8, 0.9), RF, mv); B.box((x + w * 0.2, y, h + 1.6), (2.2, 2.2, 2.0), DK, mv)
    x = -88.0; k = 0
    while x < 84:                                                     # two rows of the town: low fronts on the quay, taller ones behind
        w = 4 * r.choice((2, 3, 3, 4)); house(x + w / 2, r.uniform(-1, 1), w, 8, 4 * r.choice((1, 1.5, 2)), ("gable", "flat", "gable", "dome", "flat")[k % 5]); x += w + r.uniform(0.6, 5); k += 1
    for x, w, h in ((-78, 12, 13), (-58, 8, 18), (-42, 16, 12), (-22, 8, 20), (-6, 12, 14), (74, 12, 13)): house(x, 11, w, 9, h, "flat" if h > 14 else "gable", 0.86)
    house(30, 13, 60, 11, 14, "none"); B.quad([(2, 6.9, 8.4), (58, 6.9, 8.4), (58, 6.9, 10.8), (2, 6.9, 10.8)], CO, mv); [B.box((4 + 7.7 * j, 6.8, 9.6), (0.5, 0.4, 2.8), DK, mv) for j in range(8)]; B.box((30, 13, 14.4), (62, 12, 1.0), RF, mv)          # the research building: its lit glass band
    for a, b in (((-1.7, -1.7), (1.7, 1.7)), ((1.7, -1.7), (-1.7, 1.7)), ((-1.7, 1.7), (1.7, -1.7)), ((1.7, 1.7), (-1.7, -1.7))): tube(B, [(60 + a[0], 11 + a[1], 6), (60 + a[0] * 0.3, 11 + a[1] * 0.3, 46)], 0.28, mv, DK, seg=3, caps=False); [tube(B, [(60 + a[0] * q, 11 + a[1] * q, z), (60 + a[1] * q, 11 - a[0] * q, z)], 0.18, mv, DK, seg=3, caps=False) for z, q in ((18, 0.8), (30, 0.55))]
    ball(B, (60, 11, 47.4), 1.8, mv, (2.0, 0.5, 0.35, 1)); ball(B, (60, 11, 27), 1.0, mv, (1.8, 0.4, 0.3, 1))
    lathe(B, [(3.0, 0), (2.2, 16), (2.8, 16.6), (2.8, 17.6), (1.7, 17.8)], 8, mv, (0.30, 0.30, 0.36, 1), T(-85, -3)); lathe(B, [(1.6, 17.8), (1.6, 20.2)], 8, mv, (2.0, 1.8, 1.2, 1), T(-85, -3), caps=(False, False)); lathe(B, [(2.2, 20.2), (0.02, 22.6)], 8, mv, DK, T(-85, -3), caps=(True, False))      # the harbour light
    B.box((-1.2, -6.2, 0.7), (177, 1.6, 1.4), (0.14, 0.15, 0.20, 1), mv)
    for j in range(23): x = -84 + j * 7.4; B.quad([(x - 0.12, -6.7, 1.2), (x + 0.12, -6.7, 1.2), (x + 0.12, -6.7, 4.4), (x - 0.12, -6.7, 4.4)], DK, mv); tri_fan(B, [(x - 0.8, -6.9, 4.9), (x, -6.9, 4.1), (x + 0.8, -6.9, 4.9), (x, -6.9, 5.7)], mv, W_ if j % 5 else CO)       # the lamps along the quay
    for x in (-66, 12): tube(B, [(x, -5, 0), (x + 1, -5, 15)], [0.5, 0.35], mv, DK, seg=4, caps=False); tube(B, [(x - 3, -5, 13), (x + 12, -5, 17.5)], [0.4, 0.2], mv, DK, seg=4, caps=False); tube(B, [(x + 11, -5, 17), (x + 11, -5, 6)], 0.12, mv, DK, seg=3, caps=False)      # two dock cranes
    fit(B, (-90, 0, -19), (87.6, 49.25, 7.77)); B.finish("lib_coast_lights", ao=0.0, top=0.0)

# ---- machines and buildings ------------------------------------------------------------------------------------------------------------
@model
def lib_aerie2_cradle_cpa2():
    B = Builder(); m = B.mat(mk3("hull")); mg = B.mat(material("cpm4_glass_pod", alpha=0.46)); PL, SD, VI, GD = (1.08, 1.08, 1.18, 1), (0.46, 0.47, 0.58, 1), (1.05, 0.6, 1.8, 1), (0.90, 0.68, 0.30, 1); far = FAR[0]
    lathe(B, [(15, -0.9), (15, 1.2), (14.2, 2.0), (12.4, 2.2), (12.0, 3.2), (10.8, 3.3), (10.4, 2.6), (0.02, 2.6)], 20, m, SD, caps=(False, False)); lathe(B, [(12.1, 3.22), (12.1, 3.5), (11.0, 3.6)], 20, m, VI, caps=(False, False)); lathe(B, [(6.4, 2.7), (6.2, 3.4), (5.0, 3.4), (4.6, 2.9), (0.02, 2.8)], 12, m, IRON_DK, caps=(False, False)); lathe(B, [(4.4, 3.0), (0.02, 3.2)], 12, m, mul(VI, 0.8), caps=(False, False))
    for k in range(6):                                                # six clamps sprung open: a yoke, a jointed arm, its ram, a padded claw
        a = TAU * (k + 0.5) / 6; M = Matrix.Rotation(a, 4, "Z"); g = lambda x, y, z: M @ Vector((x, y, z))
        slab(B, (11.7, 0, 3.6), (2.6, 3.4, 2.4), m, SD, bev=0.3, segs=1, M=M); tubes(B, [g(11.8, 0, 4.0), g(14.4, 0, 8.6), g(16.2, 0, 11.6)], [1.05, 0.9, 0.7], m, (0.62, 0.66, 0.74, 1), seg=6); tubes(B, [g(12.9, 0, 3.4), g(15.2, 0, 8.2)], 0.4, m, IRON_LT, seg=4)
        if not far: tubes(B, [g(14.4, -1.2, 8.6), g(14.4, 1.2, 8.6)], 1.25, m, IRON_DK, seg=7, caps=True)
        slab(B, (16.0, 0, 12.4), (1.8, 4.0, 3.0), m, GD, bev=0.4, segs=1, M=M @ T(16.0, 0, 12.4) @ Matrix.Rotation(0.5, 4, "Y") @ T(-16.0, 0, -12.4))
    n = 6 if far else 8
    for s in (-1, 1):                                                 # the pod's two halves lying open, rocked outward: shell, lining, ribs, a cracked glass visor
        M = T(s * 11.6, -3.6, 7.0) @ Matrix.Rotation(s * 0.36, 4, "Y"); Y = (-15.4, -13.8, -10.0, -3, 6, 12.0, 15.0); R = (1.2, 4.0, 6.0, 6.7, 6.6, 5.0, 0.9); ang = lambda k: math.pi + math.pi * k / n
        o = [[M @ Vector((math.cos(ang(k)) * q, y, math.sin(ang(k)) * q * 0.92)) for k in range(n + 1)] for y, q in zip(Y, R)]; i_ = [[M @ Vector((math.cos(ang(k)) * max(0.3, q - 0.8), y * 0.965, math.sin(ang(k)) * max(0.3, q - 0.8) * 0.90)) for k in range(n + 1)] for y, q in zip(Y, R)]
        sheet(B, o, m, lambda i, j: PL if i not in (2, 5) else mul(PL, 0.80), lambda i, j, p: (p.y / 32, j / n * 0.6), flip=True); vs, _ = sheet(B, i_, m, (0.74, 0.66, 0.92, 1), lambda i, j, p: (p.y / 20, j / n * 0.5))
        for rw in vs: [tint(B, v, (q, q, q)) for v, q in zip(rw, [0.95 - 0.4 * math.sin(math.pi * k / n) for k in range(n + 1)])]
        for e in (0, n): sheet(B, [[rw[e] for rw in o], [rw[e] for rw in i_]], m, GD, lambda i, j, p: (p.y / 32, i * 0.03), smooth=False)
        if not far: [tubes(B, [i_[q][k] * 0.995 + Vector((0, 0, 0.15)) for k in range(0, n + 1, 2)] + [i_[q][n]], 0.32, m, IRON_LT, seg=3) for q in (2, 4)]
        vz = [[M @ Vector((math.cos(math.pi * k / 6) * 5.6 * w, y, math.sin(math.pi * k / 6) * 3.6 * w)) for k in range(7)] for y, w in ((3.0, 1.0), (7.5, 0.98), (11.8, 0.72))]; vs, _ = sheet(B, vz, mg, (0.52, 0.42, 0.80, 1), lambda i, j, p: (0, 0)); [[tint(B, v, (q, q, q)) for v, q in zip(rw, (0.7, 1.0, 1.9, 1.3, 0.8, 1.2, 0.7))] for rw in vs]; tubes(B, vz[0], 0.36, m, IRON_LT, seg=4)
    slab(B, (0, -16.8, 1.6), (9, 4.0, 5.0), m, SD, bev=0.4, segs=1); Mt = T(0, -17.6, 4.9) @ Matrix.Rotation(-0.62, 4, "X"); slab(B, (0, 0, 0), (9.4, 0.8, 4.4), m, GD, bev=0.2, segs=1, M=Mt @ Matrix.Rotation(0.0, 4, "X"))       # the manifest plate on its stand: the entry struck off
    q = lambda x0, x1, z0, z1, c, o=0.44: B.quad([Mt @ Vector((x0, -o, z0)), Mt @ Vector((x1, -o, z0)), Mt @ Vector((x1, -o, z1)), Mt @ Vector((x0, -o, z1))], c, m); q(-4.1, 4.1, -1.7, 1.7, (0.13, 0.11, 0.17, 1))
    for z, w in ((1.0, 2.6), (0.2, 1.6), (-0.6, 2.2)): q(-3.5, w, z - 0.2, z + 0.2, (0.70, 0.58, 0.34, 1), 0.48)
    q(-3.9, 3.2, -0.12, 0.42, (1.5, 0.30, 0.26, 1), 0.52)
    for x, s in ((5, 1), (-4, -1)): tube(B, [(x, 10, 2.4), (x + s * 2, 15, 1.2), (x + s * 5, 19, -0.2), (x + s * 9, 24, -0.2)], 0.72, m, IRON_DK, seg=5); tube(B, [(x + s * 1.4, 10, 2.4), (x + s * 3, 15, 1.4), (x + s * 7.2, 19.4, -0.3), (x + s * 9.6, 21.0, -0.3)], 0.42, m, (0.50, 0.26, 0.70, 1), seg=4)
    fit(B, (-18.95, -0.95, -24.45), (18.95, 14.0, 20.0)); B.finish("lib_aerie2_cradle_cpa2", ao=0.34, reach=4.0, rays=0.6, bounce=0.05)

@model
def lib_league_hall_lg4():
    B = Builder(); ms = B.mat(mk4("ashlar")); mm = B.mat(mk4("marble")); mf = B.mat(mk4("facade")); far = FAR[0]; W, Y0, Y1 = 98.0, 6.0, 110.0; SA, MA, MD, TR = (1.0, 0.98, 0.95, 1), (1.04, 1.02, 1.0, 1), (0.80, 0.78, 0.76, 1), (0.92, 0.88, 0.82, 1)
    def sweep(rx, y0, y1, prof, mi, cols):
        """a moulding right round a block: prof = [(out, z), ...], mitred at the corners"""
        for k, (a, b) in enumerate(zip(prof, prof[1:])):
            R = lambda o, z: [(-rx - o, y0 - o, z), (rx + o, y0 - o, z), (rx + o, y1 + o, z), (-rx - o, y1 + o, z)]; p, q = R(*a), R(*b)
            for e in (0, 1, 3) if a[1] < 66 else range(4): f = (e + 1) % 4; L = lambda v: (v[0] if e % 2 == 0 else v[1]) / 32; v0, v1 = a[1] / 32 + a[0] / 32, b[1] / 32 + b[0] / 32 + 0.02; B.quad([p[e], p[f], q[f], q[e]], cols[k % len(cols)], mi, uvs=[(L(p[e]), v0), (L(p[f]), v0), (L(q[f]), v1), (L(q[e]), v1)])
    sweep(W, Y0, Y1, [(6, 0), (6, 3.8), (3.2, 4.2), (3.2, 5.8), (0, 6.2)], mm, [TR, MA, MD, MA])                                                                                  # the stepped plinth
    for q in ([(-W, Y0, 6), (W, Y0, 6), (W, Y0, 60), (-W, Y0, 60)], [(W, Y0, 6), (W, Y1, 6), (W, Y1, 60), (W, Y0, 60)], [(W, Y1, 6), (-W, Y1, 6), (-W, Y1, 60), (W, Y1, 60)], [(-W, Y1, 6), (-W, Y0, 6), (-W, Y0, 60), (-W, Y1, 60)]): wallq(B, q, ms, SA)
    sweep(W, Y0, Y1, [(0.0, 59.4), (1.4, 60.2), (1.4, 61.2)], mm, [MD, MA])
    for e in range(4):                                                # the frieze, painted: one repeat 64 u long
        c = [(-W - .6, Y0 - .6), (W + .6, Y0 - .6), (W + .6, Y1 + .6), (-W - .6, Y1 + .6)]; a, b = c[e], c[(e + 1) % 4]; n = round(((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** 0.5 / 48); B.quad([(a[0], a[1], 61.2), (b[0], b[1], 61.2), (b[0], b[1], 67.2), (a[0], a[1], 67.2)], (1.05, 1.05, 1.05, 1), mf, uvs=[(0, 0.004), (n, 0.004), (n, 0.121), (0, 0.121)])
    sweep(W, Y0, Y1, [(0.6, 67.2), (2.2, 68.4), (5.6, 71.0), (5.6, 73.0), (-14, 74.2)], mm, [MA, MD, MA, TR])                                                  # cornice and gutter
    sweep(W - 20, Y0 + 14, Y1 - 6, [(0, 73.6), (0, 80.4), (1.6, 81.4), (1.0, 83.0)], mm, [SA, MD, MA]); wallq(B, [(-79, 19, 83.0), (79, 19, 83.0), (79, 105, 83.0), (-79, 105, 83.0)], ms, (0.98, 0.94, 0.88, 1))
    if not far: [B.quad([(x - 8, 19.9, 75.4), (x + 8, 19.9, 75.4), (x + 8, 19.9, 79.8), (x - 8, 19.9, 79.8)], (1, 1, 1, 1), mf, uvs=[(0, 0.004), (0.25, 0.004), (0.25, 0.121), (0, 0.121)]) for x in (-58, 58)]
    def block(F, cx, y, z0, z1, hw, fs, col, slope=1.0):
        """a moulded block on the wall, only its seen faces (f front, s sides, t top, b underside); its top / bottom slopes back (slope)"""
        a, b = (hw, hw * slope) if "t" in fs else (hw * slope, hw); y0, y1 = (y, y * slope) if "t" in fs else (y * slope, y); P = lambda x, d, z: F @ Vector((cx + x, d, z)); uv = lambda w, h: [(0, 0), (w / 16, 0), (w / 16, h / 16), (0, h / 16)]; B.quad([P(-a, y0, z0), P(a, y0, z0), P(b, y1, z1), P(-b, y1, z1)], col, mm, uvs=uv(2 * hw, z1 - z0))
        if "s" in fs: B.quad([P(a, y0, z0), P(a, 0, z0), P(b, 0, z1), P(b, y1, z1)], mul(col, 0.9), mm, uvs=uv(3, z1 - z0)); B.quad([P(-a, 0, z0), P(-a, y0, z0), P(-b, y1, z1), P(-b, 0, z1)], mul(col, 0.9), mm, uvs=uv(3, z1 - z0))
        if "t" in fs: B.quad([P(-b, y1, z1), P(b, y1, z1), P(b, 0, z1), P(-b, 0, z1)], mul(col, 1.1), mm, uvs=uv(2 * hw, 3))
        if "b" in fs: B.quad([P(-a, 0, z0), P(a, 0, z0), P(a, y0, z0), P(-a, y0, z0)], mul(col, 0.6), mm, uvs=uv(2 * hw, 3))
    def pilaster(x, y, side):
        """a fluted pilaster: moulded base, shaft with sunk flutes, a leafy capital in two steps"""
        F = Matrix.Translation(Vector((x, y, 0))) @ Matrix.Rotation({0: 0, 1: math.pi / 2, -1: -math.pi / 2}[side], 4, "Z"); P = lambda a, b, c: F @ Vector((a, b, c))
        if not side: block(F, 0, -3.8, 6.0, 10.6, 3.7, "fst", MD, 0.8); block(F, 0, -4.0, 54.6, 58.8, 3.8, "fsb", MA, 0.9)
        xs = [(-2.6, 0), (-2.6, -2.6), (2.6, -2.6), (2.6, 0)] if far or side else [(-2.6, 0), (-2.6, -2.6), (-0.55, -2.6), (0.55, -2.6), (2.6, -2.6), (2.6, 0)]
        for (a, b), (c, d) in zip(xs, xs[1:]): k = 0.62 if (a, c) == (-0.55, 0.55) else 1.0; B.quad([P(a, b, 9), P(c, d, 9), P(c, d, 56), P(a, b, 56)], mul(MA, k), mm, uvs=[(a / 16, 0.3), (c / 16, 0.3), (c / 16, 1.8), (a / 16, 1.8)])
    [pilaster(x, Y0, 0) for x in (-94, -74, -54, -34, 34, 54, 74, 94)]; [pilaster(s * W, y, s) for s in (-1, 1) for y in (32, 58, 84)]
    def bay(cx, cy, side, win):
        """a bay between two pilasters: the tall window (or a carved panel) in its frame, a sill on brackets, a hood"""
        F = Matrix.Translation(Vector((cx, cy, 0))) @ Matrix.Rotation({0: 0, 1: math.pi / 2, -1: -math.pi / 2}[side], 4, "Z"); P = lambda a, b, c: F @ Vector((a, b, c)); u = (0.0, 0.5) if win else (0.5, 1.0); B.quad([P(-6.4, -0.5, 14), P(6.4, -0.5, 14), P(6.4, -0.5, 54), P(-6.4, -0.5, 54)], (1.1, 1.1, 1.1, 1), mf, uvs=[(u[0] + .002, 0.127), (u[1] - .002, 0.127), (u[1] - .002, 0.998), (u[0] + .002, 0.998)])
        if side: return
        block(F, 0, -2.4, 12.0, 14.0, 7.4, "ft", MA, 0.85); block(F, 0, -2.6, 53.8, 55.8, 7.4, "fb", MA, 0.8)
        if far: return
        for s in (-1, 1): B.quad([P(s * 6.4, -0.5, 14), P(s * 6.4, -1.5, 14), P(s * 6.4, -1.5, 54), P(s * 6.4, -0.5, 54)], mul(MD, 0.8), mm); B.quad([P(s * 6.4 - (s < 0) * 1.1, -1.5, 14), P(s * 6.4 + (s > 0) * 1.1, -1.5, 14), P(s * 6.4 + (s > 0) * 1.1, -1.5, 54), P(s * 6.4 - (s < 0) * 1.1, -1.5, 54)], MA, mm)
    [bay(x, Y0, 0, True) for x in (-84, -64, -44, 44, 64, 84)]; [bay(s * W, y, s, y == 71) for s in (-1, 1) for y in (45, 71, 97)]
    for s in (-1, 1):                                                 # the corner buttresses, and an urn over each front corner
        x0, x1 = s * 99 - 4.8, s * 99 + 4.8; [wallq(B, q, ms, SA) for q in ([(x0, 3.6, 5), (x1, 3.6, 5), (x1, 3.6, 54), (x0, 3.6, 54)], [(x1, 3.6, 5), (x1, 18, 5), (x1, 18, 54), (x1, 3.6, 54)], [(x0, 18, 5), (x0, 3.6, 5), (x0, 3.6, 54), (x0, 18, 54)])]; B.quad([(x0, 3.6, 54), (x1, 3.6, 54), (x1 - 1, 6.0, 58), (x0 + 1, 6.0, 58)], MA, mm); B.quad([(x1, 3.6, 54), (x1, 18, 54), (x1 - 1, 17, 58), (x1 - 1, 6, 58)], MD, mm); B.quad([(x0, 18, 54), (x0, 3.6, 54), (x0 + 1, 6, 58), (x0 + 1, 17, 58)], MD, mm)
        if not far: lathe(B, [(2.6, 73.6), (1.0, 76.4), (2.7, 79.8), (0.02, 83.2)], 5, mm, MA, T(s * 97, 7.6), caps=(False, False))
    fit(B, (-104, 0, -114), (104, 83.3, 2)); B.finish("lib_league_hall_lg4", ao=0.30, reach=7.0, rays=0.55)

@model
def lib_cr_deck_rail():
    B = Builder(); m = B.mat(mk3("hull")); ST, YE, RD = (0.62, 0.66, 0.72, 1), (1.0, 0.74, 0.20, 1), (0.64, 0.36, 0.26, 1); far = FAR[0]
    tube(B, [(0, -12.0, 0.4), (0, -12.0, 10.4), (0, -11.4, 11.4), (0, 11.4, 11.4), (0, 12.0, 10.4), (0, 12.0, 0.4)], 0.40, m, YE, seg=6, ulen=32, caps=False)               # one bent pipe: end posts and handrail
    for y in (-4, 4): tubes(B, [(0, y, 0.4), (0, y, 11.2)], 0.36, m, ST, seg=6)
    tubes(B, [(0, -12, 6.4), (0, 12, 6.4)], 0.28, m, ST, seg=5); tubes(B, [(0, -12, 3.9), (0, 12, 3.9)], 0.22, m, ST, seg=4)
    B.box((0, 0, 1.15), (0.34, 24.0, 1.9), RD, m); B.box((0, 0, 2.2), (0.56, 24.0, 0.24), mul(RD, 1.3), m)
    for y in (-12, -4, 4, 12):
        if not far: B.box((0, y * 0.985, 0.18), (0.88, 1.5, 0.36), IRON_DK, m); [lathe(B, [(0.56, z - 0.45), (0.56, z + 0.45)], 6, m, IRON, T(0, y), caps=(False, False)) for z in (6.4, 3.9)]
    if not far: [B.box((0, y, 1.15), (0.60, 0.4, 1.7), mul(RD, 0.8), m) for y in (-8, 0, 8)]; [tubes(B, [(0, y - 0.7, 11.4), (0, y + 0.7, 11.4)], 0.44, m, IRON_DK, seg=6) for y in (-8, 0, 8)]
    fit(B, (-0.45, 0, -12.4), (0.45, 11.8, 12.4)); B.finish("lib_cr_deck_rail", ao=0.24, reach=2.0)

# ---- the mine --------------------------------------------------------------------------------------------------------------------------------
@model
def lib_i9_timberset():
    B = Builder(); mb = B.mat(mat_of("bark")); mw = B.mat(mat_of("wood")); m = B.mat(matc("steel")); r = random.Random(SEED4 + 30); far = FAR[0]
    def log4(p, q, rad, seg=9):
        p, q = V3(p), V3(q); n = 4 if not far else 2; pts = [p.lerp(q, k / n) + Vector((r.uniform(-.25, .25), r.uniform(-.25, .25), r.uniform(-.2, .2))) * (0 < k < n) for k in range(n + 1)]; tube(B, pts, [rad * r.uniform(0.94, 1.08) for _ in pts], mb, BARK, seg=seg, ulen=14, nv=1, swap=True, caps=False)
        d = (q - p).normalized(); [lathe(B, [(rad * 1.02, -0.05), (rad * 0.93, 0.18), (0.02, 0.22)], seg, mw, (1.15, 1.0, 0.80, 1), frame(c, e), caps=(False, False)) for c, e in ((p, -d), (q, d))]
    for s in (-1, 1):
        slab(B, (s * 25.4, 0, 0.9), (6.4, 6.2, 1.8), mw, WOODD, bev=0.35, segs=1, jit=0.15, rnd=r); log4((s * 25.4, 0, 1.6), (s * 22.9, 0, 36.2), 1.95); slab(B, (s * 22.9, 0, 36.7), (5.2, 4.6, 1.2), mw, WOODC, bev=0.2, segs=1)
        for d in (-1, 1): B.quad([(s * 22.9 + d * 1.2, -2.0, 37.3), (s * 22.9 + d * 3.4, -2.0, 37.3), (s * 22.9 + d * 3.4, 2.0, 36.4), (s * 22.9 + d * 1.2, 2.0, 36.4)], WOODC, mw)
        for k in range(3): x = s * (27.3 - 0.75 * k * 0.6); B.box((x, r.uniform(-.5, .5), 8 + k * 9.4), (0.7, 7.2, 7.8), (WOODD, WOODC, mul(WOODD, 1.2))[k], mw)                                                          # the wall's lagging behind each post
        if not far: tubes(B, [(s * 24.6 - s * 0.4, -2.0, 33.5), (s * 24.2 - s * 0.4, -2.7, 34.2), (s * 23.6, -2.7, 38.4), (s * 23.2, -2.0, 39.0)], 0.26, m, IRON_DK, seg=4)                                                 # an iron dog: post to cap
        tube(B, [(s * 23.6, 0, 27.0), (s * 15.0, 0, 37.0)], 1.0, mb, BARK, seg=6, ulen=14, swap=True, caps=False)                                                                                                         # a knee brace
    log4((-28.8, 0, 38.9), (28.8, 0, 38.9), 2.15)
    for n in range(5 if far else 7):                                  # split planks on top, ends uneven, two sprung
        y = -6.6 + n * (3.2 if far else 2.2); L = 26.0 + r.uniform(-1.6, 2.8); z = 41.2 + r.uniform(-0.15, 0.2); k = r.uniform(-0.18, 0.18); c = (WOODC, WOODD, mul(WOODC, 0.86), mul(WOODD, 1.25))[n % 4]; w = 1.5 if far else 1.02; q = [(-L, y - w, z - k), (L, y - w, z + k), (L, y + w, z + k), (-L, y + w, z - k)]; dn = [(a, b, e - 0.7) for a, b, e in q]; uv = [(0, n * 0.27), (2 * L / 20, n * 0.27), (2 * L / 20, n * 0.27 + 0.2), (0, n * 0.27 + 0.2)]
        B.quad(q, c, mw, uvs=uv); B.quad(dn[::-1], mul(c, 0.7), mw, uvs=uv[::-1]); B.quad([dn[0], dn[1], q[1], q[0]], mul(c, 0.86), mw, uvs=[uv[0], uv[1], (uv[1][0], uv[1][1] + 0.05), (0, uv[0][1] + 0.05)]); B.quad([dn[2], dn[3], q[3], q[2]], mul(c, 0.86), mw, uvs=[uv[0], uv[1], (uv[1][0], uv[1][1] + 0.05), (0, uv[0][1] + 0.05)]); [B.quad([dn[a], dn[b], q[b], q[a]], mul(WOODC, 1.1), mw) for a, b in ((1, 2), (3, 0))]
    if not far:
        tubes(B, [(16, -2.0, 38.6), (16, -2.3, 36.6), (16, -2.3, 33.4), (16.7, -2.3, 32.5), (17.5, -2.3, 33.2)], 0.24, m, IRON_LT, seg=4); lathe(B, [(1.7, -0.4), (2.1, 0), (1.7, 0.4), (1.3, 0), (1.7, -0.4)], 9, mw, (0.80, 0.50, 0.32, 1), frame((16.8, -2.3, 30.8), (0, 1, 0)), caps=(False, False))      # a hook, a coil of fuse
        slab(B, (-23.6, -2.2, 22.6), (3.6, 0.4, 2.6), m, (1.0, 0.76, 0.34, 1), bev=0.12, segs=1); [B.box((-23.6, -2.46, 23.2 - k * 0.7), (2.6 - 0.7 * k, 0.08, 0.26), (0.34, 0.24, 0.12, 1), m) for k in range(3)]                    # the tally plate
        for x, y in ((-28, -3.2), (27.6, -4), (22, 3.6)): chunk(B, (x, y, -0.2), 1.3, mb, (0.62, 0.56, 0.54, 1), r)
    fit(B, (-29, 0, -7.6), (29, 42.05, 7.6)); B.finish("lib_i9_timberset", ao=0.32, reach=4.0, rays=0.6)

@model
def lib_i9_lantern():
    B = Builder(); mw = B.mat(mat_of("wood")); m = B.mat(matc("steel")); far = FAR[0]; IR = (0.26, 0.26, 0.30, 1); GW = (1.7, 1.08, 0.56, 1); L = T(0, -4.4, 0)
    lathe(B, [(1.95, 0), (1.9, 1.1), (1.5, 1.6)], 7, m, (0.60, 0.52, 0.48, 1), T(0, 1.7), rf=lambda k, i: 1 + 0.10 * math.sin(k * 2.6 + i)); slab(B, (0, 2.0, 12.2), (2.5, 2.5, 22.8), mw, WOODC, bev=0.36, segs=1); lathe(B, [(1.75, 23.2), (0.02, 24.0)], 4, mw, WOODD, T(0, 2.0), a0=0.785, caps=(True, False))
    for z in (5.0, 21.4): slab(B, (0, 2.0, z), (2.9, 2.9, 0.8), m, IR, bev=0.1, segs=1)
    tube(B, [(0, 1.0, 21.4), (0, -2.0, 21.9), (0, -4.4, 21.6), (0, -5.0, 20.9), (0, -4.4, 20.4)], [0.34, 0.32, 0.28, 0.24, 0.2], m, IR, seg=5); tube(B, [(0, 0.8, 17.4), (0, -0.6, 18.6), (0, -1.6, 20.4), (0, -3.0, 21.6)], 0.26, m, IR, seg=4)
    if not far: tube(B, [(math.cos(a) * 0.0, -4.4 + math.cos(a) * 0.55, 19.9 + math.sin(a) * 0.55) for a in [k * TAU / 7 for k in range(8)]], 0.13, m, IRON_LT, seg=3, caps=False)
    lathe(B, [(1.5, 12.7), (2.0, 13.0), (2.0, 13.8), (1.55, 14.1)], 10, m, IR, L, caps=(True, False)); fs, rg = lathe(B, [(1.45, 14.0), (1.72, 15.0), (1.72, 16.8), (1.40, 17.8)], 10, m, GW, L, caps=(False, False)); [[tint(B, v, q) for v in rg[i]] for i, q in enumerate(((0.62, 0.46, 0.32), (1.1, 1.12, 1.35), (1.0, 0.98, 1.0), (0.60, 0.42, 0.28)))]          # its glass, brightest by the flame
    lathe(B, [(1.75, 17.7), (2.1, 17.9), (1.5, 18.7), (0.8, 19.0), (0.8, 19.5), (0.3, 19.8)], 10, m, IR, L, caps=(True, False))
    for k in range(4): a = k * TAU / 4 + 0.785; o = lambda q, z: (math.cos(a) * q, -4.4 + math.sin(a) * q, z); tubes(B, [o(1.85, 13.8), o(1.98, 15.9), o(1.75, 18.0)], 0.15, m, IR, seg=3)
    if not far: lathe(B, [(1.92, 15.8), (1.92, 16.1)], 10, m, IR, L, caps=(False, False)); [bolt(B, (x, 2.0 - 1.45, z), (0, -1, 0), m, 0.24) for x in (-0.8, 0.8) for z in (5.0, 21.4)]; B.box((0, 0.68, 10.0), (1.5, 0.12, 2.0), (0.96, 0.74, 0.34, 1), m); tube(B, [(1.35, 2.0, 16.4), (2.0, 1.4, 14.0), (1.35, 1.0, 12.6)], 0.16, mw, ROPEC, seg=3, caps=False)
    fit(B, (-2.0, 0, -4.0), (2.0, 24.0, 6.5)); B.finish("lib_i9_lantern", ao=0.22, reach=2.0, bounce=0.10)

GOLDC = (1.0, 0.66, 0.17, 1)
def lightcrystals(name, seed, n, s, lo, hi):
    """the Brightvein's light crystals: a broken foot of ore rock, one tall stone, the rest leaning out round it, small points between"""
    B = Builder(); m = B.mat(mk4("crys")); r = random.Random(seed); far = FAR[0]; RK = (0.46, 0.31, 0.26, 1); sx, sy = (hi[0] - lo[0]) / 2, (hi[2] - lo[2]) / 2
    for k in range(3 if far else 5): a = k * 2.4 + 0.5; q = 0.56 if k else 0.0; chunk(B, (math.cos(a) * sx * q, math.sin(a) * sy * q, -0.5), (0.46 if k else 0.56) * min(sx, sy) * (1 if k else 1.1), m, RK, random.Random(seed + k))
    crystal4(B, m, (0, 0, 0.2 * s), (0.06, -0.05, 1), 10.4 * s, 1.55 * s, GOLDC, a0=0.2)
    for k in range(n): a = k * 2.399 + 0.8; q = r.uniform(0.9, 2.3) * s; L = r.uniform(3.6, 7.6) * s * (1 - 0.10 * q / s); le = 0.24 + 0.24 * q / s; crystal4(B, m, (math.cos(a) * q, math.sin(a) * q, 0.4 * s), (math.cos(a) * le, math.sin(a) * le, 1), L, r.uniform(0.62, 1.15) * s, mul(GOLDC, r.uniform(0.92, 1.06)), seg=5 if k % 2 else 6, a0=k)
    if not far: [spike(B, (math.cos(a) * 2.9 * s, math.sin(a) * 2.6 * s, 0.5 * s), (math.cos(a) * 0.9, math.sin(a) * 0.9, 1), r.uniform(1.2, 2.2) * s, 0.34 * s, m, mul(GOLDC, 1.05), seg=4) for a in [k * TAU / (n + 1) + 0.2 for k in range(n + 1)]]
    fit(B, lo, hi); B.finish(name, ao=0.16, reach=2.5 * s, bounce=0.22)
@model
def lib_i9_crystal_s(): lightcrystals("lib_i9_crystal_s", SEED4 + 31, 5, 1.0, (-4.15, -0.68, -3.48), (4.64, 10.57, 3.89))
@model
def lib_i9_crystal_m(): lightcrystals("lib_i9_crystal_m", SEED4 + 32, 8, 1.7, (-8.33, -0.8, -6.96), (5.89, 17.97, 6.60))
@model
def lib_i9_crystal_l(): lightcrystals("lib_i9_crystal_l", SEED4 + 33, 9, 2.8, (-14.52, -0.77, -11.69), (12.98, 29.59, 13.86))

# ---- the rift, the valley --------------------------------------------------------------------------------------------------------------------
@model
def lib_dragon_spine():
    B = Builder(); m = B.mat(matc("bone")); mr = B.mat(mk2("crag")); r = random.Random(SEED4 + 34); far = FAR[0]; n = 11; BN, BD = (1.0, 0.96, 0.88, 1), (0.80, 0.74, 0.64, 1); P = lambda t: Vector((-74 + 148 * t, 0, math.sin(t * math.pi) * 37 - 7))
    tube(B, [P(k / 14) for k in range(15)], 2.2, m, (0.42, 0.36, 0.30, 1), seg=5, ulen=20, caps=False)                                                                                                                         # the dark marrow line that holds the arch together
    for k in range(n):
        t = (k + 0.5) / n; c = P(t); d = (P(t + 0.02) - P(t - 0.02)).normalized(); U = Vector((-d.z, 0, d.x)); s = 0.80 + 0.34 * math.sin(t * math.pi); L = 13.2 * (0.86 + 0.2 * abs(t - 0.5)); col = BN if k % 3 else BD; M = frame(c - d * L / 2, d, up=U)
        fs, rg = lathe(B, [(3.2 * s, 0), (5.0 * s, 0.9), (3.5 * s, L * 0.5), (5.0 * s, L - 0.9), (3.2 * s, L)], 7, m, col, M, caps=(False, False), rf=lambda q, i: 1 + 0.07 * math.sin(q * 2.1 + k)); [[tint(B, v, (q, q, q)) for v in rg[i]] for i, q in enumerate((0.55, 1.08, 0.82, 1.08, 0.55))]          # the drum of the bone, waisted
        h = (12.5 + 5.0 * math.sin(t * math.pi)) * (0.55 if k in (3, 8) else 1.0); le = d * (t - 0.5) * 7
        tube(B, [c + U * 2.6 * s, c + U * h * 0.45 - le * 0.2, c + U * h * 0.85 - le * 0.8, c + U * h - le * 1.3], [2.5 * s, 1.7 * s, 1.25 * s, 0.9 if h < 10 else 0.25], m, BN, seg=4, ulen=20)                                  # its tall blade, swept to both sides from the crown; two are snapped short
        for y in (-1, 1): b = Vector((0, y, 0)); tube(B, [c + b * 3.0 * s, c + b * 8.2 + U * 0.8 + d * 0.6, c + b * 12.0 - U * (1.6 if k % 2 else 2.8)], [1.9 * s, 1.25, 0.35], m, col, seg=4, ulen=20)                                 # the side processes, drooping
    for x in (-1, 1):                                                 # both ends run down into rock
        for q, y, R, h in ((75, 0, 11, 9), (69, 6, 6, 5), (71, -7, 5.4, 4.6)): rock_mass(B, (x * q, y * 0.8, -3.4), (R, R * 0.8), h, mr, (0.72, 0.66, 0.62, 1), r, sub=1, amp=0.36, facet=True)
    fit(B, (-86.35, -13.13, -12.5), (84.96, 50, 12.5)); B.finish("lib_dragon_spine", ao=0.30, reach=6.0, rays=0.6)

@model
def lib_roost_nest():
    B = Builder(); mr = B.mat(mk2("crag")); mw = B.mat(mat17("drift")); ms = B.mat(mk2("straw")); r = random.Random(SEED4 + 35); far = FAR[0]
    for k in range(9 if far else 14): a = k * TAU / (9 if far else 14) + r.uniform(-.1, .1); R = r.uniform(3.2, 4.8) * (1.4 if far else 1.0); q = 15.4 + r.uniform(-1, 1); (rock_mass if far or k % 3 == 0 else (lambda *A, **K: _rock2(*A, **{**K, "facet": False})))(B, (math.cos(a) * q, math.sin(a) * q, -0.8), (R * 1.05, R * 0.95), R * 1.12, mr, mul((0.76, 0.72, 0.68, 1), r.uniform(0.82, 1.12)), r, sub=1, amp=0.40, facet=True, flat=0.2)                 # a ring of shoved-up slabs
    G = [[Vector((math.cos(k / 16 * TAU) * q, math.sin(k / 16 * TAU) * q, z + 0.35 * math.sin(k * 2.9 + q))) for k in range(16)] for q, z in ((15.0, 4.2), (13.0, 5.0), (10.6, 3.4), (7.0, 1.2), (0.05, 0.6))]; vs, _ = sheet(B, G, ms, (0.92, 0.80, 0.62, 1), lambda i, j, p: (math.atan2(p.y, p.x) / TAU * 6, p.xy.length / 15), closed=True); [[tint(B, v, (q, q, q)) for v in vs[i]] for i, q in enumerate((0.7, 1.05, 0.85, 0.62, 0.55))]                                  # its trampled lining
    for k in range(9 if far else 17):                                 # broken limbs woven round the rim, some sticking out
        a = k * 2.399; q = r.uniform(12.2, 15.6); z = r.uniform(3.6, 6.2); w = r.uniform(0.5, 0.95); o = 3.2 if k % 4 == 0 else 0.4; pts = [Vector((math.cos(a + t) * (q + o * t * 1.6), math.sin(a + t) * (q + o * t * 1.6), z + 0.7 * math.sin(t * 5 + k) + 0.6 * t * (k % 4 == 0))) for t in (-0.42, 0.0, 0.42, 0.80)]; tube(B, pts, [0.55 * w, w, 0.85 * w, 0.16], mw, (1.0, 0.92, 0.82, 1) if k % 3 else (0.72, 0.62, 0.54, 1), seg=5, ulen=16, swap=True)
    for x, y, a in ((4, -3, 0.6), (-5, 1.5, 2.2), (1, 6, 1.2)): c, s = math.cos(a), math.sin(a); tube(B, [(x - c * 3.4, y - s * 3.4, 1.9), (x - c * 2.8, y - s * 2.8, 2.0), (x + c * 2.8, y + s * 2.8, 2.0), (x + c * 3.4, y + s * 3.4, 1.9)], [0.85, 0.42, 0.42, 0.85], mw, (1.5, 1.46, 1.34, 1), seg=5, ulen=16)       # old bones
    if not far:
        for k in range(7): a = k * 0.95 + 0.4; q = 5.0 + 3.4 * (k % 3) * 0.7; x, y = math.cos(a) * q, math.sin(a) * q; tri_fan(B, [(x + math.cos(a + t) * s, y + math.sin(a + t) * s, 1.7 + 0.12 * q * (q > 6) + h) for t, s, h in ((0, 1.5, 0.5), (1.5, 0.8, 0.1), (3.14, 1.1, 0.0), (4.7, 0.8, 0.1))], ms, ((0.42, 0.92, 0.80, 1), (0.60, 0.86, 1.3, 1))[k % 2])      # shed scales that catch the light
    fit(B, (-18, -1, -18.66), (19.6, 7, 19.99)); B.finish("lib_roost_nest", ao=0.38, reach=3.5, rays=0.6)

@model
def lib_stone_sledge():
    B = Builder(); ms = B.mat(matc("lime")); mw = B.mat(mat_of("bark")); mr = B.mat(matc("rope")); r = random.Random(SEED4 + 36); far = FAR[0]; RL = 8.0
    for x in (-6.2, 6.2): tube(B, [(x, 15.4, 1.7), (x, 4, 1.75), (x, -10, 1.75), (x, -14.6, 2.5), (x, -17.2, 4.4)], [1.6, 1.75, 1.7, 1.45, 1.1], mw, BARK, seg=8, ulen=14, swap=True); lathe(B, [(1.12, 0), (0.9, 0.12), (0.02, 0.14)], 8, mr, (1.0, 0.84, 0.62, 1), frame((x, -17.25, 4.42), (0, -0.8, 0.6)), caps=(False, False))     # two log runners, turned up in front
    for y in (-12.5, -4.2, 4.2, 12.2):
        tube(B, [(-10.4, y, 3.9), (0, y + 0.2, 4.1), (10.4, y, 3.9)], 1.0, mw, BARK, seg=7, ulen=14, swap=True)
        if not far: [lathe(B, [(2.2, -0.75), (2.35, 0), (2.2, 0.75)], 8, mr, ROPEC, frame((x, y, 2.75), (0, 1, 0)), caps=(False, False), tile=6, sy=1.05) for x in (-6.2, 6.2)]                                                       # lashings
    slab(B, (0, 0.6, 8.6), (11.6, 25.0, 7.6), ms, (1.04, 1.0, 0.94, 1), bev=0.75, segs=1, jit=0.45, rnd=r)                                                                                                                    # the cut stone: worked faces, the split face pale, drill grooves down it
    B.quad([(-5.0, -12.0, 5.6), (5.0, -12.05, 5.6), (5.0, -12.0, 11.6), (-5.0, -12.05, 11.6)], (1.16, 1.14, 1.10, 1), ms)
    if not far:
        for k in range(6): x = -4.2 + k * 1.7; B.quad([(x - 0.24, -12.12, 8.2 - (k % 2) * 0.8), (x + 0.24, -12.12, 8.2 - (k % 2) * 0.8), (x + 0.24, -12.12, 11.5), (x - 0.24, -12.12, 11.5)], (0.66, 0.60, 0.52, 1), ms)
        for x, y in ((-5.0, -8), (5.0, 9), (5.2, -6)): slab(B, (x * 1.32, y, 5.6), (2.4, 2.0, 1.6), mw, WOODD, bev=0.2, segs=1)                                                                                              # chocks
    for y in (-7.5, 7.5): tube(B, [(-9.0, y, 4.4), (-6.3, y, 8.0), (-5.6, y, 12.5), (0, y, 12.75), (5.6, y, 12.5), (6.3, y, 8.0), (9.0, y, 4.4)], 0.42, mr, ROPEC, seg=5, ulen=6)                                                    # ropes over it
    tube(B, [(-9.6, -40, 1.2), (0, -40.4, 1.5), (9.6, -40, 1.2)], 0.9, mw, BARK, seg=6, ulen=14, swap=True)                                                                                                                      # the haul bar on the ground, its traces and shoulder loops
    for s in (-1, 1):
        tube(B, [(s * 6.2, -16.0, 3.6), (s * 6.6, -22, 1.4), (s * 6.0, -30, 0.5), (s * 7.2, -36, 0.6), (s * 7.4, -40, 1.6)], 0.46, mr, ROPEC, seg=5, ulen=6, caps=False)
        for x in (3.0, 7.6): tube(B, [(s * x, -40.6, 1.2), (s * x - 2.2, -46, 0.45), (s * x - 2.6, -53, 0.45), (s * x - 0.6, -58.6, 0.45), (s * x + 1.8, -57, 0.45), (s * x + 2.2, -50, 0.45), (s * x + 0.6, -44, 0.45), (s * x, -40.6, 1.2)], 0.40, mr, mul(ROPEC, 0.94), seg=4, ulen=6, caps=False)
    for k in range(1 if far else 3): lathe(B, [(2.5 - 0.2 * k, 0.5), (3.1 - 0.2 * k, 0), (2.5 - 0.2 * k, -0.5), (1.9 - 0.2 * k, 0), (2.5 - 0.2 * k, 0.5)], 11, mr, mul(ROPEC, 1 - 0.06 * k), T(12.0 + 0.2 * k, 10, 0.5 + 0.8 * k), caps=(False, False), tile=4)                         # a spare coil
    fit(B, (-11.55, 0, -15.76), (15.23, 13.0, 60.0)); B.finish("lib_stone_sledge", ao=0.32, reach=3.5, rays=0.6)

@model
def lib_gl_fulgurite():
    B = Builder(); m = B.mat(mk4("fulg")); mg = B.mat(material("cpm4_glass_bead", alpha=0.82)); r = random.Random(SEED4 + 37); far = FAR[0]; SK, GB = (1.0, 0.94, 0.86, 1), (0.42, 0.86, 0.90, 1); S = 12 if far else 18
    G = [[Vector((math.cos(k / S * TAU) * q * (1 + 0.22 * math.sin(k * 2.3 + 1) * (i < 2)), math.sin(k / S * TAU) * q * 0.94 * (1 + 0.22 * math.cos(k * 1.7) * (i < 2)), z + 0.5 * math.sin(k * 2.9 + i) * (i > 0))) for k in range(S)] for i, (q, z) in enumerate(((12.6, 0.0), (10.0, 1.2), (6.6, 2.2), (0.1, 3.0)))]; vs, _ = sheet(B, G, m, (0.66, 0.58, 0.52, 1), lambda i, j, p: (p.x / 18, p.y / 18), closed=True); [tint(B, v, (1.3, 1.24, 1.1)) for v in vs[0]]               # the scorched crust, pale at its rim
    def arm(p, d, L, rad, dep):
        n = 5 if dep == 0 else 3; P, R = [p], [rad * 1.5]
        for k in range(n): kick = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.2, .3))) * (0.30 if dep == 0 else 0.42) - Vector((p.x, p.y, 0)) * 0.018; d = (d + kick * (0.75 if dep else 0.55)).normalized(); d.z = max(d.z, 0.25); p = p + d * L / n; P.append(p); R.append(rad * (1.0 - 0.52 * (k + 1) / n) * r.choice((0.84, 1.0, 1.22)))
        tube(B, P, R, m, SK if dep == 0 else mul(SK, 1.06), seg=6 if dep == 0 else 5, ulen=11, caps=False); spike(B, P[-1] - d * R[-1] * 0.6, d, R[-1] * 4.4, R[-1] * 1.02, mg, GB, seg=5, foot=0.5)
        if dep < 1:
            for k in (range(2, n, 2) if far else range(1, n)):
                if r.random() < 0.5: e = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(0.2, 0.8))).normalized(); arm(P[k], e, L * r.uniform(0.22, 0.40), R[k] * 0.58, 1)
                if not far and k % 2: q = Vector((r.uniform(-1, 1), r.uniform(-1, 1), r.uniform(-.4, .5))).normalized(); spike(B, P[k] + q * R[k] * 0.6, q, R[k] * 1.5, R[k] * 0.5, mg, mul(GB, 1.1), seg=4)          # beads where the skin burst
    for k, (L, q, rad) in enumerate(((40, 0.06, 3.1), (32, 0.24, 2.7), (26, 0.32, 2.4), (17, 0.40, 2.0))): a = k * 2.2 + 0.6; arm(Vector((math.cos(a) * 3.6, math.sin(a) * 3.2, 1.6)), Vector((math.cos(a) * q, math.sin(a) * q, 1)).normalized(), L, rad, 0)
    fit(B, (-11.34, 0, -12.37), (14.89, 45.46, 18.27)); B.finish("lib_gl_fulgurite", ao=0.32, reach=4.0, rays=0.6)

# ---- under water ----------------------------------------------------------------------------------------------------------------------------
@model
def lib_seaweed():
    B = Builder(); m = B.mat(mk4("kelp")); mr = B.mat(matc("searock")); r = random.Random(SEED4 + 38); far = FAR[0]; n = 6 if far else 9; q = 4 if far else 7
    rock_mass(B, (0, 0, -0.4), (2.5, 2.2), 1.9, mr, (0.9, 0.95, 0.92, 1), r, sub=1, amp=0.3, facet=True)
    if not far: [rock_mass(B, (x, y, -0.2), (s, s * 0.8), s * 0.8, mr, (1.05, 1.0, 0.90, 1), r, sub=1, amp=0.3, facet=False) for x, y, s in ((2.0, -1.0, 0.8), (-1.8, 1.2, 0.7))]
    for k in range(n):
        a = k * 2.399; H = (28.4, 25, 27, 22, 26, 18, 23, 14, 10)[k]; o = 0.5 + 0.9 * (k / n); ph = k * 1.7; w = 1.05 + 0.45 * (H / 28); G = [Vector((math.cos(a) * (o + 0.9 * t) + 1.15 * math.sin(t * 7 + ph) * t ** 0.6, math.sin(a) * (o + 0.7 * t) + 0.95 * math.cos(t * 6 + ph) * t ** 0.6, 0.6 + H * t)) for t in [j / q for j in range(q + 1)]]
        ribbon(B, G, [w * f for f in ([0.35, 0.85, 1.0, 0.8, 0.08] if far else [0.35, 0.75, 1.0, 1.1, 1.0, 0.85, 0.55, 0.06])], m, ((0.42, 0.86, 0.62, 1), (0.56, 0.98, 0.56, 1), (0.36, 0.74, 0.62, 1))[k % 3], side=(-math.sin(a), math.cos(a), 0), ruf=0.42, seed=ph)
    fit(B, (-3.65, 0, -3.11), (3.26, 29.18, 2.69)); B.finish("lib_seaweed", ao=0.18, reach=2.0)

@model
def lib_kelp_tall():
    B = Builder(); m = B.mat(mk4("kelp")); mr = B.mat(matc("searock")); r = random.Random(SEED4 + 39); far = FAR[0]
    rock_mass(B, (0, 0, -0.5), (3.0, 2.7), 2.0, mr, (0.85, 0.90, 0.88, 1), r, sub=1, amp=0.3, facet=True)
    for s, (H, a) in enumerate(((69.0, 0.4), (57, 2.6), (44, 4.6))):
        ph = s * 2.1; C = lambda t: Vector((math.cos(a) * 0.9 + 1.5 * math.sin(t * 5 + ph) * t, math.sin(a) * 0.9 + 1.3 * math.cos(t * 4.4 + ph) * t, 1.0 + (H - 2) * t)); n = 5 if far else 9; tube(B, [C(k / n) for k in range(n + 1)], [0.46 - 0.28 * k / n for k in range(n + 1)], m, (0.62, 0.62, 0.34, 1), seg=3 if far else 4, ulen=12, caps=False)
        for j in range([14, 11, 8][s] // (2 if far else 1)):          # blades alternating up the stem, each held up by its float
            N = [14, 11, 8][s] // (2 if far else 1); t = 0.10 + 0.88 * (j + 0.4) / N; p = C(t); b = a + j * 2.4; o = Vector((math.cos(b), math.sin(b), 0)); L = (7.5 + 5.0 * math.sin(math.pi * min(1, t * 1.05))) * (1.15 if far else 1); f = p + o * 0.75 + Vector((0, 0, 0.5))
            if not far: lathe(B, [(0.10, 0), (0.46, 0.5), (0.42, 1.0), (0.10, 1.5)], 4, m, (0.98, 0.98, 0.50, 1), frame(p + o * 0.2, o + Vector((0, 0, 0.9))), caps=(False, False))
            Q = [f, f + o * 1.0 + Vector((0, 0, L * 0.34)), f + o * (1.5 + 0.5 * math.sin(j)) + Vector((0, 0, L * 0.70)), f + o * 1.0 + Vector((0, 0, L))]; ribbon(B, Q, [0.5, 2.1, 1.7, 0.10], m, ((0.56, 0.82, 0.40, 1), (0.44, 0.74, 0.40, 1), (0.68, 0.84, 0.36, 1))[(j + s) % 3], side=(-o.y, o.x, 0), ruf=0.35, seed=j, cup=0.3)
    fit(B, (-3.92, 0, -3.91), (4.03, 69.93, 3.79)); B.finish("lib_kelp_tall", ao=0.14, reach=2.0)

# ---- the outpost's lantern post (its budget: 700 triangles) --------------------------------------------------------------------------------
@model
def lib_lamp_post_ob1():
    B = Builder(); mw = B.mat(mat_of("wood")); m = B.mat(matc("steel")); r = random.Random(SEED4 + 40); IR = (0.30, 0.31, 0.35, 1); WG = (1.35, 1.10, 0.66, 1); L = T(6, 0)
    for k in range(6): a = k * TAU / 6 + 0.3; rock_mass(B, (math.cos(a) * 2.05, math.sin(a) * 1.9, -0.5), (1.25, 1.15), 1.35, m, mul((0.72, 0.66, 0.58, 1), r.uniform(0.84, 1.12)), r, sub=0, amp=0.25, facet=True)
    slab(B, (0, 0, 11.4), (1.9, 1.9, 23.6), mw, WOODC, bev=0.30, segs=1); lathe(B, [(1.4, 23.1), (1.25, 23.5), (0.02, 24.0)], 4, m, IR, a0=0.785, caps=(True, False)); slab(B, (3.3, 0, 21.9), (8.2, 1.3, 1.4), mw, WOODC, bev=0.2, segs=1); tube(B, [(0.8, 0, 17.0), (2.2, 0, 19.0), (4.4, 0, 21.3)], 0.55, mw, WOODD, seg=5, ulen=16, swap=True)
    for z in (3.4, 21.0): slab(B, (0, 0, z), (2.2, 2.2, 0.7), m, IR, bev=0.1, segs=1)
    tube(B, [(6, 0, 21.4), (6, 0, 20.4)], 0.16, m, IRON_LT, seg=4, caps=False); lathe(B, [(2.9, 19.0), (2.5, 19.5), (1.0, 20.2), (0.7, 20.6), (0.02, 20.8)], 8, m, IR, L, caps=(True, False)); lathe(B, [(1.6, 14.8), (2.2, 15.1), (2.2, 15.7), (1.7, 15.9)], 8, m, IR, L, caps=(True, False))
    fs, rg = lathe(B, [(1.75, 15.9), (1.95, 17.4), (1.85, 19.0)], 8, m, WG, L, caps=(False, False), smooth=False); [[tint(B, v, (q, q * q, q ** 3)) for v in rg[i]] for i, q in enumerate((0.70, 1.15, 0.80))]                                                          # frosted glass, warm in the middle
    for k in range(4): a = k * TAU / 4 + 0.39; o = lambda q, z: (6 + math.cos(a) * q, math.sin(a) * q, z); tubes(B, [o(2.05, 15.4), o(2.15, 17.4), o(2.1, 19.2)], 0.17, m, IR, seg=3)
    lathe(B, [(2.1, 17.2), (2.1, 17.55)], 8, m, IR, L, caps=(False, False)); slab(B, (0, -1.25, 7.4), (1.7, 0.9, 2.6), m, (0.52, 0.60, 0.58, 1), bev=0.15, segs=1); B.box((0.35, -1.76, 7.7), (0.4, 0.2, 0.9), (1.5, 0.42, 0.28, 1), m); tube(B, [(0.0, -1.2, 8.6), (0.5, -1.05, 12), (0.9, -0.8, 18), (2.4, -0.4, 20.9), (5.8, -0.2, 21.0)], 0.14, m, (0.16, 0.16, 0.18, 1), seg=3, caps=False)          # the switch box and its wire
    fit(B, (-3.37, -0.5, -3.03), (8.80, 24.0, 3.11)); B.finish("lib_lamp_post_ob1", ao=0.26, reach=2.5, bounce=0.08)

# ---- the CELLS board: MODELS-3's steel board with the picture its text describes -------------------------------------------------------------
ICON["cells4"], SIGNS["cells4"] = [], ("CELLS", (0.62, 0.20, 0.16))
_i0 = _S3C.index("def steelsign(kind):"); _i1 = _S3C.index("for _k in SIGNS:"); _SIGN = _S3C[_i0:_i1].replace("mk3(kind)", "mk4(kind)").replace('"lib_sign_" + kind', '"lib_sign_cells"'); assert "mk4(kind)" in _SIGN; exec(_SIGN)
MODELS["lib_sign_cells"] = lambda: steelsign("cells4")

# ---- run -------------------------------------------------------------------------------------------------------------------------------
LOD4 = {"lib_j1_spoil": 0.75, "lib_meteor_core_pg11": 0.62, "lib_aerie2_cradle_cpa2": 0.62, "lib_league_hall_lg4": 1.0, "lib_cr_deck_rail": 0.80, "lib_i9_timberset": 0.85, "lib_i9_lantern": 0.70,
        "lib_i9_crystal_m": 0.72, "lib_i9_crystal_l": 0.72, "lib_dragon_spine": 0.62, "lib_roost_nest": 0.72, "lib_stone_sledge": 0.62, "lib_seaweed": 0.80, "lib_kelp_tall": 0.80}
TRIM4 = {"lib_aerie2_cradle_cpa2": 0.60, "lib_dragon_spine": 0.78, "lib_stone_sledge": 0.90, "lib_roost_nest": 0.88}
SAME4 = {"lib_gl_fulgurite": 0.42, "lib_salv_strata_cps3": 0.60, "lib_mesa_spur": 0.62, "lib_gulch_bank_pg17": 0.55}      # (these grow from one run of random numbers: their far version is the same mesh thinned, or it would be another rock)
def thin(ratio):
    if ratio >= 1: return
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]: d = o.modifiers.new("thin", "DECIMATE"); d.ratio = ratio; d.use_collapse_triangulate = True; o.modifiers.move(len(o.modifiers) - 1, 0)
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    print("  for", name); FAR[0] = False; reset(); TEX.clear(); fn(); thin(TRIM4.get(name, 1.0)); export(name + "_cpm4")
    if name in SAME4: reset(); TEX.clear(); fn(); thin(SAME4[name]); export(name + "_lod_cpm4")
    elif name in LOD4: FAR[0] = True; reset(); TEX.clear(); fn(); FAR[0] = False; thin(LOD4[name]); export(name + "_lod_cpm4")
print("DONE")
