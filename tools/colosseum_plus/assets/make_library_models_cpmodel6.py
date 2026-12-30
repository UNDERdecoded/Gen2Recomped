# HEART OF ORRE asset library (CPLUS-MODELS-6, 2026-12-29, tag "-- cpmodel6"): RE-MADE, in the order of the ranking by size on the screen
# (kit models6, RANKING.tsv): AERIE II's containment tank, server pair, tracking board and record terminal; the road's town gate, the observatory
# dome and its telescope, the sighting stone, the market stall, the broken arch, the scaffold, the League's processional pylon.
# RECOLOURED (RECOL below): nine older pieces whose bevelled blocks had lost their colour (plain white: the old Builder.box tagged the faces
# from before the bevel); built again by their own old scripts, with the colour those scripts ask for.
# A piece keeps its library id, its origin and the older file's bounds; files are <old stem>_cpm6.glb, PlusModelImport.CPMODEL6 points back at
# the older ones. Far versions <old stem>_lod_cpm6.glb (same pictures, plainer shape; assets/PieceLod swaps them).
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_cpmodel6.py -- <outdir> [name,name,...]
import os
_here6 = os.path.dirname(os.path.abspath(__file__))
_S5M = open(os.path.join(_here6, "make_library_models_cpmodel5.py"), encoding="utf-8").read()
exec(_S5M[:_S5M.index("# ---- the ORRE RAIL's passenger car")])      # the earlier rounds' painted maps, shapes, bake and export
MODELS.clear()
SEED6 = 29126
CYAN, VIO, AMB, GRE = (0.30, 0.95, 1.0), (0.66, 0.36, 0.98), (1.0, 0.72, 0.24), (0.36, 0.95, 0.46)
HULLW, HULLD, HULLL = (0.74, 0.78, 0.84, 1), (0.30, 0.33, 0.39, 1), (1.02, 1.05, 1.10, 1)
BRZ, BRZ_DK, BRZ_LT = (0.80, 0.56, 0.26, 1), (0.46, 0.31, 0.15, 1), (1.20, 0.90, 0.46, 1)
WD, WD_DK, WD_LT = (0.86, 0.80, 0.72, 1), (0.54, 0.47, 0.41, 1), (1.12, 1.04, 0.92, 1)

# ---- painted maps ----------------------------------------------------------------------------------------------------------------
def tex_rack6(name, seed):
    """a server cabinet's front (mapped once, 128 x 256): drawers of six kinds behind a mesh door, status lamps, a bundle of leads"""
    H, W = 256, 128; rs = np.random.RandomState(seed); yy, xx = np.mgrid[0:H, 0:W].astype(float); m = np.tile(fbm(128, seed, 3, 4), (2, 1)); rgb = _col((0.105, 0.125, 0.16)) * (0.85 + 0.4 * m)[:, :, None]
    y = 8
    while y < H - 14:
        h = [14, 20, 14, 26, 18][rs.randint(0, 5)]; h = min(h, H - 8 - y); k = rs.randint(0, 4); b = _col((0.27, 0.30, 0.36)) * (0.85 + 0.35 * rs.rand()); s = (yy >= y) & (yy < y + h - 2) & (xx > 9) & (xx < 118); rgb[s] = b[0, 0] if b.ndim == 3 else b
        rgb[y, 10:118] *= 1.7; rgb[y + h - 3, 10:118] *= 0.5
        for x in (12, 114): rgb[y + 3:y + 6, x - 1:x + 2] = (0.62, 0.66, 0.72)
        if k == 0:                                                      # drives: small doors, a lamp on each
            for x in range(18, 108, 9): rgb[y + 2:y + h - 5, x:x + 7] = (0.17, 0.19, 0.24); rgb[y + 2:y + h - 5, x] = (0.44, 0.48, 0.55); c = (CYAN, CYAN, GRE, (0.10, 0.22, 0.26))[rs.randint(0, 4)]; rgb[y + h - 8:y + h - 6, x + 2:x + 5] = c
        elif k == 1:                                                    # a louvred unit, a row of lamps at its end
            for r in range(y + 3, y + h - 5, 3): rgb[r, 17:84] = (0.07, 0.08, 0.10); rgb[r + 1, 17:84] *= 1.2
            for x in range(89, 110, 5): rgb[y + h // 2 - 2:y + h // 2 + 1, x:x + 3] = (CYAN, AMB, GRE, (0.95, 0.26, 0.20))[rs.randint(0, 4)]
        elif k == 2:                                                    # a lit strip chart
            rgb[y + 3:y + h - 5, 18:76] = (0.03, 0.10, 0.14); v = y + h // 2 - 1
            for x in range(19, 75): v = min(max(v + rs.randint(-1, 2), y + 4), y + h - 7); rgb[v:v + 1 + (x % 9 == 0), x] = CYAN
            for x in range(82, 110, 7): rgb[y + 4:y + 8, x:x + 4] = (0.52, 0.56, 0.62)
        else:                                                           # a patch panel: sockets, coloured leads hanging out
            for x in range(18, 110, 6): rgb[y + 3:y + 7, x:x + 4] = (0.04, 0.05, 0.07)
            for _ in range(9):
                x = rs.randint(18, 106); c = np.array((CYAN, VIO, AMB, (0.62, 0.66, 0.70))[rs.randint(0, 4)]) * 0.55; L = rs.randint(6, 26)
                for q in range(L): X = int(x + 5 * math.sin(q / L * 3.1)); Y = y + 5 + q; rgb[min(Y, H - 6), X:X + 2] = c
        y += h
    e = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)); rgb[e < 6] = np.array((0.60, 0.64, 0.71)); rgb[(e >= 5) & (e < 7)] *= 0.45; rgb[e < 1.5] *= 1.3; rgb *= (0.92 + 0.16 * m)[:, :, None]; return _img3(name, np.clip(rgb, 0, 1))

def tex_track6(name, seed):
    """THE TRACKING BOARD's screen (mapped once, 256 x 128): a desert region as height lines, a square grid, sixteen marks (three violet =
    found again), range rings on one of them, columns of readings down both sides, a title strip and a scan line"""
    H, W = 128, 256; rs = np.random.RandomState(seed); yy, xx = np.mgrid[0:H, 0:W].astype(float); m = np.concatenate([fbm(H, seed, 3, 5), fbm(H, seed, 3, 5)[:, ::-1]], 1); g = 1 - ((xx / W - 0.5) ** 2 * 1.2 + (yy / H - 0.5) ** 2 * 1.2)
    rgb = _col((0.030, 0.105, 0.150)) * g[:, :, None]; land = m + 0.12 * g > 0.56; rgb[land] = (_col((0.055, 0.27, 0.31)) * g[:, :, None])[land]; hi = m + 0.12 * g > 0.68; rgb[hi] = (_col((0.09, 0.38, 0.40)) * g[:, :, None])[hi]
    q = (m + 0.12 * g) * 22; c = np.abs(q - np.round(q)) < 0.075; rgb[c & land] = (_col((0.18, 0.64, 0.66)) * g[:, :, None])[c & land]; co = np.abs(m + 0.12 * g - 0.56) < 0.006; rgb[co] = (0.40, 0.95, 0.95)
    rgb[(xx % 24 < 1) | (yy % 24 < 1)] += np.array((0.02, 0.10, 0.12)); P = []
    while len(P) < 16:
        x, y = rs.randint(42, 214), rs.randint(24, 112)
        if all((x - a) ** 2 + (y - b) ** 2 > 260 for a, b in P): P.append((x, y))
    for i, (x, y) in enumerate(P):
        c = np.array(VIO if i % 5 == 0 else (0.62, 1.0, 1.0)); d = np.abs(xx - x) + np.abs(yy - y); rgb[d < 4.2] = c; rgb[(d >= 5.5) & (d < 7)] = c * 0.6; rgb[np.exp(-d / 5)[:, :] > 0.3] += c * 0.10
        rgb[y - 1:y + 1, x + 8:x + 8 + rs.randint(6, 13)] = c * 0.55; rgb[y + 2:y + 3, x + 8:x + 14] = c * 0.35
    x, y = P[7]; r = np.sqrt((xx - x) ** 2 + (yy - y) ** 2)
    for R in (14, 24, 36): rgb[np.abs(r - R) < 0.7] = np.array(AMB) * 0.8
    for a, b in zip(P[1:6], P[2:7]):                                    # a dotted course from mark to mark
        n = int(math.hypot(b[0] - a[0], b[1] - a[1]) // 5)
        for k in range(1, n): X, Y = int(a[0] + (b[0] - a[0]) * k / n), int(a[1] + (b[1] - a[1]) * k / n); rgb[Y, X:X + 2] = (0.95, 0.80, 0.42)
    for x0 in (4, 222):
        rgb[18:122, x0:x0 + 30] = (0.02, 0.07, 0.10); rgb[18:122, x0] = rgb[18:122, x0 + 29] = (0.12, 0.42, 0.46)
        for y in range(22, 118, 6): c = AMB if y % 30 < 6 else CYAN; rgb[y:y + 2, x0 + 3:x0 + 3 + rs.randint(8, 24)] = np.array(c) * 0.75; rgb[y + 3:y + 4, x0 + 3:x0 + 3 + rs.randint(4, 18)] = np.array(c) * 0.35
    rgb[4:14, 4:252] = (0.05, 0.22, 0.27)
    for x in range(10, 120, 7):
        if rs.rand() < 0.82: rgb[7:11, x:x + 5] = (0.80, 1.0, 1.0); rgb[8:10, x + 1 + rs.randint(0, 3)] = (0.05, 0.22, 0.27)
    rgb[7:11, 214:248] = np.array(GRE) * 0.8; rgb[yy % 2 < 1] *= 0.90; rgb[58:60] *= 1.35; return _img3(name, np.clip(rgb * 1.12, 0, 1))

def tex_rec6(name, seed):
    """a research record on a screen (mapped once): a glowing cell in its frame, a spectrum, lines of notes, two bars"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n].astype(float); rs = np.random.RandomState(seed); m = fbm(n, seed, 3, 4); rgb = _col((0.03, 0.13, 0.17)) * (0.8 + 0.5 * m)[:, :, None]; rgb[8:20, 8:120] = (0.08, 0.34, 0.38); rgb[12:16, 13:62] = (0.82, 1, 1); rgb[12:16, 96:114] = AMB
    s = (xx > 9) & (xx < 62) & (yy > 27) & (yy < 92); rgb[s] = (0.02, 0.07, 0.10); d = np.sqrt(((xx - 35.5) / 17) ** 2 + ((yy - 60) / 24) ** 2); q = d < 1; rgb[q] = (_col((0.20, 0.82, 0.86)) * (1.15 - 0.7 * d + 0.5 * (m - 0.5))[:, :, None])[q]; rgb[np.abs(d - 1) < 0.06] = (0.75, 1, 1); q = np.sqrt((xx - 31) ** 2 + (yy - 52) ** 2) < 5.5; rgb[q] = VIO; q = np.abs(d - 1.24) < 0.03; rgb[q & s] = (0.14, 0.50, 0.54)
    for x, y in ((9, 27), (61, 27), (9, 91), (61, 91)): rgb[y - 1:y + 1, max(0, x - 5):x + 6] = CYAN; rgb[y - 5:y + 5, x - 1:x + 1] = CYAN
    for y in range(29, 74, 6): rgb[y:y + 2, 70:70 + rs.randint(22, 48)] = np.array(CYAN) * (0.9 if y % 18 else 0.6)
    for i, x in enumerate(range(70, 118, 4)): h = int(4 + 13 * abs(math.sin(i * 1.3 + 0.5))); rgb[92 - h:92, x:x + 3] = np.array(VIO if i in (3, 8) else CYAN) * 0.85
    for y, w, c in ((100, 78, GRE), (110, 46, AMB)): rgb[y:y + 5, 10:118] = (0.05, 0.16, 0.20); rgb[y:y + 5, 10:10 + w] = c
    rgb[yy % 2 < 1] *= 0.90; e = np.minimum(np.minimum(xx, n - 1 - xx), np.minimum(yy, n - 1 - yy)); rgb[e < 3] = (0.02, 0.05, 0.07); return _img(name, np.clip(rgb, 0, 1))

def tex_fluid6(name, seed):
    """a lit tank seen through its glass (u round it, one tile a third of the way; v up it once): brighter toward the lamp at the foot, slow
    veils, strings of bubbles, the glass's own two streaks of light"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n].astype(float); m = fbm(n, seed, 3, 5, (2, 1)); w = fbm(n, seed + 1, 4, 4, (4, 1)); t = yy / n; k = 0.46 + 0.42 * t ** 1.6 + 0.10 * (1 - t) ** 3 + 0.34 * (m - 0.5) + 0.18 * (w - 0.5); rgb = _col((0.26, 0.86, 0.96)) * k[:, :, None]; rgb += _col((0.30, 0.16, 0.0)) * (np.clip(t - 0.72, 0, 1) * 1.6)[:, :, None]; rs = np.random.RandomState(seed)
    for _ in range(5):
        x = rs.randint(6, n - 6); y = n - 1.0
        while y > 4: r = rs.uniform(0.9, 2.8); X = x + 3 * math.sin(y * 0.09 + x); d = np.sqrt((((xx - X + 64) % n) - 64) ** 2 + (yy - y) ** 2); rgb[d < r + 0.8] *= 0.80; rgb[d < r] = (0.80, 1.0, 1.0); rgb[d < r * 0.5] = (0.42, 0.90, 0.96); y -= rs.uniform(5, 17)
    for x, w2, a in ((22, 5, 0.34), (31, 1.6, 0.24), (92, 2.4, 0.16)): rgb += (a * np.clip(1 - np.abs(xx - x) / w2, 0, 1) * (0.6 + 0.4 * np.sin(t * 3.1)))[:, :, None]
    rgb[-7:] *= 0.62; rgb[:6] *= 0.55; return _img(name, np.clip(rgb, 0, 1))

def tex_enamel6(name, seed):
    """an instrument's cream enamel: smooth, softly mottled, a fine line round it every quarter tile, a few hairline scratches"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n].astype(float); m = fbm(n, seed, 2, 3); f = fbm(n, seed + 1, 20, 2); k = 0.93 + 0.07 * (m - 0.5) + 0.02 * (f - 0.5); rgb = _col((0.99, 0.975, 0.93)) * k[:, :, None]; e = yy % 32
    rgb[e < 1] *= 0.74; rgb[(e >= 1) & (e < 2)] *= 1.05; s = np.abs(fbm(n, seed + 3, 3, 3, (1, 5)) - 0.5) < 0.004; rgb[s] *= 0.90; return _img(name, np.clip(rgb, 0, 1))

def tex_shell6(name, seed):
    """the observatory's plates: white paint on riveted sheet, each a little different, seams with rivets either side, rust weeping from them"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n].astype(float); m = fbm(n, seed, 3, 4); s = fbm(n, seed + 1, 4, 4, (9, 1)); f = fbm(n, seed + 2, 14, 2); r = (yy // 64).astype(int); c = (((xx + 32 * r) % n) // 64).astype(int); k = 0.90 + 0.10 * (m - 0.5) + 0.045 * (((r * 3 + c * 5) % 4) - 1.5) / 1.5 + 0.04 * (f - 0.5); rgb = _col((0.98, 0.965, 0.92)) * k[:, :, None]
    ex = np.minimum((xx + 32 * r) % 64, 63 - (xx + 32 * r) % 64); ey = yy % 64; dn = np.clip(1 - ey / 40, 0, 1) * np.clip((s - 0.52) * 3, 0, 1); rgb = rgb * (1 - 0.26 * dn)[:, :, None] + _col((0.70, 0.52, 0.36)) * (0.26 * dn)[:, :, None]
    rgb[(ex < 1) | (ey < 1.5)] *= 0.50; rgb[(ey >= 1.5) & (ey < 3)] *= 1.08; rv = ((np.abs(ex - 4) < 1.3) & (yy % 8 < 2.6)) | ((np.abs(ey - 6) < 1.3) & (xx % 8 < 2.6)) | ((np.abs(ey - 60) < 1.3) & (xx % 8 < 2.6)); rgb[rv] *= 0.74; return _img(name, np.clip(rgb, 0, 1))

def tex_banner6(name, seed):
    """the League's long banner (mapped once): heavy red stuff, a double gold border, a rising sun over three dunes, fringe at the foot"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n].astype(float); m = fbm(n, seed, 3, 4); w = 0.92 + 0.05 * np.where((xx + yy) % 2 == 0, 1, -1) + 0.22 * (m - 0.5) + 0.07 * np.sin(xx / n * 19); rgb = _col((0.70, 0.13, 0.11)) * w[:, :, None]; GO = (_col((0.96, 0.74, 0.32)) * w[:, :, None]); e = np.minimum(np.minimum(xx, n - 1 - xx), yy)
    for a, b in ((4, 9), (12, 14)): q = (e >= a) & (e < b) & (yy < 112); rgb[q] = GO[q]
    d = np.sqrt((xx - 64) ** 2 + ((yy - 52) * 0.62) ** 2); a = np.arctan2((yy - 52) * 0.62, xx - 64); q = (d < 15) & (yy < 58); rgb[q] = GO[q]; q = (d > 19) & (d < 30 + 4 * np.cos(a * 11)) & (np.cos(a * 11) > 0.1) & (yy < 58); rgb[q] = GO[q]
    for k in range(3): q = np.abs(yy - 68 - k * 11 - 4 * np.sin(xx / 20 + k * 1.7)) < 2.2 - 0.3 * k; q &= (xx > 20) & (xx < 108); rgb[q] = GO[q]
    q = yy >= 112; rgb[q] = GO[q] * 0.9; rgb[q & (xx % 5 < 1.5)] *= 0.55; return _img(name, np.clip(rgb, 0, 1))

def tex_gateboard6(name, seed):
    """the road gate's board (mapped once, 256 x 64): limewashed planks, a sun over dunes in the middle, a road running to it from both ends, worn"""
    H, W = 64, 256; yy, xx = np.mgrid[0:H, 0:W].astype(float); g = np.tile(fbm(128, seed, 2, 4, (1, 12))[:H], (1, 2)); m = np.tile(fbm(128, seed + 1, 4, 4)[:H], (1, 2)); rgb = _col((0.90, 0.84, 0.70)) * (0.84 + 0.28 * (g - 0.4))[:, :, None]; RD, TL, OC = _col((0.66, 0.24, 0.16)), _col((0.12, 0.36, 0.40)), _col((0.90, 0.60, 0.22)); K = (0.86 + 0.3 * (g - 0.4))[:, :, None]
    def put(q, c): rgb[q] = (c * K)[q]
    e = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)); put((e >= 3) & (e < 7), TL); d = np.sqrt((xx - 128) ** 2 + (yy - 38) ** 2); a = np.arctan2(yy - 38, xx - 128); put((d < 14) & (yy < 40), OC); put((d > 17) & (d < 25) & (np.cos(a * 14) > 0) & (yy < 38), OC)
    put((np.abs(yy - 44 - 3 * np.sin(xx / 13)) < 2) & (np.abs(xx - 128) < 44), RD); put((np.abs(yy - 51 - 2 * np.sin(xx / 11 + 1)) < 1.6) & (np.abs(xx - 128) < 36), RD)
    for s in (-1, 1):                                                    # an arrow each way and a line of brushed strokes
        x0 = 128 + s * 62; u = (xx - x0) * s; put((np.abs(yy - 31) < 3) & (u > -8) & (u < 34), TL); put((u >= 30) & (u < 46) & (np.abs(yy - 31) < (46 - u) * 0.75), TL)
        for k in range(5): x = x0 + s * (k * 8 - 4); put((np.abs(xx - x) < 2.4) & (np.abs(yy - 46) < 3) & (m > 0.40), RD)
    rgb[(yy % 21 < 1.2)] *= 0.45; w = np.clip((m + 0.25 * (g - 0.5) - 0.60) * 6, 0, 1)[:, :, None]; rgb[:] = rgb * (1 - w) + _col((0.50, 0.38, 0.26)) * K * w; return _img3(name, np.clip(rgb, 0, 1))

