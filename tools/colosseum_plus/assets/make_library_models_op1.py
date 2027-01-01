# COLOSSEUM+ asset library (round op1, 2026-12-31): ORRE OUTPOSTS' buildable pieces POLISHED (user: "Also polish the outpost
# buildable models as well"; the old ones "look like squares put together"). Every wall, floor, roof, door, stair, station and
# machine a player builds, re-made at the same origin, footprint, height and snap edges as make_library_models_b9.py's files
# (tests/colosseum_build9_test.lua holds the bounds), plus better shared pictures.
#   * PLAIN PYTHON (numpy + PIL): no Blender. Run:   python make_library_models_op1.py <outdir> [name,name,...]
#   * CHEAP ROUNDED EDGES: a box is 24 vertices, bevelled or not (each bevel is shaded between its two faces), so a base bakes
#     no slower: what a bake costs is its vertices (road/RoadMerge.bakeMulti).
#   * THE SHARED MAPS (b9_wood, b9_stone, b9_metal ... : the pictures that let pieces bake into one mesh) are repainted at
#     256 px: boards with nails and splits, dressed stone, burnt bricks, chipped plaster, riveted plate. `retex` writes those
#     same pictures into the pieces that keep their old shape, so the whole kit still shares one set.
#   * light, contact shadow and sun are baked in COLOR_0 (normalized u16) with round 9's terms.
# Units: 1 = 1 field unit (Wes ~17.5). Authored Z up, FRONT = -Y; written Y up. No disc data, no reference picture; seeded.
import sys, os, io, json, math, random, struct
import numpy as np
from PIL import Image
OUT = sys.argv[1] if len(sys.argv) > 1 else "."
ONLY = set(sys.argv[2].split(",")) if len(sys.argv) > 2 and sys.argv[2] else None
HERE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.normpath(os.path.join(HERE, "../../../src/colosseum/plus/data/models"))
SEED = 1231
A = np.array

# ---- the pictures ------------------------------------------------------------------------------------------------------------
N = 256                                                                  # one picture covers 32 x 32 u: 8 px a unit
def vn(n, gx, gy, seed):
    r = np.random.RandomState(seed).rand(gy, gx)
    u = np.arange(n) / n * gx; v = np.arange(n) / n * gy
    x0 = np.floor(u).astype(int); y0 = np.floor(v).astype(int)
    fx = (1 - np.cos((u - x0) * np.pi)) / 2; fy = (1 - np.cos((v - y0) * np.pi)) / 2
    x1 = (x0 + 1) % gx; y1 = (y0 + 1) % gy; x0 %= gx; y0 %= gy
    FX = fx[None, :]; FY = fy[:, None]
    return (r[np.ix_(y0, x0)] * (1 - FX) + r[np.ix_(y0, x1)] * FX) * (1 - FY) + (r[np.ix_(y1, x0)] * (1 - FX) + r[np.ix_(y1, x1)] * FX) * FY
def fbm(seed, base=4, octv=4, an=(1, 1), n=N):
    out = np.zeros((n, n)); amp = 1.0; tot = 0.0; g = base
    for k in range(octv):
        out += amp * vn(n, max(1, int(g * an[0])), max(1, int(g * an[1])), seed + k * 17); tot += amp; amp *= 0.55; g *= 2
    return out / tot
def ramp(x, a, b): return np.clip((x - a) / (b - a), 0, 1)
def lerp(a, b, t): return a * (1 - t[:, :, None]) + b * t[:, :, None]
def rgb(c, k): return A(c, float)[None, None, :] * k[:, :, None]
YY, XX = np.mgrid[0:N, 0:N]
def wrapd(a, b): return (a - b + N / 2) % N - N / 2

def tex_wood(seed, base, bleach):
    """eight boards of 4 u (rows 0-3 whole, rows 4-7 butted and nailed), each with its own tone, grain, splits and knots"""
    rnd = random.Random(seed); im = np.zeros((N, N, 3)); H = N // 8
    warp = fbm(seed, 2, 3, (1, 5)); fine = fbm(seed + 9, 12, 3, (1, 10)); streak = fbm(seed + 5, 2, 4, (1, 9)); blot = fbm(seed + 21, 3, 4)
    for r in range(8):
        y0 = r * H; s = slice(y0, y0 + H); y = (np.arange(H) + 0.5) / H
        tone = rnd.uniform(0.86, 1.08); hue = rnd.uniform(-0.03, 0.03); c0 = rnd.uniform(0.2, 0.8); f = rnd.uniform(5, 8)
        g = np.sin((np.abs(y[:, None] - c0) * f + (warp[s] - 0.5) * 5) * math.tau)       # cathedral grain round the board's heart
        k = tone * (0.80 + 0.075 * g + 0.30 * (streak[s] - 0.5) + 0.20 * (fine[s] - 0.5))
        e = np.minimum(y, 1 - y) * H
        k = k * np.where(e < 1.0, 0.42, np.where(e < 2.0, 0.72, 1.0))[:, None]             # the joint between boards
        k = k + (np.where((y * H > 2) & (y * H < 3.4), 0.09, 0) - np.where((y * H > H - 3.4) & (y * H < H - 2), 0.05, 0))[:, None]
        p = rgb(base, k); p[:, :, 0] *= 1 + hue; p[:, :, 2] *= 1 - hue
        im[s] = p
        def dark(x, yy, rx, ry, a):
            d = (wrapd(XX[s], x) / rx) ** 2 + ((YY[s] - y0 - yy) / ry) ** 2
            im[s] *= (1 - a * np.clip(1.25 - d, 0, 1))[:, :, None]
        for _ in range(rnd.choice((0, 1, 1, 2))):                                        # knots: a dark eye in a paler ring
            x, yy, rr = rnd.uniform(0, N), rnd.uniform(9, H - 9), rnd.uniform(2.2, 4)
            dark(x, yy, rr * 2.4, rr * 1.5, 0.22); dark(x, yy, rr * 1.2, rr * 0.8, 0.5)
        for _ in range(2):                                                                # a drying split
            x, yy, ln = rnd.uniform(0, N), rnd.uniform(5, H - 5), rnd.uniform(14, 44)
            for q in range(int(ln)):
                a = 1 - abs(q / ln * 2 - 1); yi = int(yy + math.sin(q * 0.11) * 1.2); im[y0 + yi, int(x + q) % N] *= 1 - 0.5 * a; im[y0 + min(yi + 1, H - 1), int(x + q) % N] *= 1 + 0.10 * a
        if r >= 4:
            for x in ((37, 170, 101, 229)[r - 4], ((37, 170, 101, 229)[r - 4] + 128) % N):  # butt joints and their nails
                im[s, x] *= 0.40; im[s, (x + 1) % N] *= 1.12
                for dx in (-6, 7):
                    for yy in (8, H - 8):
                        dark(x + dx, yy, 1.7, 1.7, 0.72); im[y0 + yy - 1, (x + dx) % N] *= 1.6; im[y0 + yy + 2:y0 + yy + 6, (x + dx) % N] *= 0.86
    b = np.clip((blot - 0.47) * 3, 0, 1) * bleach
    grey = im.mean(axis=2, keepdims=True) * A([1.05, 1.03, 1.0]) + 0.05
    return lerp(im, grey, b)

def layout(rows, widths):
    """courses of blocks (u): -> id map, distance to the block's edge (px), and each block's plain rectangle for single stones"""
    ident = np.zeros((N, N), int); dist = np.zeros((N, N)); rects = []; h = 32.0 / rows; n = 0
    for r in range(rows):
        off, ws = widths[r % len(widths)]; k = 32.0 / sum(ws); x = off
        for w in ws:
            w *= k; n += 1
            xa, xb, ya, yb = x * 8, (x + w) * 8, r * h * 8, (r + 1) * h * 8
            cx = (XX + 0.5 - xa) % N; m = (cx < xb - xa) & (YY + 0.5 >= ya) & (YY + 0.5 < yb)
            ident[m] = n; dist[m] = np.minimum(np.minimum(cx, xb - xa - cx), np.minimum(YY + 0.5 - ya, yb - YY - 0.5))[m]
            rects.append((x, r * h, w, h)); x += w
    return ident, dist, rects
def blocks(seed, lay, base, spread, mortar, mc, round_=5.0, relief=0.16, edge=0.10):
    """one picture of laid blocks: own tone each, a rounded lit top-left edge, shadow under it, worn arrises, gritty mortar"""
    ident, dist, _ = lay; rs = np.random.RandomState(seed); n = ident.max() + 1
    wob = (fbm(seed + 2, 16, 3) - 0.5) * 3.2; d = dist + wob
    tone = rs.uniform(1 - spread, 1 + spread * 0.6, n)[ident]; hue = rs.uniform(-0.05, 0.05, n)[ident]
    g = 0.86 + 0.34 * (fbm(seed + 1, 6, 5) - 0.5) + 0.20 * (fbm(seed + 3, 24, 2) - 0.5)
    im = rgb(base, tone * g); im[:, :, 0] *= 1 + hue; im[:, :, 2] *= 1 - hue
    hgt = np.clip((d - mortar) / round_, 0, 1); hgt = hgt * (2 - hgt)
    gy = np.roll(hgt, -1, 0) - np.roll(hgt, 1, 0); gx = np.roll(hgt, -1, 1) - np.roll(hgt, 1, 1)
    im *= (1 + (gy * 0.9 + gx * 0.5) * relief * 4)[:, :, None]
    im *= (1 + edge * ((d > mortar + 1) & (d < mortar + 3)))[:, :, None]
    m = d < mortar; im[m] = (A(mc) * (0.82 + 0.36 * rs.rand(N, N)[:, :, None]) * (0.8 + 0.2 * np.clip(d / mortar, 0, 1))[:, :, None])[m]
    return im
LAY = {"stone": layout(4, [(0, (11, 9, 12)), (5, (8, 13, 11)), (2, (12, 12, 8)), (7, (10, 9, 13))]),
       "brick": layout(12, [(0, (1, 1, 1, 1, 1)), (3.2, (1, 1, 1, 1, 1))])}
def tex_stone(seed):
    im = blocks(seed, LAY["stone"], (0.80, 0.73, 0.62), 0.13, 2.2, (0.44, 0.40, 0.34))
    ch = fbm(seed + 8, 20, 2, (1, 0.35)); im *= (0.95 + 0.10 * ch)[:, :, None]                 # the chisel's strokes
    im = lerp(im, im * A([0.92, 0.80, 0.66]), ramp(fbm(seed + 11, 3, 3), 0.58, 0.78) * 0.7)     # iron stain
    pit = np.random.RandomState(seed + 5).rand(N, N) > 0.988; im[pit] *= 0.72
    return im
def tex_brick(seed):
    im = blocks(seed, LAY["brick"], (0.70, 0.39, 0.28), 0.20, 1.7, (0.74, 0.69, 0.60), 3.0, 0.13, 0.08)
    lay = LAY["brick"][0]; rs = np.random.RandomState(seed + 4); burn = (rs.rand(lay.max() + 1) < 0.14)[lay] & (LAY["brick"][1] > 1.7); im[burn] *= A([0.62, 0.66, 0.74])
    return lerp(im, rgb((0.80, 0.76, 0.68), np.ones((N, N))), ramp(fbm(seed + 7, 4, 4), 0.66, 0.82) * 0.55)          # lime bloom
def tex_adobe(seed):
    lay = layout(5, [(0, (9, 11, 12)), (6, (12, 10, 10)), (3, (10, 13, 9))]); ident, dist, _ = lay; rs = np.random.RandomState(seed)
    m = fbm(seed, 3, 5); t = rs.uniform(0.95, 1.04, ident.max() + 1)[ident]
    show = ramp(fbm(seed + 3, 3, 4), 0.50, 0.66)                                         # the mud coat is worn through here: bricks show
    joint = 1 - 0.30 * show * np.clip(1 - dist / 3.0, 0, 1)
    k = (0.90 + 0.30 * (m - 0.5) + 0.12 * (fbm(seed + 2, 20, 2) - 0.5)) * (1 + (t - 1) * show) * joint
    trow = np.sin((YY / N * 9 + 2.2 * fbm(seed + 6, 2, 2)) * math.tau); k += 0.022 * trow             # hand-smoothed sweeps
    im = rgb((0.86, 0.67, 0.49), k); rnd = random.Random(seed)
    for _ in range(150):                                                                 # straw
        x, y, a, c = rnd.uniform(0, N), rnd.uniform(0, N), rnd.uniform(-0.6, 0.6), rnd.choice((1.22, 0.74))
        for q in range(rnd.randint(3, 8)): im[int(y + q * math.sin(a)) % N, int(x + q * math.cos(a)) % N] *= A([1, 0.98, 0.86]) * c
    return im
def tex_plaster(seed):
    m = fbm(seed, 3, 5); f = fbm(seed + 2, 24, 3)
    k = 0.90 + 0.16 * (m - 0.5) + 0.10 * (f - 0.5) + 0.03 * np.sin((XX * 0.6 + YY) / N * math.tau * 5 + 4 * fbm(seed + 6, 2, 3))
    k -= 0.10 * ramp(fbm(seed + 4, 8, 3, (1, 0.12)), 0.58, 0.8)
    im = rgb((0.95, 0.89, 0.78), k); rnd = random.Random(seed)
    for _ in range(5):                                                                   # hairline cracks
        x, y, a = rnd.uniform(0, N), rnd.uniform(0, N), rnd.uniform(0, math.tau)
        for q in range(rnd.randint(16, 48)): a += rnd.uniform(-0.55, 0.55); x = (x + math.cos(a)) % N; y = (y + math.sin(a)) % N; im[int(y), int(x)] *= 0.70
    wob = (fbm(seed + 9, 14, 3) - 0.5) * 1.5                                                # two chips: brown coat and laths behind the skim
    for cx, cy, rx, ry in ((52, 206, 17, 10), (203, 70, 12, 8)):
        d = np.sqrt((wrapd(XX, cx) / rx) ** 2 + (wrapd(YY, cy) / ry) ** 2) + wob
        lath = 0.72 + 0.28 * (np.sin(YY / 5.0 * math.tau) > -0.55); br = rgb((0.66, 0.50, 0.35), lath)
        im = lerp(im, br, (d < 1).astype(float)); im[(d >= 1) & (d < 1.13)] *= 1.07; im[(d > 0.84) & (d < 1) & (YY < cy)] *= 0.62
    return im
def tex_shingle(seed):
    """eight courses of split shingles, 4 u each: narrow and wide, the butt ends lit, shadow under the course above"""
    rnd = random.Random(seed); im = np.zeros((N, N, 3)); g = fbm(seed, 24, 3, (1, 0.16)); m = fbm(seed + 3, 4, 4); H = N // 8
    for r in range(8):
        x = 0.0; xs = []
        while x < N: w = rnd.uniform(15, 34); w = N - x if N - x - w < 14 else w; xs.append((x, w)); x += w
        for x0, w in xs:
            t = rnd.uniform(0.76, 1.12); h = rnd.uniform(-0.06, 0.06); cut = rnd.uniform(0, 3)
            for xi in range(int(x0), int(x0 + w)):
                y = np.arange(H) / H; k = t * (0.66 + 0.40 * y) * (0.72 + 0.56 * g[r * H:(r + 1) * H, xi % N]) * (0.9 + 0.2 * m[r * H:(r + 1) * H, xi % N])
                if xi - x0 < 1.5: k = k * 0.45
                elif xi - x0 < 3: k = k * 1.10
                k = np.where(np.arange(H) > H - 4 - cut, k * 1.16, k); k = np.where(np.arange(H) > H - 1.6 - cut, k * 0.42, k); k[:3] *= 0.62
                im[r * H:(r + 1) * H, xi % N] = np.stack([0.66 * k * (1 + h), 0.44 * k, 0.32 * k * (1 - h)], -1)
    return im
def tex_metal(seed, base=(0.50, 0.52, 0.55)):
    """plates of 16 u with a lapped seam and rivets, scuffs, rust that runs down from the rivets"""
    m = fbm(seed, 4, 5); k = 0.88 + 0.26 * (m - 0.5) + 0.12 * (fbm(seed + 5, 3, 4, (1, 9)) - 0.5)
    P = N // 2; sx = XX % P; sy = YY % P; e = np.minimum(np.minimum(sx, P - 1 - sx), np.minimum(sy, P - 1 - sy))
    k = np.where(e < 1, k * 0.50, np.where((sx < 3) | (sy < 3), k * 1.18, k)); im = rgb(base, k)
    rust = ramp(fbm(seed + 3, 4, 5), 0.62, 0.78) * 0.55 + ramp(fbm(seed + 7, 14, 3, (1, 0.12)), 0.64, 0.82) * 0.25 + np.clip(1 - e / 6, 0, 1) * 0.35 * ramp(m, 0.40, 0.65)
    im = lerp(im, rgb((0.50, 0.35, 0.25), 0.72 + 0.5 * m), np.clip(rust, 0, 0.85))
    for px in range(0, N, P):
        for py in range(0, N, P):
            for q in range(4):
                for cx, cy in ((px + 16 + q * 32, py + 7), (px + 7, py + 16 + q * 32)):
                    d = np.hypot(wrapd(XX, cx), wrapd(YY, cy)); im[d < 3.3] *= 0.66; hi = np.hypot(wrapd(XX, cx - 0.7), wrapd(YY, cy - 0.8)); im[hi < 2.3] *= 1.95; im[(np.abs(wrapd(XX, cx)) < 1.5) & (YY > cy + 3) & (YY < cy + 11)] *= A([0.90, 0.78, 0.68])
    sc = np.random.RandomState(seed).rand(N, N) > 0.994; im[sc] *= 1.3
    return im
def tex_tin(seed):
    """grey galvanised sheet, 16 grooves; the rust starts at the sheet's ends and at the screws and runs down the grooves (top = the high end)"""
    rnd = random.Random(seed); gr = 0.5 - 0.5 * np.cos(XX / N * math.tau * 16)                        # 0 on a ridge, 1 in a groove
    k = 0.92 - 0.22 * gr + 0.16 * (fbm(seed, 4, 5) - 0.5) + 0.10 * (fbm(seed + 5, 16, 3, (1, 0.15)) - 0.5); im = rgb((0.41, 0.43, 0.445), k)
    grit = fbm(seed + 3, 24, 3); r = np.zeros((N, N))
    for g in range(16):                                                                   # one groove at a time: ragged ends, runs of their own length
        cx = g * 16 + 8; w = np.clip(1 - np.abs(wrapd(XX, cx)) / 7.5, 0, 1) ** 0.7
        for y0, ln, a in ((0, rnd.uniform(6, 46), 0.9), (N - rnd.uniform(5, 16), 30, 0.9)) + tuple((yy + 1, rnd.uniform(8, 52), rnd.uniform(0.25, 0.9)) for yy in (28, 126, 225) if rnd.random() < 0.75): r = np.maximum(r, a * w * ((YY >= y0) & (YY < y0 + ln)) * np.clip(1.15 - (YY - y0) / ln, 0, 1))
    ends = np.clip(1 - np.minimum(YY, N - 1 - YY) / (4 + 9 * vn(N, 32, 1, seed + 8)), 0, 1); r = np.maximum(r, ends); r = np.clip(r * (0.45 + 1.1 * grit), 0, 0.92)
    im = lerp(im, rgb((0.42, 0.27, 0.19), 0.70 + 0.75 * grit), r)
    for y in (28, 126, 225):                                                              # the screws and their stains
        for x in range(16, N, 32): d = np.hypot(wrapd(XX, x), YY - y); im[d < 5] *= A([0.88, 0.76, 0.66]); im[d < 2.6] *= 0.55; im[np.hypot(XX - x + 0.6, YY - y + 0.6) < 1.3] *= 1.9
    return im
def tex_cloth(seed):
    n = N; w = 0.95 + 0.05 * np.sin(XX * math.pi / 1.5) * np.sin(YY * math.pi / 1.5)
    k = w * (0.90 + 0.26 * (fbm(seed, 3, 5) - 0.5)) - 0.10 * ramp(fbm(seed + 2, 5, 3), 0.62, 0.8)
    for x in (4, 132): k = np.where(np.abs(XX - x) < 1, k * 0.72, k); k = np.where((np.abs(XX - x - 4) < 0.8) & (YY % 8 < 5), k * 0.66, k)   # a hem and its stitches
    return rgb((0.97, 0.94, 0.88), k)

MAPS = {"wood": ("b9_wood", lambda: tex_wood(SEED + 1, (0.66, 0.49, 0.325), 0.40)), "wood_dark": ("b9_wood_dark", lambda: tex_wood(SEED + 11, (0.47, 0.34, 0.235), 0.18)),
        "brick": ("b9_stone_brick", lambda: tex_brick(SEED + 2)), "adobe": ("b9_stone_adobe", lambda: tex_adobe(SEED + 3)), "stone": ("b9_stone", lambda: tex_stone(SEED + 4)),
        "metal": ("b9_metal", lambda: tex_metal(SEED + 5)), "tin": ("b9_metal_tin", lambda: tex_tin(SEED + 6)), "plaster": ("b9_stone_plaster", lambda: tex_plaster(SEED + 7)),
        "shingle": ("b9_wood_shingle", lambda: tex_shingle(SEED + 8)), "cloth": ("b9_wood_cloth", lambda: tex_cloth(SEED + 9))}
_JPG = {}
def jpg(kind):
    if kind not in _JPG:
        im = Image.fromarray((np.clip(MAPS[kind][1](), 0, 1) * 255 + 0.5).astype("u1")); f = io.BytesIO(); im.save(f, "JPEG", quality=70, subsampling=2, optimize=True); _JPG[kind] = f.getvalue()
    return _JPG[kind]

# ---- the builder -------------------------------------------------------------------------------------------------------------
def hx(h): h = h.lstrip("#"); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def mul(c, k): return tuple(x * k for x in c)
W1, W9, WL = (1, 1, 1), (0.88, 0.87, 0.86), (1.12, 1.08, 1.0)
DK = (0.62, 0.56, 0.50)                                                    # stained timber (on the wood map)
IRON, STEEL, BLACK = (0.52, 0.53, 0.57), (1.12, 1.14, 1.18), (0.30, 0.30, 0.33)
BRASS, COPPER, RUST = (1.75, 1.32, 0.62), (1.70, 0.98, 0.60), (1.25, 0.72, 0.50)
I3 = np.eye(3)
def rot(ax, a):
    c, s = math.cos(a), math.sin(a)
    return A({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[ax])
def norm(v): v = A(v, float); return v / max(1e-9, np.linalg.norm(v))
def frame(d, up=(0, 0, 1)):
    """columns: along d, across, 'up'"""
    d = norm(d); up = A(up, float)
    if abs(d @ up) > 0.98 * np.linalg.norm(up): up = A((0.0, 1.0, 0.0)) if abs(d[1]) < 0.9 else A((1.0, 0, 0))
    y = norm(np.cross(up, d)); return np.stack([d, y, np.cross(d, y)], 1)

class Kit:
    def __init__(s, seed=0): s.m = {}; s.order = []; s.r = random.Random(SEED * 7 + seed); s.x = None; s.minb = 0
    def add(s, kind, P, Nn, U, col, I):
        P, Nn, U = A(P, float), A(Nn, float), A(U, float); I = A(I, int).reshape(-1, 3)
        C = np.broadcast_to(A(col, float), P.shape).copy()
        if s.x is not None: R, t = s.x; P = P @ R.T + t; Nn = Nn @ R.T
        T = P[I]; fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); keep = np.linalg.norm(fn, axis=1) > 1e-7
        flip = (fn * Nn[I].sum(1)).sum(1) < 0; I = I.copy(); I[flip] = I[flip][:, ::-1]; I = I[keep]
        if kind not in s.m: s.m[kind] = [[], [], [], [], [], 0]; s.order.append(kind)
        M = s.m[kind]; M[4].append(I + M[5]); M[5] += len(P)
        for k, a in enumerate((P, Nn, U, C)): M[k].append(a)
    # ---- a box whose edges are rounded for no extra vertex; skip = hidden sides ("x-", "z+" ...), jit = hand-cut corners
    def box(s, c, size, kind="wood", col=W1, b=0.25, R=None, skip="", jit=0.0, grain=None, band=None, tone=0.06, plain=None, taper=None):
        c, h = A(c, float), A(size, float) / 2; R = I3 if R is None else R; r = s.r; b = min(b, h.min() * 0.7) if h.min() * 2 >= s.minb else 0
        t = 1 + r.uniform(-tone, tone); col = tuple(x * t for x in col)
        cor = {}
        for sx in (-1, 1):
            for sy in (-1, 1):
                for sz in (-1, 1):
                    q = A((sx, sy, sz)) * h
                    if taper: k = taper[0] if sz < 0 else taper[1]; q = q * A((k, k, 1))
                    cor[sx, sy, sz] = q + A([r.uniform(-jit, jit) for _ in range(3)]) * (h > jit * 2)
        sk = {("xyz".index(q[0]), 1 if q[1] == "+" else -1) for q in skip.split()}
        g = grain if grain is not None else int(np.argmax(h)); P, Nn, U, I, at = [], [], [], [], {}
        bands = 4 if band is None else 8; bd = r.randrange(bands) if band is None or band == "nail" else band
        if band == "nail": bd = 4 + bd % 4
        uo = r.uniform(0, 32)
        for k in range(3):
            for sg in (-1, 1):
                if (k, sg) in sk: continue
                i, j = [q for q in range(3) if q != k]
                n = np.zeros(3); n[k] = sg; ui, uj = 2 * h[i], 2 * h[j]
                rect = s.rect(kind, ui, uj) if plain or (plain is None and kind in ("stone", "brick") and max(ui, uj) < 14) else None
                for si in (-1, 1):
                    for sj in (-1, 1):
                        w = [0, 0, 0]; w[k] = sg; w[i] = si; w[j] = sj; q = cor[tuple(w)].copy()
                        if (i, si) not in sk: q[i] -= si * b
                        if (j, sj) not in sk: q[j] -= sj * b
                        at[k, sg, si, sj] = len(P); P.append(q); Nn.append(n); a_, b_ = q[i], q[j]
                        if kind.startswith("wood"):
                            if g in (i, j):
                                o = j if g == i else i; ln, ac, wd = q[g], q[o], 2 * h[o]
                                U.append(((ln + uo) / 32, (bd * 4 + 2 + (ac if wd < 3.99 else ac + wd / 2 - 2)) / 32))
                            else: U.append(((uo + a_ * 0.25) / 32, (bd * 4 + 2 + b_ * min(1, 3.4 / max(uj, 0.1))) / 32))
                        elif rect: U.append(((rect[0] + rect[2] / 2 + a_ * rect[4]) / 32, (rect[1] + rect[3] / 2 + b_ * rect[4]) / 32))
                        elif kind == "metal":
                            if max(ui, uj) < 13: U.append(((8.6 + a_ + 16 * (bd % 2)) / 32, -(8.6 + b_ + 16 * (bd // 2)) / 32))
                            else: U.append(((a_ + ui / 2) / 32, -(b_ + uj / 2) / 32))
                        elif kind == "cloth": U.append(((a_ + ui / 2) / 32, (b_ + 3) / 32))
                        else: wc = q + c; U.append((wc[i] / 32, -wc[j] / 32))
                v = [at[k, sg, -1, -1], at[k, sg, 1, -1], at[k, sg, 1, 1], at[k, sg, -1, 1]]; I += [v[0], v[1], v[2], v[0], v[2], v[3]]
        if b > 0.02:
            def vi(k, w):
                i, j = [q for q in range(3) if q != k]; return at.get((k, w[k], w[i], w[j]))
            for k in range(3):                                                    # the bevels: edges along k
                i, j = [q for q in range(3) if q != k]
                for si in (-1, 1):
                    for sj in (-1, 1):
                        w0, w1 = [0] * 3, [0] * 3; w0[i] = w1[i] = si; w0[j] = w1[j] = sj; w0[k] = -1; w1[k] = 1
                        v = [vi(i, w0), vi(i, w1), vi(j, w1), vi(j, w0)]
                        if None not in v: I += [v[0], v[1], v[2], v[0], v[2], v[3]]
            for w in cor:
                v = [vi(q, w) for q in range(3)]
                if None not in v: I += v
        P = A(P) @ R.T + c; s.add(kind, P, A(Nn) @ R.T, U, col, I)
    def rect(s, kind, w, h):
        L = LAY[kind][2]; m = 0.55 if kind == "stone" else 0.4; best = [q for q in L if q[2] - m >= w and q[3] - m >= h] or [max(L, key=lambda q: min(1, (q[2] - m) / w) + s.r.random() * 0.05)]
        q = s.r.choice(best); return q + (min(1, (q[2] - m) / max(w, 0.1), (q[3] - m) / max(h, 0.1)),)
    def beam(s, a, b, w, h, kind="wood", col=W1, bev=0.2, up=(0, 0, 1), skip="", **k):
        a, b = A(a, float), A(b, float); s.box((a + b) / 2, (np.linalg.norm(b - a), w, h), kind, col, bev, frame(b - a, up), skip, grain=0, **k)
    # ---- a proud stone / brick / cushion / plate: one face and its rounded rim (8 vertices)
    def tile(s, c, w, h, d, kind, col=W1, b=0.5, R=None, jit=0.0, tone=0.10, uv=None, nz=0.55):
        """lies in the frame's x-y plane, faces its +z; R columns = right, up, out"""
        R = I3 if R is None else R; c = A(c, float); r = s.r; t = 1 + r.uniform(-tone, tone); q = s.rect(kind, w, h) if kind in LAY else None
        P, Nn, U = [], [], []
        for lv in (0, 1):
            for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                jx, jy = r.uniform(-jit, jit), r.uniform(-jit, jit); x, y = sx * (w / 2 - b * lv), sy * (h / 2 - b * lv)
                P.append((x + jx, y + jy, d * lv)); Nn.append(norm((sx * (1 - nz), sy * (1 - nz), nz)) if lv == 0 else (0, 0, 1))
                if q: U.append(((q[0] + q[2] / 2 + x * q[4]) / 32, (q[1] + q[3] / 2 - y * q[4]) / 32))
                elif kind.startswith("wood"): U.append(((x + 5) / 32, (6 + y * min(1, 3.6 / h)) / 32) if w >= h else ((y + 5) / 32, (6 + x * min(1, 3.6 / w)) / 32))
                elif kind == "metal": U.append(((8.6 + x) / 32, -(8.6 + y) / 32))
                else: wc = R @ A((x, y, 0.0)) + c; a = int(np.argmax(np.abs(R[:, 2]))); i, j = [k for k in range(3) if k != a]; U.append((wc[i] / 32, -wc[j] / 32))
        I = [4, 5, 6, 4, 6, 7]
        for k in range(4): n = (k + 1) % 4; I += [k, n, 4 + n, k, 4 + n, 4 + k]
        s.add(kind, A(P) @ R.T + c, A(Nn) @ R.T, U, mul(col, t), I)
    # ---- a turned shape: prof = [(radius, height)], along `R`'s z from c; flat = a many-sided post
    def lathe(s, c, prof, seg=10, kind="wood", col=W1, R=None, flat=False, arc=(0, math.tau), sq=(1, 1), jit=0.0, uv=1.0, cols=None, sharp=()):
        R = I3 if R is None else R; c = A(c, float); P, Nn, U, C, I = [], [], [], [], []; rn = s.r; uo = rn.random() * 32; full = abs(arc[1] - arc[0] - math.tau) < 1e-6
        jt = [1 + rn.uniform(-jit, jit) for _ in range(seg)]; rm = max(p[0] for p in prof); bd = rn.randrange(4)
        rows = []
        for q in range(len(prof)):                                            # `sharp`: these rings break the shading
            rows.append((q, -1)); 
            if q in sharp: rows.append((q, 1))
        def nrm(q, side):
            a = max(0, q - 1) if side <= 0 or q == len(prof) - 1 else q; b_ = min(len(prof) - 1, q + 1)
            if q in sharp: a, b_ = (q - 1, q) if side < 0 else (q, q + 1)
            dr, dz = prof[b_][0] - prof[a][0], prof[b_][1] - prof[a][1]; l = math.hypot(dr, dz) or 1; return dz / l, -dr / l
        ns = seg + 1
        for (q, side) in rows:
            nr, nz = nrm(q, side); rr, z = prof[q]
            for k in range(ns):
                a = arc[0] + (arc[1] - arc[0]) * k / seg; j = jt[k % seg] if full else jt[min(k, seg - 1)]; ca, sa = math.cos(a), math.sin(a)
                P.append((ca * rr * j * sq[0], sa * rr * j * sq[1], z)); Nn.append(norm((ca * nr / sq[0], sa * nr / sq[1], nz)))
                ar = (arc[1] - arc[0]) * k / seg * max(rm, 0.2) * uv
                if kind.startswith("wood"): U.append(((z + uo) / 32, (bd * 4 + 2 + 1.8 * math.sin(a + 0.5)) / 32))
                elif kind == "metal": U.append(((3 + (ar % 26 if rm < 1.5 else ar)) / 32, -(3.2 + z * uv + rr * 0.6) / 32))
                else: U.append((ar / 32, -(z * uv + (rm - rr) * 0.7) / 32))
                C.append(mul(cols[q] if cols else col, 1))
        for w in range(len(rows) - 1):
            if rows[w][0] == rows[w + 1][0]: continue
            for k in range(seg): a, b_ = w * ns + k, (w + 1) * ns + k; I += [a, a + 1, b_ + 1, a, b_ + 1, b_]
        P, Nn, U, C, I = A(P), A(Nn), A(U), A(C), A(I).reshape(-1, 3)
        if flat:
            T = P[I]; fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); fn /= np.maximum(1e-9, np.linalg.norm(fn, axis=1))[:, None]; fn *= np.sign((fn * Nn[I].sum(1)).sum(1))[:, None]
            Nn = np.repeat(fn, 3, 0); P, U, C = P[I].reshape(-1, 3), U[I].reshape(-1, 2), C[I].reshape(-1, 3); I = np.arange(len(P)).reshape(-1, 3)
        s.add(kind, P @ R.T + c, Nn @ R.T, U, C, I)
    def rod(s, a, b, r0, r1=None, seg=8, kind="wood", col=W1, caps=(1, 1), end=None):
        """a log / pipe / bar from a to b with flat ends"""
        a, b = A(a, float), A(b, float); L = np.linalg.norm(b - a); r1 = r0 if r1 is None else r1; F = frame(b - a); R = np.stack([F[:, 1], F[:, 2], F[:, 0]], 1)
        pr = ([(0, 0)] if caps[0] else []) + [(r0, 0), (r1, L)] + ([(0, L)] if caps[1] else [])
        sh = [q for q in range(1, len(pr) - 1)]; e = end or col
        s.lathe(a, pr, seg, kind, col, R, sharp=[q for q in sh if (q == 1 and caps[0]) or (q == len(pr) - 2 and caps[1])], cols=[e if p[0] == 0 else col for p in pr])
    def tube(s, pts, rad, seg=6, kind="metal", col=W1):
        pts = [A(p, float) for p in pts]; P, Nn, U, I = [], [], [], []; ln = 0; F = None
        for k, p in enumerate(pts):
            d = norm(pts[min(k + 1, len(pts) - 1)] - pts[max(k - 1, 0)]); up = (0, 0, 1) if F is None else F[:, 2]; F = frame(d, up)
            if k: ln += np.linalg.norm(p - pts[k - 1])
            r = rad[k] if isinstance(rad, (list, tuple)) else rad
            for q in range(seg + 1):
                a = q / seg * math.tau; n = F[:, 1] * math.cos(a) + F[:, 2] * math.sin(a); P.append(p + n * r); Nn.append(n)
                U.append(((ln + 5) / 32, (6 + 1.6 * math.sin(a)) / 32) if kind != "metal" else ((4 + ln) / 32, (4 + a * 0.5) / 32))
            if k:
                for q in range(seg): a_, b_ = (k - 1) * (seg + 1) + q, k * (seg + 1) + q; I += [a_, a_ + 1, b_ + 1, a_, b_ + 1, b_]
        s.add(kind, P, Nn, U, col, I)
    # ---- a skin over a grid: fn(u, v) -> point; shaded smooth (cloth, mud walls, bent tin). `uvf` = its picture
    def skin(s, fn, nu, nv, kind, col=W1, uvf=None, colf=None, side=1):
        G = A([[fn(i / nu, j / nv) for i in range(nu + 1)] for j in range(nv + 1)], float); du = np.gradient(G, axis=1); dv = np.gradient(G, axis=0)
        n = np.cross(du, dv); n /= np.maximum(1e-9, np.linalg.norm(n, axis=2))[:, :, None]; n *= side; P = G.reshape(-1, 3)
        U = [uvf(i / nu, j / nv, G[j, i]) for j in range(nv + 1) for i in range(nu + 1)] if uvf else [(p[0] / 32, -p[2] / 32) for p in P]
        C = [colf(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)] if colf else col; w = nu + 1
        I = [q for j in range(nv) for i in range(nu) for q in (j * w + i, j * w + i + 1, (j + 1) * w + i + 1, j * w + i, (j + 1) * w + i + 1, (j + 1) * w + i)]
        s.add(kind, P, n.reshape(-1, 3), U, C, I)
    def rock(s, c, size, kind="stone", col=W1, amp=0.16, sub=1, flat=-0.3, sm=True):
        t = (1 + 5 ** 0.5) / 2; V = [norm(v) for v in ((-1, t, 0), (1, t, 0), (-1, -t, 0), (1, -t, 0), (0, -1, t), (0, 1, t), (0, -1, -t), (0, 1, -t), (t, 0, -1), (t, 0, 1), (-t, 0, -1), (-t, 0, 1))]
        F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
        for _ in range(sub):
            mid, G = {}, []
            def md(a, b):
                k = (min(a, b), max(a, b))
                if k not in mid: V.append(norm(V[a] + V[b])); mid[k] = len(V) - 1
                return mid[k]
            for a, b, d in F: x, y, z = md(a, b), md(b, d), md(d, a); G += [(a, x, z), (b, y, x), (d, z, y), (x, y, z)]
            F = G
        V = A(V); r = s.r; ph = [r.uniform(0, 9) for _ in range(6)]
        d = 1 + amp * (np.sin(V[:, 0] * 2.7 + ph[0]) * np.cos(V[:, 1] * 2.3 + ph[1]) + 0.7 * np.sin(V[:, 2] * 4.1 + V[:, 0] * 3 + ph[2])); P = V * d[:, None]; P[:, 2] = np.maximum(P[:, 2], flat) if flat is not None else P[:, 2]
        P = P * A(size) + A(c); F = A(F)
        if not sm:
            T = P[F]; fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); fn /= np.maximum(1e-9, np.linalg.norm(fn, axis=1))[:, None]; fn *= np.sign((fn * V[F].sum(1)).sum(1))[:, None]; Nn = np.repeat(fn, 3, 0); P = T.reshape(-1, 3); F = np.arange(len(P)).reshape(-1, 3); V = Nn
        q = s.rect(kind, 6, 6) if kind == "stone" else (4, 4, 8, 8, 1); U = np.stack([(q[0] + q[2] / 2 + V[:, 0] * 2.6 + V[:, 1] * 0.8) / 32, (q[1] + q[3] / 2 + V[:, 2] * 2.6 + V[:, 1] * 0.8) / 32], 1); t = 1 + r.uniform(-0.1, 0.1)
        s.add(kind, P, V, U, mul(col, t), F)
    def stud(s, p, n, r=0.35, col=IRON, h=0.6):
        """a square nail / bolt head: 5 vertices"""
        F = frame(n); q = [F[:, 1], F[:, 2], -F[:, 1], -F[:, 2]]; p = A(p, float); u = [(9 / 32, -9 / 32)] * 5
        s.add("metal", [p + v * r for v in q] + [p + F[:, 0] * r * h], [norm(v + F[:, 0] * 0.6) for v in q] + [F[:, 0]], u, mul(col, 1.15), [0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4])
    def poly(s, pts, n, kind, col=W1, uv=None):
        n = norm(n); a = int(np.argmax(np.abs(n))); i, j = [k for k in range(3) if k != a]
        s.add(kind, pts, [n] * len(pts), uv or [(p[i] / 32, -p[j] / 32) for p in pts], col, [q for k in range(1, len(pts) - 1) for q in (0, k, k + 1)])

    # ---- light: round 9's height, sky and sun terms and a ray-traced contact shadow, per vertex
    def bake(s, ao, rays, reach, soft={}, top=0.25, sun=(0.35, -0.45, 0.82), bounce=0.0, ground=True):
        M = {k: [np.concatenate(q) for q in s.m[k][:5]] for k in s.order}; T = np.concatenate([M[k][0][M[k][4]] for k in s.order]); z0, z1 = T[:, :, 2].min(), T[:, :, 2].max()
        nr = 20; i = np.arange(nr); hz = 1 - (i + 0.5) / nr * 0.92; hr = np.sqrt(1 - hz * hz); H = np.stack([np.cos(i * 2.39996) * hr, np.sin(i * 2.39996) * hr, hz], 1)
        e1, e2, v0 = T[:, 1] - T[:, 0], T[:, 2] - T[:, 0], T[:, 0]; sv = norm(sun)
        for k in s.order:
            P, Nn, U, C, I = M[k]; ctr = np.zeros_like(P); cnt = np.zeros(len(P)); g = P[I].mean(1)
            for q in range(3): np.add.at(ctr, I[:, q], g); np.add.at(cnt, I[:, q], 1)
            ctr /= np.maximum(1, cnt)[:, None]; O = P + (ctr - P) * 0.08 + Nn * 0.05; up = np.where(np.abs(Nn[:, 2:3]) < 0.9, A([[0, 0, 1.0]]), A([[1.0, 0, 0]])); tx = np.cross(up, Nn); tx /= np.linalg.norm(tx, axis=1)[:, None]; ty = np.cross(Nn, tx); occ = np.zeros(len(P))
            for lo in range(0, len(P), 64):
                o = O[lo:lo + 64]; D = tx[lo:lo + 64, None] * H[None, :, :1] + ty[lo:lo + 64, None] * H[None, :, 1:2] + Nn[lo:lo + 64, None] * H[None, :, 2:]   # (v, ray, 3)
                pv = np.cross(D[:, :, None], e2[None, None]); det = (pv * e1).sum(-1); inv = 1 / np.where(np.abs(det) < 1e-9, 1e9, det); tv = o[:, None] - v0[None]; uu = (tv[:, None] * pv).sum(-1) * inv
                qv = np.cross(tv, e1[None]); vv = np.einsum("vrk,vtk->vrt", D, qv) * inv; tt = (qv * e2).sum(-1)[:, None] * inv; ok = (uu >= 0) & (vv >= 0) & (uu + vv <= 1) & (tt > 1e-3) & (tt < reach); tt = np.where(ok, tt, 1e9).min(2)
                oc = np.where(tt < 1e8, 1 - 0.6 * tt / reach, 0.0)
                if ground: w = D[:, :, 2]; tg = (o[:, None, 2] - z0 + 0.02) / np.maximum(1e-6, -w); oc = np.where((tt > 1e8) & (w < -0.05) & (tg < reach), 0.7 * (1 - tg / reach), oc)
                occ[lo:lo + 64] = (oc * H[None, :, 2]).sum(1) / H[:, 2].sum()
            h = (P[:, 2] - z0) / max(1e-3, z1 - z0); k_ = (1 - ao * 0.45 * (1 - h) ** 1.6) * (1 - soft.get(k, rays) * occ) * (0.70 + top * np.maximum(0, Nn[:, 2]) + 0.26 * np.maximum(0, Nn @ sv) + bounce)
            M[k][3] = np.clip(C * k_[:, None], 0, 1)
        return M

def write_glb(path, name, M, order):
    bin_ = bytearray(); bv, acc, prims, mats, texs, imgs = [], [], [], [], [], []
    def view(b, tgt=None):
        while len(bin_) % 4: bin_.append(0)
        v = {"buffer": 0, "byteLength": len(b), "byteOffset": len(bin_)}
        if tgt: v["target"] = tgt
        bin_.extend(b); bv.append(v); return len(bv) - 1
    tris = verts = 0
    for k in order:
        P, Nn, U, C, I = M[k]; P = np.stack([P[:, 0], P[:, 2], -P[:, 1]], 1).astype("<f4"); Nn = np.stack([Nn[:, 0], Nn[:, 2], -Nn[:, 1]], 1); Nn = (Nn / np.maximum(1e-9, np.linalg.norm(Nn, axis=1))[:, None]).astype("<f4"); n = len(P); at = {}; tris += len(I); verts += n
        acc.append({"bufferView": view(P.tobytes(), 34962), "componentType": 5126, "count": n, "max": [float(x) for x in P.max(0)], "min": [float(x) for x in P.min(0)], "type": "VEC3"}); at["POSITION"] = len(acc) - 1
        acc.append({"bufferView": view(Nn.tobytes(), 34962), "componentType": 5126, "count": n, "type": "VEC3"}); at["NORMAL"] = len(acc) - 1
        acc.append({"bufferView": view(U.astype("<f4").tobytes(), 34962), "componentType": 5126, "count": n, "type": "VEC2"}); at["TEXCOORD_0"] = len(acc) - 1
        acc.append({"bufferView": view((C * 65535 + 0.5).astype("<u2").tobytes(), 34962), "componentType": 5123, "count": n, "type": "VEC3", "normalized": True}); at["COLOR_0"] = len(acc) - 1
        acc.append({"bufferView": view(I.astype("<u2").tobytes(), 34963), "componentType": 5123, "count": int(I.size), "type": "SCALAR"})
        imgs.append({"bufferView": view(jpg(k)), "mimeType": "image/jpeg", "name": MAPS[k][0]}); texs.append({"sampler": 0, "source": len(imgs) - 1})
        mats.append({"doubleSided": True, "name": "b9_mat_" + k, "pbrMetallicRoughness": {"baseColorTexture": {"index": len(texs) - 1}, "metallicFactor": 0, "roughnessFactor": 0.85}})
        prims.append({"attributes": at, "indices": len(acc) - 1, "material": len(mats) - 1})
    while len(bin_) % 4: bin_.append(0)
    j = {"asset": {"generator": "make_library_models_op1.py", "version": "2.0"}, "scene": 0, "scenes": [{"name": "Scene", "nodes": [0]}], "nodes": [{"mesh": 0, "name": name}], "materials": mats, "meshes": [{"name": name, "primitives": prims}],
         "textures": texs, "images": imgs, "accessors": acc, "bufferViews": bv, "samplers": [{"magFilter": 9729, "minFilter": 9987}], "buffers": [{"byteLength": len(bin_)}]}
    pack(path, j, bin_); return tris, verts
def pack(path, j, bin_):
    js = json.dumps(j, separators=(",", ":")).encode()
    while len(js) % 4: js += b" "
    with open(path, "wb") as f: f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(bin_)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(bin_), 0x004E4942) + bytes(bin_))