def mk6(kind):
    if kind in TEX: return TEX[kind]
    f = {"rack": lambda: tex_rack6("cpm6_metal_rack", SEED6 + 1), "track": lambda: tex_track6("cpm6_glass_track", SEED6 + 2), "rec": lambda: tex_rec6("cpm6_glass_rec", SEED6 + 3), "fluid": lambda: tex_fluid6("cpm6_glass_fluid", SEED6 + 4),
         "shell": lambda: tex_shell6("cpm6_metal_shell", SEED6 + 5), "enamel6": lambda: tex_enamel6("cpm6_metal_enamel", SEED6 + 9), "banner6": lambda: tex_banner6("cpm6_cloth_banner", SEED6 + 6), "gateb": lambda: tex_gateboard6("cpm6_wood_gateboard", SEED6 + 7),
         "arch": lambda: tex_limestone("cpm6_stone_arch", SEED6 + 8, base=(0.93, 0.79, 0.59))}.get(kind)
    if f is None: return mk5(kind)
    TEX[kind] = material("cpm6_mat_" + kind, f()); return TEX[kind]

# ---- shapes ------------------------------------------------------------------------------------------------------------------------
_slab6, LEAN = slab, [0.0]                                             # LEAN: blocks whose bevel is not wider than this stay plain (the 64 KB limit); far versions have none
def slab(B, c, s, mi, color, bev=0.4, segs=2, **k): return _slab6(B, c, s, mi, color, bev=0 if FAR[0] or bev <= LEAN[0] else bev, segs=segs, **k)
def bolt(B, c, d, mi, r=0.35, col=STEEL): return riv(B, c, d, mi, r, col)
_lathe6, _tube6, SEGK = lathe, tube, [1.0]                             # SEGK: how many of the sides asked for a round thing gets in this piece
def lathe(B, prof, seg, *a, **k): return _lathe6(B, prof, max(6, round(seg * SEGK[0])) if seg > 6 else seg, *a, **k)
def tube(B, pts, rad, mi, color, seg=6, **k): return _tube6(B, pts, rad, mi, color, seg=max(3 if seg < 5 else 4, round(seg * SEGK[0])), **k)
def tubes(B, pts, r, mi, col, seg=5, caps=False): return tube(B, pts, r, mi, col, seg=seg, ulen=32, caps=caps)
RZ =lambda a: Matrix.Rotation(a, 4, "Z")
def hoop(B, r, z, h, mi, col, seg=16, out=0.5, M=None): return lathe(B, [(r, z), (r + out, z + h * 0.4), (r, z + h)], seg, mi, col, M, smooth=False, caps=(False, False))
def nut(B, p, d, mi, r=0.4, col=IRON_LT): return riv(B, p, d, mi, r, col)
def around(n, r, z, a0=0.0): return [(Vector((math.cos(a0 + k / n * TAU) * r, math.sin(a0 + k / n * TAU) * r, z)), Vector((math.cos(a0 + k / n * TAU), math.sin(a0 + k / n * TAU), 0))) for k in range(n)]
def stone6(B, c, s, mi, col, rnd, bev=0.6, rot=0.0, M=None, jit=0.25): return slab(B, c, s, mi, mul(col, rnd.uniform(0.86, 1.10)), bev=0 if FAR[0] else bev, segs=1, rot=rot, jit=jit, rnd=rnd, M=M)
def pole(B, a, b, r, mi, col, seg=6, lean=0.25, rnd=None):
    """a barked pole, a little crooked"""
    a, b = V3(a), V3(b); m = a.lerp(b, 0.5) + (Vector((rnd.uniform(-lean, lean), rnd.uniform(-lean, lean), 0)) if rnd else Vector()); return tube(B, [a, m, b] if not FAR[0] else [a, b], [r * 1.08, r, r * 0.92] if not FAR[0] else r, mi, col, seg=seg, ulen=14)
def lash(B, c, d, r, mi, col=(1.25, 1.10, 0.84, 1), w=1.2):
    """rope wound round a joint"""
    return None if FAR[0] else lathe(B, [(r * 1.02, -w / 2), (r * 1.24, 0), (r * 1.02, w / 2)], 6, mi, col, frame(c, d), caps=(False, False), tile=4.0)

# ---- AERIE II ----------------------------------------------------------------------------------------------------------------------------
@model
def lib_aerie2b_tank_cpa2b():
    B = Builder(); m = B.mat(mk6("steel")); f = B.mat(mk6("fluid")); far = FAR[0]; S = 14 if not far else 10
    lathe(B, [(12.9, 0), (13.0, 1.2), (12.2, 1.9), (12.2, 5.2), (11.4, 6.2), (9.8, 6.6)], S, m, HULLD, caps=(False, False)); hoop(B, 11.2, 6.2, 1.5, m, BRZ, S, 0.5)
    fs, rg = lathe(B, [(9.2, 6.8), (9.4, 8.0), (9.4, 39.6), (9.2, 41.0)], S, f, WHITE, caps=(False, False))
    for i, r in enumerate(rg):
        for v in r: tint(B, v, ((1.5, 1.35, 1.2), (1.35, 1.3, 1.2), (1.0, 1.0, 1.05), (0.7, 0.75, 0.85))[i])
    for i, g in enumerate(fs[:S * 3]):                                    # the picture: three tiles round, once up
        for l in g.loops: q = l[B.uv].uv; q.x = q.x / max(1, round(TAU * 9.4 / 32)) * 3; q.y = min(0.985, max(0.015, (l.vert.co.z - 6.8) / 34.2))
    for p, d in around(6, 10.2, 0, 0.26):                                 # six staves, thick at the foot and head, bolted to the rings
        t = Vector((-d.y, d.x, 0)); q = lambda z, o, w: [p + t * -w + d * o + Vector((0, 0, z)), p + t * w + d * o + Vector((0, 0, z))]
        R = [q(6.6, 1.0, 1.15), q(11.0, 0.15, 0.6), q(37.0, 0.15, 0.6), q(41.4, 1.0, 1.15)]; vs = [[B.bm.verts.new(x) for x in r] for r in R]; bk = [[B.bm.verts.new(x - d * 1.6) for x in r] for r in R]
        for i in range(3):
            for a, b in ((vs[i], vs[i + 1]),): g = B.bm.faces.new((a[0], a[1], b[1], b[0])); B.tag([g], HULLL, m, "side")
            g = B.bm.faces.new((vs[i][1], bk[i][1], bk[i + 1][1], vs[i + 1][1])); h = B.bm.faces.new((bk[i][0], vs[i][0], vs[i + 1][0], bk[i + 1][0])); B.tag([g, h], HULLW, m, "side")
        nut(B, p + d * 0.8 + Vector((0, 0, 8.4)), d, m, 0.42); nut(B, p + d * 0.8 + Vector((0, 0, 39.6)), d, m, 0.42)
    for z in (16.6, 31.0): hoop(B, 9.5, z, 1.3, m, IRON, S, 0.7)
    lathe(B, [(9.6, 40.6), (11.6, 41.2), (12.0, 42.2), (12.0, 45.2), (11.0, 46.2), (7.4, 47.6), (6.6, 49.6), (0, 50.2)], S, m, HULLD, caps=(False, False)); hoop(B, 12.0, 42.9, 1.5, m, BRZ, S, 0.35)
    if not far:
        for p, d in around(7, 9.4, 46.75, 0.1): nut(B, p, (d.x * 0.35, d.y * 0.35, 1), m, 0.55, IRON_LT)
        for p, d in around(4, 12.2, 3.5, 0.26 + TAU / 8):                 # feet: a gusset and an anchor bolt
            t = Vector((-d.y, d.x, 0)); tri_fan(B, [p - t * 0.5 + d * 1.6 + Vector((0, 0, -3.4)), p - t * 0.5 + Vector((0, 0, 1.4)), p + t * 0.5 + Vector((0, 0, 1.4)), p + t * 0.5 + d * 1.6 + Vector((0, 0, -3.4))][::-1], m, HULLW)
    # the read-out in front: a hooded panel, a level bar, three lamps; the pipes over the top and down the back
    slab(B, (0, -12.6, 3.7), (9.4, 1.4, 4.6), m, HULLW, bev=0.3, segs=1); B.quad([(-4.0, -13.34, 2.3), (1.4, -13.34, 2.3), (1.4, -13.34, 5.2), (-4.0, -13.34, 5.2)], (0.10, 0.34, 0.40, 1), m, uvs=[(0.1, 0.1), (0.2, 0.1), (0.2, 0.15), (0.1, 0.15)])
    for k in range(5 if not far else 0): B.quad([(-3.7 + k * 1.0, -13.42, 2.6), (-3.0 + k * 1.0, -13.42, 2.6), (-3.0 + k * 1.0, -13.42, 3.4 + 0.35 * k), (-3.7 + k * 1.0, -13.42, 3.4 + 0.35 * k)], (0.45, 1.5, 1.6, 1), m, uvs=[(0.1, 0.1), (0.13, 0.1), (0.13, 0.13), (0.1, 0.13)])
    for k, c in enumerate(((0.4, 1.6, 0.6, 1), (1.7, 1.1, 0.3, 1), (0.5, 0.2, 0.18, 1))): ball(B, (2.4 + (k % 2) * 1.2, -13.3, 4.9 - k * 1.1), 0.42, m, c)
    tube(B, [(3.6, 0, 48.6), (3.8, 0.4, 52.0), (4.2, 3.0, 54.0), (4.6, 7.0, 53.4), (5.0, 11.6, 49.0), (5.0, 12.4, 42.0)], 1.05, m, IRON, seg=7, ulen=16, caps=False); tube(B, [(-3.6, 0, 48.6), (-4.4, 1.6, 51.0), (-6.0, 7.0, 51.6), (-6.4, 12.8, 46.0), (-6.4, 13.2, 30.0), (-6.0, 12.4, 5.0)], 0.9, m, (0.20, 0.21, 0.25, 1), seg=6, ulen=16, caps=False)
    for x in (3.6, -3.6): lathe(B, [(1.9, 47.4), (1.9, 49.2), (1.3, 49.6)], 8, m, BRZ, T(x, 0), caps=(False, False))
    rnd = random.Random(SEED6 + 11)
    if not far: [rock_mass(B, (math.cos(a) * 12.6, math.sin(a) * 12.6, 0), (rnd.uniform(1.4, 3.0), rnd.uniform(1.2, 2.2)), rnd.uniform(0.6, 1.3), m, (1.25, 1.42, 1.6, 1), rnd, sub=1, amp=0.3, facet=False) for a in (-2.5, -0.7, 0.6)]      # frost off the base
    fit(B, (-13.36, 0, -14.22), (13.95, 54.84, 13.05)); B.finish("t", ao=0.22, bounce=0.14, reach=5.0, rays=0.5)