def read_glb(path):
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; return json.loads(b[20:20 + n]), b[28 + n:]
def bounds(path):
    j, _ = read_glb(path); a = [j["accessors"][p["attributes"]["POSITION"]] for m in j["meshes"] for p in m["primitives"]]
    return np.min([q["min"] for q in a], 0), np.max([q["max"] for q in a], 0)
def retex(src, dst):
    """the same piece with the new pictures (its shape, light and names untouched)"""
    j, b = read_glb(src); by = {v[0]: k for k, v in MAPS.items()}; new = {}
    for im in j.get("images", []):
        if im["name"] in by: new[im["bufferView"]] = jpg(by[im["name"]])
    if not new: return False
    out = bytearray()
    for i, v in enumerate(j["bufferViews"]):
        d = new.get(i) or b[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
        while len(out) % 4: out.append(0)
        v["byteOffset"] = len(out); v["byteLength"] = len(d); out += d
    while len(out) % 4: out.append(0)
    j["buffers"][0]["byteLength"] = len(out); pack(dst, j, out); return True

MODELS = {}
def model(base, **o):
    """base = the piece it replaces (lib_<base>); fit = the axes drawn onto the old file's bounds"""
    def d(fn): MODELS[base] = (fn, o); return fn
    return d
def build(base):
    fn, o = MODELS[base]; K = Kit(sum(map(ord, base))); fn(K); lo, hi = bounds(os.path.join(DATA, "lib_" + base + ".glb"))
    tl, th = A((lo[0], -hi[2], lo[1])), A((hi[0], -lo[2], hi[1])); P = np.concatenate([p for k in K.order for p in K.m[k][0]]); a, b = P.min(0), P.max(0); off = np.maximum(np.abs(a - tl), np.abs(b - th))
    for ax in range(3):
        if "xyz"[ax] in o.get("fit", "xyz"):
            f = (th[ax] - tl[ax]) / (b[ax] - a[ax])
            for k in K.order:
                for p in K.m[k][0]: p[:, ax] = (p[:, ax] - a[ax]) * f + tl[ax]
    M = K.bake(o.get("ao", 0.35), o.get("rays", 0.62), o.get("reach", 6.0), o.get("soft", {}), bounce=o.get("bounce", 0.03)); out = os.path.join(OUT, "lib_%s_op1.glb" % base); t, v = write_glb(out, "lib_" + base, M, K.order)
    print("%-16s %4d tris %4d verts %5d bytes  off %s" % (base, t, v, os.path.getsize(out), " ".join("%.2f" % x for x in off)))

# ==== THE PIECES ==================================================================================================================
# ---- shared parts ------------------------------------------------------------------------------------------------------------
YF = I3[:, [0, 2, 1]] * A([1, 1, -1])                                      # a tile frame that faces the front (-Y): right, up, out
YB = I3[:, [0, 2, 1]]                                                      # ... that faces the back (+Y)
def frame4(K, w=2.4, d=3.6, hb=2.0, ht=2.0, x=15.0, H=26.0, col=W9, sill=None):
    """two posts, a head beam and a sill, hand cut; the ends stay flat so neighbours meet"""
    for s in (-1, 1): K.box((s * x, -0.05, H / 2), (w, d + 0.7, H), "wood", col, 0.4, jit=0.10); K.box((s * (x - 0.1), -0.05, 1.3), (w, d + 0.9, 2.6), "wood", DK, 0.3, skip="z- z+", jit=0.05)   # posts stand proud, on a boot
    K.box((0, 0, H - ht / 2 - 0.1), (28.4, d - 0.3, ht), "wood", col, 0.35, skip="x- x+", jit=0.05); K.box((0, 0, hb / 2), (28.4, d, hb), "wood", sill or col, 0.35, skip="x- x+ z-", jit=0.05)
def patch(K, x, z, w, h, s, a=0.0, y=1.15):
    """a repair board nailed over the wall, its ends not cut square"""
    K.box((x, s * y, z), (w, 0.75, h), "wood", W1, 0.14, rot("y", a), skip="y%s" % ("-" if s > 0 else "+"), jit=0.22, grain=0 if w > h else 2, tone=0.16)
    for e in (-1, 1): K.stud((x + (e * (w / 2 - 0.6) if w > h else 0), s * (y + 0.36), z + (0 if w > h else e * (h / 2 - 0.6))), (0, s, 0), 0.26, IRON)
def boards_x(K, x0, x1, z0, z1, n, y=0.0, t=2.0, col=W1, band=None, b=0.28, wob=0.12, ends=True):
    """level boards through the wall: each its own width, tone and slight lean; both faces show"""
    w = [K.r.uniform(0.8, 1.2) for _ in range(n)]; k = (z1 - z0) / sum(w); z = z0
    for q in w:
        q *= k; K.box(((x0 + x1) / 2, y + K.r.uniform(-wob, wob), z + q / 2), (x1 - x0, t, q), "wood", col, b, skip="x- x+" if ends else "", jit=0.06, grain=0, band=band, tone=0.10); z += q
def boards_z(K, x0, x1, z0, z1, n, y=0.0, t=2.0, col=W1, b=0.28, wob=0.12, band=None, skip="z- z+"):
    w = [K.r.uniform(0.8, 1.2) for _ in range(n)]; k = (x1 - x0) / sum(w); x = x0
    for q in w: q *= k; K.box((x + q / 2, y + K.r.uniform(-wob, wob), (z0 + z1) / 2), (q, t, z1 - z0), "wood", col, b, skip=skip, jit=0.06, grain=2, band=band, tone=0.10); x += q
def gusset(K, x, z, sx, sz, y, L=3.6, w=1.1):
    """an iron corner strap: two flat arms and their bolts, on the face at y (its sign = the side)"""
    s = -1 if y < 0 else 1; F = YF if s < 0 else YB
    K.tile((x + sx * L / 2, y, z + sz * w / 2), L, w, 0.22, "metal", IRON, 0.12, F); K.tile((x + sx * w / 2, y, z + sz * (w + (L - w) / 2)), w, L - w, 0.22, "metal", IRON, 0.12, F)
    for dx, dz in ((L - 0.7, w / 2), (w / 2, L - 0.7)): K.stud((x + sx * dx, y + s * 0.2, z + sz * dz), (0, s, 0), 0.3, STEEL)

# ---- THE CAMP KIT: walls ------------------------------------------------------------------------------------------------------
@model("wall_timber_ob1", fit="xz")
def wall_timber(K):
    frame4(K); boards_x(K, -13.9, 13.9, 1.9, 24.1, 7, col=W1)
    for s, m in ((-1, 1), (1, -1)):                                        # a brace each side, let into the posts
        K.beam((-13.2 * m, s * 1.5, 2.6), (13.2 * m, s * 1.5, 23.4), 0.9, 1.9, col=DK, bev=0.25, up=(0, 0, 1))
        for x, z, a, b in ((-15.6 * m, 2.2, m, 1), (15.6 * m, 23.8, -m, -1)): gusset(K, x, z, a, b, s * 2.1)
    patch(K, -5.2, 18.2, 10.6, 2.6, -1, 0.02); patch(K, 7.0, 6.6, 9.0, 2.4, -1, -0.03); patch(K, 6.0, 17.0, 11.2, 2.7, 1, -0.02)
def window_cross(K, w, z0, z1, y0=0.0, bars=(1, 1), kind="wood", glass="metal"):
    h = z1 - z0; zc = (z0 + z1) / 2
    K.box((0, y0, zc), (w, 0.3, h), glass, (0.50, 0.72, 0.82) if glass == "metal" else (0.30, 0.44, 0.50), 0, skip="x- x+ z- z+")
    K.box((0, y0, zc), (0.8, 1.1, h), kind, DK, 0.15, skip="z- z+"); K.box((0, y0, zc), (w, 1.0, 0.8), kind, DK, 0.15, skip="x- x+")
def shutter(K, x, z, w, h, y, R=None, col=(0.42, 0.72, 0.62), slats=4):
    """a louvred leaf: frame, slanted slats, two strap hinges"""
    R = I3 if R is None else R; c = A((x, y, z)); at = lambda a, b, d: c + R @ A((a, b, d))
    for s in (-1, 1): K.box(at(s * (w / 2 - 0.45), 0, 0), (0.9, 1.0, h), "wood", col, 0, R, jit=0.03)
    for s in (-1, 1): K.box(at(0, 0, s * (h / 2 - 0.5)), (w - 1.8, 0.6, 1.0), "wood", col, 0.12, R, skip="x- x+")
    for q in range(slats):
        zz = -h / 2 + 1.0 + (q + 0.5) * (h - 2.0) / slats; K.box(at(0, 0, zz), (w - 1.8, 0.22, (h - 2.0) / slats * 1.12), "wood", mul(col, 0.86), 0, R @ rot("x", 0.42), skip="x- x+")
@model("wall_window_ob1", fit="xz")
def wall_window(K):
    frame4(K); boards_x(K, -13.9, 13.9, 1.9, 8.8, 2); boards_x(K, -13.9, 13.9, 19.6, 24.1, 1)
    for s in (-1, 1): boards_z(K, *sorted((s * 13.9, s * 7.6)), 8.8, 19.6, 2)
    window_cross(K, 14.0, 9.4, 18.9, 0.1)
    for s in (-1, 1): K.box((s * 7.5, 0, 14.1), (1.3, 3.2, 11.0), "wood", W9, 0.22, skip="z- z+", jit=0.05)          # jambs
    K.box((0, 0, 19.5), (18.2, 4.8, 1.5), "wood", W9, 0.3, jit=0.10)                                                     # lintel
    K.box((0, -1.3, 8.7), (18.6, 5.8, 1.15), "wood", WL, 0.25, jit=0.06)                                                 # a deep sill on two knees
    for s in (-1, 1): K.beam((s * 6.4, -1.0, 5.6), (s * 6.4, -3.1, 8.3), 0.9, 0.9, col=DK, bev=0)
    for s in (-1, 1):
        shutter(K, s * 11.0, 14.1, 5.4, 10.6, -2.1, rot("z", s * 0.14), slats=4)
        for z in (11.0, 17.2): K.tile((s * 9.4, -2.55, z), 2.7, 0.6, 0.16, "metal", IRON, 0.12, YF)
@model("wall_door_ob1", fit="xz")
def wall_door(K):
    K.minb = 1.0
    frame4(K)
    for s in (-1, 1): [K.box((s * (12.95 - q * 2.02), 0, 13.0 - r_ / 2), (2.0, 3.1 + 0.5 * (q % 2), 22.4 + r_), "wood", W1, 0.22, skip="z+ x- x+" if q == 1 else "z+", jit=0.05, grain=2, tone=0.12) for q in range(3) for r_ in (K.r.uniform(0, 1.1),)]     # upright boards, their feet uneven over the sill
    boards_x(K, -8.0, 8.0, 21.0, 24.1, 1)
    for s in (-1, 1): K.box((s * 7.5, 0, 11), (1.5, 4.0, 18.4), "wood", DK, 0.25, skip="z- z+", jit=0.05)
    K.box((0, -0.5, 20.8), (18.6, 5.2, 1.8), "wood", DK, 0.35, jit=0.12)
    for s in (-1, 1): K.beam((s * 6.9, -1.2, 17.0), (s * 4.0, -1.2, 19.9), 0.8, 0.9, col=DK, bev=0); gusset(K, s * 15.8, 23.6, -s, -1, -2.2)
    for s in (-1, 1): K.beam((s * 7.6, -1.6, 17.6), (s * 7.6, -2.9, 19.9), 0.9, 1.0, col=W9, bev=0.12)
    boards_z(K, -6.7, 5.7, 1.7, 19.4, 4, 6.1, 0.9, col=W1, b=0.18, wob=0.04, skip="z-")                         # the leaf, swung in
    for z in (5.0, 16.0): K.box((-0.8, 5.45, z), (11.6, 0.35, 1.0), "metal", IRON, 0.1, skip="y+"); K.stud((4.2, 5.2, z), (0, -1, 0), 0.3, STEEL)
    K.beam((-5.8, 5.45, 5.9), (4.8, 5.45, 15.1), 0.45, 1.1, col=DK, bev=0.12); K.lathe((4.4, 5.6, 10.6), [(0.35, 0), (0.75, 0.8), (0, 1.35)], 6, "metal", BRASS, rot("x", math.pi / 2))
@model("wall_adobe_ob1", fit="xz")
def wall_adobe(K):
    r = K.r; w = [r.uniform(0, 6.28) for _ in range(6)]
    def bulge(x, z):                                                       # hand-laid mud: soft waves, thick at the foot; flat where the next wall meets
        e = min(1, (16 - abs(x)) / 3.0); return e * (0.30 * math.sin(x * 0.45 + w[0] + z * 0.10) + 0.22 * math.sin(z * 0.5 + w[1] + x * 0.21)) + 0.75 * max(0, 1 - z / 5) ** 2
    for s in (-1, 1): K.skin(lambda u, v, s=s: (-16 + 32 * u, s * (2.25 + bulge(-16 + 32 * u, v * 24.8) - 0.9 * max(0, v * 24.8 - 23.4) / 1.4), v * 24.8), 10, 7, "adobe", W1, side=-s)
    for s in (-1, 1): K.poly([(s * 16, -3.0, 0), (s * 16, 3.0, 0), (s * 16, 2.3, 5), (s * 16, 1.9, 24.8), (s * 16, -1.9, 24.8), (s * 16, -2.3, 5)], (s, 0, 0), "adobe")
    def cap(u, v): a = math.pi * v; return (-16.5 + 33 * u, -math.cos(a) * (2.9 + 0.16 * math.sin(u * 17 + w[2])), 24.6 + math.sin(a) * (1.55 + 0.14 * math.sin(u * 23 + w[3])) - (0.0 if 0 < v < 1 else 0.3))
    K.skin(cap, 10, 4, "adobe", W9, uvf=lambda u, v, p: (p[0] / 32, v * 6 / 32))
    for s in (-1, 1): K.poly([cap((s + 1) / 2, q / 4) for q in range(5)], (s, 0, 0), "adobe", W9)
    for x in (-10, 0.4, 10.2):                                              # roof poles, hewn ends
        K.rod((x, 1.0, 22.4 + r.uniform(-0.2, 0.2)), (x + r.uniform(-0.3, 0.3), -6.9 - r.uniform(0, 0.7), 22.2 + r.uniform(-0.2, 0.2)), 1.0, 0.88, 7, "wood", DK, (0, 1), (1.0, 0.86, 0.66)); K.lathe((x, -2.0, 22.35), [(1.7, 0), (1.1, 0.75)], 7, "adobe", W9, rot("x", math.pi / 2))
    for cx, cz, n in ((-7.4, 9.2, 5), (8.4, 4.6, 4)):                       # the coat has fallen off: bricks
        for q in range(n): row = q // 2; K.tile((cx + (q % 2) * 3.7 + (row % 2) * 1.8 + r.uniform(-0.15, 0.15), -2.05 - bulge(cx, cz + row * 1.9), cz + row * 1.9), 3.5, 1.7, 0.55, "adobe", (0.84, 0.70, 0.62), 0.3, YF, 0.10)

# ---- THE CAMP KIT: ground and roof ----------------------------------------------------------------------------------------------
def flags(K, half, top, d, cells, gap=0.35, kind="stone", col=W1):
    """a paved top: slabs of several sizes (cells = x0, y0, x1, y1 on a 0..8 grid), each a little askew"""
    g = 2 * half / 8
    for x0, y0, x1, y1 in cells: K.tile((-half + (x0 + x1) / 2 * g, -half + (y0 + y1) / 2 * g, top - d), (x1 - x0) * g - gap, (y1 - y0) * g - gap, d, kind, col, 0.42, I3, 0.10, 0.12, nz=0.45)
PAVE = [(0, 0, 3, 2), (3, 0, 5, 2), (5, 0, 8, 3), (0, 2, 2, 5), (2, 2, 5, 4), (2, 4, 4, 6), (4, 4, 6, 6), (5, 3, 8, 4), (6, 4, 8, 7), (0, 5, 2, 8), (2, 6, 6, 8), (6, 7, 8, 8)]
@model("foundation_ob1", ao=0.3)
def foundation1(K):
    K.box((0, 0, -1.95), (31.4, 31.4, 5.6), "stone", (0.50, 0.46, 0.42), 0, skip="z-")
    flags(K, 15.7, 1.50, 0.75, PAVE)
    for s in range(4):                                                      # a kerb of long rough blocks, broken joints
        R = rot("z", s * math.pi / 2); x = -16.7; L = [6.4, 8.6, 7.2, 11.2 - 1.9] if s % 2 else [8.0, 6.2, 9.2, 8.1]; k = 31.5 / sum(L)
        for q in L: q *= k; K.box(R @ A((x + q / 2, -15.95, -0.1)), (q - 0.25, 1.5, 3.2), "stone", W1 if K.r.random() < 0.6 else W9, 0.34, R, "y+ z-", 0.10); x += q
        for k in range(3): K.tile(R @ A((-10.4 + 10.6 * k, -15.7, -3.2)), 10.2, 2.9, 0.7, "stone", W9, 0.5, R @ YF, 0.12)
@model("floor_plank_ob1", ao=0.25)
def floor_plank(K):
    r = K.r; y = -16.0; w = [r.uniform(0.85, 1.15) for _ in range(8)]; k = 32 / sum(w)
    for x in (-14, 0, 14): K.box((x, 0, -0.9), (2.4, 31.8, 2.4), "wood", DK, 0.3, skip="z+", jit=0.08)
    for i, q in enumerate(w):                                               # boards of uneven width, some butted over the middle joist
        q *= k; cut = r.choice((-0.1, 0.1, 0)) if i % 2 else None; xe = r.uniform(0, 0.35)
        for a, b in (((-16.0 - xe, 16.0 + xe * 0.6),) if cut is None else ((-16.0 - xe, cut - 0.12), (cut + 0.12, 16.0 + xe * 0.6))):
            K.box(((a + b) / 2, y + q / 2, 0.88 + r.uniform(-0.06, 0.06)), (b - a, q - 0.12, 1.1), "wood", W1, 0.2, skip="z-", jit=0.05, grain=0, band=i % 4 if cut is None else 4 + i % 4, tone=0.12)
        for x in (-14, 14):
            if (i + (x > 0)) % 2: K.stud((x, y + q / 2, 1.42), (0, 0, 1), 0.27, IRON, 0.35)
        y += q
@model("roof_tin_ob1", ao=0.25, rays=0.35)
def roof_tin(K):
    r = K.r; zt = lambda y: 1.0 + (y + 18.5) / 36.5 * 5.5
    for x in (-14, 0, 14): K.beam((x, -18.0, 0.0), (x, 18.0, 5.6), 1.5, 1.8, col=W9, bev=0.25, jit=0.05)
    for y, q in ((-17.6, -0.2), (17.6, 5.4)): K.box((0, y, q + 0.1), (34.4, 1.2, 1.5), "wood", DK, 0.25, jit=0.06)
    RU = A((1.05, 0.66, 0.46))
    for i, (x0, x1, y0, y1, lift, sk) in enumerate(((-18.0, -5.6, -18.5, 17.6, 0.0, 0.0), (5.8, 18.0, -18.5, 17.8, 0.0, -0.006), (-6.4, 6.6, -18.2, 3.2, 0.24, 0.010), (-6.5, 6.4, 1.0, 18.0, 0.62, -0.012))):   # four sheets: the middle row is two lengths, the upper laid over the lower
        n = int((x1 - x0) / 2) * 3
        def f(u, v, x0=x0, x1=x1, y0=y0, y1=y1, lift=lift, sk=sk, i=i):
            x = x0 + (x1 - x0) * u; y = y0 + (y1 - y0) * v; c = max(0, 1 - 6 * v) * max(0, u - 0.6) * (2.0 if i == 1 else 0.4)     # a corner the wind has bent up
            return (x + sk * (y - y0), y, zt(y) + lift * (1 if i < 3 else 1 - 0.55 * v) + 0.40 * math.cos((x + 18) * math.pi) * 0.8 + c)
        def rust(u, v, i=i): e = max(0, 1 - min(u, 1 - u) * 9) * (0.95 if i > 1 else 0.6) + (0.8 if i == 3 and v == 0 else 0); return tuple(A((1, 1, 1)) * (1 - min(1, e)) + RU * min(1, e))        # rust creeps in from each sheet's edges
        K.skin(f, n, 2, "tin", W1, uvf=lambda u, v, p: (p[0] / 32, 1 - (p[1] + 18.5) / 36.8), colf=rust)
    K.box((0.0, 1.0, zt(1.0) + 0.30), (12.7, 0.12, 0.62), "tin", (0.40, 0.32, 0.28), 0, skip="x- x+ y+ z- z+")                          # the lap's dark lip
    K.tile((-9.0, 4.0, zt(4) + 0.42), 7.0, 6.0, 0.18, "metal", RUST, 0.15, rot("x", math.atan2(5.5, 36.5)) @ rot("z", 0.06))              # a riveted patch
    for x, y in ((-14, -14), (0, -14), (14, -14), (-14, 14), (0, 14), (14, 14), (-6, 0), (6.4, 0)): K.stud((x, y, zt(y) + 0.5), (0, -0.15, 1), 0.4, STEEL, 0.6)

@model("claim_post_ob1", fit="xz")
def claim_post(K):
    r = K.r
    for q in range(7): a = q / 7 * math.tau + r.uniform(-0.15, 0.15); K.rock((math.cos(a) * 3.0, math.sin(a) * 3.0, 0.5), (1.55, 1.35, r.uniform(1.1, 1.6)), "stone", W1 if q % 2 else W9, 0.2, 0, -0.5)
    for q in range(4): a = q / 4 * math.tau + 0.5; K.rock((math.cos(a) * 1.6, math.sin(a) * 1.6, 2.2), (1.3, 1.15, 1.0), "stone", W1, 0.2, 0, None)
    K.lathe((0, 0, 0), [(1.25, 0), (1.1, 12), (0.98, 28.3), (0, 30.0)], 8, "wood", W1, jit=0.07, sharp=(2,))                      # the post: a peeled pole, its tip cut to a point
    for z in (6.4, 7.0, 7.6, 25.4, 26.0): K.lathe((0, 0, z), [(1.16, -0.32), (1.42, 0), (1.16, 0.32)], 8, "cloth", (0.86, 0.72, 0.46))      # rope
    K.tile((0, -1.0, 16.2), 4.6, 6.0, 0.6, "wood", W1, 0.18, YF, 0.05); K.tile((0, -1.58, 16.6), 2.6, 2.6, 0.12, "wood", (1.45, 0.62, 0.40), 0.2, YF @ rot("z", math.pi / 4))      # the claim plate and its painted diamond
    K.rod((-0.9, 0, 27.6), (12.0, 0, 26.9), 0.42, 0.30, 6, "wood", DK)
    def flag(u, v): x = 1.0 + u * 10.3; dr = 5.6 + 2.0 * (1 - u) - (1.6 * (1 - abs(2 * v - 1)) * 0); return (x - (1.7 * max(0, u - 0.82) / 0.18) * (1 - abs(2 * v - 1)), 0.75 * math.sin(u * 7.0 + v * 1.4) * (0.3 + 0.7 * v), 26.9 - 0.06 * x - dr * v - 0.3 * math.sin(u * math.pi))
    K.skin(flag, 7, 4, "cloth", W1, uvf=lambda u, v, p: (u * 0.4, v * 0.25), colf=lambda u, v: (0.98, 0.20, 0.11) if v in (0, 0.25, 1.0) else (1.0, 0.74, 0.24))


# ---- THE HOUSE KIT: walls -------------------------------------------------------------------------------------------------------
def plaster_wall(K, op=None, glass=False):
    """timber frame and plaster fields; the timber stands a little proud on both faces"""
    def panel(x0, x1, z0, z1, sk="x- x+ z- z+"): K.box(((x0 + x1) / 2, 0, (z0 + z1) / 2), (x1 - x0, 2.1, z1 - z0), "plaster", W1, 0, skip=sk, tone=0)
    if op:
        x0, x1, z0, z1 = op; panel(-14.2, x0, 1.2, 24.6); panel(x1, 14.2, 1.2, 24.6); panel(x0, x1, z1, 24.6)
        if z0 > 1: panel(x0, x1, 1.2, z0)
    else: panel(-14.2, 14.2, 1.2, 24.6)
    for s in (-1, 1): K.box((s * 14.95, 0, 13), (2.3, 3.0, 23.6), "wood", W9, 0.3, skip="z- z+", jit=0.07)
    K.box((0, 0, 25.0), (32.2, 3.1, 2.0), "wood", W9, 0.32, jit=0.05); K.box((0, 0, 0.8), (32.2, 3.2, 1.6), "wood", DK, 0.3, jit=0.05)
    for s in (-1, 1):                                                        # oak pegs where the beams meet
        for z in (24.9, 0.9): K.stud((s * 14.95, -1.5, z), (0, -1, 0), 0.42, (0.9, 0.62, 0.42)) if z > 1 else None
    if op:
        for x in (x0, x1): K.box((x, 0, (max(z0, 1.6) + z1) / 2), (1.5, 3.1, z1 - max(z0, 1.6)), "wood", DK, 0.25, skip="z- z+", jit=0.05)
        K.box(((x0 + x1) / 2, 0, z1 + 0.75), (x1 - x0 + 3.4, 3.2, 1.7), "wood", DK, 0.3, jit=0.06)
        for s in (-1, 1): K.beam((s * 13.9, 0, 17.6 if not glass else 3.6), (s * (x1 + 1.0), 0, 23.7 if not glass else 9.4), 2.7, 1.3, col=DK, bev=0.2)
@model("wall_frame_ob3", ao=0.3, soft={"plaster": 0.22})
def wall_frame(K):
    plaster_wall(K); K.box((0, 0, 12.8), (1.9, 2.9, 22.6), "wood", W9, 0.28, skip="z- z+", jit=0.05)
    for s in (-1, 1): K.beam((s * 13.8, 0, 2.4), (s * 1.6, 0, 22.8), 2.7, 1.7, col=DK, bev=0.25, jit=0.04); K.box((s * 7.4, 0, 12.6), (12.8, 2.5, 1.3), "wood", W9, 0.2, skip="x- x+", jit=0.05)
@model("wall_doorway_ob3", ao=0.3, soft={"plaster": 0.22})
def wall_doorway(K):
    plaster_wall(K, (-6.05, 6.05, 0, 21.0))
    for s in (-1, 1): K.beam((s * 5.6, 0, 18.0), (s * 3.0, 0, 20.9), 2.2, 0.9, col=W9, bev=0.15); K.box((s * 10.6, 0, 9.4), (7.0, 2.6, 1.2), "wood", W9, 0.2, skip="x- x+", jit=0.05)
@model("wall_windowed_ob3", ao=0.3, soft={"plaster": 0.22})
def wall_windowed(K):
    plaster_wall(K, (-6.05, 6.05, 10, 20), True); window_cross(K, 11.0, 10.2, 19.9, 0.0, glass="plaster")
    K.box((0, -0.45, 9.5), (15.6, 3.7, 1.05), "wood", WL, 0.25, jit=0.05); K.box((0, 0, 4.6), (1.5, 2.7, 7.0), "wood", W9, 0.2, skip="z- z+")
    for s in (-1, 1): K.beam((s * 5.4, -0.9, 7.4), (s * 5.4, -1.9, 9.1), 0.8, 0.7, col=DK, bev=0)
def rubble(K, x0, x1, z0, z1, rows, y, s, d=0.45, lo=4.2, hi=7.6, kind="stone", gap=0.3, b=0.42):
    """a face of fitted stones over a dark core: s = the side it faces"""
    r = K.r; h = (z1 - z0) / rows
    for q in range(rows):
        w = []; t = 0
        while t < x1 - x0: v = r.uniform(lo, hi); w.append(v); t += v
        k = (x1 - x0) / t; x = x0
        for v in w: v *= k; K.tile((x + v / 2, y, z0 + (q + 0.5) * h), v - gap, h - gap, d * r.uniform(0.75, 1.2), kind, W1 if r.random() < 0.55 else W9, b, YF if s < 0 else YB, 0.10, 0.13); x += v
@model("wall_stone_ob3", ao=0.3, rays=0.4)
def wall_stone(K):
    K.box((0, 0, 12), (32.0, 2.9, 24.2), "stone", (0.60, 0.56, 0.50), 0, skip="z- z+")
    for s in (-1, 1): rubble(K, -12.6, 12.6, 0.2, 24.0, 4, s * 1.42, s, 0.5, 6.0, 9.6)
    for s in (-1, 1):
        for q in range(5): w = 4.6 if q % 2 else 3.2; K.box((s * (16.2 - w / 2), 0, 2.4 + q * 4.76), (w, 4.0, 4.56), "stone", W1, 0.36, skip="z- x%s" % ("-" if s > 0 else "+"), jit=0.07)
    x = -16.4
    for w in (7.6, 9.4, 6.9, 8.9): K.box((x + w / 2, 0, 25.0), (w - 0.14, 4.2, 2.0), "stone", WL, 0.4, skip="", jit=0.07); x += w
@model("wall_brick_ob3", ao=0.3, rays=0.45)
def wall_brick(K):
    K.box((0, 0, 12.8), (32.0, 3.1, 22.4), "brick", W1, 0, skip="z- z+", tone=0)
    for x in (-14.6, 14.6): K.box((x, 0, 12.8), (2.8, 3.9, 22.4), "brick", W9, 0.3, skip="z- z+", plain=False)       # piers
    x = -16.0
    for w in (8.4, 7.4, 9.0, 7.2): K.box((x + w / 2, 0, 1.05), (w - 0.12, 4.0, 2.1), "stone", W9, 0.35, skip="z-", jit=0.05); x += w
    for q in range(12):                                                      # a soldier course under the coping
        for s in (-1, 1): K.tile((-12.1 + q * 2.2, s * 1.5, 22.0), 2.0, 3.0, 0.42, "brick", W1, 0.22, (YF if s < 0 else YB) @ I3, 0.05, 0.16)
    x = -16.0
    for w in (10.2, 11.6, 10.2): K.box((x + w / 2, 0, 24.85), (w - 0.12, 4.2, 2.3), "stone", W1, 0.42, skip="z-", jit=0.06); x += w
    for q in range(5): K.tile((K.r.uniform(-11, 11), -1.5, 4.0 + 3.2 * q), 5.6, 2.2, 0.35, "brick", W1, 0.22, YF, 0.05, 0.2)
@model("foundation_ob3", ao=0.3)
def foundation3(K):
    K.box((0, 0, -5.2), (31.2, 31.2, 17.4), "stone", (0.52, 0.48, 0.44), 0, skip="z-")
    flags(K, 15.95, 4.0, 0.6, [(0, 0, 3, 3), (3, 0, 6, 2), (6, 0, 8, 3), (3, 2, 6, 4), (0, 3, 3, 5), (6, 3, 8, 6), (3, 4, 6, 6), (0, 5, 2, 8), (2, 6, 5, 8), (2, 5, 3, 6), (5, 6, 8, 8)])
    for s in range(4):
        F = rot("z", s * math.pi / 2); K.x = (F, A((0, 0, 0)))
        for (z, h, cs) in ((1.5, 4.6, (7.4, 9.2, 6.4, 9.0)), (-3.3, 4.8, (10.4, 8.0, 13.6)), (-8.0, 4.4, (6.6, 9.8, 8.6, 7.0))):
            k = 32.0 / sum(cs); x = -16.0
            for q in cs: q *= k; K.tile((x + q / 2, -15.55, z), q - 0.35, h - 0.3, 0.52, "stone", W1 if K.r.random() < 0.6 else W9, 0.45, YF, 0.08, 0.13); x += q
        K.box((0, -15.4, -12.1), (32.2, 1.4, 3.8), "stone", (0.72, 0.68, 0.62), 0.4, skip="y+ z- x+")
    K.x = None

# ---- THE HOUSE KIT: floors, stairs, roof ------------------------------------------------------------------------------------------
def deck(K, y0, y1, zt, t, n, x=16.0, jx=0.2, below=False, cuts=True):
    r = K.r; w = [r.uniform(0.86, 1.14) for _ in range(n)]; k = (y1 - y0) / sum(w); y = y0
    for i, q in enumerate(w):
        q *= k; e = r.uniform(0, jx); c = r.choice((-5.2, 0.0, 5.6)) if cuts and i % 2 else None
        for a, b in (((-x - e, x + e),) if c is None else ((-x - e, c - 0.1), (c + 0.1, x + e))): K.box(((a + b) / 2, y + q / 2, zt - t / 2 - r.uniform(0, 0.08)), (b - a, q - 0.1, t), "wood", W1, 0.2, skip="" if below else "z-", jit=0.04, grain=0, band=i % 4 if c is None else 4 + i % 4, tone=0.12)
        y += q
@model("floor_ob3", ao=0.25, fit="xy")
def floor3(K):
    deck(K, -15.9, 15.9, 2.04, 1.2, 8)
    for s in (-1, 1): K.box((0, s * 15.3, 0.45), (31.8, 1.1, 0.95), "wood", DK, 0.15, skip="z- z+"); K.box((s * 15.3, 0, 0.45), (1.1, 29.4, 0.95), "wood", DK, 0.15, skip="z- z+ y- y+")
@model("ceiling_ob3", ao=0.3)
def ceiling3(K):
    deck(K, -16, 16, 3.0, 1.0, 8, jx=0.0, below=True, cuts=False)
    for x in (-12, 0, 12): K.box((x, 0, 1.05), (2.3, 31.9, 2.1), "wood", DK, 0.35, skip="z+", jit=0.05)
    for y in (-8, 8): K.box((0, y, 1.25), (30.0, 1.4, 1.5), "wood", DK, 0.2, skip="z+")
@model("stairs_ob3", ao=0.35)
def stairs3(K):
    for i in range(8):                                                        # rises toward the front, 3.5 a step: worn treads with a rounded nose, risers set back
        top = (i + 1) * 3.5; y = 14 - 4 * i; K.box((0, y + 0.15, top - 0.55), (13.4, 4.6, 1.1), "wood", W1, 0.32, skip="x- x+", jit=0.05, grain=0, tone=0.1)
        K.box((0, y + 1.55, top - 2.3), (13.4, 0.5, 2.5), "wood", DK, 0, skip="x- x+ z- z+", grain=0)
    d = A((0, -32.0, 28.0)); L = np.linalg.norm(d); up = norm(np.cross(d, (1, 0, 0)))
    for s in (-1, 1):
        P = [(s * 7.3, 16.1, 0.0), (s * 7.3, 16.1, 3.9), (s * 7.3, -12.2, 28.0), (s * 7.3, -16.1, 28.0), (s * 7.3, -16.1, 23.6), (s * 7.3, 10.9, 0.0)]      # the closed string: one sawn board
        o = A((0.62, 0, 0))
        for e in (-1, 1): K.poly([A(p) + o * e for p in P], (e, 0, 0), "wood", W9, uv=[((p[2] - p[1]) / 45, (6 + (p[1] + p[2]) * 0.16) / 32) for p in P])
        for a, b in zip(P, P[1:] + P[:1]):
            a, b = A(a), A(b); n = np.cross(b - a, (1, 0, 0)); n = n if n @ (a - A((s * 7.3, 0, 14))) > 0 else -n; K.poly([a - o, a + o, b + o, b - o], n, "wood", WL, uv=[(0, 5.4 / 32), (0, 6.6 / 32), (np.linalg.norm(b - a) / 32, 6.6 / 32), (np.linalg.norm(b - a) / 32, 5.4 / 32)])
        K.box((s * 7.0, -15.0, 12.6), (1.9, 2.0, 25.2), "wood", DK, 0.3, skip="z- z+", jit=0.06); K.box((s * 7.0, -3.4, 7.8), (1.5, 1.6, 15.6), "wood", DK, 0.25, skip="z- z+", jit=0.06); K.beam((s * 7.0, -14.4, 2.0), (s * 7.0, -4.0, 13.6), 0.9, 1.3, col=DK, bev=0.2)
    K.box((0, -15.0, 9.0), (12.4, 1.2, 1.7), "wood", DK, 0.2, skip="x- x+"); K.box((0, -15.0, 22.6), (12.4, 1.2, 1.9), "wood", DK, 0.2, skip="x- x+"); K.beam((-6.2, -15.2, 9.6), (6.2, -15.2, 21.8), 0.8, 1.2, col=DK, bev=0.2)
@model("railing_ob3", ao=0.25)
def railing3(K):
    for x in (-15, 0, 15): K.box((x, 0, 5.4), (1.9, 1.9, 10.4) if x else (1.7, 1.7, 10.0), "wood", DK, 0.3, skip="z-", jit=0.04)
    K.box((0, 0, 10.45), (32, 2.0, 1.1), "wood", W1, 0.35, jit=0.03); K.box((0, 0, 1.7), (32, 1.3, 1.0), "wood", W9, 0.2, skip="x- x+")
    for q in range(10):                                                       # turned balusters
        x = (-13.0 + q * 2.75) if q < 5 else (2.0 + (q - 5) * 2.75)
        K.lathe((x, 0, 2.1), [(0.38, 0), (0.62, 2.6), (0.30, 4.6), (0.42, 7.9)], 5, "wood", W1)

def shingles(K, rows, cols, z, y0, y1, x0, x1, keep=None):
    """courses of split shingles, the low edge at +Y: each has its own width, butt line and lift"""
    r = K.r; h = (y1 - y0) / rows; tl = 0.62
    for q in range(rows):
        yb = y1 - q * h; w = [r.uniform(0.75, 1.25) for _ in range(cols)]; k = (x1 - x0) / sum(w); x = x0
        for i, v in enumerate(w):
            v *= k; a, b = x, x + v; x += v; j = r.uniform(-0.35, 0.25) if q else r.uniform(-0.2, 0); lf = r.uniform(-0.08, 0.10); c = mul(W1, r.uniform(0.86, 1.12)); yt = yb - h - 0.5; yt = max(yt, y0)
            sh = r.randrange(8); V = lambda y: (sh * 4 + 4 * (y - yt) / max(0.1, yb + j - yt) * 0.98) / 32; uo = r.uniform(0, 32); n = norm((0, 0.13, 1)); p = [(a + 0.05, yt, z), (b - 0.05, yt, z), (b - 0.05, yb + j, z + tl + lf), (a + 0.05, yb + j, z + tl + lf)]
            if keep: p = keep(p)
            if not p: continue
            K.add("shingle", p, [n] * len(p), [((t[0] + uo) / 32, V(t[1])) for t in p], c, [t for m in range(1, len(p) - 1) for t in (0, m, m + 1)])
            if len(p) == 4: K.add("shingle", [p[3], p[2], A(p[2]) - (0, 0.05, tl + 0.12), A(p[3]) - (0, 0.05, tl + 0.12)], [(0, 1, 0.3)] * 4, [((t[0] + uo) / 32, (sh * 4 + 3.3 + m * 0.5) / 32) for t, m in ((p[3], 0), (p[2], 0), (p[2], 1), (p[3], 1))], mul(c, 0.62), [0, 1, 2, 0, 2, 3])
@model("roof_panel_ob3", ao=0.15, rays=0.25)
def roof_panel(K):
    K.box((0, 0, 0.62), (31.6, 32.4, 0.4), "wood", DK, 0, skip="x- x+")
    for x in (-10.4, 0, 10.4): K.box((x, 0, 0.3), (1.5, 32.0, 0.6), "wood", W9, 0.15, skip="z+")                          # rafters, seen from the room
    shingles(K, 7, 6, 0.85, -16.3, 16.3, -15.4, 15.4)
    for s in (-1, 1): K.box((s * 15.6, 0, 1.0), (0.8, 32.6, 1.8), "wood", W9, 0.2, jit=0.03)                              # barge boards
def roof_tri(K, sg):
    pts = [(-16, 16), (16, 16), (16 * sg, -16)]; K.poly([(x, y, 0.0) for x, y in pts], (0, 0, -1), "shingle", W9); inside = lambda p: p[0] * sg >= -p[1] - 1e-6
    def clip(p):                                                             # keep the part inside the diagonal
        out = []; f = lambda t: t[0] * sg + t[1]
        for m in range(len(p)):
            a, b = A(p[m]), A(p[(m + 1) % len(p)]); fa, fb = f(a), f(b)
            if fa >= 0: out.append(a)
            if (fa >= 0) != (fb >= 0): out.append(a + (b - a) * fa / (fa - fb))
        return out if len(out) > 2 else None
    shingles(K, 7, 6, 1.0, -16, 16, -16, 16, clip)
    for m in range(3):
        a, b = pts[m], pts[(m + 1) % 3]; n = (b[1] - a[1], a[0] - b[0], 0); c = A((sg * 5.3, 5.3, 0)); n = n if np.dot(n, A((a[0], a[1], 0)) - c) > 0 else mul(n, -1); K.poly([(a[0], a[1], 0), (b[0], b[1], 0), (b[0], b[1], 1.55), (a[0], a[1], 1.55)], n, "shingle", (0.7, 0.62, 0.58), uv=[(0, 0.02), (1, 0.02), (1, 0.1), (0, 0.1)])
@model("roof_tri_l_ob3", ao=0.15, rays=0.25)
def roof_tri_l(K): roof_tri(K, 1)
@model("roof_tri_r_ob3", ao=0.15, rays=0.25)
def roof_tri_r(K): roof_tri(K, -1)
@model("gable_ob3", ao=0.2)
def gable3(K):
    r = K.r; H = lambda x: 16 - abs(x); w = [r.uniform(0.85, 1.15) for _ in range(9)]; k = 30.0 / sum(w); x = -15.0
    for q in w:                                                               # upright boards cut to the slope, both faces
        a, b = x, x + q * k; x = b; o = r.uniform(-0.1, 0.1); u = r.uniform(0, 32); bd = r.randrange(4) * 4 + 2; m = mul(W1, r.uniform(0.9, 1.1)); top = [(a, H(a) - 0.4), (b, H(b) - 0.4)]
        if a < 0 < b: top.insert(1, (0.0, 15.6))
        for s in (-1, 1): p = [(b, s * 1.0 + o, 0.6), (a, s * 1.0 + o, 0.6)] + [(t[0], s * 1.0 + o, t[1]) for t in top]; K.poly(p, (0, s, 0), "wood", m, uv=[((t[2] + u) / 32, (bd + (t[0] - (a + b) / 2) * 1.05) / 32) for t in p])
    for s in (-1, 1): K.beam((s * 15.2, 0, 0.75), (-s * 0.35, 0, 15.6), 3.0, 1.5, col=DK, bev=0.25, up=(s, 0, 1))       # rakes
    K.box((0, 0, 0.8), (31.0, 3.0, 1.6), "wood", W9, 0.3, jit=0.03); K.box((0, 0, 11.4), (8.0, 2.8, 1.3), "wood", DK, 0.2, skip="x- x+")
    for s in (-1, 1): K.box((s * 5.2, 0, 5.6), (1.4, 2.6, 8.4), "wood", DK, 0.2, skip="z- z+")
    for s in (-1, 1): K.box((0, s * 1.35, 7.0), (5.2, 0.7, 4.6), "wood", (0.24, 0.21, 0.19), 0, skip="y%s" % ("+" if s < 0 else "-"))              # the loft vent and its slats
    for q in range(4): K.box((0, -1.75, 5.4 + q * 1.08), (5.2, 0.24, 1.1), "wood", W9, 0, rot("x", 0.5), skip="x- x+")
    K.box((0, -1.9, 9.6), (6.6, 0.9, 0.8), "wood", W1, 0.15); K.box((0, -1.9, 4.5), (6.6, 0.9, 0.7), "wood", W1, 0.15)

# ---- THE HOUSE KIT: openings and trim -----------------------------------------------------------------------------------------------
@model("door_frame_ob4", ao=0.3)
def door_frame(K):
    for s in (-1, 1): K.box((s * 6.1, 0, 10.4), (1.05, 3.0, 20.4), "wood", DK, 0.2, skip="z- z+", jit=0.03); K.box((s * 6.35, -1.62, 10.4), (1.1, 0.55, 20.4), "wood", W9, 0.14, skip="z- y+"); K.box((s * 6.1, -1.55, 1.1), (1.7, 0.75, 2.2), "wood", W1, 0.18, skip="z- y+")
    K.box((0, 0, 20.5), (13.3, 3.0, 1.1), "wood", DK, 0.2, jit=0.03); K.box((0, -1.6, 20.2), (13.9, 0.7, 1.7), "wood", W9, 0.18, skip="y+"); K.box((0, -0.15, 21.35), (14.4, 3.7, 0.5), "wood", WL, 0.16)
    K.box((0, 0, 0.21), (12.7, 3.4, 0.42), "stone", W9, 0.14, skip="z-", jit=0.02)
    for z in (3.5, 16.5): K.rod((-5.5, 0.6, z - 1.1), (-5.5, 0.6, z + 1.1), 0.36, None, 5, "metal", IRON); K.tile((-5.6, 0.0, z), 1.6, 1.9, 0.12, "metal", IRON, 0.08, frame((1, 0, 0))[:, [1, 2, 0]])
@model("door_leaf_ob4", ao=0.25)
def door_leaf(K):
    r = K.r; x = 0.03; w = [2.55, 2.95, 2.6, 2.84]
    for q in w: K.box((x + q / 2, 0, 9.9), (q - 0.05, 1.0, 19.6), "wood", W1, 0.2, jit=0.03, grain=2, tone=0.12); x += q
    for z in (3.9, 16.1):                                                     # long strap hinges, forged to a leaf at the end
        for s in (-1, 1):
            F = YF if s < 0 else YB; K.tile((4.2, s * 0.5, z), 8.0, 1.15, 0.24, "metal", IRON, 0.12, F); K.tile((8.7, s * 0.5, z), 1.5, 1.5, 0.24, "metal", IRON, 0.14, F @ rot("z", math.pi / 4))
            for xx in (1.4, 4.4, 7.4): K.stud((xx, s * 0.72, z), (0, s, 0), 0.26, STEEL)
    K.beam((1.0, -0.62, 5.0), (9.9, -0.62, 15.0), 0.4, 1.3, col=DK, bev=0.12); K.beam((1.0, 0.62, 5.0), (9.9, 0.62, 15.0), 0.4, 1.3, col=DK, bev=0.12)
    for s in (-1, 1):
        K.tile((9.5, s * 0.48, 10.1), 1.5, 2.6, 0.2, "metal", IRON, 0.14, YF if s < 0 else YB); ring = [(9.5 + math.sin(a) * 0.85, s * (0.86 + 0.12 * (1 - math.cos(a))), 9.6 + math.cos(a) * 0.85) for a in [t / 7 * math.tau for t in range(8)]]; K.tube(ring, 0.17, 4, "metal", BRASS)
@model("window_ob3", ao=0.3)
def window3(K):
    window_cross(K, 10.0, 0.9, 10.2, 0.0, glass="plaster")
    for s in (-1, 1): K.box((s * 5.4, 0, 5.5), (1.3, 2.6, 9.4), "wood", W9, 0.22, skip="z- z+", jit=0.03)
    K.box((0, -0.1, 10.35), (12.6, 2.9, 1.3), "wood", W9, 0.25, jit=0.04); K.box((0, -0.35, 0.55), (13.0, 3.5, 1.1), "wood", WL, 0.25, jit=0.04)
    for s in (-1, 1): shutter(K, s * 8.5, 5.5, 5.0, 9.4, -0.95, rot("z", s * 0.33), (1.12, 0.52, 0.36), 4)
@model("column_ob3", ao=0.3)
def column3(K):
    K.box((0, 0, 0.8), (5, 5, 1.6), "stone", W9, 0.35, skip="z-", jit=0.03); K.box((0, 0, 25.15), (5, 5, 1.7), "stone", W1, 0.35, jit=0.03)
    K.lathe((0, 0, 1.6), [(2.3, 0), (2.45, 0.5), (2.2, 1.0), (1.75, 1.3), (1.82, 6), (1.52, 19.6), (1.95, 20.0), (1.6, 20.5), (2.3, 21.9), (2.4, 22.8)], 10, "stone", W1, sharp=(3, 5))
@model("beam_ob3", ao=0.2)
def beam3(K):
    K.box((0, 0, 1.5), (32, 2.9, 3), "wood", W1, 0.42, jit=0.06, tone=0.02)
    for x in (-12, 0, 12): K.tile((x, -1.42, 1.5), 1.5, 1.9, 0.2, "wood", (0.40, 0.38, 0.38), 0.14, YF); K.tile((x, 1.42, 1.5), 1.5, 1.9, 0.2, "wood", (0.40, 0.38, 0.38), 0.14, YB)
@model("arch_ob3", ao=0.3, rays=0.45)
def arch3(K):
    for s in (-1, 1):
        K.box((s * 12.2, 0, 1.0), (8.6, 4.7, 2.0), "stone", W9, 0.35, skip="z-", jit=0.03)
        for q in range(3): K.box((s * (12.0 - (q % 2) * 0.12), 0, 4.0 + q * 4.0), (8.0 + (q % 2) * 0.2, 4.0, 4.15), "stone", W1 if q % 2 else W9, 0.36, skip="z-", jit=0.05)
    n = 9; cz = 14.0; ri, ro = 6.6, 9.9                                        # wedge stones round the head, the key stone proud
    for q in range(n):
        a0, a1 = math.pi * q / n + 0.02, math.pi * (q + 1) / n - 0.02; e = 2.45 if q == n // 2 else 2.15; oo = ro + (0.7 if q == n // 2 else (0.3 if q % 2 else 0)); m = mul(W1, K.r.uniform(0.88, 1.1)); c = [(-math.cos(a) * rr, cz + math.sin(a) * rr) for a, rr in ((a0, ri), (a1, ri), (a1, oo), (a0, oo))]
        rc = K.rect("stone", 3.4, 3.4)
        for s in (-1, 1): K.poly([(x, s * e, z) for x, z in c], (0, s, 0), "stone", m, uv=[((rc[0] + 1 + u) / 32, (rc[1] + 1 + v) / 32) for u, v in ((0, 0), (3.2, 0), (3.6, 3.4), (0, 3.4))])
        K.poly([(c[0][0], -e, c[0][1]), (c[1][0], -e, c[1][1]), (c[1][0], e, c[1][1]), (c[0][0], e, c[0][1])], (math.cos((a0 + a1) / 2), 0, -math.sin((a0 + a1) / 2)), "stone", mul(m, 0.9))
    for s in (-1, 1):                                                        # the shoulders beside the arch, and the coping
        for q in range(2): x0 = 16.0; xi = (9.4, 6.6)[q]; K.box((s * (x0 + xi) / 2, 0, 17.2 + q * 4.0 - 0.3), (x0 - xi, 3.9, 4.3), "stone", W9 if q else W1, 0.3, skip="", jit=0.03)
    x = -16.5
    for w in (8.8, 7.7, 7.7, 8.8): K.box((x + w / 2, 0, 24.75), (w - 0.12, 4.3, 2.5), "stone", W1, 0.4, jit=0.05); x += w
@model("chimney_ob3", ao=0.3)
def chimney3(K):
    K.box((0, 0, 8.4), (6.6, 6.6, 16.8), "brick", W1, 0.12, skip="z- z+", plain=False, tone=0); K.box((0, 0, 0.8), (7.6, 7.6, 1.6), "stone", W9, 0.3, skip="z-", jit=0.04)
    for z, w in ((15.6, 7.3), (16.9, 8.0)): K.box((0, 0, z), (w, w, 1.3), "brick", W9, 0.2, skip="", plain=False)
    K.box((0, 0, 18.3), (8.2, 8.2, 1.5), "stone", W1, 0.35, jit=0.05)
    for x, y, h, q in ((-1.7, 0.2, 2.4, 1.25), (1.7, -0.3, 1.9, 1.15)): K.lathe((x, y, 19.0), [(q, 0), (q * 0.88, h * 0.75), (q * 1.12, h * 0.8), (q * 1.12, h), (q * 0.7, h), (q * 0.6, h - 1.0), (0, h - 1.0)], 8, "brick", (1.15, 0.95, 0.85), sharp=(3, 4), cols=[(1.1, 0.9, 0.8)] * 5 + [(0.2, 0.17, 0.16)] * 2)
    for q in range(6): s = K.r.choice((0, 1, 2, 3)); K.x = (rot("z", s * math.pi / 2), A((0, 0, 0))); K.tile((K.r.uniform(-1.4, 1.4), -3.26, 3.4 + q * 2.0), 3.0, 1.5, 0.3, "brick", W1, 0.2, YF, 0.05, 0.2)
    K.x = None

# ---- STORAGE, STATIONS, MACHINES ---------------------------------------------------------------------------------------------------
@model("fence_ob1", ao=0.3)
def fence1(K):
    r = K.r
    for x in (-15, 0, 15): K.lathe((x, 0, -0.02), [(1.0, 0), (0.86, 6), (0.80, 10.9), (0, 12.4)], 7, "wood", W1, jit=0.09, sharp=(2,))      # peeled posts, axed to a point
    for z, w in ((4.2, 1.9), (8.6, 1.7)):
        for a, b in ((-16.0, 0.05), (-0.05, 16.0)): K.box(((a + b) / 2, -1.15, z + r.uniform(-0.12, 0.12)), (b - a, 0.8, w), "wood", W1, 0.22, rot("y", 0) , jit=0.10, grain=0, tone=0.12)      # split rails, one bay each
        for x in (-15, 0, 15):
            for d in (-0.5, 0.5) if x == 0 else (0,): K.stud((x + d, -1.55, z), (0, -1, 0), 0.32, IRON)
    for x in (-15, 0, 15): K.lathe((x, 0, 6.4), [(0.95, -0.55), (1.2, 0), (0.95, 0.55)], 7, "wood", (1.2, 1.0, 0.66))                      # a turn of rope
@model("chest_ob1", ao=0.35, fit="yz")
def chest1(K):
    r = K.r
    for s in (-1, 1):
        z = 0.7
        for q in (2.0, 2.2, 2.0): K.box((0, s * 4.1, z + q / 2), (13.4, 0.9, q - 0.05), "wood", W1, 0.18, skip="y%s" % ("-" if s > 0 else "+"), jit=0.04, tone=0.12); K.box((s * 6.5, 0, z + q / 2), (0.9, 7.4, q - 0.05), "wood", W1, 0.18, skip="y- y+ x%s" % ("-" if s > 0 else "+"), jit=0.03); z += q
        for y in (-3.9, 3.9): K.box((s * 6.5, y, 3.5), (1.5, 1.5, 6.9), "wood", DK, 0.25, skip="z+", jit=0.03); K.lathe((s * 6.4, y * 0.98, -0.02), [(0.5, 0), (0.95, 0.4), (0.7, 0.8)], 6, "wood", DK)
    K.box((0, 0, 6.95), (14.0, 9.2, 0.7), "wood", DK, 0.2, jit=0.03)                                                    # the lid's rim
    n = 6; R = 4.55; hz = 3.9
    for q in range(n):                                                         # the lid: staves round a barrel top
        a0, a1 = math.pi * q / n, math.pi * (q + 1) / n; m = mul(W1, r.uniform(0.9, 1.1)); p0, p1 = (-math.cos(a0) * R, 7.2 + math.sin(a0) * hz), (-math.cos(a1) * R, 7.2 + math.sin(a1) * hz); bd = (q % 4) * 4; u = r.uniform(0, 20)
        for x0, x1 in ((-7.0, 7.0),): K.add("wood", [(x0, p0[0], p0[1]), (x1, p0[0], p0[1]), (x1, p1[0], p1[1]), (x0, p1[0], p1[1])], [norm((0, -math.cos(a) * 1, math.sin(a))) for a in (a0 * 0.7 + a1 * 0.3, a0 * 0.7 + a1 * 0.3, a0 * 0.3 + a1 * 0.7, a0 * 0.3 + a1 * 0.7)], [((x0 + u) / 32, (bd + 0.3) / 32), ((x1 + u) / 32, (bd + 0.3) / 32), ((x1 + u) / 32, (bd + 3.7) / 32), ((x0 + u) / 32, (bd + 3.7) / 32)], m, [0, 1, 2, 0, 2, 3])
    for s in (-1, 1): K.poly([(s * 7.0, -math.cos(math.pi * q / n) * R, 7.2 + math.sin(math.pi * q / n) * hz) for q in range(n + 1)], (s, 0, 0), "wood", W9, uv=[((5 - math.cos(math.pi * q / n) * R) / 32, (0.3 + math.sin(math.pi * q / n) * 3.4) / 32) for q in range(n + 1)])
    for x in (-5.0, 5.0):                                                       # iron bands over the lid and down the front
        P, Nn, U, I = [], [], [], []
        for q in range(n + 1):
            a = math.pi * q / n
            for d in (-0.6, 0.6): P.append((x + d, -math.cos(a) * (R + 0.2), 7.2 + math.sin(a) * (hz + 0.22))); Nn.append((0, -math.cos(a), math.sin(a))); U.append(((8 + d) / 32, -(3.5 + q * 1.7) / 32))
            if q: I += [2 * q - 2, 2 * q - 1, 2 * q + 1, 2 * q - 2, 2 * q + 1, 2 * q]
        K.add("metal", P, Nn, U, IRON, I)
        for s in (-1, 1):
            K.tile((x, s * 4.5, 3.6), 1.2, 6.4, 0.22, "metal", IRON, 0.12, YF if s < 0 else YB)
            for z in (1.2, 5.6): K.stud((x, s * 4.7, z), (0, s, 0), 0.32, STEEL)
        for a in (0.55, 1.57, 2.6): K.stud((x, -math.cos(a) * (R + 0.2), 7.2 + math.sin(a) * (hz + 0.2)), (0, -math.cos(a), math.sin(a)), 0.32, STEEL)
    K.tile((0, -4.55, 6.2), 2.4, 3.0, 0.4, "metal", BRASS, 0.2, YF); K.tile((0, -4.9, 7.6), 1.5, 2.2, 0.35, "metal", BRASS, 0.15, YF); K.stud((0, -4.95, 5.9), (0, -1, 0), 0.4, BLACK, 0.1)
    for s in (-1, 1): K.tube([(s * 7.05, -1.6, 4.9), (s * 7.15, -1.4, 3.9), (s * 7.2, 0, 3.4), (s * 7.15, 1.4, 3.9), (s * 7.05, 1.6, 4.9)], 0.26, 5, "metal", IRON)
def crate(K, c, s, a=0.0, col=W1, lid=True):
    R = rot("z", a); c = A(c, float); w, d, h = s; K.box(c + (0, 0, h / 2), (w - 0.5, d - 0.5, h - 0.2), "wood", W9, 0, R, skip="z-")
    for sx in (-1, 1):
        for sy in (-1, 1): K.box(c + R @ A((sx * (w / 2 - 0.35), sy * (d / 2 - 0.35), h / 2)), (0.75, 0.75, h), "wood", DK, 0.12, R, skip="z-")
    for z in (0.45, h - 0.4):
        for s_ in (-1, 1): K.box(c + R @ A((0, s_ * (d / 2 - 0.12), z)), (w - 1.2, 0.35, 0.8), "wood", col, 0, R, skip="x- x+ y%s" % ("-" if s_ > 0 else "+")); K.box(c + R @ A((s_ * (w / 2 - 0.12), 0, z)), (0.35, d - 1.2, 0.8), "wood", col, 0, R, skip="y- y+ x%s" % ("-" if s_ > 0 else "+"))
@model("workbench_ob1", ao=0.4)
def workbench1(K):
    r = K.r; y = -7.4
    for q in (3.6, 3.9, 3.5, 3.6): K.box((r.uniform(-0.1, 0.1), y + q / 2, 11.3), (30.0, q - 0.06, 1.9), "wood", W1, 0.28, jit=0.07, grain=0, tone=0.12); y += q       # a thick worn top
    for x in (-12.6, 12.6):
        for yy in (-5.4, 5.6): K.box((x, yy, 5.2), (2.3, 2.3, 10.4), "wood", W9, 0.35, skip="z- z+", jit=0.09)
        K.box((x, 0, 2.6), (1.5, 9.0, 1.7), "wood", DK, 0.22, skip="y- y+"); K.beam((x * 0.98, 5.2, 4.0), (x * 0.70, 5.2, 10.2), 0.9, 1.2, col=DK, bev=0.15)
    K.box((0, -5.7, 9.3), (23.2, 1.0, 2.0), "wood", DK, 0.2, skip="x- x+", jit=0.05)                                       # the apron
    for q in range(3): K.box((0, -3.6 + q * 3.5, 3.7), (24.6, 3.3, 0.7), "wood", W1, 0.15, jit=0.05, grain=0, tone=0.12)          # the lower shelf
    crate(K, (-7.2, 0.4, 4.05), (6.2, 5.0, 4.0), 0.12); K.lathe((6.6, 0.8, 4.05), [(1.7, 0), (2.1, 1.7), (1.75, 3.6), (1.4, 3.6), (1.3, 3.0), (0, 3.0)], 8, "metal", IRON, cols=[IRON] * 4 + [(0.2, 0.2, 0.2)] * 2); K.rod((2.0, 1.4, 4.7), (11.8, 3.0, 4.7), 0.75, 0.7, 6, "wood", W9)
    for z, h in ((9.4, 2.4), (12.2, 2.5)): K.box((0, 7.5, z + 0.3), (29.6, 0.8, h), "wood", W1, 0.2, jit=0.05, grain=0)     # the back board
    K.box((-11.0, -6.2, 12.9), (4.6, 3.0, 1.4), "metal", (0.50, 0.62, 0.72), 0.25); K.box((-11.0, -7.7, 12.6), (5.0, 0.9, 2.6), "metal", (0.50, 0.62, 0.72), 0.2); K.box((-11.0, -5.0, 13.2), (5.0, 0.8, 1.5), "metal", (0.50, 0.62, 0.72), 0.2)      # the vice
    K.rod((-11.0, -8.4, 12.4), (-11.0, -6.0, 12.4), 0.38, None, 6, "metal", STEEL); K.rod((-13.0, -8.35, 12.4), (-9.0, -8.35, 12.4), 0.2, None, 5, "metal", STEEL)
    b = [(1.8, -1.6), (10.6, 0.2), (10.4, 1.3), (1.4, 0.8)]; K.poly([(x, yy, 12.42) for x, yy in b], (0, 0, 1), "metal", STEEL, uv=[(x * 0.8 / 32, -(4 + yy) / 32) for x, yy in b]); K.box((0.3, -0.7, 12.75), (2.6, 2.4, 1.0), "wood", DK, 0.3, rot("z", 0.2))       # a hand saw
    K.beam((-4.4, 1.0, 12.7), (-3.2, -4.6, 12.7), 0.7, 0.7, col=W9, bev=0.15); K.box((-4.5, 1.6, 13.0), (3.1, 1.3, 1.3), "metal", IRON, 0.25, rot("z", 0.2))                       # a hammer
    K.beam((13.0, -5.5, 12.6), (13.0, 2.5, 12.6), 1.8, 0.5, col=(1.2, 0.95, 0.5), bev=0.08); K.lathe((8.0, 4.8, 12.25), [(0.9, 0), (1.0, 1.65), (0.8, 1.65), (0.75, 1.1), (0, 1.1)], 8, "metal", RUST, cols=[RUST] * 3 + [(0.25, 0.2, 0.18)] * 2)
    for q in range(3): a = q * 2.1; K.rod((8.0 + math.cos(a) * 0.3, 4.8 + math.sin(a) * 0.3, 12.6), (8.0 + math.cos(a) * 0.8, 4.8 + math.sin(a) * 0.8, 13.9), 0.18, 0.12, 4, "wood", (1.3, 1.1, 0.7))
    for x, h, m in ((-7.0, 3.6, IRON), (-4.6, 3.0, STEEL), (4.0, 3.4, IRON)): K.beam((x, 6.95, 13.2), (x, 6.95, 13.2 - h), 0.35, 0.55, "metal", m, 0.08); K.stud((x, 7.0, 13.2), (0, -1, 0), 0.4, BRASS)
    for x in (-13, -6, 6, 13): K.stud((x, -7.42, 11.4), (0, -1, 0), 0.42, IRON)
@model("cot_ob1", ao=0.3)
def cot1(K):
    r = K.r
    for x in (-5, 5): K.rod((x, -12.5, 4.5), (x, 12.5, 4.5), 0.66, 0.62, 7, "wood", W1, end=(1.2, 1.05, 0.8))
    for y in (-10.6, 0, 10.6):
        for s in (-1, 1): K.beam((-5.0 * s, y - 0.5 * s, -0.4), (5.0 * s, y - 0.5 * s, 4.4), 0.8, 1.0, col=DK, bev=0.14)
    K.skin(lambda u, v: (-5.45 + 10.9 * u, -11.9 + 23.8 * v, 5.15 - 0.75 * math.sin(u * math.pi) * (0.55 + 0.45 * math.sin(v * math.pi)) + 0.0), 6, 6, "cloth", (0.82, 0.74, 0.56), uvf=lambda u, v, p: (p[1] / 32, p[0] / 32))
    for x in (-1, 1): K.skin(lambda u, v, x=x: (x * (5.45 + 0.12 * math.sin(v * math.pi)), -11.9 + 23.8 * u, 5.15 - 1.5 * v - 0.2 * math.sin(u * 28) * v), 8, 1, "cloth", (0.70, 0.62, 0.46), uvf=lambda u, v, p: (p[1] / 32, p[2] / 32), side=x)      # the canvas turned over the poles
    def quilt(u, v): a = (u - 0.5) * 2; y = -4.5 + 15.6 * v; fold = 0.16 * math.sin(v * 21 + a * 2) + 0.12 * math.sin(v * 9 + a * 5); e = max(0, abs(a) - 0.72) / 0.28; return (a * 5.25 + (0.4 * a * e), y, 6.55 + fold * (1 - e) + 0.35 * math.cos(a * 1.5) - 2.3 * e ** 1.4 - (0.5 if v > 0.98 else 0))
    K.skin(quilt, 10, 9, "cloth", W1, uvf=lambda u, v, p: (p[1] / 32, u * 11 / 32), colf=lambda u, v: (0.98, 0.86, 0.62) if round(v * 9) in (0, 1, 5) else ((0.86, 0.30, 0.20) if round(v * 9) % 2 else (0.72, 0.22, 0.17)))        # a striped wool blanket, turned down at the top
    K.rock((0, -8.7, 6.0), (4.0, 2.2, 1.30), "cloth", (1.0, 0.98, 0.92), 0.05, 1, -0.6)
    K.rod((-4.4, 10.9, 6.9), (4.4, 10.9, 6.9), 1.0, None, 7, "cloth", (0.62, 0.66, 0.44), end=(0.5, 0.52, 0.36)); [K.lathe((x, 10.9, 6.9), [(1.04, -0.2), (1.14, 0), (1.04, 0.2)], 7, "cloth", (0.45, 0.33, 0.22), rot("y", math.pi / 2)) for x in (-2.4, 2.4)]                     # a bed roll
@model("signboard_ob1", ao=0.3)
def signboard1(K):
    r = K.r
    for x in (-5, 5): K.lathe((x, 0.1, 0), [(0.75, 0), (0.62, 15.0), (0, 16.0)], 7, "wood", W1, jit=0.08, sharp=(1,))
    z = 8.2
    for q, e in ((2.0, 0.0), (2.2, 0.35), (2.05, 0.1)): K.box((r.uniform(-0.1, 0.1), -0.85, z + q / 2), (12.6 + e, 0.8, q - 0.08), "wood", W1, 0.2, jit=0.07, grain=0, tone=0.12); z += q
    K.beam((-6.6, -0.6, 14.9), (0.1, -0.6, 16.0 - 0.5), 2.0, 0.4, col=DK, bev=0.1); K.beam((6.35, -0.6, 14.9), (-0.1, -0.6, 15.5), 2.0, 0.4, col=DK, bev=0.1)      # a little roof
    for x, zz, w, h, a, c in ((-3.7, 11.6, 2.8, 3.6, 0.06, (1.45, 1.40, 1.25)), (0.1, 11.0, 2.9, 3.0, -0.08, (1.40, 1.25, 0.95)), (3.8, 11.7, 2.6, 3.4, 0.05, (0.72, 1.05, 1.25))):
        F = YF @ rot("z", a); K.tile((x, -1.27, zz), w, h, 0.10, "wood", c, 0.06, F, 0.05); K.stud((x, -1.36, zz + h / 2 - 0.35), (0, -1, 0), 0.24, (1.5, 0.5, 0.4))
        for q in range(3): K.poly([A((x, -1.40, zz + 0.4 - q * 0.62)) + F @ A((sx * w * (0.36 if q < 2 else 0.2) - (0 if q < 2 else w * 0.12), sy * 0.12, 0)) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))], (0, -1, 0), "wood", (0.35, 0.30, 0.28))
    K.rod((0, -0.9, 14.9), (0, -1.5, 14.6), 0.16, None, 4, "metal", IRON, (0, 0)); K.lathe((0, -1.25, 13.95), [(0.25, 0.8), (0.75, 0.25), (0.72, 0.1), (0.35, 0.0), (0, -0.2)], 7, "metal", BRASS, cols=[IRON, IRON, IRON, BRASS, BRASS])
    for x in (-5, 5):
        for zz in (9.2, 13.4): K.stud((x, -1.3, zz), (0, -1, 0), 0.32, IRON)