@model
def lib_aerie2b_server_cpa2b():
    B = Builder(); m = B.mat(mk6("steel")); a = B.mat(mk6("rack")); far = FAR[0]
    for s in (-1, 1):
        x = s * 9.6; slab(B, (x, 0.2, 1.1), (18.0, 11.6, 2.2), m, (0.20, 0.21, 0.25, 1), bev=0.25, segs=1); slab(B, (x, 0.3, 19.6), (18.8, 11.6, 35.0), m, HULLW, bev=0.55, segs=1)
        q = [(x - 7.9, -5.75, 3.6), (x + 7.9, -5.75, 3.6), (x + 7.9, -5.75, 36.0), (x - 7.9, -5.75, 36.0)]; B.quad(q, (1.35, 1.35, 1.35, 1), a, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)] if s < 0 else [(1, 0), (0, 0), (0, 1), (1, 1)])   # (the second cabinet shows the picture the other way round)
        F = [(0.0, -0.5), (0.7, -0.35), (0.7, 0.35), (0.0, 0.5)]                                                            # the door's frame, its handle, two hinges
        for u in (-1, 1): mould(B, F, (x + u * 8.4, -5.5, 2.9), (x + u * 8.4, -5.5, 36.7), (0, -1, 0), m, HULLL, up=(-u, 0, 0), T=16)
        mould(B, F, (x - 8.6, -5.5, 36.4), (x + 8.6, -5.5, 36.4), (0, -1, 0), m, HULLL, up=(0, 0, -1)); mould(B, F, (x - 8.6, -5.5, 3.2), (x + 8.6, -5.5, 3.2), (0, -1, 0), m, HULLL)
        tube(B, [(x - s * 6.9, -5.9, 16.0), (x - s * 6.9, -7.3, 16.6), (x - s * 6.9, -7.3, 23.0), (x - s * 6.9, -5.9, 23.6)], 0.32, m, IRON_LT, seg=5, caps=False)
        if not far:
            for z in (8, 31): lathe(B, [(0.55, z - 1.4), (0.55, z + 1.4)], 6, m, IRON_DK, T(x + s * 9.0, -6.2), caps=(True, True))
            for k in range(4):                                            # louvres in the outer side
                z = 11 + k * 5.2; X = x + s * 9.45; o = [(X, -3.6, z), (X, 4.0, z), (X + s * 0.55, 4.0, z + 1.5), (X + s * 0.55, -3.6, z + 1.5)]; back(B, o if s < 0 else [o[1], o[0], o[3], o[2]], m, HULLD); o = [(X + s * 0.55, -3.6, z + 1.5), (X + s * 0.55, 4.0, z + 1.5), (X, 4.0, z + 1.9), (X, -3.6, z + 1.9)]; back(B, o if s < 0 else [o[1], o[0], o[3], o[2]], m, HULLL)
        lathe(B, [(4.4, 37.0), (4.2, 38.5), (3.6, 37.8), (0, 38.1)], 9, m, IRON_DK, T(x, -1.2), caps=(False, False))      # a fan in its collar
        if not far: [tri_fan(B, [(x + math.cos(t + d) * r, -1.2 + math.sin(t + d) * r, 38.25) for r, d in ((0.6, 0), (3.5, 0.0), (3.4, 0.7))], m, IRON_LT) for t in [k * TAU / 5 for k in range(5)]]
        for u in (-7.5, 7.5): slab(B, (x + u, -4.4, 37.4), (1.6, 1.8, 0.8), m, HULLD, bev=0.2, segs=1)
    slab(B, (0, -6.0, 38.0), (6.0, 1.2, 1.6), m, HULLD, bev=0.2, segs=1); [ball(B, (x, -6.7, 38.0), 0.38, m, c) for x, c in ((-1.8, (0.4, 1.6, 1.8, 1)), (0, (0.4, 1.6, 0.6, 1)), (1.8, (1.7, 1.1, 0.3, 1)))]
    # the cable tray over the back, on four posts: a ladder of steel, bundles lying in it, tails going up
    for x in (-17, -2.4, 2.4, 17): B.box((x, 4.6, 38.2), (1.0, 3.4, 2.6), HULLD, m)
    for y in (2.6, 6.6): slab(B, (0, y, 40.0), (40.0, 0.7, 1.7), m, HULLD, bev=0.12, segs=1)
    for k in range(7 if not far else 3): B.box((-17 + k * (34 / (6 if not far else 2)), 4.6, 39.5), (0.9, 3.6, 0.5), IRON, m)
    for y, r, c in ((3.6, 0.62, (0.20, 0.52, 0.60, 1)), (4.7, 0.70, (0.19, 0.20, 0.24, 1)), (5.8, 0.60, (0.44, 0.26, 0.58, 1))): tube(B, [(-19.4, y, 40.2), (-9, y + 0.2, 40.4), (0, y - 0.2, 40.2), (9, y + 0.1, 40.5), (19.4, y, 40.2)] if not far else [(-19.4, y, 40.2), (19.4, y, 40.2)], r, m, c, seg=5, ulen=12, caps=True)
    for k, c in enumerate(((0.20, 0.52, 0.60, 1), (0.19, 0.20, 0.24, 1), (0.44, 0.26, 0.58, 1), (0.19, 0.20, 0.24, 1))): x = -15 + k * 10; tube(B, [(x - 1.6, 4.4, 40.4), (x, 6.2, 42.6), (x, 8.2, 44.4)], 0.62, m, c, seg=4, ulen=12)
    fit(B, (-20, 0, -8.53), (20, 44.73, 7.0)); B.finish("t", ao=0.24, bounce=0.10, reach=4.0, rays=0.5)

@model
def lib_aerie2b_board_cpa2b():
    B = Builder(); m = B.mat(mk6("steel")); t = B.mat(mk6("track")); far = FAR[0]
    slab(B, (0, 0.7, 27.0), (83.0, 4.4, 41.6), m, HULLD, bev=0.7, segs=1); q = [(-37.4, -1.75, 9.6), (37.4, -1.75, 9.6), (37.4, -1.75, 45.0), (-37.4, -1.75, 45.0)]; back(B, q, t, (1.9, 1.9, 1.9, 1))
    F = [(0.0, -2.3), (1.0, -1.9), (1.3, 0.0), (1.0, 1.5), (0.1, 2.2)]                                                                                                 # a deep frame, its inner lip lit by the screen
    mould(B, F, (-39.6, -1.5, 46.9), (39.6, -1.5, 46.9), (0, -1, 0), m, HULLW, up=(0, 0, -1)); mould(B, F, (-39.6, -1.5, 7.7), (39.6, -1.5, 7.7), (0, -1, 0), m, HULLW)
    for s in (-1, 1): mould(B, F, (s * 39.6, -1.5, 6.6), (s * 39.6, -1.5, 48.0), (0, -1, 0), m, HULLW, up=(-s, 0, 0))
    for s in (-1, 1):
        for z in (7.6, 47.0): rpanel(B, [(s * 39.8 - 2.6, -2.7, z - 2.0 if z > 20 else z - 2.0), (s * 39.8 + 2.2, -2.7, z - 2.0), (s * 39.8 + 2.2, -2.7, z + 1.0), (s * 39.8 - 2.6, -2.7, z + 1.0)], 0.5, 0.35, m, BRZ)
    if not far:
        for k in range(9): nut(B, (-32 + k * 8, -2.75, 46.8), (0, -1, 0), m, 0.42)
        for s in (-1, 1):
            for k in range(5): nut(B, (s * 39.6, -2.8, 14 + k * 6.6), (0, -1, 0), m, 0.42)
    # the hood with two lamp strips, the feet, the console sill with its slanted key field
    G = [[Vector((x, y, z)) for x in (-35, 0, 35)] for y, z in ((-2.4, 47.6), (-5.0, 47.2), (-5.2, 46.6), (-2.4, 46.8))]; sheet(B, G, m, HULLL, lambda i, j, p: (p.x / 32, i * 0.1), smooth=False, flip=True)
    for x in (-18, 18): B.quad([(x - 9, -3.0, 46.72), (x - 9, -4.8, 46.58), (x + 9, -4.8, 46.58), (x + 9, -3.0, 46.72)], (0.8, 1.9, 2.0, 1), m, uvs=[(0.1, 0.1), (0.1, 0.12), (0.2, 0.12), (0.2, 0.1)])
    P = [(-0.5, 5.8), (-4.6, 4.6), (-5.4, 3.8), (-5.0, 0.0)]; Q = [[Vector((s * 31, y, z)) for s in (-1, 1)] for y, z in P]; sheet(B, Q, m, HULLW, lambda i, j, p: (p.x / 32, i * 0.2), smooth=False, flip=True)
    for s in (-1, 1): p = [(s * 31, y, z) for y, z in P] + [(s * 31, -0.5, 0)]; tri_fan(B, p if s < 0 else p[::-1], m, HULLD)
    at = lambda x, v, h=0.0: (x, -0.9 - 3.4 * v, 5.72 - 1.0 * v + h)
    for r in range(1 if far else 3):
        for k in range(14):
            if (k * 5 + r * 3) % 7 == 0: continue
            x = -27 + k * 4.1; c = ((0.35, 1.3, 1.45, 1), HULLL, HULLL, BRZ_LT, HULLL, (1.0, 0.45, 1.6, 1))[(k * 3 + r) % 6]; w = 2.9 if not far else 3.0; v0, v1 = 0.08 + r * 0.30, 0.30 + r * 0.30
            if far: v1 = 0.9
            rpanel(B, [at(x, v1, 0.05), at(x + w, v1, 0.05), at(x + w, v0, 0.05), at(x, v0, 0.05)], 0.28, 0.22, m, c) if not far else back(B, [at(x, v1, 0.12), at(x + w, v1, 0.12), at(x + w, v0, 0.12), at(x, v0, 0.12)], m, c)
    for x in (-24, 0, 24): rpanel(B, [(x - 6, -5.12, 0.7), (x + 6, -5.12, 0.7), (x + 6, -5.28, 3.2), (x - 6, -5.28, 3.2)], 0.25, 0.3, m, HULLD)
    for s in (-1, 1): slab(B, (s * 35.5, -0.4, 3.2), (4.6, 5.0, 6.4), m, HULLD, bev=0.4, segs=1); tubes(B, [(s * 35.5, -2.6, 5.6), (s * 35.5, -3.2, 3.4), (s * 32.4, -3.4, 1.6), (s * 30.8, -3.4, 1.4)], 0.5, m, (0.18, 0.19, 0.23, 1), seg=5)
    fit(B, (-42, 0, -3), (42, 48, 5.4)); B.finish("t", ao=0.18, bounce=0.12, reach=4.0, rays=0.45)