def ring_stones(K, r0, z, h, n, c, d=2.6, mouth=None, col=W1, kind="stone", th=0.6, off=0.0, b=0.42):
    """a ring of dressed stones round a body: tiles that face outward"""
    for q in range(n):
        a = (q + off) / n * math.tau
        if mouth and abs(math.atan2(math.sin(a + math.pi / 2), math.cos(a + math.pi / 2))) < mouth: continue
        w = 2 * r0 * math.tan(math.pi / n) - 0.22; o = A((math.cos(a), math.sin(a), 0)); F = np.stack([A((-math.sin(a), math.cos(a), 0)), A((0, 0, 1.0)), o], 1); K.tile(A(c) + o * (r0 - th * 0.4) + (0, 0, z), w, h - 0.2, th * K.r.uniform(0.8, 1.25), kind, W1 if K.r.random() < 0.6 else W9, b, F, 0.10, 0.14)
FIRE1, FIRE2 = (3.2, 1.35, 0.45), (3.4, 2.4, 0.9)
@model("furnace_ob1", ao=0.42)
def furnace1(K):
    K.minb = 1.3; r = K.r; C = (0, 2.0, 0)
    K.lathe(C, [(11.4, -0.5), (11.4, 0.5), (10.6, 1.2), (10.0, 5), (9.4, 10), (8.7, 15), (7.8, 20), (6.6, 22.0), (0, 22.0)], 12, "stone", (0.55, 0.50, 0.46), sharp=(7,))
    for q, (z, h, n, rr) in enumerate(((3.2, 4.6, 9, 10.35), (7.9, 4.6, 9, 9.85), (12.5, 4.4, 8, 9.35), (16.8, 4.0, 8, 8.6), (20.4, 3.0, 7, 7.7))): ring_stones(K, rr, z, h, n, C, mouth=0.42 if q < 2 else None, off=0.5 * (q % 2) + (0.0 if q < 2 else 0.25), th=0.9)
    K.box((0, -8.4, 5.2), (7.0, 4.4, 10.6), "stone", (0.20, 0.17, 0.16), 0, skip="z- y+")                                                         # the throat
    for s in (-1, 1):
        for q in range(2): K.box((s * 4.9, -9.0, 1.9 + q * 3.3), (2.9, 4.0, 3.2), "stone", W1 if (q + s) % 2 else W9, 0.32, jit=0.08, skip="y+")
    for q in range(5): a = math.pi * (q + 0.5) / 5; K.box((-math.cos(a) * 4.9, -9.1, 7.3 + math.sin(a) * 4.3), (3.0, 4.2, 2.6), "stone", WL if q == 2 else W1, 0.32, rot("y", -(math.pi / 2 - a)) , jit=0.05, skip="y+")
    for x, y, z, s, c in ((-1.6, -10.4, 1.0, 1.3, FIRE1), (0.4, -10.9, 0.9, 1.4, FIRE2), (2.0, -10.3, 1.0, 1.2, FIRE1), (0.1, -10.0, 2.0, 1.2, FIRE2), (-0.9, -11.2, 0.5, 0.9, (0.3, 0.26, 0.25)), (1.6, -11.3, 0.5, 0.8, (0.3, 0.26, 0.25))): K.rock((x, y, z), (s, s, s * 0.8), "stone", c, 0.2, 0, None)
    for x in (-2.0, -0.7, 0.7, 2.0): K.box((x, -11.2, 1.5), (0.35, 0.35, 3.0), "stone", (0.3, 0.3, 0.33), 0, skip="z- z+")
    K.box((0, -12.2, 0.3), (9.0, 3.6, 1.4), "stone", W9, 0.35, jit=0.08, skip="z-")                                                                    # the hearth sill
    K.x = (rot("z", -0.9), A((4.6, -11.2, 0))); K.box((2.6, 0, 5.0), (4.9, 0.55, 6.6), "stone", (0.42, 0.42, 0.46), 0.15); [K.box((2.2, -0.35, z), (4.0, 0.25, 0.7), "stone", (0.62, 0.62, 0.68), 0.06) for z in (3.0, 7.0)]; K.x = None      # the iron door, open
    K.lathe((0, 2, 22.0), [(5.4, 0), (5.6, 1.1), (4.0, 1.7), (3.3, 2.6), (3.0, 10.4), (3.4, 10.6), (3.4, 11.2), (2.4, 11.2), (0, 10.4)], 10, "stone", (0.42, 0.43, 0.47), sharp=(1, 5, 6, 7), cols=[(0.5, 0.5, 0.54)] * 3 + [(0.42, 0.43, 0.47)] * 4 + [(0.15, 0.14, 0.14)] * 2)
    for z in (26.4, 29.6): K.lathe((0, 2, z), [(3.2, -0.35), (3.6, 0), (3.2, 0.35)], 10, "stone", (0.6, 0.6, 0.65))
    for a in (0.4, 2.5, 4.6): K.box((math.cos(a) * 3.0, 2 + math.sin(a) * 3.0, 33.4), (0.4, 0.4, 1.6), "stone", (0.4, 0.4, 0.44), 0, skip="z- z+")
    K.lathe((0, 2, 33.9), [(4.4, 0), (4.3, 0.25), (0, 1.0)], 10, "stone", (0.45, 0.46, 0.5), sharp=(1,))                                                           # its rain cap
    K.x = (rot("z", -0.35), A((12.0, -5.4, 0)))                                                                                                          # bellows on a trestle
    for s in (-1, 1): K.box((s * 1.7, 0, 1.4), (0.8, 2.6, 3.4), "stone", (0.62, 0.45, 0.32), 0.12, skip="z-")
    for z, rx in ((3.3, 1.0), (6.0, 1.0)): K.poly([(-2.2, -3.0, z), (2.2, -3.0, z), (2.6, 0, z), (0.6, 4.6, z * 0.5 + 2.3), (-0.6, 4.6, z * 0.5 + 2.3), (-2.6, 0, z)], (0, 0, 1 if z > 5 else -1), "stone", (0.80, 0.58, 0.40))
    for z0 in (3.3, 4.2, 5.1):
        ow = [(-2.2, -3.0), (2.2, -3.0), (2.6, 0), (0.5, 4.6), (-0.5, 4.6), (-2.6, 0), (-2.2, -3.0)]; P = [(x * k, y * k if y < 2 else y, (z if y < 2 else 4.6)) for z, k in ((z0, 1.0), (z0 + 0.45, 0.80), (z0 + 0.9, 1.0)) for x, y in ow]; K.add("stone", P, [norm((p[0], p[1], 0)) for p in P], [((p[0] + p[1]) / 32, p[2] / 32) for p in P], (0.62, 0.30, 0.22), [t for j in range(2) for i in range(6) for t in (j * 7 + i, j * 7 + i + 1, j * 7 + i + 8, j * 7 + i, j * 7 + i + 8, j * 7 + i + 7)])
    K.beam((0, -4.4, 6.6), (0, -2.4, 6.1), 0.6, 0.5, "stone", (0.6, 0.44, 0.3), 0.1); K.x = None; K.rod((10.6, -1.2, 4.5), (8.0, 1.4, 4.7), 0.55, 0.4, 6, "stone", (0.5, 0.5, 0.55), (0, 0))
    K.lathe((-13.0, -4, -0.3), [(2.7, 0), (2.3, 1.2), (2.35, 4.6), (0, 4.6)], 8, "stone", (0.60, 0.44, 0.30), sharp=(2,), jit=0.05, cols=[(0.5, 0.36, 0.26)] * 3 + [(0.95, 0.74, 0.5)])                       # the anvil on its block
    I_ = (0.55, 0.57, 0.62); K.box((-13, -4, 4.8), (3.4, 2.6, 1.0), "stone", I_, 0.25); K.box((-13, -4, 5.7), (1.9, 1.5, 1.2), "stone", I_, 0.15, skip="z- z+"); K.box((-12.8, -4, 6.8), (4.2, 2.2, 1.4), "stone", (0.72, 0.74, 0.80), 0.2); K.lathe((-14.8, -4, 6.95), [(0.65, 0), (0.0, 2.0)], 6, "stone", (0.68, 0.7, 0.76), rot("y", -math.pi / 2))
@model("kiln_ob1", ao=0.38)
def kiln1(K):
    r = K.r; prof = [(12.6, 0), (12.6, 1.6), (11.6, 2.2), (11.2, 5.0), (10.2, 9.0), (8.4, 12.6), (5.9, 15.2), (3.4, 16.6)]
    K.lathe((0, 0, 0), prof, 14, "adobe", (1.0, 0.92, 0.84), jit=0.02, sharp=(1,)); K.lathe((0, 0, 16.2), [(3.6, 0), (3.2, 1.2), (2.4, 1.8), (2.1, 4.6), (2.7, 5.0), (2.6, 5.8), (1.5, 5.8), (1.4, 4.6), (0, 4.6)], 9, "adobe", (0.95, 0.80, 0.68), sharp=(5, 6), cols=[(0.95, 0.80, 0.68)] * 6 + [(0.2, 0.16, 0.14)] * 3)
    for z, rr, n, k in ((1.0, 12.75, 11, 0.0), (6.6, 10.95, 10, 0.4)): ring_stones(K, rr, z, 1.9 if k else 2.1, n, (0, 0, 0), kind="adobe", mouth=0.36, th=0.55, off=k, b=0.3)
    for q in range(16):                                                         # bare bricks where the mud has cracked off
        a = r.uniform(0.2, 2.9) if q % 2 else r.uniform(3.3, 6.1); t = r.uniform(0.18, 0.8); z = 2.6 + t * 11; k = [i for i in range(len(prof) - 1) if prof[i][1] <= z <= prof[i + 1][1]][0]; p, n_ = prof[k], prof[k + 1]; f = (z - p[1]) / (n_[1] - p[1]); rr = p[0] + (n_[0] - p[0]) * f; o = norm((math.cos(a) * (n_[1] - p[1]), math.sin(a) * (n_[1] - p[1]), p[0] - n_[0])); rt = A((-math.sin(a), math.cos(a), 0)); F = np.stack([rt, np.cross(o, rt), o], 1)
        if abs(math.atan2(math.sin(a + math.pi / 2), math.cos(a + math.pi / 2))) < 0.5 and z < 9: continue
        K.tile(A((math.cos(a) * rr, math.sin(a) * rr, z)) - o * 0.15, 3.0, 1.5, 0.5, "adobe", (0.88, 0.62, 0.50), 0.25, F, 0.08, 0.16)
    K.box((0, -10.9, 3.6), (5.4, 3.4, 7.2), "adobe", (0.16, 0.12, 0.10), 0, skip="z- y+")
    for s in (-1, 1):
        for q in range(3): K.box((s * 3.6, -11.6, 1.0 + q * 1.75), (2.4, 3.0, 1.68), "adobe", (0.92, 0.70, 0.56), 0.22, jit=0.05, skip="y+")
    for q in range(6): a = math.pi * (q + 0.5) / 6; K.box((-math.cos(a) * 3.6, -11.6, 5.4 + math.sin(a) * 3.5), (1.9, 3.1, 2.2), "adobe", (0.96, 0.74, 0.58), 0.2, rot("y", -(math.pi / 2 - a)), jit=0.03, skip="y+")
    for x, y, z, s, c in ((-1.2, -12.0, 0.7, 1.1, FIRE1), (0.4, -12.3, 0.6, 1.1, FIRE2), (1.5, -11.9, 0.7, 1.0, FIRE1), (0.1, -11.6, 1.6, 0.9, FIRE2)): K.rock((x, y, z), (s, s, s * 0.8), "adobe", c, 0.2, 0, None)
    for q in range(9): lv = q // 3; K.box((9.6 + (q % 3) * 1.0 * (1 if lv % 2 else 0) + (q % 3) * 0.0 + (0 if lv % 2 else 1.4), -9.4 + (q % 3) * 2.0 * (0 if lv % 2 else 1) - (0 if lv % 2 == 0 else -2.0), 0.85 + lv * 1.7), (4.6, 1.8, 1.6) if lv % 2 == 0 else (0.95, 5.6, 1.6), "adobe", (0.95, 0.66, 0.52), 0.18, rot("z", 0.1), jit=0.05, tone=0.14)      # fired bricks, stacked crosswise