@model
def lib_aerie2_terminal_cpa2():
    B = Builder(); m = B.mat(mk6("steel")); t = B.mat(mk6("rec")); far = FAR[0]
    slab(B, (0, 0, 0.7), (14, 9.6, 1.4), m, (0.22, 0.24, 0.29, 1), bev=0.4, segs=1)
    P = [(-3.8, 1.2), (-3.0, 3.0), (-2.7, 9.6), (-7.0, 11.0), (-7.2, 12.0), (-3.2, 13.6), (-2.6, 14.4)]                      # the body's profile from the foot to the screen's foot, a waist under the key shelf
    G = [[Vector((x, y, z)) for x in (-5.6, 5.6)] for y, z in P]; sheet(B, G, m, HULLW, lambda i, j, p: (p.x / 24, p.z / 24), smooth=False)
    for s in (-1, 1):
        p = [(s * 5.6, y, z) for y, z in P] + [(s * 5.6, 3.6, 14.4), (s * 5.6, 3.6, 1.2)]
        for a in (p[:3] + [p[8]], [p[2], p[3], p[4], p[5]], [p[2], p[5], p[6], p[7], p[8]]): tri_fan(B, a if s > 0 else a[::-1], m, HULLD)
        mould(B, [(0.0, -0.45), (0.5, -0.3), (0.5, 0.3), (0.0, 0.45)], (s * 5.6, 3.2, 1.6), (s * 5.6, 3.2, 14.0), (s, 0, 0), m, HULLL, up=(0, 1, 0))
        if not far: [B.box((s * 5.75, 0.6, 5.4 + k * 1.3), (0.3, 3.8, 0.5), (0.18, 0.19, 0.23, 1), m) for k in range(4)]
    M = T(0, -0.6, 17.3) @ Matrix.Rotation(-0.16, 4, "X"); slab(B, (0, 0.6, 0), (13.0, 3.0, 8.6), m, HULLW, bev=0.55, segs=1, M=M)
    q = [M @ Vector(p) for p in ((-5.4, -0.95, -3.3), (5.4, -0.95, -3.3), (5.4, -0.95, 3.3), (-5.4, -0.95, 3.3))]; back(B, q, t, (1.8, 1.8, 1.8, 1)); F = [(0.0, -0.45), (0.45, -0.3), (0.45, 0.25), (0.05, 0.5)]; n = M.to_3x3() @ Vector((0, -1, 0)); u = M.to_3x3() @ Vector((0, 0, 1))
    mould(B, F, M @ Vector((-6.0, -0.9, 3.7)), M @ Vector((6.0, -0.9, 3.7)), n, m, HULLL, up=-u); mould(B, F, M @ Vector((-6.0, -0.9, -3.7)), M @ Vector((6.0, -0.9, -3.7)), n, m, HULLL, up=u)
    for s in (-1, 1): mould(B, F, M @ Vector((s * 5.8, -0.9, -4.0)), M @ Vector((s * 5.8, -0.9, 4.0)), n, m, HULLL, up=(-s, 0, 0)); tubes(B, [(s * 6.3, 0.4, 14.2), (s * 6.9, 0.2, 15.6), (s * 6.9, 0.2, 17.2)], 0.42, m, IRON, seg=5); lathe(B, [(1.1, -0.35), (1.1, 0.35)], 8, m, BRZ, frame((s * 6.75, 0.1, 17.3), (1, 0, 0)))
    at = lambda x, v, h=0.0: (x, -6.9 + 3.5 * v, 12.2 + 1.35 * v + h)
    for r in range(3 if not far else 1):
        for k in range(8): c = (HULLL, (0.35, 1.3, 1.45, 1), HULLL, HULLL, BRZ_LT, HULLL, (1.0, 0.45, 1.6, 1))[(k * 2 + r * 3) % 7]; x = -4.9 + k * 1.24; e = [at(x, 0.10 + r * 0.29), at(x + 0.98, 0.10 + r * 0.29), at(x + 0.98, 0.32 + r * 0.29 if not far else 0.88), at(x, 0.32 + r * 0.29 if not far else 0.88)]; (rpanel(B, e, 0.26, 0.16, m, c) if not far else back(B, [V3(p) + Vector((0, 0, 0.1)) for p in e], m, c))
    rpanel(B, [(-3.6, -3.05, 4.0), (3.6, -3.05, 4.0), (3.6, -2.85, 7.6), (-3.6, -2.85, 7.6)], 0.35, 0.3, m, BRZ); [B.quad([(-2.6, -3.5, z), (2.6 - (k % 2) * 1.4, -3.5, z), (2.6 - (k % 2) * 1.4, -3.48, z + 0.4), (-2.6, -3.48, z + 0.4)], BRZ_DK, m, uvs=[(0, 0), (0.2, 0), (0.2, 0.02), (0, 0.02)]) for k, z in enumerate((6.4, 5.6, 4.8))]
    tubes(B, [(3.6, 3.4, 3.0), (4.0, 5.4, 1.4), (4.8, 7.4, 0.55), (5.4, 9.8, 0.5)], 0.55, m, (0.18, 0.19, 0.23, 1), seg=6); tubes(B, [(-3.4, 3.4, 13.6), (-3.6, 4.6, 12.0), (-3.4, 4.4, 5.0), (-3.0, 3.4, 3.2)], 0.4, m, (0.20, 0.52, 0.60, 1), seg=5)
    fit(B, (-7, -0.2, -10.11), (7, 21, 7.3)); B.finish("t", ao=0.24, bounce=0.12, reach=3.0, rays=0.5)

# ---- the roads and the desert ---------------------------------------------------------------------------------------------------------------
@model
def lib_road_gate_pola():
    rnd = random.Random(SEED6 + 21); B = Builder(); s = B.mat(mk6("ashlar")); w = B.mat(mk6("wood")); g = B.mat(mk6("gateb")); far = FAR[0]; H = 96.0; SA, SD = (1.12, 1.05, 0.95, 1), (0.84, 0.76, 0.66, 1)
    def shaft(x, z0, z1, a0, a1, col, k=26.0):                             # a battered pier with chamfered corners, the masonry laid true round it
        c = 2.6; pl = lambda r: [(r - c, -r), (r, -r + c), (r, r - c), (r - c, r), (-r + c, r), (-r, r - c), (-r, -r + c), (-r + c, -r)]; A, C = pl(a0), pl(a1); G = [[Vector((x + p[0], p[1], z0)) for p in A], [Vector((x + p[0], p[1], z1)) for p in C]]
        L = [0.0]
        for i in range(8): L.append(L[-1] + math.hypot(A[(i + 1) % 8][0] - A[i][0], A[(i + 1) % 8][1] - A[i][1]))
        vs, fs = sheet(B, G, s, col, lambda i, j, p: (L[j] / k, (z1 - z0) * i / k), smooth=False, closed=True); [tint(B, v, (0.80, 0.76, 0.70)) for v in vs[0]]; return vs
    for q in (-1, 1):
        x = q * H; slab(B, (x, 0, 2.0), (40, 40, 5.0), s, SD, bev=1.0, segs=1); slab(B, (x, 0, 6.2), (34.6, 34.6, 4.4), s, SA, bev=1.0, segs=1); shaft(x, 8, 76, 15.4, 13.2, SA)
        for z, a, h, c in ((36, 14.9, 2.6, SD), (75.5, 15.6, 2.8, SD), (79.6, 17.2, 5.4, SA)): slab(B, (x, 0, z), (a * 2, a * 2, h), s, c, bev=0.7, segs=1)
        lathe(B, [(18.6, 82.2), (15.5, 83.4), (3.0, 90.4), (0.9, 91.0)], 4, s, (0.78, 0.56, 0.44, 1), T(x, 0), smooth=False, caps=(False, False), a0=TAU / 8)               # a tiled hip on top
        tube(B, [(x, 0, 90), (x, 0, 106)], 0.7, w, (0.34, 0.30, 0.28, 1), seg=6, ulen=20); ball(B, (x, 0, 105.4), 1.1, w, BRZ_LT)
        n = 6; F = [[Vector((x + 0.6 + 21.0 * i / n * 1.0, 1.1 * math.sin(i * 1.25) * (i / n), 104.0 - 9.4 * j - (0.9 if j == 0 else -0.9) * (i / n) * 3.0 - 0.6 * math.sin(i * 1.1))) for i in range(n + 1)] for j in (0, 1)]                # a swallow-tailed flag in the wind
        sheet(B, F, w, (2.3, 0.72, 0.50, 1), lambda i, j, p: (j * 0.05, i * 0.1)); sheet(B, [[p + Vector((0, 0.12, 0)) for p in r] for r in F], w, (1.9, 0.60, 0.42, 1), lambda i, j, p: (j * 0.05, i * 0.1), flip=True)
        # the lantern on its bracket toward the road, a niche with a sun disc in front, stones at the foot
        X = x - q * 14.2; tube(B, [(X, -4, 60), (X - q * 5, -4, 62.4), (X - q * 8, -4, 61.4)], 0.6, w, (0.30, 0.28, 0.28, 1), seg=5, caps=False); lathe(B, [(0.4, 60.6), (2.6, 58.6), (2.2, 58.4), (1.9, 53.4), (2.4, 53.0), (0.6, 51.8)], 6, w, (0.32, 0.30, 0.30, 1), T(X - q * 8, -4), smooth=False, caps=(False, True)); lathe(B, [(2.02, 54.0), (2.3, 57.9)], 6, w, (2.0, 1.55, 0.80, 1), T(X - q * 8, -4), caps=(False, False), a0=0.5)
        lathe(B, [(6.4, 0.0), (5.6, 1.3), (4.7, 0.5), (0, 0.6)], 10, s, (0.98, 0.72, 0.42, 1), frame((x, -13.9, 57), (0, -1, 0.03)), caps=(False, False)); lathe(B, [(2.8, 0.4), (2.2, 1.5), (0, 1.8)], 8, w, BRZ_LT, frame((x, -13.9, 57), (0, -1, 0.03)), caps=(False, False))
        if not far:
            for k in range(8): a = k * TAU / 8 + 0.2; o = Vector((math.cos(a), 0, math.sin(a))); tri_fan(B, [Vector((x, -14.7, 57)) + o * 3.1 + Vector((-o.z, 0, o.x)) * 0.5, Vector((x, -14.7, 57)) + o * 4.6, Vector((x, -14.7, 57)) + o * 3.1 - Vector((-o.z, 0, o.x)) * 0.5][::-1], w, BRZ_LT)
            for k in range(2): pebble(B, (x + rnd.uniform(-21, 21), rnd.uniform(-24, -19), 0), (rnd.uniform(2, 4), rnd.uniform(1.8, 3)), rnd.uniform(1.4, 2.6), s, SD, rnd, sub=1, amp=0.3)
    # the beam: two squared timbers, blocks between, iron straps, knee braces to the piers
    for z, h in ((67.8, 5.6), (75.0, 4.6)): slab(B, (0, 0, z), (2 * H + 8, 9.0, h), w, WD, bev=0.7, segs=1)
    for k in range(7): B.box((-72 + k * 24, 0, 71.6), (5.0, 6.4, 3.0), WD_DK, w)
    for x in (-60, -20, 20, 60): B.box((x, 0, 71.4), (3.0, 9.8, 13.4), (0.30, 0.28, 0.29, 1), w); [bolt(B, (x, -4.9, z), (0, -1, 0), w, 0.7, (0.55, 0.52, 0.50, 1)) for z in (67.4, 75.2)]
    for q in (-1, 1): tube(B, [(q * 82.5, 0, 46), (q * 80, 0, 56), (q * 64, 0, 65.6)], 2.5, w, WD_DK, seg=4, ulen=20, caps=False)
    # the board on four links of chain, framed, painted on both sides
    q = [(-38.5, -8.05, 48.2), (38.5, -8.05, 48.2), (38.5, -8.05, 60.2), (-38.5, -8.05, 60.2)]; back(B, q, g, (1.25, 1.25, 1.25, 1)); back(B, [(38.5, -4.6, 48.2), (-38.5, -4.6, 48.2), (-38.5, -4.6, 60.2), (38.5, -4.6, 60.2)], g, (1.1, 1.1, 1.1, 1))
    for z in (47.2, 61.2): slab(B, (0, -6.3, z), (84, 4.6, 2.4), w, WD_DK, bev=0.4, segs=1)
    for x in (-40.2, 40.2): slab(B, (x, -6.3, 54.2), (3.6, 4.6, 14.0), w, WD_DK, bev=0.4, segs=1)
    for x in (-30, 30): tube(B, [(x, -6.3, 62.0), (x, -6.0, 65.4)], 0.55, w, (0.26, 0.25, 0.26, 1), seg=5, caps=False)
    fit(B, (-119.85, 0, -20), (118.13, 106, 25.91)); B.finish("t", ao=0.30, reach=12.0, rays=0.5)