@model("dynamo_ob1", ao=0.38)
def dynamo1(K):
    K.minb = 1.3; r = K.r; X = rot("y", math.pi / 2)
    K.box((0, 0, 1.2), (22, 16, 2.4), "metal", (0.80, 0.82, 0.84), 0.35, skip="z-")
    for s in (-1, 1): K.box((1.5, s * 5.2, 3.0), (18.6, 1.9, 1.3), "metal", (0.40, 0.52, 0.50), 0.25)                               # rails
    for x in (-9.6, 9.6):
        for y in (-6.8, 6.8): K.stud((x, y, 2.38), (0, 0, 1), 0.8, IRON, 0.8)
    K.lathe((-4.6, 0, 7.6), [(0, 0), (1.6, 0), (3.4, 0.5), (4.4, 1.2), (4.4, 2.2), (4.75, 2.3), (4.75, 3.2), (4.4, 3.3), (4.4, 9.0), (4.75, 9.1), (4.75, 10.0), (4.4, 10.1), (4.4, 11.0), (3.2, 11.8), (1.6, 12.2), (0, 12.2)], 11, "metal", (0.42, 0.58, 0.56), X, cols=[IRON] * 2 + [(0.42, 0.58, 0.56)] * 3 + [COPPER] * 2 + [(0.42, 0.58, 0.56)] * 2 + [COPPER] * 2 + [(0.42, 0.58, 0.56)] * 2 + [IRON] * 3)       # the drum and its copper bands
    for q in range(10): a = q / 10 * math.tau; K.box((1.5, math.cos(a) * 4.55, 7.6 + math.sin(a) * 4.55), (5.0, 0.5, 0.5), "metal", (0.34, 0.46, 0.45), 0, rot("x", a), skip="x- x+ z-")    # cooling ribs
    for x in (-2.6, 5.4):
        for s in (-1, 1): K.box((x, s * 3.7, 4.6), (1.6, 2.6, 2.6), "metal", (0.36, 0.48, 0.47), 0.25, skip="z-")
    K.rod((7.4, 0, 7.6), (12.9, 0, 7.6), 0.75, None, 7, "metal", STEEL)
    K.lathe((11.0, 0, 7.6), [(4.6, 0.0), (5.4, 0.0), (5.6, 0.5), (5.4, 1.5), (4.6, 1.5), (4.6, 0.0)], 12, "metal", (0.86, 0.34, 0.26), X, sharp=(1, 3, 4)); K.lathe((10.8, 0, 7.6), [(0, 0), (1.5, 0), (1.5, 1.9), (0, 1.9)], 8, "metal", IRON, X, sharp=(1, 2))
    for q in range(5): a = q / 5 * math.tau + 0.3; K.beam((11.75, math.cos(a) * 1.2, 7.6 + math.sin(a) * 1.2), (11.75, math.cos(a) * 4.8, 7.6 + math.sin(a) * 4.8), 0.5, 0.9, "metal", (0.86, 0.34, 0.26), 0, up=(1, 0, 0), skip="x- x+")
    for s in (-1, 1):                                                            # the spark rods: ribbed insulators, a copper ball on top
        K.lathe((-9.2, s * 4.4, 2.3), [(1.7, 0), (1.7, 0.8), (0.8, 1.0), (1.5, 1.7), (0.8, 2.2), (1.35, 2.9), (0.7, 3.4), (1.2, 4.0), (0.5, 4.5), (0.42, 4.6), (0.36, 11.6), (1.1, 12.0), (1.45, 13.0), (1.1, 14.2), (0, 15.0)], 7, "metal", STEEL, cols=[IRON] * 2 + [(1.6, 1.5, 1.35)] * 6 + [COPPER] * 7)
        K.tube([(-4.4, s * 1.5, 7.6), (-6.4, s * 2.6, 6.0), (-7.8, s * 3.8, 6.2), (-8.9, s * 4.3, 7.2)], 0.28, 5, "metal", COPPER)
    K.box((5.0, -6.4, 4.4), (1.2, 0.9, 5.0), "metal", IRON, 0.12, skip="z-"); K.box((5.0, -6.8, 9.8), (7.0, 1.6, 6.6), "metal", (0.42, 0.58, 0.56), 0.4)                                             # the gauge board
    for x, z, rr, a in ((3.4, 10.6, 1.45, 0.7), (6.7, 10.6, 1.45, -0.6)): K.lathe((x, -7.55, z), [(rr, 0), (rr, 0.35), (rr * 0.8, 0.4), (0, 0.4)], 8, "metal", BRASS, rot("x", math.pi / 2), sharp=(1, 2), cols=[BRASS, BRASS, (1.8, 1.75, 1.6), (1.8, 1.75, 1.6)]); K.beam((x, -8.0, z), (x + math.sin(a) * rr * 0.7, -8.0, z + math.cos(a) * rr * 0.7), 0.1, 0.2, "metal", (1.1, 0.25, 0.2), 0, skip="x-")
    for x in (3.4, 5.0, 6.6): K.lathe((x, -7.55, 7.9), [(0.42, 0), (0.36, 0.5), (0, 0.6)], 6, "metal", (1.5, 0.5, 0.4) if x < 4 else BRASS, rot("x", math.pi / 2))
    K.lathe((1.0, 6.1, 5.0), [(0, 0), (2.7, 0), (2.7, 0.5), (1.4, 0.6), (1.4, 3.0), (2.7, 3.1), (2.7, 3.6), (0, 3.6)], 9, "metal", (1.1, 0.80, 0.55), rot("y", math.pi / 2) , sharp=(1, 2, 5, 6), cols=[(1.1, 0.80, 0.55)] * 3 + [(0.34, 0.34, 0.36)] * 2 + [(1.1, 0.80, 0.55)] * 3)     # a cable reel