@model
def lib_or1_ruin_arch():
    rnd = random.Random(SEED6 + 22); B = Builder(); s = B.mat(mk6("arch")); far = FAR[0]; C1, C2 = (1.0, 0.94, 0.86, 1), (0.88, 0.76, 0.62, 1); ts = []
    def pier(x, top, broken):
        slab(B, (x, 0, 1.6), (20, 19, 4.2), s, C2, bev=0.8, segs=1); slab(B, (x, 0, 4.7), (17, 16.4, 2.6), s, C1, bev=0.7, segs=1); z, i = 6.0, 0
        while z < top - 1:
            h = rnd.uniform(5.6, 8.0); h = min(h, top - z); d = 13.4 - 0.02 * z; last = broken and z + h > top - 7
            if i % 2: ts.append(stone6(B, (x - 3.4 + rnd.uniform(-0.2, 0.2), 0, z + h / 2), (6.6, d, h - 0.15), s, C1, rnd)); None if last else ts.append(stone6(B, (x + 3.4 + rnd.uniform(-0.2, 0.2), 0, z + h / 2), (6.5, d, h - 0.15), s, C1, rnd))
            else: ts.append(stone6(B, (x + rnd.uniform(-0.25, 0.25), 0, z + h / 2), (13.4, d + 0.3, h - 0.15), s, C1, rnd, rot=rnd.uniform(-0.02, 0.02)))
            z += h; i += 1
        return z
    z = pier(-28, 43, False); slab(B, (-28, 0, z + 1.3), (16.6, 16, 2.8), s, C2, bev=0.7, segs=1); pier(28, 33, True); stone6(B, (31.0, 1.0, 34.0), (6.4, 10, 3.4), s, C2, rnd, rot=0.15, M=None)
    # the arch: wedge stones cut to the curve, broken off past the crown, the outer row stepping where stones have gone
    R0, R1, cz, n = 21.6, 30.8, 45.6, 13; a = [math.pi - k * math.pi / n for k in range(n + 1)]; N = 9
    for k in range(N):
        a0, a1 = a[k] - 0.008, a[k + 1] + 0.008; r1 = R1 + (0.9 if k % 2 == 0 else 0.0) + (2.0 if k == 6 else 0); r0 = R0; d = 6.3 + rnd.uniform(-0.25, 0.25); sk = rnd.uniform(-0.3, 0.3); q = 0.62
        P = [(math.cos(t) * r, cz + math.sin(t) * r * q) for t, r in ((a0, r0), (a0, r1), (a1, r1), (a1, r0))]; b = [B.bm.verts.new((x, y * d + sk, zz)) for y in (-1, 1) for x, zz in P]
        if k == N - 1: b[2].co.x -= 1.8; b[6].co.x -= 0.6; b[3].co.z += 1.2; b[7].co.x -= 2.0
        fs = [B.bm.faces.new(f) for f in ((b[0], b[1], b[2], b[3]), (b[7], b[6], b[5], b[4]), (b[1], b[5], b[6], b[2]), (b[3], b[7], b[4], b[0]), (b[2], b[6], b[7], b[3]), (b[0], b[4], b[5], b[1]))]; B.bm.normal_update()
        cc = sum((v.co for v in b), Vector()) / 8
        for f in fs:
            if (f.calc_center_median() - cc).dot(f.normal) < 0: f.normal_flip()
        if not far: before = set(B.bm.faces) - set(fs); bmesh.ops.bevel(B.bm, geom=b + list({e for v in b for e in v.link_edges}), offset=0.45, segments=1, affect="EDGES", profile=0.5); fs = [f for f in B.bm.faces if f not in before]
        B.tag(fs, mul(C1, (1.02, 0.90, 1.08, 0.95)[k % 4]), s, "side"); ts.append(fs)
    # the wall stub, blocks that came down, rubble, sand blown against it
    for k, (x, zz, wd, h) in enumerate(((46, 3.4, 12, 7), (58, 3.4, 11.6, 7), (43.6, 10.4, 7.4, 6.6), (52, 10.4, 9, 6.6), (60.6, 10.4, 8, 6.6), (49, 16.4, 10, 5.2), (59.4, 16.4, 9.6, 5.2), (60.4, 21.2, 7.6, 4.4))): ts.append(stone6(B, (x, 4, zz), (wd, 9 + 0.4 * (k % 2), h - 0.1), s, C1 if k % 3 else C2, rnd))
    for x, y, q in ((-9, -13, 7.4), (6, -19, 6.0), (17, -10, 8.2), (12, -17.4, 5.0), (33, -14, 6.6), (40, -20, 4.6), (-2, 12, 6.0)):
        stone6(B, (0, 0, 0), (q * 1.25, q, q * 0.8), s, C1, rnd, jit=0.5, M=T(x, y, q * 0.26) @ Matrix.Rotation(rnd.uniform(-0.8, 0.8), 4, "Z") @ Matrix.Rotation(rnd.uniform(-0.35, 0.35), 4, "X") @ Matrix.Rotation(rnd.uniform(-0.3, 0.3), 4, "Y"))
    if not far:
        for k in range(6): t = rnd.uniform(0, TAU); r = rnd.uniform(9, 40); pebble(B, (math.cos(t) * r, math.sin(t) * r * 0.6 - 6, -0.2), (rnd.uniform(1.2, 2.6), rnd.uniform(1.1, 2.2)), rnd.uniform(0.8, 1.7), s, C2, rnd, sub=1, amp=0.3)
    for x, y, wd, d, h in ((-28, -9, 24, -8, 3.4), (28, -9, 26, -9, 3.0), (53, -0.6, 26, -7, 3.6), (-28, 9, 22, 7, 2.6)): drift(B, ((x - wd / 2, y, -0.2), (x + wd / 2, y, -0.2)), (0, d, 0), h, s, (1.10, 0.98, 0.78, 1), x * 0.1, n=7)
    vs = B.bm.verts;                                                       # (only the height is held: stretched to the old box the piers would leave their collision)
    top = max(v.co.z for v in vs); k = 64.02 / top
    for v in vs: v.co.z = max(-0.3, v.co.z) * (k if v.co.z > 0 else 1)
    B.finish("t", ao=0.36, reach=8.0, rays=0.6)

@model
def lib_sighting_stone():
    rnd = random.Random(SEED6 + 23); B = Builder(); s = B.mat(mk6("menhir")); m = B.mat(mk6("steel")); far = FAR[0]; N = 14 if not far else 8; H = 24.0; ST = (0.80, 0.76, 0.70, 1); G = []
    for k in range(9 if not far else 5):
        n = 8 if not far else 4; t = k / n; z = H * t; row = []
        for j in range(N): a = j / N * TAU; r = (6.7 - 2.3 * t ** 0.8) * (1 + 0.13 * noise.noise(Vector((math.cos(a) * 1.7, math.sin(a) * 1.7, z * 0.11 + 4))) + 0.05 * noise.noise(Vector((a * 3, z * 0.4, 9)))) * (1.12 if k == 0 else 1); c, q = math.cos(a), math.sin(a); u = (abs(c) ** 3.2 + abs(q) ** 3.2) ** (-1 / 3.2); row.append(Vector((c * u * r * 1.14, q * u * r * 0.82, z)))
        G.append(row)
    vs, fs = sheet(B, G, s, ST, lambda i, j, p: (j / N * 2, p.z / 20), smooth=True, closed=True); moss(B, fs, 0.35, 3.0); f = tri_fan(B, G[-1], s, mul(ST, 1.1))
    if not far:                                                           # the star map cut into its face: five stars joined by a line, a ring of marks, an arrow to the pole
        at = lambda x, z: Vector((x, -(6.7 - 2.3 * (z / H) ** 0.8) * 0.82 * 1.06 - 0.12, z)); S5 = [(-3.0, 5.4), (-0.8, 8.4), (2.0, 7.6), (2.6, 12.0), (-0.6, 15.2), (0.6, 19.4)]; LT = (1.6, 1.45, 1.10, 1)
        for (x, z), (x2, z2) in zip(S5, S5[1:]): tube(B, [at(x, z), at((x + x2) / 2, (z + z2) / 2), at(x2, z2)], 0.16, s, LT, seg=3, caps=False)
        for i, (x, z) in enumerate(S5): p = at(x, z); r = 0.95 if i == 5 else 0.7; tri_fan(B, [p + Vector((math.cos(k * TAU / 8 + TAU / 4) * r * (1 if k % 2 == 0 else 0.42), -0.22, math.sin(k * TAU / 8 + TAU / 4) * r * (1 if k % 2 == 0 else 0.42))) for k in range(8)], s, LT)
    # the bronze: a collar bolted to the stone, a graduated circle, the fork, the ring sight with its wires
    lathe(B, [(4.4, H - 1.4), (4.6, H - 0.2), (4.0, H + 0.5), (2.2, H + 0.8), (2.0, H + 2.4), (1.2, H + 2.9), (1.0, H + 4.6)], 14, m, BRZ, caps=(False, True)); lathe(B, [(3.4, H + 1.5), (3.6, H + 1.9), (2.0, H + 2.0)], 16, m, BRZ_LT, caps=(False, False))
    if not far: [B.box((math.cos(k * TAU / 12) * 3.1, math.sin(k * TAU / 12) * 3.1, H + 1.98), (0.22, 0.7, 0.16), BRZ_DK, m, rot=k * TAU / 12 + TAU / 4) for k in range(12)]; [nut(B, p, d, m, 0.4, BRZ_LT) for p, d in around(6, 4.5, H - 0.8, 0.3)]
    c = (0, 0, H + 9.8); R = frame(c, (0, -1, 0)); q = 18 if not far else 10; lathe(B, [(4.5, -0.7), (4.7, 0), (4.5, 0.7), (3.8, 0.75), (3.5, 0), (3.8, -0.75), (4.5, -0.7)], q, m, BRZ, R, caps=(False, False)); lathe(B, [(2.0, -0.25), (2.2, 0), (2.0, 0.25), (1.8, 0), (2.0, -0.25)], q - 6, m, BRZ_LT, R, caps=(False, False))
    for d in ((1, 0, 0), (0, 0, 1)): e = V3(d); tube(B, [V3(c) - e * 3.7, V3(c) + e * 3.7], 0.13, m, BRZ_LT, seg=4, caps=False)
    tube(B, [(0, 0, H + 4.4), (0, 0, H + 5.4)], 0.9, m, BRZ_DK, seg=8); lathe(B, [(0.7, H + 14.2), (0.9, H + 14.6), (0.02, H + 16.2)], 6, m, BRZ_LT, caps=(False, False)); tube(B, [(0, 0.6, H + 5.2), (0, 3.2, H + 6.6), (0, 3.4, H + 12.0)], [0.4, 0.34, 0.2], m, BRZ_DK, seg=5)
    for k in range(6 if not far else 3): a = k * 1.13 + 0.5; pebble(B, (math.cos(a) * 7.2, math.sin(a) * 5.6, -0.1), (rnd.uniform(1.3, 2.4), rnd.uniform(1.1, 1.9)), rnd.uniform(0.9, 1.9), s, mul(ST, 0.9), rnd, sub=1, amp=0.3)
    fit(B, (-8.02, 0, -7.53), (8.96, 38.29, 7.36)); B.finish("t", ao=0.34, reach=4.0, rays=0.55)

@model
def lib_scaffold():
    rnd = random.Random(SEED6 + 24); B = Builder(); w = B.mat(mk6("wood")); r = B.mat(mk6("rope")); far = FAR[0]; W, D, X = 36.0, 10.0, (-17.6, -6, 6, 17.6)
    for x in X:
        for y in (-5, 5): pole(B, (x + rnd.uniform(-0.3, 0.3), y, 0), (x, y, 36.0 + rnd.uniform(-0.8, 1.9)), 0.82, w, WD_LT, rnd=rnd, seg=7)
    for z in (11.6, 23.6, 34.6):
        for y in (-5, 5):
            pole(B, (-W / 2 - 1, y * 1.17, z - 0.7), (W / 2 + 1, y * 1.17, z - 0.7 + rnd.uniform(-0.2, 0.2)), 0.62, w, WD, rnd=rnd, seg=6)
            for x in X[:4 if y < 0 else 0]: lash(B, (x, y * 1.07, z - 0.7), (0.5, 0.0, 1), 1.18, r)
        for x in X[1:3]: pole(B, (x, -6.4, z + 0.25), (x, 6.4, z + 0.25), 0.5, w, WD_DK, rnd=rnd, seg=5)
        x = -W / 2; n = 0
        while x < W / 2 - 1.2:                                             # loose boards, no two laid alike, one gone from the middle deck
            d = rnd.uniform(3.4, 5.4); d = min(d, W / 2 - x); c = mul((WD, WD_LT, WD_DK)[(n * 2 + int(z)) % 3], rnd.uniform(0.9, 1.08))
            if not (z == 23.6 and n == 3): slab(B, (x + d / 2, rnd.uniform(-0.5, 0.5), z + 1.05 + rnd.uniform(0, 0.12)), (d - 0.22, D + rnd.uniform(0.6, 2.2), 0.55), w, c, bev=0 if far else 0.1, segs=1, rot=rnd.uniform(-0.03, 0.03))
            x += d; n += 1
    for i in range(3): a, b = (X[i], -5.9, 1.0), (X[i + 1], -5.9, 11.0); a, b = (a, b) if i % 2 == 0 else ((a[0], a[1], b[2]), (b[0], b[1], a[2])); pole(B, a, b, 0.48, w, WD_DK, rnd=rnd, seg=5); lash(B, a, (1, 0, 1), 0.9, r, w=1.0); lash(B, b, (1, 0, 1), 0.9, r, w=1.0)
    for s in (-1, 1): pole(B, (s * 17.8, -4.6, 12.4), (s * 17.8, 4.6, 22.6), 0.45, w, WD_DK, rnd=rnd, seg=5)
    for y in (6.6,): pole(B, (-18.6, y, 28.6), (18.6, y, 28.4), 0.42, w, WD, rnd=rnd, seg=5)
    # the ladder, a bucket on a rope over a pulley, a sheet hung out against the dust, tools left on the deck
    for s in (-1.9, 1.9): pole(B, (12 + s, -14.0, 0), (12 + s * 0.86, -6.0, 26.5), 0.45, w, WD, seg=5)
    for k in range(1, 10): t = k / 10; tube(B, [(10.0 + 0.2 * t, -14 + 8 * t, 26.5 * t), (14.0 - 0.2 * t, -14 + 8 * t, 26.5 * t)], 0.28, w, WD_LT, seg=4, caps=False)
    pole(B, (-10, 2, 34.0), (-10, -9.4, 35.2), 0.5, w, WD_DK, seg=5); lathe(B, [(0.5, -0.45), (1.3, -0.4), (0.95, 0), (1.3, 0.4), (0.5, 0.45)], 9, w, (0.36, 0.33, 0.32, 1), frame((-10, -8.8, 33.4), (1, 0, 0))); tube(B, [(-10, -9.9, 33.6), (-10, -10.0, 21.0)], 0.17, r, (1.3, 1.15, 0.9, 1), seg=4, caps=False); tube(B, [(-10, -7.7, 33.4), (-10, -6.8, 24.8)], 0.17, r, (1.3, 1.15, 0.9, 1), seg=4, caps=False)
    lathe(B, [(1.1, 16.6), (1.6, 19.4), (1.72, 19.5), (1.4, 19.3), (1.0, 17.4), (0, 17.3)], 10, w, WD_DK, T(-10, -10.0), caps=(True, False)); lathe(B, [(1.36, 17.6), (1.46, 18.2)], 10, w, (0.34, 0.33, 0.34, 1), T(-10, -10.0), caps=(False, False)); tube(B, [(-11.6, -10, 19.3), (-11, -10, 20.8), (-10, -10, 21.2), (-9, -10, 20.8), (-8.4, -10, 19.3)], 0.12, w, (0.34, 0.33, 0.34, 1), seg=4, caps=False)
    c = B.mat(mk6("canvas")); G = [[Vector((-5.6 + 11.2 * i / 6, 6.9 + 0.5 * math.sin(i * 1.7) * (j / 3), 34.0 - 9.4 * j / 3 - (0.5 * (i % 2)) * (j == 3))) for i in range(7)] for j in range(4)]; sheet(B, G, c, (0.92, 0.84, 0.68, 1), lambda i, j, p: (p.x / 16, p.z / 16), flip=True); sheet(B, [[p + Vector((0, 0.1, 0)) for p in q] for q in G], c, (0.80, 0.73, 0.59, 1), lambda i, j, p: (p.x / 16, p.z / 16))
    slab(B, (3.4, -2.4, 13.4), (3.4, 2.0, 1.6), w, (0.66, 0.34, 0.24, 1), bev=0.2, segs=1); tube(B, [(2.0, -2.4, 14.1), (2.4, -2.4, 15.0), (4.4, -2.4, 15.0), (4.8, -2.4, 14.1)], 0.16, w, (0.34, 0.33, 0.34, 1), seg=4, caps=False)
    fit(B, (-19, -0.11, -5.55), (19, 37.93, 14.33)); B.finish("t", ao=0.30, reach=5.0, rays=0.5)