@model("pc_terminal_ob1", ao=0.33)
def pc1(K):
    CR, CR2 = (1.32, 1.22, 1.02), (0.98, 0.90, 0.74); Y = rot("x", math.pi / 2)
    K.box((0, 0.2, 0.7), (11.4, 9.4, 1.4), "metal", (0.42, 0.42, 0.45), 0.25, skip="z-"); K.box((0, 0, 5.3), (12, 9.8, 7.8), "metal", CR, 0.55, tone=0.02)
    for q in range(4): K.box((-1.4, -4.95, 2.6 + q * 0.95), (6.6, 0.35, 0.34), "metal", (0.32, 0.32, 0.34), 0, skip="y+ x- x+")
    K.tile((3.9, -4.88, 4.0), 2.6, 3.4, 0.2, "metal", CR2, 0.15, YF); K.tile((3.9, -5.05, 4.9), 1.8, 0.35, 0.1, "metal", (0.25, 0.25, 0.27), 0.05, YF)
    P = A([(-5.6, -5.0, 9.0), (5.6, -5.0, 9.0), (5.6, -8.0, 9.4), (-5.6, -8.0, 9.4)]); Q = P + (0, 0, 1.2); Q[2:, 2] -= 0.5                       # the sloped key shelf
    K.poly(P, (0, 0, -1), "metal", CR2); K.poly(Q, (0, -0.2, 1), "metal", CR2); K.poly([P[3], P[2], Q[2], Q[3]], (0, -1, 0), "metal", CR2); K.poly([P[0], P[3], Q[3], Q[0]], (-1, 0, 0), "metal", CR2); K.poly([P[1], P[2], Q[2], Q[1]], (1, 0, 0), "metal", CR2)
    for q in range(3):
        for k in range(6 if q else 1): w = 1.35 if q else 5.4; K.tile((-4.1 + k * 1.62 if q else -0.4, -7.35 + q * 0.85, 9.83 + q * 0.10), w, 0.72, 0.36, "metal", (0.52, 0.52, 0.56) if (k + q) % 5 else (1.5, 0.62, 0.42), 0.12, I3, tone=0.04)
    K.lathe((4.9, -6.4, 9.95), [(0.6, 0), (0.55, 0.35), (0.42, 0.55), (0, 0.8)], 7, "metal", (1.5, 0.45, 0.36))
    K.box((0, 0.8, 14.4), (11.8, 8.4, 8.6), "metal", CR, 1.0, tone=0.02); K.box((0, 3.6, 14.0), (8.6, 2.8, 6.2), "metal", CR2, 0.5, skip="y-")           # the monitor and the tube behind
    for a, b, w, h in (((-4.9, 14.4), 0, 1.3, 7.4), ((4.9, 14.4), 0, 1.3, 7.4), ((0, 17.6), 0, 8.6, 1.2), ((0, 11.2), 0, 8.6, 1.2)): K.box((a[0], -3.75, a[1]), (w, 1.1, h), "metal", CR2, 0.25, skip="y+", tone=0)
    K.skin(lambda u, v: (-4.35 + 8.7 * u, -3.65 - 0.45 * math.sin(u * math.pi) * math.sin(v * math.pi), 11.7 + 5.4 * v), 4, 4, "metal", W1, uvf=lambda u, v, p: ((10 + u) / 32, -(10 + v) / 32), colf=lambda u, v: (0.16 + 0.12 * v, 0.46 + 0.22 * v, 0.50 + 0.18 * v))
    for q, w in ((0, 5.6), (1, 3.4), (2, 4.6)): K.poly([(-3.4, -4.12, 16.1 - q * 1.05), (-3.4 + w, -4.12, 16.1 - q * 1.05), (-3.4 + w, -4.12, 16.5 - q * 1.05), (-3.4, -4.12, 16.5 - q * 1.05)], (0, -1, 0), "metal", (0.9, 1.75, 1.5))
    K.stud((4.9, -4.3, 11.9), (0, -1, 0), 0.32, (0.9, 1.9, 0.7)); [K.box((-6.0, 0.6 + q * 1.1, 15.4), (0.3, 0.5, 4.0), "metal", (0.36, 0.34, 0.32), 0, skip="x+") for q in range(4)]
    K.lathe((4.4, 3.0, 18.5), [(0.9, 0), (0.7, 0.5), (0.2, 0.7), (0.13, 7.0), (0.5, 7.2), (0.55, 7.7), (0, 8.1)], 6, "metal", IRON, cols=[IRON] * 4 + [(1.5, 0.45, 0.36)] * 3)
    K.lathe((-3.4, 2.4, 18.6), [(0.3, 0), (0.3, 1.0), (1.4, 1.9), (2.0, 3.0)], 9, "metal", STEEL, rot("x", 0.5) @ rot("y", -0.4))                                      # a small dish
    K.tube([(5.6, 3.6, 12.0), (6.6, 3.8, 9.0), (6.3, 3.4, 5.0), (6.5, 2.6, 0.4)], 0.28, 5, "metal", (0.28, 0.28, 0.3)); [K.stud((x, -4.9, z), (0, -1, 0), 0.3, IRON) for x in (-5.3, 5.3) for z in (2.2, 8.4)]
@model("cooler_ob1", ao=0.33)
def cooler1(K):
    W, W2 = (1.42, 1.44, 1.40), (1.50, 1.52, 1.48); T_ = (0.44, 0.92, 0.92)
    for x in (-5.4, 5.4):
        for y in (-4.4, 4.4): K.lathe((x, y, 0), [(0.9, 0), (0.6, 0.4), (0.6, 1.4)], 6, "metal", IRON)
    K.box((0, 0.3, 10.4), (13.8, 11.2, 18.8), "metal", W, 1.5, tone=0)
    for z, h in ((14.0, 10.8), (4.6, 7.0)): K.box((0, -5.6, z), (13.0, 1.7, h), "metal", W2, 0.55, skip="y+", tone=0.02); K.box((0, -6.45, z + h / 2 - 1.6), (11.6, 0.2, 0.7), "metal", T_, 0, skip="y+")
    for z, h in ((13.4, 4.6), (5.4, 2.8)): K.tube([(4.9, -6.4, z + h / 2), (4.9, -7.7, z + h / 2 - 0.5), (4.9, -7.7, z - h / 2 + 0.5), (4.9, -6.4, z - h / 2)], 0.42, 6, "metal", STEEL)
    for z in (18.6, 9.6, 7.3): K.rod((-6.5, -6.5, z - 0.6), (-6.5, -6.5, z + 0.6), 0.45, None, 6, "metal", STEEL)
    K.tile((-1.2, -6.4, 14.2), 3.6, 3.6, 0.2, "metal", T_, 0.3, YF @ rot("z", math.pi / 4)); K.rock((-1.2, -6.65, 13.9), (1.0, 0.3, 1.0), "metal", (1.7, 0.42, 0.55), 0.04, 0, None); K.beam((-1.2, -6.75, 14.7), (-0.4, -6.75, 15.6), 0.2, 0.35, "metal", (0.5, 1.1, 0.5), 0)      # a berry badge
    K.box((0, 0.4, 20.3), (12.4, 9.8, 1.1), "metal", (0.42, 0.44, 0.47), 0.25)                                                                       # the cooler unit: fins and a coil
    for q in range(8): K.box((-4.9 + q * 1.4, 0.4, 21.2), (0.35, 8.6, 1.1), "metal", COPPER, 0, skip="z-", tone=0.03)
    K.tube([(-5.6, -4.4, 21.2), (5.6, -4.4, 21.2), (6.1, -3.6, 21.2), (6.1, 4.0, 21.2), (5.2, 5.2, 21.0), (5.2, 5.9, 18.0), (5.2, 6.0, 4.0)], 0.32, 5, "metal", COPPER)
    for q in range(5): K.box((-0.6, 5.95, 3.4 + q * 1.3), (9.0, 0.3, 0.5), "metal", (0.36, 0.36, 0.4), 0, skip="y-")
    K.box((5.6, -6.5, 18.2), (1.3, 0.3, 0.9), "metal", (0.5, 1.7, 0.8), 0.08, skip="y+"); [K.stud((x, -6.45, z), (0, -1, 0), 0.3, STEEL) for x in (-5.6, 5.8) for z in (1.9,)]
@model("radio_ob1", ao=0.3)
def radio1(K):
    Y = rot("x", math.pi / 2); crate(K, (0, 0, 0), (10.0, 7.6, 3.2)); K.box((0, 0, 6.7), (8.8, 5.4, 6.8), "wood", (1.05, 0.72, 0.50), 0.7, tone=0, band=1); K.box((0, -2.65, 6.6), (7.8, 0.5, 5.6), "wood", (1.22, 0.98, 0.72), 0.2, skip="y+")
    K.lathe((-1.7, -2.85, 6.4), [(2.0, 0), (2.0, 0.35), (1.7, 0.4), (1.5, 0.15), (0, 0.45)], 12, "metal", BRASS, Y, sharp=(1, 2, 3), cols=[BRASS] * 3 + [(0.42, 0.34, 0.28)] * 2)                                            # the speaker
    for q in range(4): K.box((-1.7, -3.3, 5.3 + q * 0.75), (2 * math.sqrt(max(0.1, 1.6 ** 2 - (q * 0.75 - 1.1) ** 2)), 0.2, 0.26), "metal", BRASS, 0, skip="y+")
    K.tile((2.3, -2.88, 8.0), 2.6, 1.6, 0.2, "metal", (1.75, 1.6, 1.15), 0.12, YF); K.beam((2.0, -3.12, 7.4), (2.5, -3.12, 8.6), 0.08, 0.16, "metal", (1.4, 0.3, 0.25), 0)
    for x, z, rr in ((1.5, 5.4, 0.72), (3.2, 5.4, 0.72)): K.lathe((x, -2.85, z), [(rr, 0), (rr * 0.85, 0.75), (0, 0.8)], 8, "metal", IRON, Y, sharp=(1,)); K.beam((x, -3.68, z), (x + 0.3, -3.68, z + 0.5), 0.06, 0.16, "metal", STEEL, 0)
    K.tube([(-2.6, 0, 9.9), (-2.5, 0, 11.2), (0, 0, 11.7), (2.0, 0, 11.2), (2.1, 0, 9.9)], 0.35, 6, "wood", DK)
    K.lathe((3.5, 1.0, 10.0), [(0.5, 0), (0.45, 0.6), (0.2, 0.7), (0.16, 4.0), (0.1, 4.0), (0.08, 8.0), (0.32, 8.1), (0, 8.6)], 6, "metal", STEEL, rot("y", 0.16) @ rot("x", -0.1), cols=[IRON] * 2 + [STEEL] * 4 + [(1.4, 0.4, 0.3)] * 2)
    for x in (-3.9, 3.9): K.tile((x, -2.95, 9.4), 1.0, 1.0, 0.15, "metal", BRASS, 0.1, YF); K.tile((x, -2.95, 3.9), 1.0, 1.0, 0.15, "metal", BRASS, 0.1, YF)
@model("berry_plot_ob1", ao=0.33)
def berry_plot1(K):
    r = K.r; L1, L2 = (0.62, 0.92, 0.46), (0.48, 0.76, 0.38)
    for s in (-1, 1): K.box((0, s * 7.45, 1.25), (24.2, 1.2, 2.5), "wood", W1, 0.25, jit=0.06, skip="z-"); K.box((s * 11.5, 0, 1.25), (1.2, 13.8, 2.5), "wood", W9, 0.25, jit=0.06, skip="z- y- y+")
    for x in (-11.5, 11.5):
        for y in (-7.45, 7.45): K.lathe((x, y, 0), [(0.95, 0), (0.9, 2.8), (0, 3.3)], 6, "wood", DK, sharp=(1,))
    K.skin(lambda u, v: (-11.0 + 22 * u, -6.9 + 13.8 * v, 1.75 + 0.62 * math.sin((v * 2 + 0.25) * math.tau - math.pi) * min(1, 8 * min(u, 1 - u)) + 0.12 * math.sin(u * 31 + v * 7)), 9, 9, "wood", (0.42, 0.30, 0.24), uvf=lambda u, v, p: (p[0] / 32, (4.5 + v * 3) / 32))                      # raked rows
    for i in range(3):
        for j in range(2):
            x, y = -7.2 + i * 7.1 + r.uniform(-0.4, 0.4), -3.45 + j * 6.9; h = r.uniform(4.4, 5.6)
            K.rod((x + 0.9, y + 0.5, 1.5), (x + 1.0, y + 0.6, 7.4), 0.2, None, 4, "wood", (1.2, 1.0, 0.7), (0, 1)); a0 = r.uniform(0, 6)
            for k in range(7):                                                 # a berry bush: bent leaves round the stake
                a = a0 + k / 7 * math.tau; up = 0.55 + 0.45 * (k % 2); L = r.uniform(2.3, 3.1); d = A((math.cos(a), math.sin(a), 0)); w = A((-math.sin(a), math.cos(a), 0)) * 0.95; b = A((x, y, 1.9 + (k % 2) * 1.3)); m = b + d * L * 0.55 + (0, 0, 1.5 * up + 0.4); t = b + d * L * 1.05 + (0, 0, 1.0 * up); c = mul(L1 if k % 2 else L2, r.uniform(0.9, 1.15))
                K.add("wood", [b, m + w, t, m - w, m + (0, 0, -0.35)], [norm(d * 0.4 + (0, 0, 1) + w * 0.5 * s) for s in (0, 1, 0, -1, 0)], [(3 / 32, 2 / 32), (4 / 32, 3 / 32), (5 / 32, 2 / 32), (4 / 32, 1 / 32), (4 / 32, 2 / 32)], [mul(c, 0.7), c, mul(c, 1.15), c, mul(c, 0.8)], [0, 4, 1, 4, 2, 1, 0, 3, 4, 4, 3, 2])
            for k in range(3): a = a0 + 0.4 + k * 2.1; K.rock((x + math.cos(a) * 1.9, y + math.sin(a) * 1.9, 3.3 + 0.7 * (k % 2)), (0.62, 0.62, 0.7), "wood", [(1.5, 0.36, 0.46), (0.62, 0.62, 1.7), (1.6, 0.9, 0.3)][(i + j) % 3], 0.03, 0, None)
    K.lathe((13.0, -5.8, 0), [(1.5, 0), (1.5, 0.2), (1.35, 3.6), (1.45, 3.8), (1.2, 3.8), (1.1, 3.2), (0, 3.2)], 9, "metal", (0.70, 0.95, 1.0), sharp=(1, 3, 4), cols=[(0.70, 0.95, 1.0)] * 5 + [(0.3, 0.42, 0.5)] * 2); K.tube([(13.0, -7.0, 1.0), (13.0, -7.7, 2.6), (13.0, -8.0, 4.2)], [0.35, 0.25, 0.45], 5, "metal", (0.70, 0.95, 1.0)); K.tube([(13.0, -4.5, 1.2), (13.0, -3.4, 2.6), (13.0, -4.4, 4.6), (13.0, -6.2, 5.0), (13.0, -6.9, 3.8)], 0.2, 4, "metal", (0.70, 0.95, 1.0))        # a watering can