@model
def lib_market_stall():
    rnd = random.Random(SEED6 + 25); B = Builder(); w = B.mat(mk6("wood")); c = B.mat(mk6("awning")); far = FAR[0]; OR, AP, GR, LE, PL = (1.5, 0.78, 0.24, 1), (1.3, 0.30, 0.24, 1), (0.66, 1.15, 0.36, 1), (0.42, 0.80, 0.30, 1), (0.72, 0.34, 0.86, 1)
    for x in (-12, 12): pole(B, (x, 6.2, 0), (x, 6.2, 18.9), 0.62, w, WD_DK, rnd=rnd, lean=0.1, seg=7); pole(B, (x, -5.8, 0), (x, -5.8, 16.2), 0.62, w, WD_DK, rnd=rnd, lean=0.1, seg=7); pole(B, (x, -7.8, 16.1), (x, 7.0, 18.9), 0.42, w, WD, seg=5); pole(B, (x, -5.8, 12.4), (x, -2.4, 16.8), 0.3, w, WD, seg=4)
    pole(B, (-13.6, 6.2, 18.7), (13.6, 6.2, 18.7), 0.42, w, WD, seg=5); pole(B, (-13.6, -7.6, 15.9), (13.6, -7.6, 15.9), 0.38, w, WD, seg=5)
    # the cloth: sagging between its poles, a scalloped front fall and side falls
    n, k = (12, 5) if not far else (6, 2); Z = lambda u, v: 16.35 + 2.85 * v - 0.75 * math.sin(v * math.pi) * (0.5 + 0.5 * abs(math.sin(u * math.pi * 2))) ; G = [[Vector((-14.5 + 29 * i / n, -8.6 + 16.0 * j / k, Z(i / n, j / k))) for i in range(n + 1)] for j in range(k + 1)]
    sheet(B, G, c, WHITE, lambda i, j, p: (j / n * 5, i / k)); sheet(B, [[p + Vector((0, 0, -0.12)) for p in q] for q in G], c, (0.62, 0.56, 0.52, 1), lambda i, j, p: (j / n * 5, i / k), flip=True); q = 20 if not far else 10
    F = [[Vector((-14.5 + 29 * i / q, -8.6 - 0.25 * (r > 0) + 0.12 * math.sin(i * 1.3), 16.35 - (0, 1.3, 2.3 if i % 2 else 1.5)[r])) for i in range(q + 1)] for r in range(3)]; sheet(B, F, c, (1.06, 1.02, 0.98, 1), lambda i, j, p: (j / q * 5, 0.30 - 0.14 * i), flip=True); sheet(B, [[p + Vector((0, 0.1, 0)) for p in r] for r in F], c, (0.7, 0.64, 0.6, 1), lambda i, j, p: (j / q * 5, 0.30 - 0.14 * i))
    # the counter: upright boards, a thick top, a shelf behind; trays tilted to the front, heaped
    for i in range(9): x = -11.4 + i * 2.85; slab(B, (x, -6.0, 2.6), (2.7, 0.5, 5.2 + rnd.uniform(-0.1, 0.1)), w, mul((WD, WD_LT, WD_DK)[(i * 2) % 3], rnd.uniform(0.92, 1.06)), bev=0 if far else 0.1, segs=1)
    for s in (-1, 1): B.box((s * 12.4, -3.8, 2.6), (0.5, 4.2, 5.2), WD_DK, w)
    slab(B, (0, -4.0, 5.5), (26.4, 6.0, 0.8), w, WD_LT, bev=0.18, segs=1); slab(B, (0, 4.8, 7.0), (24, 3.4, 0.6), w, WD, bev=0.12, segs=1)
    for i, col in enumerate((OR, GR, AP, PL, LE, OR)):
        x = -10.4 + i * 4.16; M = T(x, -4.3, 6.6) @ Matrix.Rotation(0.30, 4, "X")
        slab(B, (0, -1.8, 0.25), (3.9, 0.25, 1.2), w, WD, bev=0, M=M); slab(B, (1.85, 0, 0.25), (0.25, 3.5, 1.2), w, WD_DK, bev=0, M=M)
        slab(B, (0, 0, 0.0), (3.6, 3.4, 0.5), w, WD_DK, bev=0, M=M)
        if i == 4:
            for a in range(4 if not far else 2): p = M @ Vector((-1.0 + 2.0 * (a % 2), -0.8 + 1.6 * (a // 2), 0.95)); lathe(B, [(0.5, -0.5), (1.0, 0.1), (0.7, 0.7), (0.1, 0.8)], 7, w, mul(LE, rnd.uniform(1.0, 1.4)), T(*p), rf=lambda k, i: 1 + 0.16 * (k % 2), caps=(False, False))
        else:
            for a, b, c2 in ((-1.1, -0.85, 0), (0.05, -0.95, 0), (1.15, -0.8, 0), (-0.6, 0.35, 0.35), (0.65, 0.4, 0.35)) if not far else ((-0.85, -0.5, 0), (0.85, -0.5, 0)): ball(B, M @ Vector((a, b, 0.75 + c2 + 0.1 * rnd.random())), 0.74 if not far else 1.0, w, mul(col, rnd.uniform(0.82, 1.15)))
    # behind: jars and a basket on the shelf; a scale and a lantern hanging from the front pole; sacks at the side
    for x, h, r, col in ((-9, 2.6, 1.0, (0.62, 0.34, 0.24, 1)), (-6.2, 2.0, 0.9, (0.36, 0.56, 0.60, 1)), (-3.4, 3.0, 0.9, (0.80, 0.62, 0.36, 1)), (4.6, 2.2, 1.1, (0.62, 0.34, 0.24, 1))): lathe(B, [(r * 0.7, 7.3), (r, 7.3 + h * 0.4), (r * 0.62, 7.3 + h * 0.8), (r * 0.8, 7.3 + h), (0, 7.3 + h * 0.96)], 8, w, col, T(x, 4.8), caps=(False, False))
    lathe(B, [(1.4, 7.3), (2.0, 8.9), (1.8, 9.0), (0, 8.7)], 10, w, (1.0, 0.76, 0.46, 1), T(9, 4.8), caps=(False, False), tile=6.0)
    tube(B, [(5, -7.0, 15.8), (5, -7.0, 13.2)], 0.1, w, (0.3, 0.29, 0.3, 1), seg=4, caps=False); lathe(B, [(0.2, 13.4), (0.9, 12.7), (0.8, 12.5), (0.75, 11.2), (0.95, 11.0), (0.2, 10.7)], 8, w, (0.34, 0.30, 0.28, 1), T(5, -7.0), smooth=False, caps=(False, False)); lathe(B, [(0.80, 11.3), (0.86, 12.4)], 8, w, (2.0, 1.55, 0.80, 1), T(5, -7.0), a0=0.4, caps=(False, False))
    if not far: tube(B, [(-6, -7.0, 15.8), (-6, -7.0, 12.8)], 0.1, w, BRZ_DK, seg=4, caps=False); lathe(B, [(0.7, -0.3), (0.7, 0.3)], 10, w, BRZ_LT, frame((-6, -7.0, 12.4), (0, -1, 0))); [tube(B, [(-6, -7, 11.8), (-6 + s * 1.2, -7.0, 10.0)], 0.06, w, BRZ_DK, seg=3, caps=False) for s in (-1, 1)]; lathe(B, [(0.2, 9.6), (1.3, 10.0), (1.4, 10.2), (0, 9.8)], 10, w, BRZ, T(-6, -7.0), caps=(False, False))
    fit(B, (-14.5, 0, -8), (14.5, 19.5, 9.6)); B.finish("t", ao=0.32, reach=4.0, rays=0.55)

# ---- the observatory -----------------------------------------------------------------------------------------------------------------------
@model
def lib_obs_dome():
    rnd = random.Random(SEED6 + 26); B = Builder(); s = B.mat(mk6("ashlar")); d = B.mat(mk6("shell")); m = B.mat(mk6("steel")); far = FAR[0]; R, H, S = 34.0, 30.0, 24 if not far else 14; SA, SD = (1.10, 1.02, 0.92, 1), (0.82, 0.74, 0.64, 1)
    lathe(B, [(38, 0), (38, 2.0), (36.6, 3.0), (R + 0.4, 3.4)], S, s, SD, caps=(False, False), smooth=False); lathe(B, [(R + 0.4, 3.2), (R, 6.0), (R, H - 4)], S, s, SA, caps=(False, False), tile=26); lathe(B, [(R, H - 4), (R + 1.4, H - 3.4), (R + 1.4, H - 1.6), (R + 2.6, H - 0.6), (R + 2.6, H + 0.9), (R + 0.4, H + 1.3)], S, s, SD, caps=(False, False), smooth=False)
    lathe(B, [(R + 0.7, H + 0.6), (R + 0.7, H + 2.6)], S, m, (0.36, 0.38, 0.43, 1), caps=(False, False), smooth=False)                     # the ring the dome turns on
    for k in range(8):                                                     # buttresses, and a deep window between them
        a = -TAU / 4 + (k + 0.5) * TAU / 8; M = RZ(a + TAU / 4)
        if k not in (0, 7): slab(B, (0, -R - 0.3, 13.0), (4.4, 3.4, 20.0), s, SD, bev=0.5, segs=1, M=M)
        b = -TAU / 4 + k * TAU / 8; M = RZ(b + TAU / 4)
        if k == 0: continue
        q = [M @ Vector(p) for p in ((-3.0, -R - 0.12, 11), (3.0, -R - 0.12, 11), (3.0, -R - 0.12, 21), (-3.0, -R - 0.12, 21))]; back(B, q, m, (0.10, 0.14, 0.22, 1)); slab(B, (0, -R - 0.5, 10.2), (8.4, 2.2, 1.6), s, SA, bev=0.25, segs=1, M=M); slab(B, (0, -R - 0.5, 22.0), (8.8, 2.0, 2.0), s, SA, bev=0.25, segs=1, M=M)
        for x in (-3.5, 3.5): slab(B, (x, -R - 0.4, 16.0), (1.2, 1.6, 10.2), s, SA, bev=0.2, segs=1, M=M)
        if not far:                                                        # glazing bars, flat
            for x0, x1, z0, z1 in ((-0.2, 0.2, 11, 21), (-3, 3, 16.6, 17.0)): back(B, [M @ Vector(p) for p in ((x0, -R - 0.2, z0), (x1, -R - 0.2, z0), (x1, -R - 0.2, z1), (x0, -R - 0.2, z1))], m, (0.62, 0.60, 0.56, 1))
    # the dome: riveted plates in courses, the open slit from the brim to past the crown, its two curbs, the shutter run back on rails
    N = 16 if not far else 10; K = 6 if not far else 4; RD = R + 0.3; hw = 5.6
    def P(k, j):
        e = TAU / 4 * k / K; r = math.cos(e) * RD; z = H + 2.4 + math.sin(e) * (RD - 0.6); az0 = math.asin(min(1, hw / max(r, hw))) ; a = -TAU / 4 + az0 + (TAU - 2 * az0) * j / N; return Vector((math.cos(a) * r, math.sin(a) * r, z))
    G = [[P(k, j) for j in range(N + 1)] for k in range(K)]; G.append([Vector((hw * (1 - 2 * min(1, max(0, (j - N * 0.25) / (N * 0.5)))) if N * 0.25 <= j <= N * 0.75 else (hw if j < N / 2 else -hw), 2.0 if N * 0.25 <= j <= N * 0.75 else 0.0, H + 2.4 + RD - 1.0)) for j in range(N + 1)])
    sheet(B, G, d, WHITE, lambda i, j, p: (j * 12 / N, i / K * 3.5), smooth=True)
    for q in (-1, 1):
        A = [Vector((q * hw, -math.cos(t) * RD, H + 2.4 + math.sin(t) * (RD - 0.6))) for t in [k * (TAU / 4 + 0.28) / 9 for k in range(10 if not far else 0)] or [k * (TAU / 4 + 0.28) / 4 for k in range(5)]]; c = Vector((0, 0, H + 2)); U = [(p - Vector((p.x, 0, c.z))).normalized() for p in A]
        for o0, o1, x0, x1, col in ((-3.4, 1.7, 0, 0, (0.20, 0.22, 0.27, 1)), (1.7, 1.7, 0, 1.5, (0.72, 0.74, 0.78, 1)), (1.7, -0.4, 1.5, 1.5, (0.56, 0.58, 0.63, 1))): sheet(B, [[p + u * o0 + Vector((q * x0, 0, 0)) for p, u in zip(A, U)], [p + u * o1 + Vector((q * x1, 0, 0)) for p, u in zip(A, U)]], m, col, lambda i, j, p: (j * 0.2, i * 0.1), smooth=False, flip=q < 0)
    if not far:
        for t in (0.42, 0.72, 1.02): y, z = -math.cos(t) * RD, H + 2.4 + math.sin(t) * (RD - 0.6); tube(B, [(-hw, y, z), (hw, y, z)], 0.35, m, (0.50, 0.52, 0.57, 1), seg=4, caps=False)
    e = [Vector((x * (hw + 2.2), math.cos(t) * (RD + 1.5), H + 2.4 + math.sin(t) * (RD + 0.9))) for t in (1.42, 1.15, 0.88, 0.6) for x in (-1, 1)]; sheet(B, [[e[2 * i + 1], e[2 * i]] for i in range(4)], d, (0.92, 0.92, 0.94, 1), lambda i, j, p: (j * 0.5, i * 0.3), smooth=True); [sheet(B, [[e[2 * i + (x > 0)] for i in range(4)], [e[2 * i + (x > 0)] * 0.965 + Vector((0, 0, 1.0)) for i in range(4)]], m, (0.45, 0.47, 0.52, 1), lambda i, j, p: (j * 0.2, i * 0.1), flip=x < 0, smooth=False) for x in (-1, 1)]
    back(B, [(-hw * 1.02, -4, H + 1.6), (hw * 1.02, -4, H + 1.6), (hw * 1.02, -4, H + RD - 2), (-hw * 1.02, -4, H + RD - 2)], m, (0.055, 0.065, 0.10, 1))
    # the great telescope in the slit
    M = T(0, -6, H + 6) @ Matrix.Rotation(math.radians(48), 4, "X"); lathe(B, [(4.4, 0), (4.4, 12.0), (3.9, 12.6), (3.9, 29.0), (4.7, 30.0), (4.7, 34.6), (4.1, 34.8), (4.0, 33.4), (0, 33.0)], 14 if not far else 9, d, (0.98, 0.96, 0.92, 1), M, caps=(False, False)); [lathe(B, [(r, z - 0.7), (r + 0.5, z), (r, z + 0.7)], 14 if not far else 9, m, BRZ, M, caps=(False, False)) for r, z in ((4.4, 11.6), (3.9, 20.0), (4.7, 34.0))]; lathe(B, [(3.95, 33.6), (0, 33.7)], 12, m, (0.35, 0.65, 0.85, 1), M, caps=(False, False)); tube(B, [M @ Vector((0, -5.4, 14)), M @ Vector((0, -5.4, 27))], 0.9, m, BRZ_DK, seg=6)
    # the porch: piers, a lintel with a star, steps, a panelled door standing back; vane and lamp on the crown; the ladder; the cable box
    for x in (-11, 11): slab(B, (x, -R - 2.5, 9.6), (4.2, 6.4, 19.2), s, SA, bev=0.5, segs=1); slab(B, (x, -R - 2.7, 1.8), (5.6, 7.4, 3.6), s, SD, bev=0.5, segs=1)
    slab(B, (0, -R - 2.6, 21.0), (28, 7.6, 3.6), s, SA, bev=0.5, segs=1); tri_fan(B, [(-13.4, -R - 6.0, 22.8), (13.4, -R - 6.0, 22.8), (0, -R - 6.0, 28.6)], s, SA); [B.quad(q if x < 0 else q[::-1], SD, s, uvs=[(0, 0), (0.3, 0), (0.3, 0.6), (0, 0.6)]) for x in (-1, 1) for q in [[(x * 14.4, R * 0 - R - 6.6, 22.4), (0, -R - 6.6, 29.0), (0, -R + 1.5, 29.0), (x * 14.4, -R + 1.5, 22.4)][::-1]]]
    tri_fan(B, [Vector((math.cos(k * TAU / 16 + TAU / 4) * (1.9 if k % 2 == 0 else 0.7), -R - 6.15, 24.9 + math.sin(k * TAU / 16 + TAU / 4) * (1.9 if k % 2 == 0 else 0.7))) for k in range(16)], m, BRZ_LT); B.box((0, -R - 0.2, 9.8), (18, 1.0, 19.4), (0.13, 0.11, 0.11, 1), m)
    for x in (-1, 1): [rpanel(B, [(x * 3.9 - 3.4, -R - 0.75, z0), (x * 3.9 + 3.4, -R - 0.75, z0), (x * 3.9 + 3.4, -R - 0.75, z1), (x * 3.9 - 3.4, -R - 0.75, z1)], 0.45, 0.6, m, (0.24, 0.40, 0.44, 1)) for z0, z1 in ((2.0, 9.4), (10.2, 18.6))]; ball(B, (x * 0.9, -R - 1.5, 9.8), 0.55, m, BRZ_LT)
    for k, (y, h) in enumerate(((-R - 7.4, 0.9), (-R - 6.0, 1.9))): slab(B, (0, y + 1.4, h / 2), (24 - 3 * k, 5.6, h), s, SD, bev=0.2, segs=1)
    lathe(B, [(5.4, H + RD), (4.6, H + RD + 1.9), (2.0, H + RD + 3.4), (0.5, H + RD + 4.0)], 10, m, (0.60, 0.62, 0.67, 1), T(0, 3), caps=(False, False)); tube(B, [(0, 3, H + RD + 3), (0, 3, H + RD + 13.6)], 0.32, m, IRON_DK, seg=5); tri_fan(B, [(0.4, 3, H + RD + 9.4), (6.6, 3, H + RD + 8.4), (5.0, 3, H + RD + 10.3), (6.6, 3, H + RD + 12.4), (0.4, 3, H + RD + 11.4)], m, BRZ); tri_fan(B, [(0.4, 3.1, H + RD + 9.4), (6.6, 3.1, H + RD + 8.4), (5.0, 3.1, H + RD + 10.3), (6.6, 3.1, H + RD + 12.4), (0.4, 3.1, H + RD + 11.4)][::-1], m, BRZ_DK); ball(B, (0, 3, H + RD + 13.8), 0.9, m, (1.9, 0.42, 0.28, 1))
    if not far:
        M = RZ(0.95); [tube(B, [M @ Vector((x, -R - 1.4, 0)), M @ Vector((x, -R - 1.4, H + 4))], 0.34, m, IRON, seg=4, caps=False) for x in (-1.6, 1.6)]; [tube(B, [M @ Vector((-1.6, -R - 1.4, 2.4 + 4.2 * k)), M @ Vector((1.6, -R - 1.4, 2.4 + 4.2 * k))], 0.26, m, IRON_LT, seg=3, caps=False) for k in range(8)]
    slab(B, (0, -R - 2.2, 6.0), (6, 3.6, 8), m, (0.52, 0.56, 0.60, 1), bev=0.4, segs=1, M=RZ(-0.62)); tubes(B, [RZ(-0.62) @ Vector(p) for p in ((1, -R - 2.2, 10), (1, -R - 1.4, 18), (1, -R - 1.4, H - 4.6))], 0.5, m, IRON_DK, seg=5)
    fit(B, (-38, 0, -38), (38, 78.71, 42.60)); B.finish("t", ao=0.28, reach=7.0, rays=0.5)

@model
def lib_telescope():
    B = Builder(); d = B.mat(mk6("enamel6")); m = B.mat(mk6("steel")); far = FAR[0]; S = 18 if not far else 10; WH, DK = (0.98, 0.96, 0.92, 1), (0.30, 0.32, 0.38, 1)
    # the pier: a stepped foot with anchor bolts, a fluted drum, the azimuth ring with its toothed edge
    lathe(B, [(13.6, 0), (13.6, 1.6), (12.4, 2.4), (9.4, 3.2), (8.4, 5.0), (7.4, 15.0), (8.6, 16.4), (10.4, 16.8)], S, m, (0.52, 0.55, 0.61, 1), caps=(False, False)); lathe(B, [(10.4, 16.6), (11.2, 17.0), (11.2, 19.0), (10.2, 19.6), (0, 19.8)], 36 if not far else 12, m, BRZ, caps=(False, False), rf=lambda k, i: 1.045 if (i in (1, 2) and k % 2 and not far) else 1.0, smooth=False)
    if not far: [bolt(B, p, (0, 0, 1), m, 0.9, IRON_LT) for p, _ in around(8, 11.4, 2.4, 0.2)]; [slab(B, (0, -8.9 + 0.55, 9.6), (1.2, 1.6, 9.6), m, (0.42, 0.45, 0.51, 1), bev=0.2, segs=1, M=RZ(k * TAU / 8 + 0.39)) for k in range(8)]
    # the fork: two arms with sunk faces, trunnions with brass caps, a graduated circle on one side, the hand wheel and its worm
    for x in (-1, 1):
        P = [(-5.0, 19.4), (5.6, 19.4), (3.8, 28), (3.4, 38), (-2.8, 38), (-3.6, 28)]
        for o in (7.3, 10.3): p = [(x * o, y, z) for y, z in P]; tri_fan(B, p if (x > 0) == (o > 9) else p[::-1], m, (0.66, 0.70, 0.76, 1))
        for i in range(6): a, b = P[i], P[(i + 1) % 6]; q = [(x * 7.3, a[0], a[1]), (x * 10.3, a[0], a[1]), (x * 10.3, b[0], b[1]), (x * 7.3, b[0], b[1])]; B.quad(q if x < 0 else q[::-1], (0.56, 0.60, 0.66, 1), m, uvs=[(0, 0), (0.1, 0), (0.1, 0.4), (0, 0.4)])
        q = [(x * 10.32, -2.6, 22), (x * 10.32, 3.0, 22), (x * 10.32, 2.2, 32), (x * 10.32, -2.2, 32)]; rpanel(B, q if x > 0 else [q[1], q[0], q[3], q[2]], 0.4, 0.6, m, DK); lathe(B, [(4.4, 7.0), (4.6, 7.6), (4.6, 10.2), (3.6, 10.9), (0, 11.6)], 14 if not far else 8, m, BRZ, frame((0, 0.3, 38), (x, 0, 0)), caps=(False, False))
    lathe(B, [(7.6, 10.9), (7.8, 11.4), (6.6, 11.5), (4.8, 11.2)], 24 if not far else 10, m, BRZ_LT, frame((0, 0.3, 38), (1, 0, 0)), caps=(False, False))
    if not far:
        for k in range(12): a = k * TAU / 12; o = Vector((0, math.cos(a), math.sin(a))); slab(B, (0, 0, 0), (0.25, 0.3, 1.0), m, DK, bev=0, M=T(11.55, 0.3 + o.y * 7.0, 38 + o.z * 7.0) @ Matrix.Rotation(a - TAU / 4, 4, "X"))
    M = frame((-13.0, 1.0, 25), (-1, 0, 0)); lathe(B, [(2.9, -0.3), (3.2, 0), (2.9, 0.3), (2.6, 0), (2.9, -0.3)], 14, m, IRON_LT, M, caps=(False, False)); [tube(B, [M @ Vector((0, 0, 0)), M @ Vector((math.cos(k * TAU / 5) * 2.8, math.sin(k * TAU / 5) * 2.8, 0))], 0.22, m, IRON_LT, seg=4, caps=False) for k in range(5)]; tube(B, [(-10.2, 1, 25), (-13.6, 1, 25)], 0.6, m, BRZ, seg=6)
    # the barrel, 45 degrees up to the front: a stout breech, white sections, brass bands, a dew cap, blue glass; finder; eyepiece; counterweights
    A = T(0, 0.3, 38) @ Matrix.Rotation(math.radians(-45), 4, "X") @ RZ(math.pi); PR = [(4.2, -31), (5.8, -30), (5.8, -21), (6.4, -20), (6.4, 12), (5.7, 13), (5.7, 34), (7.0, 36), (7.0, 48), (6.3, 48.4), (6.0, 46.8), (0, 45.6)]
    fs, rg = lathe(B, PR, S, d, WH, A, caps=(True, False)); n = len(rg[0]); [B.facecol.__setitem__(f, DK) for f in fs[:n * 2]]; [B.facecol.__setitem__(f, (0.20, 0.22, 0.28, 1)) for f in fs[n * 9:n * 11]]
    for r, z, h in ((5.8, -25, 1.6), (6.4, -17, 2.2), (6.4, 9, 2.2), (5.7, 24, 1.8), (7.0, 37, 2.0), (7.0, 47, 1.8)): lathe(B, [(r, z - h / 2), (r + 0.5, z), (r, z + h / 2)], S, m, BRZ, A, caps=(False, False))
    fs, _ = lathe(B, [(6.1, 46.6), (3.6, 47.3), (0, 47.6)], S, m, (0.30, 0.62, 0.86, 1), A, caps=(False, False)); [B.facecol.__setitem__(fs[k], (0.75, 1.25, 1.5, 1)) for k in (2, 3)]
    lathe(B, [(1.7, 6), (1.7, 27), (2.1, 28), (2.1, 31), (1.8, 31.2), (0, 30.6)], 10, m, BRZ, A @ T(0, 9.2), caps=(True, False)); [slab(B, (0, 7.4, z), (1.6, 3.4, 1.4), m, DK, bev=0.2, segs=1, M=A) for z in (10, 23)]
    lathe(B, [(2.2, -31), (2.2, -34), (1.6, -34.6), (1.6, -37), (2.3, -37.6), (2.3, -39), (0, -39)], 10, m, BRZ_LT, A, caps=(False, False)); [lathe(B, [(1.3, -29 + k * 2.4), (1.3, -27.2 + k * 2.4)], 8, m, IRON_LT, A @ T(0, 7.4)) for k in range(2)]; tube(B, [A @ Vector((0, 7.4, -30)), A @ Vector((0, 7.4, -22))], 0.4, m, IRON, seg=5)
    fit(B, (-14, 0, -40.21), (14, 75.62, 26.82)); B.finish("t", ao=0.24, reach=6.0, rays=0.5)

# ---- the League ------------------------------------------------------------------------------------------------------------------------------
@model
def lib_league_pylon_lg4():
    B = Builder(); s = B.mat(mk6("marble")); b = B.mat(mk6("banner6")); m = B.mat(mk6("steel")); far = FAR[0]; MA, SA = (0.98, 0.94, 0.88, 1), (0.90, 0.70, 0.48, 1); bv = 0 if far else 0.35
    for z, a, h, c in ((1.1, 14, 2.2, SA), (3.0, 12.2, 1.6, MA), (4.4, 10.6, 1.4, SA)): slab(B, (0, 0, z), (a, a, h), s, c, bev=bv, segs=1)
    # the shaft: battered, its four faces sunk between corner fillets, carved with dune lines
    lathe(B, [(5.4, 5.0), (5.3, 7.0)], 4, s, SA, a0=TAU / 8, smooth=False, caps=(False, False)); lathe(B, [(4.9, 31.0), (4.9, 33.5)], 4, s, SA, a0=TAU / 8, smooth=False, caps=(False, False))
    r = lambda z: 4.25 - 0.55 * (z - 5) / 28; z0, z1 = 5.0, 33.4
    for k in range(4):
        M = RZ(k * TAU / 4); V = (7.2, 14.0, 24.0, 31.0); G = [[M @ Vector((x * (r(z) - 1.5), -r(z), z)) for x in (-1, 1)] for z in V]; sheet(B, G, s, mul(SA, 1.12), lambda i, j, p: (0.1 + j * 0.3, i * 0.4), smooth=False)       # (its corners stand clear of the fillets and bands: a corner in a crevice darkens the whole face)
        for x in (-1, 1): e = [M @ Vector((x * (r(z) - 0.75), -r(z) - 0.02, z)) for z in (7.1, 31.1)]; mould(B, [(0.0, -0.75), (0.55, -0.6), (0.55, 0.6), (0.0, 0.75)], e[0], e[1], M.to_3x3() @ Vector((0, -1, 0)), s, MA, up=M.to_3x3() @ Vector((-x, 0, 0)), T=16)
        if k and not far:
            for z in (10.0, 13.0, 26.0, 29.0): w = r(z) - 1.6; tube(B, [M @ Vector((-w, -r(z) - 0.05, z)), M @ Vector((-w * 0.4, -r(z) - 0.05, z + 0.9)), M @ Vector((w * 0.3, -r(z) - 0.05, z - 0.5)), M @ Vector((w, -r(z) - 0.05, z + 0.3))], 0.24, s, MA, seg=3, caps=False)
            lathe(B, [(1.9, 0), (1.6, 0.6), (1.0, 0.6), (0.8, 0.3), (0, 0.35)], 10, m, BRZ, M @ frame((0, -r(19), 19.5), (0, -1, 0)), caps=(False, False))
    for z, h in ((6.2, 1.5), (32.0, 1.6)): lathe(B, [(r(z) * 1.414 + 0.1, z - h / 2), (r(z) * 1.414 + 0.9, z - h / 4), (r(z) * 1.414 + 0.9, z + h / 4), (r(z) * 1.414 + 0.1, z + h / 2)], 4, m, BRZ, smooth=False, caps=(False, False), a0=TAU / 8)
    for z, a, h, c in ((34.0, 8.8, 1.2, SA), (35.2, 10.2, 1.3, MA), (36.4, 8.4, 1.2, SA)): slab(B, (0, 0, z), (a, a, h), s, c, bev=bv, segs=1)
    # the bowl on three claws: a rolled lip, a beaded belt, coals under the flame (the flame itself is the game's own, seated at 44)
    S = 16 if not far else 9; lathe(B, [(2.7, 36.9), (2.0, 37.6), (1.5, 38.4), (1.9, 39.2), (4.4, 40.6), (5.8, 42.6), (6.3, 43.6), (6.2, 44.0), (5.7, 43.9), (5.0, 42.8), (0, 42.6)], S, m, BRZ, caps=(False, False)); lathe(B, [(4.9, 40.9), (5.35, 41.2), (5.2, 41.7)], S, m, BRZ_LT, caps=(False, False))
    if not far:
        for p, d in around(3, 0, 0, 0.5): tube(B, [d * 3.4 + Vector((0, 0, 36.9)), d * 3.9 + Vector((0, 0, 38.4)), d * 3.3 + Vector((0, 0, 39.9))], [0.55, 0.42, 0.3], m, BRZ_DK, seg=5)
        rnd = random.Random(SEED6 + 28); [rock_mass(B, (p.x * rnd.uniform(0.3, 1), p.y * rnd.uniform(0.3, 1), 42.5), (rnd.uniform(0.8, 1.3), rnd.uniform(0.8, 1.2)), rnd.uniform(0.5, 0.8), m, ((1.9, 0.85, 0.28, 1), (0.30, 0.16, 0.14, 1), (1.6, 0.50, 0.18, 1))[k % 3], rnd, sub=1, amp=0.3) for k, (p, d) in enumerate(around(9, 3.6, 0))]
    else: lathe(B, [(4.4, 42.8), (0, 43.0)], 8, m, (1.7, 0.70, 0.24, 1), caps=(False, False))
    # the banner on its rod, hanging free of the stone, a soft fold down it
    n = 4 if not far else 1; G = [[Vector((-3.7 + 7.4 * i / n, -5.35 - 0.22 * math.cos(i / n * TAU * 1.0) - 0.25 * (j == 1), z)) for i in range(n + 1)] for j, z in enumerate((30.4, 22.0, 13.4))]; sheet(B, G, b, (1.15, 1.15, 1.15, 1), lambda i, j, p: (j / n, 1 - i / 2), flip=True); sheet(B, [[p + Vector((0, 0.15, 0)) for p in q] for q in G], b, (0.5, 0.45, 0.45, 1), lambda i, j, p: (j / n, 1 - i / 2))
    tube(B, [(-4.7, -5.4, 30.5), (4.7, -5.4, 30.5)], 0.36, m, BRZ_LT, seg=6); [ball(B, (x, -5.4, 30.5), 0.62, m, BRZ_LT) for x in (-4.8, 4.8)]; [tubes(B, [(x, -4.0, 31.4), (x, -5.4, 30.9)], 0.3, m, BRZ_DK, seg=4) for x in (-2.6, 2.6)]
    fit(B, (-7, 0, -7), (7, 44, 7)); B.finish("t", ao=0.30, reach=4.0, rays=0.55)

# ---- the lost colour ------------------------------------------------------------------------------------------------------------------------
RECOL = {"lib_gl_crates": "r7", "lib_cr_hatch": "r6", "lib_i9_points": "i9", "lib_i9_prism": "i9", "lib_salv_craneb_cps4": "salv4", "lib_salv_cage_cps4": "salv4",
         "lib_salv_dockcore_cps3": "salv3", "lib_salv_dockfins_cps3": "salv3", "lib_camp1_cage_ice_done": "camp1",
         "lib_cr_deck_crane": "r6", "lib_cr_crane": "r6", "lib_gl_lens": "r7", "lib_i9_sunlens": "i9", "lib_salv_fin_cps4": "salv4", "lib_salv_tractorb_cps4": "salv4",       # (smaller white parts, found with a finer search)
         "lib_salv_crates_cps3": "salv3", "lib_salv_bench_cps3": "salv3", "lib_salv_worklight_cps3": "salv3", "lib_flare_case_rg2": "ranger2", "lib_water_tank_b13": "b13"}
SECOND = {"lib_obs_dome": "_cpm6b", "lib_telescope": "_cpm6b", "lib_market_stall": "_cpm6b"}      # their first try (_cpm6) was seen in the game: rust too coarse for so large a surface (the stall: 20 triangles over the limit); files are never overwritten
def recolour(name, src):
    """the old script's own piece, its bevelled blocks tagged with their colour"""
    p = os.path.join(_here6, "make_library_models_%s.py" % src); ns = {"__file__": p, "__name__": "old"}; t = open(p, encoding="utf-8").read(); exec(compile(t[:t.index("for name, fn in MODELS.items():")], p, "exec"), ns); K = ns["Builder"]; box = K.box
    def full(self, c, s, color, mi=0, bevel=0.0, rot=0.0, uvmode="side", uvs=1.0):
        if not bevel: return box(self, c, s, color, mi, bevel, rot, uvmode, uvs)
        was = set(self.bm.faces); box(self, c, s, color, mi, bevel, rot, uvmode, uvs); fs = [f for f in self.bm.faces if f not in was]; self.tag(fs, color, mi, uvmode, uvs); return fs
    K.box = full; ns["reset"](); ns["MODELS"][name]()

# ---- run -------------------------------------------------------------------------------------------------------------------------------
LOD6 = {"lib_aerie2b_tank_cpa2b": 1.0, "lib_aerie2b_server_cpa2b": 0.8, "lib_aerie2b_board_cpa2b": 0.9, "lib_road_gate_pola": 0.8, "lib_or1_ruin_arch": 1.0, "lib_scaffold": 0.8, "lib_market_stall": 0.6, "lib_obs_dome": 0.5, "lib_telescope": 0.8, "lib_league_pylon_lg4": 0.9, "lib_sighting_stone": 0.8}
TRIM6 = {"lib_road_gate_pola": 0.88, "lib_or1_ruin_arch": 0.84, "lib_scaffold": 0.62, "lib_market_stall": 0.72, "lib_telescope": 0.69, "lib_league_pylon_lg4": 0.80, "lib_obs_dome": 0.52}
_export5 = export
def export(name):
    """as before, then the normals as signed bytes (the converter stores them that small anyway): a fifth off the file, the same picture"""
    _export5(name); path = os.path.join(OUT, name + ".glb"); b = open(path, "rb").read(); jl = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + jl].decode("utf-8")); binc = b[28 + jl:]; out = bytearray()
    nr = {p["attributes"]["NORMAL"] for me in j["meshes"] for p in me["primitives"] if "NORMAL" in p["attributes"]}; vw = {j["accessors"][a]["bufferView"]: a for a in nr if j["accessors"][a]["componentType"] == 5126}
    for i, v in enumerate(j["bufferViews"]):
        d = binc[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        if i in vw:
            f = struct.unpack("<%df" % (len(d) // 4), d); d = b"".join(struct.pack("<3bx", *(max(-127, min(127, round(x * 127))) for x in f[k:k + 3])) for k in range(0, len(f), 3)); a = j["accessors"][vw[i]]; a["componentType"] = 5120; a["normalized"] = True; a.pop("min", None); a.pop("max", None); v["byteStride"] = 4
        while len(out) % 4: out.append(0)
        v["byteOffset"] = len(out); v["byteLength"] = len(d); out += d
    while len(out) % 4: out.append(0)
    j["buffers"][0]["byteLength"] = len(out); j["extensionsUsed"] = sorted(set(j.get("extensionsUsed", [])) | {"KHR_mesh_quantization"}); js = json.dumps(j, separators=(",", ":")).encode("utf-8")
    while len(js) % 4: js += b" "
    with open(path, "wb") as f: f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(out)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(out), 0x004E4942) + bytes(out))
    n = os.path.getsize(path); print("DONE", name, n, "bytes", "STILL TOO BIG" if n >= 65536 else "")
def thin(ratio):
    """fewer triangles; the topmost corners are kept (a lamp on a mast went first, and the piece with it lost its height)"""
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH" and ratio < 1]:
        z = max(v.co.z for v in o.data.vertices); g = o.vertex_groups.new(name="keep"); g.add([v.index for v in o.data.vertices if v.co.z > z - 2.0], 1.0, "REPLACE")
        d = o.modifiers.new("thin", "DECIMATE"); d.ratio = ratio; d.use_collapse_triangulate = True; d.vertex_group = "keep"; d.invert_vertex_group = True; d.vertex_group_factor = 1000.0; o.modifiers.move(len(o.modifiers) - 1, 0)
LEAN6 = {"lib_aerie2b_tank_cpa2b": 0.3, "lib_aerie2b_server_cpa2b": 0.4, "lib_road_gate_pola": 0.75, "lib_scaffold": 0.2, "lib_market_stall": 0.15, "lib_obs_dome": 0.5, "lib_telescope": 0.2, "lib_or1_ruin_arch": 0.65}
SEG6 = {"lib_aerie2b_tank_cpa2b": 0.86, "lib_aerie2b_server_cpa2b": 0.8, "lib_road_gate_pola": 0.8, "lib_scaffold": 0.7, "lib_market_stall": 0.7, "lib_obs_dome": 0.62, "lib_telescope": 0.7}
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    print("  for", name); FAR[0] = False; LEAN[0] = LEAN6.get(name, 0.0); SEGK[0] = SEG6.get(name, 1.0); reset(); TEX.clear(); fn(); thin(TRIM6.get(name, 1.0)); export(name + SECOND.get(name, "_cpm6"))
    if name in LOD6:
        FAR[0] = True; SEGK[0] = 1.0; reset(); TEX.clear(); fn(); FAR[0] = False; thin(LOD6[name]); export(name + "_lod" + SECOND.get(name, "_cpm6"))
for name, src in RECOL.items():
    if ONLY and name not in ONLY: continue
    print("  for", name); recolour(name, src); export(name + "_cpm6")
print("DONE")