@model("sawmill_ob1", ao=0.38, fit="xyz")
def sawmill1(K):
    K.minb = 1.25; r = K.r; X = rot("y", math.pi / 2); Y = rot("x", math.pi / 2)
    for y, w in ((-3.2, 3.2), (3.2, 3.2)): K.box((0, y, 8.2), (34, w, 1.3), "wood", W1, 0.25, jit=0.06, grain=0)                                                          # the bed, slotted for the blade
    for y in (-0.95, 0.95): K.box((0, y, 8.95), (34, 0.5, 0.35), "metal", STEEL, 0.06, skip="z-")
    for x in (-15, -5, 5, 15):
        for s in (-1, 1): K.beam((x, s * 4.6, 0), (x, s * 3.6, 7.8), 1.7, 1.7, col=W9, bev=0.28, up=(1, 0, 0), jit=0.05)
        K.box((x, 0, 3.0), (1.0, 7.6, 1.3), "wood", DK, 0.18, skip="y- y+")
    for s in (-1, 1): K.beam((-14.6, s * 4.2, 1.2), (-5.4, s * 4.0, 6.8), 0.8, 1.2, col=DK, bev=0.15); K.beam((14.6, s * 4.2, 1.2), (5.4, s * 4.0, 6.8), 0.8, 1.2, col=DK, bev=0.15)
    n = 20; P, Nn, I = [(0, -0.16, 9), (0, 0.16, 9)], [(0, -1, 0), (0, 1, 0)], []                                                                       # the blade: hooked teeth
    for q in range(n * 2): a = -q / (n * 2) * math.tau + (0.10 if q % 2 else 0); rr = 6.45 if q % 2 == 0 else 5.5; P += [(math.cos(a) * rr, -0.16, 9 + math.sin(a) * rr), (math.cos(a) * rr, 0.16, 9 + math.sin(a) * rr)]; Nn += [(0, -1, 0), (0, 1, 0)]; k = (q + 1) % (n * 2); I += [0, 2 + 2 * q, 2 + 2 * k, 1, 3 + 2 * q, 3 + 2 * k]
    K.add("metal", P, Nn, [((8 + p[0]) / 32, -(8 + p[2] - 9) / 32) for p in P], (1.35, 1.38, 1.42), I); K.lathe((0, 1.0, 9), [(0, 0), (0.7, 0), (0.9, 0.3), (1.7, 0.7), (1.7, 1.3), (0.9, 1.7), (0.7, 2.0), (0, 2.0)], 9, "metal", IRON, Y)
    def hood(u, v): a = math.pi * (0.16 + 0.68 * u); return (-math.cos(a) * 7.0, (v - 0.5) * 2.4, 8.4 + math.sin(a) * 7.0)
    K.skin(hood, 8, 1, "metal", (1.25, 0.62, 0.36), uvf=lambda u, v, p: ((8 + v * 2.4) / 32, -(3 + u * 14) / 32), side=-1)
    for s in (-1, 1): K.skin(lambda u, v, s=s: (hood(u, 0.5)[0] * (1 - 0.18 * v), s * 1.2, 8.4 + (hood(u, 0.5)[2] - 8.4) * (1 - 0.18 * v)), 8, 1, "metal", (1.05, 0.52, 0.32), uvf=lambda u, v, p: ((8 + v) / 32, -(3 + u * 10) / 32), side=s)
    K.beam((0, 2.8, 8.8), (0, 2.8, 15.0), 0.9, 0.9, "metal", IRON, 0.12); K.beam((0, 3.0, 14.9), (0, 0, 15.1), 0.9, 0.6, "metal", IRON, 0.1)
    K.lathe((-16.2, 0, 11.1), [(0, 0), (2.4, 0), (2.55, 0.1), (2.6, 11.4), (0, 11.4)], 11, "wood", (0.52, 0.42, 0.36), X, jit=0.05, sharp=(1, 2, 3), cols=[(1.25, 1.0, 0.70)] * 2 + [(0.60, 0.48, 0.40)] * 2 + [(1.25, 1.0, 0.70)])                                                       # the log on its carriage
    for x in (-13.4, -7.8): K.box((x, 0, 8.9), (1.1, 6.0, 0.6), "metal", IRON, 0.1); [K.beam((x, s * 2.75, 8.9), (x, s * 2.1, 12.4), 0.5, 0.7, "metal", IRON, 0.08) for s in (-1, 1)]
    for q in range(6): K.box((11.6 + r.uniform(-0.3, 0.3), -1.9 + (q % 2) * 3.8, 9.25 + (q // 2) * 0.85), (9.4, 3.6, 0.8), "wood", WL, 0.12, rot("z", r.uniform(-0.03, 0.03)), jit=0.04, grain=0, tone=0.14)       # sawn boards
    K.box((0, 6.6, 5.6), (7.0, 3.2, 4.6), "metal", (0.42, 0.58, 0.56), 0.45); K.box((0, 6.6, 3.0), (8.0, 3.6, 0.9), "metal", IRON, 0.15); K.lathe((3.5, 6.6, 5.8), [(1.8, 0), (1.8, 0.5), (1.3, 0.6), (1.3, 1.2), (1.8, 1.3), (1.8, 1.8), (0, 1.8)], 9, "metal", IRON, X, sharp=(1, 5))                                                       # the motor and its pulley
    for q in range(4): K.box((-2.4 + q * 1.5, 6.6, 7.95), (0.5, 2.6, 0.7), "metal", (0.34, 0.47, 0.46), 0, skip="z-")
    K.tube([(4.4, 6.0, 7.2), (3.2, 3.6, 8.6), (1.8, 1.6, 9.9)], 0.28, 4, "metal", BLACK); K.lathe((-3.5, 8.0, 7.4), [(0.5, 0), (0.4, 0.4), (0, 0.6)], 6, "metal", (1.5, 0.4, 0.3), Y @ rot("x", math.pi))
    K.lathe((-0.6, -5.4, -0.2), [(4.0, 0), (2.6, 0.75), (1.2, 1.5), (0, 1.8)], 9, "wood", (1.45, 1.25, 0.86), jit=0.16, sq=(1, 0.75))                                                       # sawdust
@model("crusher_ob1", ao=0.4)
def crusher1(K):
    K.minb = 2.0; r = K.r; Y = rot("x", math.pi / 2); cx, cz, R_ = -24.5, 14.0, 11.0
    for s in (-1, 1): K.box((-24.6, s * 7.9, 2.1), (17.4, 1.3, 4.2), "wood", W9, 0.25, skip="z-", jit=0.06); K.box((-24.6 + s * 8.6, 0, 2.1), (1.3, 14.6, 4.2), "wood", W9, 0.25, skip="z- y- y+", jit=0.05)                   # the water trough
    K.skin(lambda u, v: (-32.6 + 16.0 * u, -7.4 + 14.8 * v, 3.1 + 0.22 * math.sin(u * 13 + v * 5)), 5, 4, "metal", W1, uvf=lambda u, v, p: ((9 + u * 4) / 32, -(9 + v * 4) / 32), colf=lambda u, v: (0.42 + 0.3 * (int(u * 5 + v * 4) % 3 == 0), 0.86 + 0.2 * (int(u * 5 + v * 4) % 3 == 0), 1.15))
    n = 12
    for s in (-1, 1): K.lathe((cx, s * 2.0 + 0.35, cz), [(R_ - 1.5, 0), (R_ - 0.1, 0), (R_ - 0.1, 0.7), (R_ - 1.5, 0.7), (R_ - 1.5, 0)], n, "wood", W1, Y, sharp=(1, 2, 3))                                                          # the wheel: two felloes,
    for q in range(n):                                                          # buckets between them, spokes, an iron hub
        a = (q + 0.5) / n * math.tau; d = A((math.cos(a), 0, math.sin(a))); t = A((-math.sin(a), 0, math.cos(a))); K.beam(A((cx, 0, cz)) + d * (R_ - 1.9) - t * 0.9, A((cx, 0, cz)) + d * (R_ + 0.1) + t * 0.5, 4.2, 0.35, col=(0.92, 0.78, 0.62), bev=0, up=np.cross(d, (0, 1, 0)))
    for q in range(4):
        a = q / 4 * math.pi + 0.2; d = A((math.cos(a), 0, math.sin(a)))
        for s in (-1, 1): K.beam(A((cx, s * 2.0, cz)) - d * (R_ - 1.2), A((cx, s * 2.0, cz)) + d * (R_ - 1.2), 0.6, 1.0, col=DK, bev=0, up=(0, 1, 0), skip="x- x+")
    K.lathe((cx, 3.2, cz), [(0, 0), (1.1, 0), (2.0, 0.6), (2.0, 5.8), (1.1, 6.4), (0, 6.4)], 9, "metal", IRON, Y); K.rod((cx + 0.5, 0, cz), (12.6, 0, cz), 0.95, None, 8, "wood", DK)
    for s in (-1, 1): K.beam((-15.4, s * 6.4, 0), (-15.4, s * 1.2, cz + 0.6), 1.7, 1.9, col=W9, bev=0.25, up=(1, 0, 0), jit=0.05)
    K.box((-15.4, 0, cz - 1.7), (2.2, 4.2, 1.6), "metal", IRON, 0.25)
    for x in (-5.4, 16.6):                                                       # the stamp house: posts, braces, a pitched tin roof
        for s in (-1, 1): K.box((x, s * 5.9, 11.7), (1.9, 1.9, 23.4), "wood", W9, 0.3, skip="z- z+", jit=0.07); K.beam((x + (1 if x < 0 else -1) * 0.8, s * 5.9, 18.4), (x + (1 if x < 0 else -1) * 5.0, s * 5.9, 22.6), 0.9, 1.1, col=DK, bev=0.15)
        K.box((x, 0, 22.9), (1.7, 13.4, 1.5), "wood", DK, 0.2); K.beam((x, 0, 23.4), (x, 0, 26.0), 1.2, 1.2, col=DK, bev=0.15)
    for s in (-1, 1): K.box((5.6, s * 5.9, 23.0), (24.0, 1.4, 1.5), "wood", W9, 0.22, jit=0.04); K.skin(lambda u, v, s=s: (-8.2 + 28.2 * u, s * (0.0 + 8.6 * v), 26.6 - 3.0 * v + 0.28 * math.cos(u * 28.2 * math.pi)), 28, 1, "metal", (0.60, 0.58, 0.58), uvf=lambda u, v, p: (p[0] / 32, -p[1] / 32), side=s)
    K.beam((-8.2, 0, 26.6), (20.0, 0, 26.6), 1.3, 0.6, "metal", RUST, 0.15)
    K.box((5.6, 0, 1.4), (20.0, 10.0, 2.8), "metal", (0.62, 0.62, 0.64), 0.4, skip="z-")
    for x, up in ((-0.6, 1.8), (5.6, 0.2), (11.8, 3.0)):                             # three stamps at different heights, their cams and mortar boxes
        K.box((x, 0, 13.6 + up), (2.1, 2.1, 15.0), "wood", W1, 0.25, jit=0.03); K.box((x, 0, 5.4 + up), (3.4, 3.4, 3.2), "metal", IRON, 0.35); K.lathe((x, 0, 6.9 + up), [(1.75, 0), (1.55, 0.6)], 8, "metal", STEEL)
        K.beam((x, -1.2, 15.2 + up * 0.5), (x, -2.7, 14.8 + up * 0.5), 1.6, 0.8, "metal", IRON, 0.12); K.lathe((x - 0.5, 0, cz), [(1.5, 0), (2.0, 0.2), (2.0, 0.8), (1.5, 1.0)], 5, "metal", IRON, rot("y", math.pi / 2))
        for s in (-1, 1): K.box((x, s * 2.7, 3.7), (5.2, 0.7, 2.2), "metal", (0.5, 0.5, 0.54), 0.12, skip="z-")
        for q in range(1): K.rock((x + r.uniform(-1.6, 1.6), r.uniform(-1.6, 1.6) - 0.6, 3.0), (0.8, 0.7, 0.6), "metal", (0.95, 0.72, 0.56), 0.2, 0, None)
    for y in (-2.2, 2.2): K.box((5.6, y, 19.6), (20.4, 0.9, 1.3), "wood", DK, 0.15, skip="x- x+")
    for q in (0, 2, 5, 6): a = q * 1.25; K.rock((15.8 + math.cos(a) * 2.2, -7.2 + math.sin(a) * 1.6, 0.5 + (0.9 if q > 5 else 0)), (1.2, 1.0, 0.8), "metal", (1.0, 0.74, 0.55) if q % 2 else (0.72, 0.70, 0.68), 0.2, 0, None)
    for x in (-3.4, 5.6, 14.4): K.stud((x, -5.05, 1.5), (0, -1, 0), 0.55, IRON)

# ---- FURNITURE AND YARD ---------------------------------------------------------------------------------------------------------------
@model("table_ob3", ao=0.3)
def table3(K):
    y = -4.9
    for q in (3.2, 3.5, 3.1): K.box((K.r.uniform(-0.1, 0.1), y + q / 2, 7.4), (17.8, q - 0.05, 1.1), "wood", W1, 0.22, jit=0.05, grain=0, tone=0.10); y += q
    for s in (-1, 1):
        K.beam((s * 7.0, -4.2, -0.2), (s * 7.0, 1.6, 6.9), 1.1, 1.3, col=DK, bev=0.2, up=(1, 0, 0)); K.beam((s * 6.9, 4.2, -0.2), (s * 6.9, -1.6, 6.9), 1.0, 1.3, col=DK, bev=0.2, up=(1, 0, 0)); K.box((s * 7.0, 0, 6.5), (1.3, 8.2, 0.9), "wood", DK, 0.15)
    K.box((0, 0, 2.7), (16.4, 0.9, 1.1), "wood", W9, 0.18)
    K.skin(lambda u, v: (-1.9 + 3.8 * u + 0.12 * math.sin(v * 9), -5.05 + 10.1 * v + (-0.05 if v == 0 else (0.05 if v == 1 else 0)), 8.03 + 0.05 * math.sin(v * 14 + u * 3) - (2.1 if v in (0, 1) else 0)), 2, 6, "wood", (1.35, 0.55, 0.40), uvf=lambda u, v, p: (p[1] / 32, (0.4 + 3.2 * u) / 32), colf=lambda u, v: (1.35, 0.55, 0.40) if u != 0.5 else (1.6, 1.25, 0.8))          # a runner
    K.lathe((4.8, -1.0, 7.95), [(0.8, 0), (0.95, 0.9), (0.75, 1.65), (0.6, 1.6), (0.55, 0.9), (0, 0.9)], 8, "wood", (1.3, 1.2, 1.05)); K.lathe((-5.0, 1.2, 7.95), [(0.7, 0), (1.8, 0.8), (1.7, 0.85), (0, 0.45)], 9, "wood", (0.95, 0.75, 0.55))
    for a in (0.3, 2.3, 4.5): K.rock((-5.0 + math.cos(a) * 0.7, 1.2 + math.sin(a) * 0.7, 8.9), (0.6, 0.6, 0.6), "wood", (1.5, 0.42, 0.36) if a < 4 else (1.5, 1.05, 0.35), 0.04, 0, None)
@model("chair_ob3", ao=0.3)
def chair3(K):
    for x in (-1.0, 1.0): K.box((x * 1.42, -0.05, 5.1), (2.72, 5.5, 0.75), "wood", W1, 0.2, jit=0.04, grain=1)
    for s in (-1, 1):
        K.lathe((s * 2.35, -2.35, 0), [(0.36, 0), (0.55, 1.6), (0.36, 2.0), (0.52, 4.8)], 6, "wood", DK); K.beam((s * 2.35, 2.2, 0), (s * 2.35, 2.45, 11.0), 0.85, 0.85, col=DK, bev=0.16, up=(1, 0, 0)); K.box((s * 2.35, 0, 1.9), (0.5, 4.0, 0.5), "wood", DK, 0.08, skip="y- y+")
    K.box((0, -2.35, 2.7), (4.0, 0.5, 0.5), "wood", DK, 0.08, skip="x- x+"); K.box((0, 2.4, 10.0), (4.6, 0.6, 1.7), "wood", W1, 0.2, jit=0.04); K.box((0, 2.35, 6.9), (4.0, 0.5, 0.8), "wood", W9, 0.1, skip="x- x+")
    for x in (-1.2, 0, 1.2): K.box((x, 2.38, 8.2), (0.6, 0.35, 2.4), "wood", W9, 0.08, skip="z- z+")
    K.skin(lambda u, v: (-2.3 + 4.6 * u, -2.5 + 4.6 * v, 5.5 + 0.75 * (math.sin(u * math.pi) * math.sin(v * math.pi)) ** 0.5), 4, 4, "wood", (1.2, 0.52, 0.42), uvf=lambda u, v, p: (p[0] / 32, (0.4 + 3 * v) / 32))                                                    # a stuffed seat
@model("shelf_ob3", ao=0.25)
def shelf3(K):
    K.minb = 0.75; r = K.r
    for z in (5, 11): K.box((0, 0.45, z), (14, 3.1, 0.8), "wood", W1, 0.18, jit=0.04); K.box((0, 1.85, z - 0.9), (12.6, 0.4, 1.1), "wood", DK, 0.08, skip="x- x+")
    for x in (-5.8, 5.8):
        for z in (5, 11): K.box((x, 1.85, z - 1.5), (0.8, 0.5, 2.4), "wood", DK, 0.1); K.tube([(x, 1.7, z - 2.5), (x, 0.7, z - 2.0), (x, -0.5, z - 0.5)], 0.32, 4, "wood", DK)
    def jar(x, z, h, w, c, lid): K.lathe((x, 0.5, z + 0.4), [(w, 0), (w * 1.05, h * 0.55), (w * 0.66, h * 0.8), (w * 0.72, h), (0, h)], 6, "wood", c, sharp=(3,), cols=[c, c, c, lid, lid])
    jar(-5.0, 5, 2.4, 0.95, (0.60, 1.0, 1.05), W9); jar(-2.5, 5, 1.7, 0.85, (1.4, 0.58, 0.42), W9); jar(5.0, 5, 2.0, 0.9, (0.72, 1.0, 0.5), W9); jar(-4.4, 11, 1.8, 0.9, (1.5, 1.35, 1.05), DK); jar(-2.2, 11, 1.4, 0.7, (1.5, 0.95, 0.45), DK)
    for q, (h, c) in enumerate(((2.6, (1.2, 0.42, 0.32)), (2.3, (0.45, 0.75, 0.62)), (2.7, (0.5, 0.55, 0.95)), (2.2, (1.35, 1.0, 0.5)))): K.box((0.2 + q * 0.75, 0.5, 5.4 + h / 2), (0.68, 1.9, h), "wood", c, 0.1, skip="z-")
    for q, (h, c) in enumerate(((2.4, (0.9, 0.6, 0.4)), (2.2, (1.3, 1.2, 0.95)))): K.box((3.3, 0.5, 11.7 + q * 0.62), (2.6 - q * 0.3, 1.8, 0.58), "wood", c, 0.1, rot("z", 0.15 * (q * 2 - 1)))
    K.lathe((5.7, 0.4, 11.4), [(0.6, 0), (0.75, 0.9), (0.7, 1.0), (0, 0.9)], 7, "wood", (1.3, 0.75, 0.5)); [K.rod((5.7, 0.4, 12.2), (5.7 + math.cos(a) * 0.9, 0.4 + math.sin(a) * 0.7, 13.2), 0.22, 0.05, 4, "wood", (0.6, 0.95, 0.45), (0, 0)) for a in (0.4, 2.2, 4.0, 5.3)]
@model("planter_ob3", ao=0.3)
def planter3(K):
    r = K.r
    for s in (-1, 1):
        for z in (1.3, 3.3): K.box((0, s * 2.1, z), (13.6, 0.7, 1.95), "wood", W1, 0.18, jit=0.05, grain=0, tone=0.1, skip="z-" if z < 2 else "")
        K.box((s * 6.6, 0, 2.3), (0.7, 3.6, 3.9), "wood", W9, 0.15, skip="y- y+ z-"); [K.box((s * 6.5, y, 2.2), (1.0, 0.9, 4.4), "wood", DK, 0.15, skip="z-") for y in (-2.05, 2.05)]
    K.skin(lambda u, v: (-6.4 + 12.8 * u, -1.8 + 3.6 * v, 3.85 + 0.35 * math.sin(u * 19) * math.sin(v * math.pi)), 6, 2, "wood", (0.42, 0.30, 0.24), uvf=lambda u, v, p: (p[0] / 32, (0.6 + 2.6 * v) / 32))
    cs = [(1.6, 0.42, 0.40), (1.7, 1.2, 0.36), (1.6, 1.5, 1.45), (1.3, 0.55, 1.2)]
    for q in range(8):
        x = -5.7 + q * 1.62 + r.uniform(-0.25, 0.25); y = r.uniform(-0.9, 0.9); h = r.uniform(5.4, 6.3); c = cs[q % 4]; K.rod((x, y, 3.8), (x, y, h), 0.13, None, 3, "wood", (0.5, 0.8, 0.4), (0, 0)); a0 = r.uniform(0, 6)
        for k in range(3): a = a0 + k * 2.1; d = A((math.cos(a), math.sin(a), 0)); w = A((-math.sin(a), math.cos(a), 0)) * 0.42; b = A((x, y, 3.9)); K.add("wood", [b, b + d * 0.8 + w + (0, 0, 0.6), b + d * 1.5 + (0, 0, 0.35), b + d * 0.8 - w + (0, 0, 0.6)], [norm(d * 0.3 + (0, 0, 1))] * 4, [(3 / 32, 2 / 32), (4 / 32, 3 / 32), (5 / 32, 2 / 32), (4 / 32, 1 / 32)], [(0.4, 0.65, 0.32), (0.55, 0.88, 0.42), (0.62, 0.98, 0.46), (0.55, 0.88, 0.42)], [0, 1, 2, 0, 2, 3])
        P, Nn, C, I = [(x, y, h)], [(0, 0, 1)], [(1.5, 1.1, 0.35)], []                                                                                   # five petals
        for k in range(10): a = a0 + k / 10 * math.tau; rr = 0.95 if k % 2 == 0 else 0.45; P.append((x + math.cos(a) * rr, y + math.sin(a) * rr, h + (0.32 if k % 2 == 0 else 0.1))); Nn.append(norm((math.cos(a) * 0.4, math.sin(a) * 0.4, 1))); C.append(c if k % 2 == 0 else mul(c, 0.7)); I += [0, 1 + k, 1 + (k + 1) % 10]
        K.add("wood", P, Nn, [((4 + p[0] - x) / 32, (2 + p[1] - y) / 32) for p in P], C, I)
@model("awning_ob3", ao=0.15, bounce=0.05)
def awning3(K):
    n = 8; zf = lambda v: 5.0 - 2.9 * v - 0.55 * math.sin(v * math.pi)
    for k in range(n):                                                         # striped canvas that sags between its rods, scallops along the front
        x0 = -12 + k * 3; c = (1.25, 0.50, 0.36) if k % 2 else (1.45, 1.36, 1.12)
        K.skin(lambda u, v, x0=x0: (x0 + 3 * u, 5 - 10 * v, zf(v) + 0.10 * math.cos((k + u) * math.pi)), 1, 4, "wood", c, uvf=lambda u, v, p: ((4 + v * 10) / 32, (0.5 + 3 * u) / 32))
        P = [(x0, -5.0, zf(1)), (x0 + 3, -5.0, zf(1))] + [(x0 + 1.5 + 1.5 * math.cos(a), -5.15, zf(1) - 0.85 - 0.75 * math.sin(a)) for a in (0, 0.8, 1.57, 2.34, math.pi)]; K.poly(P, (0, -1, 0.1), "wood", mul(c, 0.92), uv=[((4 + p[0] - x0) / 32, (1.6 + p[2] - 2) / 32) for p in P])
    K.rod((-12.2, -4.95, 2.1), (12.2, -4.95, 2.1), 0.22, None, 5, "wood", DK); K.box((0, 5.0, 4.95), (24.4, 0.75, 0.9), "wood", DK, 0.15)
    for s in (-1, 1): K.beam((s * 11.4, 5.0, 0.6), (s * 11.4, -4.9, 2.0), 0.4, 0.5, col=(0.36, 0.35, 0.36), bev=0.08); K.box((s * 11.4, 5.1, 1.2), (0.9, 0.4, 2.0), "wood", (0.36, 0.35, 0.36), 0.08)

# ---- pieces that keep their shape: the new pictures only (retex) ---------------------------------------------------------------
KEEP = ["door_ob3", "lamp_post_ob1_cpm4", "warp_frame_b14", "water_tank_b13_cpm6"] + [q + "_b13" for q in "bike_garage clay_pots cottage fountain garden_wall greenhouse market_canopy market_stall plank_deck rail_buffer ranch_gate signpost stone_bench street_lamp watchtower workshop".split()] \
    + ["i14_%s_%s" % (a, b) for a in ("cottage", "garage", "greenhouse", "room", "workshop") for b in ("back", "floor", "front", "seg", "side")] + ["i14_greenhouse_tile"]
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for q in MODELS:
        if not ONLY or q in ONLY: build(q)
    for q in KEEP:                                                       # pieces that keep their shape: the new pictures only
        if not ONLY or q in ONLY:
            if retex(os.path.join(DATA, "lib_" + q + ".glb"), os.path.join(OUT, "lib_" + q + "_op1.glb")): print("retex", q)
    print("DONE")
