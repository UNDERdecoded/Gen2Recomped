# HEART OF ORRE asset library (CPLUS-MODELS-3, 2026-12-29, tag "-- cpmodel3"): the crawler's hull (section, bow, stern, bridge), the
# Glasslands shards / spire / wall / dais, the awning, snow rock, village sign, road gate post, nest, mine cradle, shadow lamp and
# eggshells RE-MADE; NEW steel signs with their own wording (dock, slides, cells, hall, tower). A re-made piece keeps its library id,
# its origin and the older file's bounds; files are lib_<name>_cpm3.glb and PlusModelImport.CPMODEL3 points back at the older ones.
# Far versions lib_<name>_lod_cpm3.glb: of these, and of MODELS-1's twenty (same pictures, thinned shape; assets/PieceLod swaps them).
# Built headless from code: no disc data, no reference image; seeded. Run:
#   blender.exe -b --factory-startup --python make_library_models_cpmodel3.py -- <outdir> [name,name,...]
import os
_here3 = os.path.dirname(os.path.abspath(__file__))
_S2C = open(os.path.join(_here3, "make_library_models_cpmodel2.py"), encoding="utf-8").read()
exec(_S2C[:_S2C.index("# ---- cliffs ------")])          # MODELS-1's + MODELS-2's painted maps, shapes, bake and export
MODELS.clear()
SEED3 = 29123
RUST, RUST_DK, RUST_LT = hx("#8C4E30"), hx("#5E3420"), hx("#B07048")
OCHRE, OCHRE_DK, OCHRE_LT = hx("#B48E58"), hx("#8A6C42"), hx("#C8A470")
IRON, IRON_DK, IRON_LT = hx("#6A6E74"), hx("#383A40"), hx("#9AA0A6")
VIOLET, GOLD, SAND = hx("#6A3E90"), hx("#D8A840"), hx("#D2B486")
LAMP, REDL = (1.9, 1.7, 1.25, 1), (1.7, 0.34, 0.26, 1)
FUSED, FUSED_DK, FUSED_LT = hx("#9C8A70"), hx("#6E6254"), hx("#C8B490")
WHITE = (1, 1, 1, 1)

# ---- painted maps ----------------------------------------------------------------------------------------------------------------
def _img3(name, rgb):
    """as _img, for a picture that is not square"""
    h, w = rgb.shape[:2]; img = bpy.data.images.new(name, w, h, alpha=False); a = np.ones((h, w, 4)); a[:, :, :3] = np.clip(rgb, 0, 1)
    img.pixels = a[::-1].ravel().tolist(); img.pack(); return img

def tex_hull(name, seed):
    """armour paint: rolled steel under it, chips worn to primer and rust, streaks running down, blown dust in the hollows"""
    n = TEXN; m = fbm(n, seed, 3, 4); f = fbm(n, seed + 1, 14, 3); s = fbm(n, seed + 2, 2, 4, (9, 1))
    k = 0.90 + 0.14 * (m - 0.5) + 0.13 * (f - 0.5) + 0.12 * (s - 0.5); rgb = _col((1.0, 0.985, 0.95)) * k[:, :, None]
    st = np.clip((s - 0.60) * 5, 0, 1)[:, :, None] * np.clip((m - 0.35) * 3, 0, 1)[:, :, None]; rgb = rgb * (1 - 0.42 * st) + _col((0.50, 0.30, 0.18)) * 0.42 * st
    q = fbm(n, seed + 5, 13, 3) + 0.10 * (m - 0.5); halo = (q > 0.70) & (q <= 0.725); chip = q > 0.725; rgb[halo] *= 1.10; rgb[chip] = rgb[chip] * 0.35 + (_col((0.52, 0.36, 0.27)) * (0.8 + 0.5 * f)[:, :, None])[chip] * 0.65
    sc = np.abs(fbm(n, seed + 7, 5, 3, (6, 1)) - 0.5) < 0.005; rgb[sc] = rgb[sc] * 0.72
    d = np.clip((fbm(n, seed + 9, 3, 4) - 0.56) * 3, 0, 1)[:, :, None]; rgb = rgb * (1 - 0.30 * d) + _col((0.86, 0.76, 0.58)) * 0.30 * d
    return _img(name, rgb)

def tex_flow(name, seed):
    """fused glass: flow lines frozen in it, cloudy veils, bright hairline breaks, strings of bubbles"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n] / n; w = fbm(n, seed, 3, 4); v = fbm(n, seed + 1, 2, 4, (4, 1)); rs = np.random.RandomState(seed)
    k = 0.80 + 0.13 * np.sin((xx * 4 + 1.3 * w + 0.25 * np.sin(yy * TAU)) * TAU) * (0.4 + w) + 0.30 * (v - 0.5)
    rgb = _col((0.93, 1.0, 1.0)) * k[:, :, None]
    veil = np.clip((fbm(n, seed + 3, 4, 4) - 0.55) * 4, 0, 1)[:, :, None]; rgb = rgb * (1 - 0.35 * veil) + _col((0.98, 1.0, 0.97)) * 0.35 * veil
    crk = np.abs(fbm(n, seed + 5, 5, 3) - 0.5) < 0.009; rgb[crk] = (1.0, 1.0, 1.0)
    for _ in range(46):
        cx, cy, r = rs.randint(0, n), rs.randint(0, n), rs.uniform(0.8, 1.9); dx, dy = (xx * n - cx + n / 2) % n - n / 2, (yy * n - cy + n / 2) % n - n / 2; d = np.sqrt(dx * dx + dy * dy)
        rgb[d < r] = (1.0, 1.0, 1.0); rgb[(d >= r) & (d < r + 0.8)] *= 0.84
    return _img(name, rgb)

def tex_awning(name, seed):
    """a shop awning's cloth, two stripes a tile: heavy weave, a seam beside each stripe, sun-bleached at the wall, dust at the hem (v = 1 at the wall)"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n]; m = fbm(n, seed, 3, 4); f = fbm(n, seed + 1, 12, 3)
    k = 0.90 + 0.05 * np.where((xx // 2 + yy // 2) % 2 == 0, 1, -1) + 0.16 * (m - 0.5) + 0.08 * (f - 0.5)
    rgb = np.where((xx < 64)[:, :, None], _col((0.24, 0.52, 0.64)), _col((0.95, 0.89, 0.74))) * k[:, :, None]
    b = np.clip(1 - yy / 50.0, 0, 1)[:, :, None] * 0.28; rgb = rgb * (1 - b) + _col((0.90, 0.88, 0.80)) * b * k[:, :, None]
    s = xx % 64; rgb[(s < 2) | (s > 61)] *= 0.74; rgb[((s == 5) | (s == 58)) & (yy % 6 < 3)] *= 0.70
    d = np.clip((yy - 88) / 40.0, 0, 1) * (0.3 + 0.9 * m); d = np.clip(d, 0, 1)[:, :, None] * 0.55; rgb = rgb * (1 - d) + _col((0.68, 0.56, 0.38)) * d
    return _img(name, rgb)

def tex_snow(name, seed):
    """packed snow: soft wind ripples, blue in the hollows, grains that glint"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n] / n; m = fbm(n, seed, 3, 4); f = fbm(n, seed + 1, 16, 3); w = 0.5 + 0.5 * np.sin((yy * 6 + 0.9 * m) * TAU)
    t = np.clip(0.62 * m + 0.22 * w + 0.24 * f, 0, 1)[:, :, None]; rgb = _col((0.80, 0.87, 0.97)) * (1 - t) + _col((1.0, 1.0, 1.0)) * t
    rgb[np.random.RandomState(seed).rand(n, n) > 0.990] = (1, 1, 1); return _img(name, rgb)

def tex_egg(name, seed):
    """eggshell: fine pores, pale mottling, a few soft green spots"""
    n = TEXN; yy, xx = np.mgrid[0:n, 0:n]; m = fbm(n, seed, 4, 4); f = fbm(n, seed + 1, 20, 2); rs = np.random.RandomState(seed)
    rgb = _col((0.97, 0.94, 0.86)) * (0.90 + 0.14 * (m - 0.5) + 0.12 * (f - 0.5))[:, :, None]
    for _ in range(13):
        cx, cy, r = rs.uniform(0, n), rs.uniform(0, n), rs.uniform(4, 11); dx, dy = (xx - cx + n / 2) % n - n / 2, (yy - cy + n / 2) % n - n / 2
        d = np.clip((r - np.sqrt(dx * dx + dy * dy) + 5 * (m - 0.5)) / 2, 0, 1)[:, :, None] * 0.8; rgb = rgb * (1 - d) + _col((0.60, 0.72, 0.40)) * d
    rgb[rs.rand(n, n) > 0.985] *= 0.86; return _img(name, rgb)

def _penner(rgb, A=1.0):
    h, w = rgb.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(float)
    def pen(p, r, col, rough=None):
        cov = np.zeros((h, w))
        for (x0, y0), (x1, y1) in zip(p, p[1:]):
            dx, dy = x1 - x0, (y1 - y0) / A; t = np.clip(((xx - x0) * dx + (yy - y0) / A * dy) / (dx * dx + dy * dy + 1e-6), 0, 1)
            cov = np.maximum(cov, np.clip(r + 0.5 - np.sqrt((xx - x0 - t * dx) ** 2 + ((yy - y0) / A - t * dy) ** 2), 0, 1))
        if rough is not None: cov = cov * rough
        rgb[:] = rgb * (1 - cov[:, :, None]) + _col(col) * cov[:, :, None]
    return pen

def tex_notice(name, seed):
    """the village board (mapped once over its three planks): limewash worn off along the grain, a sun over dunes, brushed lines of writing, a painted border"""
    H, W = 128, 256; g = np.tile(fbm(H, seed, 2, 4, (1, 12)), (1, 2)); m = np.concatenate([fbm(H, seed + 1, 3, 4), fbm(H, seed + 1, 3, 4)[:, ::-1]], 1); f = np.tile(fbm(H, seed + 2, 14, 3), (1, 2)); yy, xx = np.mgrid[0:H, 0:W].astype(float)
    wood = _col((0.66, 0.48, 0.31)) * (0.72 + 0.55 * g)[:, :, None]; wear = np.clip((0.72 * g + 0.45 * m - 0.44) * 6, 0, 1)
    e = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy)); wear = wear * np.clip(e / 5.0, 0, 1); paint = _col((0.93, 0.86, 0.70)) * (0.86 + 0.2 * f)[:, :, None]
    rgb = wood * (1 - 0.86 * wear[:, :, None]) + paint * 0.86 * wear[:, :, None]; ro = np.clip(0.45 + 0.75 * wear, 0, 1); pen = _penner(rgb); INK, RD, BL = (0.20, 0.15, 0.13), (0.72, 0.26, 0.16), (0.20, 0.44, 0.52); rs = np.random.RandomState(seed)
    pen([(8, 8), (247, 8), (247, 119), (8, 119), (8, 8)], 1.6, BL, ro)
    d = np.sqrt((xx - 48) ** 2 + (yy - 52) ** 2); c = np.clip(16 - d, 0, 1)[:, :, None] * ro[:, :, None]; rgb[:] = rgb * (1 - c) + _col((0.90, 0.60, 0.20)) * c
    for k in range(9): a = math.pi * (1.0 + k / 8.0); pen([(48 + math.cos(a) * 20, 52 + math.sin(a) * 20), (48 + math.cos(a) * 27, 52 + math.sin(a) * 27)], 1.8, (0.90, 0.60, 0.20), ro)
    pen([(18, 74), (32, 62), (46, 72), (60, 64), (80, 76)], 2.4, RD, ro); pen([(18, 86), (36, 76), (56, 86), (80, 80)], 2.0, RD, ro); pen([(20, 98), (80, 98)], 1.4, INK, ro)
    for r, (y, x1, h) in enumerate(((30, 226, 7.5), (53, 232, 5.5), (74, 220, 5.5), (95, 190, 5.5))):      # lines of brush writing: strokes that read as words from a few steps, no language
        x = 98.0
        while x < x1:
            L = rs.uniform(12, 30)
            if x + L > x1 + 6: break
            q = x
            while q < x + L: pen([(q, y + rs.uniform(-1, 1) - h), (q + rs.uniform(-1, 2.5), y + h * rs.uniform(0.2, 1.0))], 1.5 if r else 2.1, INK, ro); pen([(q, y + rs.uniform(-0.8, 0.8) * h), (q + 4.2, y + rs.uniform(-0.8, 0.8) * h)], 1.2 if r else 1.7, INK, ro); q += rs.uniform(4.6, 6.8)
            x += L + 7
    for s in (42.7, 85.3): rgb[np.abs(yy - s) < 1.2] *= 0.45
    return _img3(name, rgb)

_STROKE.update({"D": [(0.06, 0.02), (0.06, 0.98), (0.52, 0.96), (0.90, 0.70), (0.90, 0.30), (0.52, 0.04), (0.06, 0.02)], "O": [(0.50, 0.02), (0.14, 0.18), (0.04, 0.50), (0.14, 0.82), (0.50, 0.98), (0.86, 0.82), (0.96, 0.50), (0.86, 0.18), (0.50, 0.02)],
                "C": [(0.92, 0.20), (0.70, 0.03), (0.38, 0.03), (0.10, 0.24), (0.04, 0.50), (0.10, 0.76), (0.38, 0.97), (0.70, 0.97), (0.92, 0.80)], "K": [(0.08, 0.02), (0.08, 0.98), (0.08, 0.58), (0.90, 0.02), (0.36, 0.40), (0.94, 0.98)],
                "S": [(0.90, 0.17), (0.68, 0.02), (0.30, 0.03), (0.10, 0.20), (0.16, 0.42), (0.80, 0.58), (0.92, 0.80), (0.70, 0.97), (0.30, 0.98), (0.07, 0.82)], "I": [(0.50, 0.02), (0.50, 0.98)],
                "E": [(0.92, 0.02), (0.08, 0.02), (0.08, 0.49), (0.76, 0.49), (0.08, 0.49), (0.08, 0.98), (0.94, 0.98)], "T": [(0.02, 0.02), (0.98, 0.02), (0.50, 0.02), (0.50, 0.98)], "W": [(0.02, 0.02), (0.24, 0.98), (0.50, 0.30), (0.76, 0.98), (0.98, 0.02)],
                "R": [(0.08, 0.98), (0.08, 0.02), (0.66, 0.04), (0.92, 0.20), (0.90, 0.40), (0.64, 0.53), (0.08, 0.53), (0.46, 0.53), (0.94, 0.98)], "H": [(0.08, 0.02), (0.08, 0.98), (0.08, 0.50), (0.92, 0.50), (0.92, 0.02), (0.92, 0.98)]})
def tex_boardsign(name, seed, word, col, icon):
    """a works board (mapped once, 256 x 128): white enamel, a pictogram in a coloured plate, one word, a striped foot, chips and grime"""
    H, W = 128, 256; yy, xx = np.mgrid[0:H, 0:W].astype(float); m = np.concatenate([fbm(H, seed, 3, 4), fbm(H, seed, 3, 4)[:, ::-1]], 1); f = np.tile(fbm(H, seed + 1, 12, 3), (1, 2)); INK, WH = (0.10, 0.15, 0.20), (0.95, 0.97, 0.96)
    rgb = _col((0.92, 0.94, 0.92)) * (0.88 + 0.18 * m + 0.05 * (f - 0.5))[:, :, None]; pen = _penner(rgb)
    x0, y0, x1, y1, r = 8, 9, 86, 99, 9; dx = np.maximum(np.maximum(x0 + r - xx, xx - x1 + r), 0); dy = np.maximum(np.maximum(y0 + r - yy, yy - y1 + r), 0); p = np.sqrt(dx * dx + dy * dy) < r; rgb[p] = (_col(col) * (0.86 + 0.24 * m)[:, :, None])[p]
    for pts, rr, c in icon: pen(pts, rr, {"w": WH, "k": INK, "c": col}[c])
    n = len(word); cw = min(30.0, 150.0 / n); gap = cw * 0.26; x = 171 - (n * cw - gap) / 2
    for i, ch in enumerate(word): pen([(x + i * cw + a * (cw - gap), 30 + b * 48) for a, b in _STROKE[ch]], 3.7 if n < 6 else 3.2, INK)
    s = yy > 107; rgb[s] = np.where((((xx[s] + yy[s]) // 12) % 2 == 0)[:, None], (0.90, 0.68, 0.18), (0.14, 0.16, 0.19)); rgb[(yy > 104) & (yy <= 107)] = INK
    st = np.clip((np.tile(fbm(H, seed + 4, 2, 4, (9, 1)), (1, 2)) - 0.60) * 4, 0, 1)[:, :, None]; rgb = rgb * (1 - 0.35 * st) + _col((0.48, 0.38, 0.28)) * 0.35 * st; rgb[np.tile(fbm(H, seed + 3, 14, 3), (1, 2)) + 0.12 * np.clip((yy - 64) / 64, -1, 1) > 0.79] = (0.50, 0.42, 0.36)
    return _img3(name, rgb)
def _ring(cx, cy, rx, ry, a0=0.0, a1=1.0, n=16): return [(cx + math.cos((a0 + (a1 - a0) * k / n) * TAU) * rx, cy + math.sin((a0 + (a1 - a0) * k / n) * TAU) * ry) for k in range(n + 1)]
ICON = {"dock": [(_ring(47, 44, 27, 9), 3.0, "w"), ([(24, 44), (70, 44)], 6.0, "w"), (_ring(47, 38, 12, 14, 0.5, 1.0), 3.0, "w"), ([(30, 62), (24, 84)], 2.0, "w"), ([(47, 64), (47, 84)], 2.0, "w"), ([(64, 62), (70, 84)], 2.0, "w"), ([(20, 90), (74, 90)], 2.4, "w")],
        "slides": [([(18, 32), (52, 32), (52, 22), (72, 36), (52, 50), (52, 40)], 2.6, "w"), ([(18, 40), (52, 40)], 2.6, "w"), ([(76, 66), (42, 66), (42, 56), (22, 70), (42, 84), (42, 74)], 2.6, "w"), ([(76, 74), (42, 74)], 2.6, "w")],
        "cells": [([(20, 22), (74, 22)], 3.2, "w"), ([(20, 86), (74, 86)], 3.2, "w")] + [([(22 + k * 12.5, 24), (22 + k * 12.5, 84)], 2.6, "w") for k in range(5)] + [([(38, 54), (56, 54)], 8.5, "w"), ([(47, 51), (47, 58)], 2.4, "c"), (_ring(47, 46, 7, 9, 0.5, 1.0), 2.4, "w")],
        "hall": [([(18, 40), (47, 20), (76, 40)], 3.0, "w"), ([(18, 42), (76, 42)], 2.4, "w"), ([(18, 86), (76, 86)], 3.2, "w")] + [([(26 + k * 14, 48), (26 + k * 14, 80)], 3.0, "w") for k in range(4)],
        "tower": [([(32, 88), (47, 26), (62, 88)], 2.6, "w"), ([(36, 72), (58, 72)], 2.0, "w"), ([(41, 52), (53, 52)], 2.0, "w"), ([(36, 72), (53, 52)], 1.6, "w"), ([(32, 88), (58, 72)], 1.6, "w"), (_ring(47, 26, 14, 14, 0.86, 1.14, 8), 2.2, "w"), (_ring(47, 26, 24, 24, 0.88, 1.12, 8), 2.2, "w"), (_ring(47, 26, 14, 14, 0.36, 0.64, 8), 2.2, "w"), (_ring(47, 26, 24, 24, 0.38, 0.62, 8), 2.2, "w")]}
SIGNS = {"dock": ("DOCK", (0.14, 0.34, 0.52)), "slides": ("SLIDES", (0.12, 0.44, 0.40)), "cells": ("CELLS", (0.62, 0.20, 0.16)), "hall": ("HALL", (0.22, 0.30, 0.44)), "tower": ("TOWER", (0.70, 0.40, 0.12))}

def mk3(kind):
    if kind in TEX: return TEX[kind]
    f = {"hull": lambda: tex_hull("cpm3_metal_hull", SEED3 + 1), "awning": lambda: tex_awning("cpm3_cloth_awning", SEED3 + 3), "snow": lambda: tex_snow("cpm3_snow", SEED3 + 4),
         "egg": lambda: tex_egg("cpm3_egg", SEED3 + 5), "notice": lambda: tex_notice("cpm3_wood_notice", SEED3 + 6)}.get(kind)
    if kind == "flow": TEX[kind] = material("cpm3_glass_flow", tex_flow("cpm3_glass_flow", SEED3 + 2), alpha=0.86); return TEX[kind]
    if kind in SIGNS: f = lambda: tex_boardsign("cpm3_metal_sign_" + kind, SEED3 + 20 + len(kind), SIGNS[kind][0], SIGNS[kind][1], ICON[kind])
    if f is None: return mk2(kind)
    TEX[kind] = material("cpm3_mat_" + kind, f()); return TEX[kind]

# ---- shapes ------------------------------------------------------------------------------------------------------------------------
V3 = lambda p: Vector(p)
FAR = [False]                                                          # building a far version: flat plates, no rivets, fewer sides on round things (cleaner than thinning the full mesh: a collapsed bevel drags its dark edge over the plate)
_lathe2, _tube2, _bolt2 = lathe, tube, bolt
def lathe(B, prof, seg, *a, **k): return _lathe2(B, prof, max(6, round(seg * 0.62)) if FAR[0] and seg > 6 else seg, *a, **k)
def tube(B, pts, rad, mi, color, seg=6, **k): return _tube2(B, pts, rad, mi, color, seg=max(3, seg - 2) if FAR[0] else seg, **k)
def bolt(B, *a, **k): return None if FAR[0] else _bolt2(B, *a, **k)
_rock2 = rock_mass
def pebble(B, *a, **k): return _rock2(B, *a, facet=False, **k)         # small stones: soft-shaded, a third of the corners
def spike(B, base, d, L, r, mi, col, seg=4, a0=0.3, foot=0.6):
    """a small crystal: a shaft and a point (gem on fewer corners)"""
    fs, rg = lathe(B, [(r * 0.85, 0), (r, L * 0.62), (r * 0.02, L)], seg, mi, col, frame(base, d), smooth=False, caps=(False, False), a0=a0)
    for i, f in enumerate(fs): B.facecol[f] = mul(col, 0.76 + 0.13 * ((i * 3 + i // seg) % 5))
    for i, k in enumerate((foot, 1.02, 1.4)):
        for v in rg[i]: tint(B, v, (k, k, k))
def _soft(B, fs):
    if not hasattr(B, "soft"): B.soft = []
    B.soft += fs
def plate(B, q, th, ins, mi, col, uv0=None):
    """an armour plate on the quad q (anticlockwise from outside): raised by th, its edge a bevel ins wide; one shared set of corners (cheap)"""
    q = [V3(p) for p in q]; n = (q[1] - q[0]).cross(q[3] - q[0]).normalized(); u = (q[1] - q[0]).normalized(); v = n.cross(u); c = sum(q, Vector()) / 4
    if uv0 is None: uv0 = (noise.noise(c * 0.37) * 3, noise.noise(c * 0.29 + Vector((7, 1, 3))) * 3)
    if FAR[0]:
        w = min((q[1] - q[0]).length, (q[3] - q[0]).length); s = ins * 0.45 / max(w, 0.1); f = B.quad([tuple(p.lerp(c, min(0.3, s)) + n * th) for p in q], mul(col, 1.03), mi, uvs=[((p - q[0]).dot(u) / 32 + uv0[0], (p - q[0]).dot(v) / 32 + uv0[1]) for p in q]); return [f]
    t = []
    for i in range(4):
        e1, e2 = (q[(i + 1) % 4] - q[i]).normalized(), (q[i - 1] - q[i]).normalized(); t.append(q[i] + (e1 + e2) * ins + n * th)
    a, b = [B.bm.verts.new(p) for p in q], [B.bm.verts.new(p) for p in t]; fs = [B.bm.faces.new(b)] + [B.bm.faces.new((a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i])) for i in range(4)]
    for f in fs:
        f.material_index = mi; B.facecol[f] = col
        for l in f.loops: d = l.vert.co - q[0]; l[B.uv].uv = (d.dot(u) / 32 + uv0[0], d.dot(v) / 32 + uv0[1])
    for x in b: tint(B, x, (1.07, 1.07, 1.07))
    for x in a: tint(B, x, (0.70, 0.68, 0.66))
    _soft(B, fs); return fs
def sub(q, u0, u1, v0, v1):
    q = [V3(p) for p in q]; at = lambda u, v: (q[0].lerp(q[1], u)).lerp(q[3].lerp(q[2], u), v); return [at(u0, v0), at(u1, v0), at(u1, v1), at(u0, v1)]
def back(B, q, mi, col): return B.quad([tuple(V3(p)) for p in q], col, mi, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
def riv(B, p, n, mi, r=0.55, col=IRON_LT):
    """a rivet head: four faces meeting in a point"""
    if FAR[0]: return []
    M = frame(p, n); vs = [B.bm.verts.new(M @ Vector((math.cos(k * TAU / 4 + 0.78) * r, math.sin(k * TAU / 4 + 0.78) * r, 0))) for k in range(4)]; t = B.bm.verts.new(M @ Vector((0, 0, r * 0.75))); fs = []
    for k in range(4): f = B.bm.faces.new((vs[k], vs[(k + 1) % 4], t)); f.material_index = mi; B.facecol[f] = col; f.smooth = True; fs.append(f)
    return fs
def rivrow(B, a, b, n, nrm, mi, r=0.55, col=IRON_LT):
    for k in range(n): riv(B, V3(a).lerp(V3(b), (k + 0.5) / n), nrm, mi, r, col)
def sheet(B, G, mi, col, uvf, smooth=True, flip=False, closed=False):
    """a grid of points G[i][j] as one surface; uvf(i, j, p) -> uv; col a colour or f(i, j)"""
    vs = [[B.bm.verts.new(p) for p in r] for r in G]; fs = []; J = len(G[0])
    for i in range(len(G) - 1):
        for j in range(J if closed else J - 1):
            j2 = (j + 1) % J; ix = [(i, j), (i, j2), (i + 1, j2), (i + 1, j)]; jx = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
            if flip: ix.reverse(); jx.reverse()
            if (vs[ix[0][0]][ix[0][1]].co - vs[ix[1][0]][ix[1][1]].co).length < 1e-6: ix.pop(0); jx.pop(0)
            f = B.bm.faces.new([vs[a][b] for a, b in ix]); f.material_index = mi; f.smooth = smooth; B.facecol[f] = col(i, j) if callable(col) else col; fs.append(f)
            for l, (a, b) in zip(f.loops, jx): l[B.uv].uv = uvf(a, b, l.vert.co)
    return vs, fs
def tubes(B, pts, r, mi, col, seg=5, caps=False): return tube(B, pts, r, mi, col, seg=seg, ulen=32, caps=caps)
def lampbell(B, c, d, r, mi, body=IRON_DK, light=LAMP, cage=True):
    """a searchlight: a bell, a rolled rim, a bright lens, two guard bars"""
    M = frame(c, d); lathe(B, [(r * 0.40, -r * 1.3), (r * 0.76, -r * 0.95), (r * 1.08, -r * 0.05), (r * 1.10, r * 0.22), (r * 0.94, r * 0.22)], 9, mi, body, M, caps=(True, False))
    fs, rg = lathe(B, [(r * 0.94, r * 0.08), (0.01, r * 0.20)], 9, mi, light, M, caps=(False, False))
    if cage and not FAR[0]:
        for a in (0.0, math.pi / 2): o = Vector((math.cos(a), math.sin(a), 0)); tubes(B, [M @ (o * -r * 1.05 + Vector((0, 0, r * 0.15))), M @ (o * -r * 0.5 + Vector((0, 0, r * 0.52))), M @ (o * r * 0.5 + Vector((0, 0, r * 0.52))), M @ (o * r * 1.05 + Vector((0, 0, r * 0.15)))], r * 0.055, mi, IRON_LT, seg=3)
def badge(B, c, d, r, mi):
    """the collector's mark: a dark dished plate, a raised gold ring, a cut violet stone (six facets)"""
    M = frame(c, d); lathe(B, [(r * 1.28, 0), (r * 1.22, 0.7), (0.02, 0.6)], 14, mi, IRON_DK, M, caps=(False, False)); lathe(B, [(r * 1.04, 0.6), (r * 1.0, 1.3), (r * 0.84, 1.3), (r * 0.80, 0.6)], 14, mi, GOLD, M, caps=(False, False))
    P = [(0, 0.66), (0.42, 0.18), (0.42, -0.18), (0, -0.66), (-0.42, -0.18), (-0.42, 0.18)]; o = [M @ Vector((x * r, y * r, 0.7)) for x, y in P]; i = [M @ Vector((x * r * 0.5, y * r * 0.5, 1.9)) for x, y in P]
    for k in range(6): B.quad([o[k], o[k - 1], i[k - 1], i[k]], mul(VIOLET, (1.5, 1.2, 0.8, 0.7, 1.0, 1.9)[k]), mi)
    tri_fan(B, i[::-1], mi, mul(VIOLET, 1.7))
def drift(B, pts, w, h, mi, col, seed, n=9):
    """blown sand lying along a line of ground points: (x, y, z) a -> b, w wide toward +/-x or y (a vector), h high, thinning to nothing at both ends"""
    a, b = V3(pts[0]), V3(pts[1]); W = V3(w); G = []
    for i in range(3):
        G.append([a.lerp(b, j / n) + W * (0.0 if i == 0 else (0.45 if i == 1 else 1.0) * (0.65 + 0.35 * math.sin(math.pi * j / n)) * (1 + 0.35 * noise.noise(Vector((j * 0.7, seed, 0))))) + Vector((0, 0, (h * (1.0, 0.62, 0.0)[i]) * math.sin(math.pi * j / n) * (1 + 0.5 * noise.noise(Vector((j * 0.9, seed + 3, 1))))+ 0.04)) for j in range(n + 1)])
    return sheet(B, G, mi, col, lambda i, j, p: (p.x / 32, p.y / 32), flip=(b - a).cross(W).z < 0)
def mir(q): return [(-p[0], p[1], p[2]) for p in (q[1], q[0], q[3], q[2])]                     # a side's quad for the other side, still facing out

# ---- the crawler -----------------------------------------------------------------------------------------------------------------------
@model
def lib_cr_hull_section():
    """a 35-long slice of the hull (four stand in a row, so every edge that crosses the ends is the same at both)"""
    B = Builder(); m = B.mat(mk3("hull")); Y0, Y1 = -17.5, 17.5
    for s in (1, -1):
        S = (lambda q: q) if s > 0 else mir
        low = S([(26, Y0, 8), (26, Y1, 8), (26, Y1, 29.5), (26, Y0, 29.5)]); back(B, low, m, RUST_DK)
        for k in range(2): plate(B, sub(low, 0.02 + k * 0.49, 0.49 + k * 0.49, 0.03, 0.93), 0.9, 0.7, m, mul(RUST, 0.92 + 0.1 * k))
        B.box((s * 39.6, 0, 31), (24.4, 35, 2.6), RUST_DK, m); B.box((s * 51.4, 0, 30.6), (1.2, 35, 3.8), RUST, m)
        for y in (-11.7, 0, 11.7): tri_fan(B, [(s * 26.4, y, 13), (s * 26.4, y, 29.7), (s * 49.5, y, 29.7)], m, RUST)
        tubes(B, [(s * 45.5, Y0, 27.4), (s * 45.5, Y1, 27.4)], 1.25, m, IRON, seg=6)
        for y in (-8, 9): B.box((s * 45.5, y, 27.6), (3.4, 1.2, 3.2), IRON_DK, m)
        fl = S([(50, Y0, 32), (50, Y1, 32), (36, Y1, 70), (36, Y0, 70)]); back(B, fl, m, mul(OCHRE_DK, 0.5)); n = (V3(fl[1]) - V3(fl[0])).cross(V3(fl[3]) - V3(fl[0])).normalized()
        flip = (lambda a, b: (a, b)) if s > 0 else (lambda a, b: (1 - b, 1 - a))
        P = [((0.012, 0.494), (0.02, 0.40), OCHRE, 1.3), ((0.506, 0.988), (0.02, 0.40), OCHRE_LT, 1.3), ((0.012, 0.330), (0.515, 0.975), OCHRE, 1.3), ((0.342, 0.700), (0.515, 0.975), OCHRE_DK, 0.7), ((0.712, 0.988), (0.515, 0.975), OCHRE_LT, 1.7)]
        for (u0, u1), (v0, v1), c, th in P:
            q = sub(fl, *flip(u0, u1), v0, v1); plate(B, q, th, 0.75, m, c)
            for u in (0.05, 0.95):
                for v in (0.08, 0.92): p = sub(q, u, 1, v, 1)[0]; riv(B, p + n * (th - 0.05), n, m, 0.62)
        plate(B, sub(fl, 0.0, 1.0, 0.415, 0.50), 1.0, 0.35, m, VIOLET); plate(B, sub(fl, 0.0, 1.0, 0.448, 0.466), 1.35, 0.15, m, GOLD)
        for k in range(5): q = sub(fl, *flip(0.375, 0.667), 0.555 + k * 0.078, 0.615 + k * 0.078); q[3] += n * 1.9; q[2] += n * 1.9; q[0] += n * 0.8; q[1] += n * 0.8; back(B, q, m, mul(IRON, 0.95)); back(B, [q[3], q[2], q[2] - n * 1.4, q[3] - n * 1.4], m, IRON_DK)      # a louvred air intake
        h = sub(fl, *flip(0.735, 0.965), 0.56, 0.93); g = [p + n * 1.6 for p in sub(h, 0.3, 0.7, 0.42, 0.42)[:2]]; tubes(B, [g[0], g[0] + n * 1.3, g[1] + n * 1.3, g[1]], 0.32, m, IRON_LT, seg=4)                                                                                 # a stowage hatch: its grip and hinges
        for u in (0.2, 0.8): p = sub(h, u, 1, 0.98, 1)[0] + n * 1.8; e = (V3(fl[1]) - V3(fl[0])).normalized(); tubes(B, [p - e * 1.6, p + e * 1.6], 0.55, m, IRON, seg=5, caps=True)
        drift(B, ((s * 50.4, -13, 32.3), (s * 50.4, 10, 32.3)), (-s * 5.0, 0, 0), 2.6 if s > 0 else 1.9, m, SAND, 3.0 + s, n=8)
        B.box((s * 36.7, 0, 71.0), (1.8, 35, 3.0), RUST_DK, m)
    top = [(-35.8, Y0, 71.0), (35.8, Y0, 71.0), (35.8, Y1, 71.0), (-35.8, Y1, 71.0)]; back(B, top, m, mul(RUST_DK, 0.6))
    for i in range(3):
        for j in range(2): plate(B, sub(top, i / 3 + 0.006, (i + 1) / 3 - 0.006, j / 2 + 0.012, (j + 1) / 2 - 0.012), 1.2, 0.7, m, (RUST_LT, mul(RUST_LT, 0.88), mul(RUST, 1.12))[(i + 2 * j) % 3])
    for x in (-12, 12): rivrow(B, (x, Y0, 72.1), (x, Y1, 72.1), 5, (0, 0, 1), m, 0.7)
    M = Matrix.Translation(Vector((-22, 3, 72.0))); lathe(B, [(5.2, 0), (5.2, 0.8), (4.5, 1.2), (0.02, 1.4)], 12, m, OCHRE_DK, M, caps=(False, False)); tubes(B, [(-24.4, 3, 73.0), (-24.2, 3, 73.46), (-19.8, 3, 73.46), (-19.6, 3, 73.0)], 0.3, m, IRON_LT, seg=4)
    drift(B, ((8, 15.5, 72.2), (32, 15.5, 72.2)), (0, -7.5, 0), 1.1, m, SAND, 9.0, n=8)
    B.finish("lib_cr_hull_section", ao=0.42, reach=6.0, rays=0.62, ground=False)

@model
def lib_cr_hull_bow():
    B = Builder(); m = B.mat(mk3("hull"))
    qa = [(-40, -78, 52), (40, -78, 52), (36, -40, 70), (-36, -40, 70)]; qb = [(-44, -100, 30), (44, -100, 30), (40, -78, 52), (-40, -78, 52)]; qc = [(-40, -106, 14), (40, -106, 14), (44, -100, 30), (-44, -100, 30)]
    nr = lambda q: (V3(q[1]) - V3(q[0])).cross(V3(q[3]) - V3(q[0])).normalized(); na, nb, nc = nr(qa), nr(qb), nr(qc)
    for q in (qa, qb, qc): back(B, q, m, mul(RUST_DK, 0.55))
    for i, (u0, u1) in enumerate(((0.006, 0.244), (0.256, 0.744), (0.756, 0.994))): plate(B, sub(qa, u0, u1, 0.03, 0.70 if i == 1 else 0.96), 1.4, 0.9, m, (OCHRE, OCHRE_LT, mul(OCHRE, 0.94))[i])
    slit = sub(qa, 0.27, 0.73, 0.76, 0.94); plate(B, slit, 0.6, 0.4, m, IRON_DK)                       # the driver's vision blocks under a hood
    for k in range(5): plate(B, sub(slit, 0.03 + k * 0.196, 0.185 + k * 0.196, 0.18, 0.72), 1.3, 0.35, m, (0.20, 0.42, 0.56, 1))
    q = sub(qa, 0.255, 0.745, 0.93, 0.93); B.quad([q[0] + na * 2.8 + Vector((0, -2.2, -0.8)), q[1] + na * 2.8 + Vector((0, -2.2, -0.8)), q[1] + na * 0.2 + Vector((0, 2.4, 1.2)), q[0] + na * 0.2 + Vector((0, 2.4, 1.2))], OCHRE_DK, m)
    for i in range(5): plate(B, sub(qb, i / 5 + 0.006, (i + 1) / 5 - 0.006, 0.04, 0.95), 1.4 + 0.5 * (i in (0, 4)), 0.9, m, mul(OCHRE_DK, (1.0, 1.12, 1.04, 1.12, 0.96)[i]))
    for i in range(4): plate(B, sub(qc, i / 4 + 0.006, (i + 1) / 4 - 0.006, 0.05, 0.93), 1.2, 0.8, m, mul(RUST, 1.0 + 0.1 * (i % 2)))
    for q, n2, v, th in ((qa, na, 0.065, 1.35), (qb, nb, 0.90, 1.45), (qb, nb, 0.09, 1.45)): a = sub(q, 0.015, 0.985, v, v); rivrow(B, a[0] + n2 * th, a[1] + n2 * th, 9, n2, m, 0.8)
    q = sub(qb, 0.0, 1.0, 1.0, 1.0); tubes(B, [q[0] + nb * 1.0, q[1] + nb * 1.0], 1.3, m, RUST_DK, seg=5); q = sub(qc, 0.0, 1.0, 1.0, 1.0); tubes(B, [q[0] + nc * 1.0, q[1] + nc * 1.0], 1.3, m, RUST_DK, seg=5)
    ck = [(44, -100, 30), (44, -40, 30), (36, -40, 70), (40, -78, 52)]; lw = [(40, -106, 14), (40, -40, 14), (44, -40, 30), (44, -100, 30)]
    for s in (1, -1):
        c = ck if s > 0 else mir(ck); back(B, c, m, mul(OCHRE_DK, 0.55)); f2 = (lambda a, b: (a, b)) if s > 0 else (lambda a, b: (1 - b, 1 - a))
        for (u0, u1), (v0, v1), col in (((0.03, 0.47), (0.05, 0.93), OCHRE), ((0.49, 0.97), (0.05, 0.50), OCHRE_DK), ((0.49, 0.97), (0.54, 0.95), OCHRE_LT)): plate(B, sub(c, *f2(u0, u1), v0, v1), 1.2, 0.8, m, col)
        back(B, lw if s > 0 else mir(lw), m, RUST_DK)
        tubes(B, [(s * 30, -94, 17), (s * 32.4, -106, 14), (s * 33.5, -117.6, 10)], [2.4, 2.4, 1.9], m, IRON_DK, seg=6); lathe(B, [(1.7, 0), (1.7, 9.5), (0.95, 9.7), (0.95, 17.5)], 7, m, IRON_LT, frame((s * 24, -100, 21), (s * 0.10, -1, -0.36)), caps=(False, False))        # push arm and its ram
        lathe(B, [(2.6, -1.2), (2.6, 1.2)], 8, m, IRON, frame((s * 33.5, -117.4, 10), (1, 0, 0)))
        p = V3(sub(qb, 0.5 + s * 0.34, 1, 0.44, 1)[0]); B.box(p + nb * 1.6 + Vector((0, -0.6, 0)), (7.6, 3.2, 3.0), IRON_DK, m); lampbell(B, p + nb * 4.0 + Vector((0, -2.6, 1.6)), (0, -1, -0.06), 3.3, m)
        o = V3((s * 15, -106.2, 18.5)); tubes(B, [o + Vector((math.cos(a) * 2.2, -0.6 - abs(math.sin(a)) * 2.6, 0)) for a in [math.pi * k / 5 for k in range(6)]], 0.75, m, IRON_LT, seg=5)         # towing eyes
        B.box((s * 15, -106.4, 18.5), (7.4, 1.6, 4.2), IRON_DK, m)
    badge(B, V3(sub(qa, 0.5, 1, 0.36, 1)[0]) + na * 1.4, na, 7.0, m)
    PR = [(-121.3, 1.7), (-119.6, 5.0), (-118.7, 9.0), (-118.9, 13.5), (-120.0, 17.6), (-121.2, 20.4)]; X = [-51.2 + 102.4 * k / 10 for k in range(11)]                                            # the blade: a curled mouldboard, worn bright low down
    col = lambda i, j: (mul(IRON_LT, 1.1), mul(RUST_LT, 0.95), RUST, mul(RUST, 0.92), RUST_DK)[i] if (i + j) % 7 else mul(RUST_LT, 0.9)
    sheet(B, [[(x, y, z) for x in X] for y, z in PR], m, col, lambda i, j, p: (p.x / 32, p.z / 32)); sheet(B, [[(x, y + 1.7, z) for x in X[::5]] for y, z in PR[::5]], m, RUST_DK, lambda i, j, p: (p.x / 32, p.z / 32), flip=True)
    tubes(B, [(-51.6, -120.3, 20.6), (51.6, -120.3, 20.6)], 1.15, m, RUST_DK, seg=6, caps=True)
    for k in range(4): x = -43.5 + k * 29; B.box((x, -116.2, 11), (1.4, 2.8, 16), RUST_DK, m)
    if FAR[0]: plate(B, [(-51, -121.1, 1.6), (51, -121.1, 1.6), (51, -120.1, 5.0), (-51, -120.1, 5.0)], 0.7, 0.2, m, mul(IRON_LT, 1.02))
    for k in range(12 if not FAR[0] else 0): x = -47 + k * 8.55; plate(B, [(x - 3.9, -121.1, 1.6), (x + 3.9, -121.1, 1.6), (x + 3.9, -120.1, 5.0), (x - 3.9, -120.1, 5.0)], 0.7, 0.4, m, mul(IRON_LT, 1.0 + 0.12 * (k % 2)))
    for s in (-1, 1):
        for k in range(3): B.box((s * 51.5, -119.5 - 0.5 * (k - 1) ** 2, 4.6 + k * 6.3), (1.0, 3.4, 6.3), GOLD if k % 2 else mul(IRON_DK, 0.8), m)
    drift(B, ((-46, -117.4, 1.7), (-4, -117.4, 1.7)), (0, 7, 0), 7, m, SAND, 4.0); drift(B, ((6, -117.4, 1.7), (44, -117.4, 1.7)), (0, 6, 0), 5, m, SAND, 5.0)
    fit(B, (-52, 1.6, 40.0), (52, 71.99, 121.6)); B.finish("lib_cr_hull_bow", ao=0.4, reach=7.0, rays=0.6)

@model
def lib_cr_hull_stern():
    B = Builder(); m = B.mat(mk3("hull")); Y = 102.2; W = lambda x0, x1, z0, z1, y=Y: [(x1, y, z0), (x0, y, z0), (x0, y, z1), (x1, y, z1)]; N = (0, 1, 0)      # (faces +y: the stern)
    B.box((0, 100.9, 45.75), (84, 2.4, 50.5), mul(RUST_DK, 0.7), m)
    for s in (-1, 1):
        for z0, z1, c in ((21.5, 36.5, RUST), (37.5, 52.0, RUST_LT), (53.0, 70.0, OCHRE_DK)): plate(B, W(*sorted((s * 27.2, s * 41.4)), z0, z1), 1.0, 0.8, m, c)
        rivrow(B, (s * 28.6, Y + 0.95, 22), (s * 28.6, Y + 0.95, 70), 7, N, m, 0.6)
        B.box((s * 24.6, 103.2, 42), (3.6, 3.0, 42.6), IRON, m); [plate(B, W(s * 24.6 - 1.75, s * 24.6 + 1.75, 23 + k * 7.6, 30.2 + k * 7.6, 104.72), 0.4, 0.3, m, GOLD if k % 2 else IRON_DK) for k in range(5)]        # the bay's posts, hazard blocks
        for k in range(0 if FAR[0] else 3): lathe(B, [(1.9, -2.2), (1.9, 2.2)], 7, m, IRON_LT, frame((s * (4.6 + k * 7.0), 103.5, 22.6), (1, 0, 0)), caps=(False, False))                                      # hinge knuckles
        lathe(B, [(0.3, -1.7), (2.4, -1.4), (1.3, 0), (2.4, 1.4), (0.3, 1.7)], 8, m, IRON, frame((s * 19.0, 103.8, 66.4), (1, 0, 0)), caps=(False, False))                                       # chain sheaves
        c = [Vector((s * 19.0, 104.9, 65.0 - 20.0 * t)) + Vector((0, 0.35 * math.sin(math.pi * t), 0)) for t in [k / 10 for k in range(11)]]; tube(B, c, [0.66 if k % 2 else 0.30 for k in range(11)], m, IRON_LT, seg=4, caps=False); B.box((s * 19.0, 104.4, 44.5), (2.6, 1.0, 2.4), IRON_LT, m)
        lathe(B, [(2.2, 0), (2.1, 1.1), (1.75, 1.2)], 10, m, IRON_DK, frame((s * 30.6, 103.0, 63), N), caps=(False, False)); lathe(B, [(1.75, 1.0), (1.2, 1.55), (0.02, 1.7)], 10, m, REDL, frame((s * 30.6, 103.0, 63), N), caps=(False, False))      # tail lamps
        for x in (-2.9, 2.9): tubes(B, [(s * 36.6 + x, 103, 24), (s * 36.6 + x, 104.4, 24.6), (s * 36.6 + x, 104.4, 71), (s * 36.6 + x, 102.4, 74.0), (s * 36.6 + x, 99.5, 74.2)], 0.45, m, IRON_LT, seg=4)
        for k in range(0, 8, 2 if FAR[0] else 1): tubes(B, [(s * 36.6 - 2.9, 104.4, 27 + k * 5.9), (s * 36.6 + 2.9, 104.4, 27 + k * 5.9)], 0.36, m, IRON_LT, seg=3)
        lathe(B, [(2.7, 0), (2.5, 1.5), (1.9, 1.9), (1.9, 5.6), (2.3, 5.9), (2.2, 7.0), (1.5, 6.2)], 7, m, (0.36, 0.30, 0.28, 1), Matrix.Translation(Vector((s * 21, 86, 72.2))), caps=(False, True))        # exhaust stubs
    door = W(-22.6, 22.6, 23.4, 62.4, 101.9 + 0.4); back(B, door, m, mul(IRON_DK, 0.45))
    for i in range(2):
        for j in range(4): plate(B, sub(door, i / 2 + 0.012, (i + 1) / 2 - 0.012, j / 4 + 0.016, (j + 1) / 4 - 0.016), 0.55, 0.7, m, mul(IRON_DK, (1.05, 0.86)[(i + j) % 2]))
    for k in range(5): plate(B, W(-21.6, 21.6, 27.0 + k * 7.6, 28.4 + k * 7.6, 102.7), 0.7, 0.3, m, mul(IRON, 0.8))                                                                                                 # the ramp's grip bars
    slab(B, (0, 103.2, 65.0), (53, 3.2, 3.4), m, IRON, bev=0.5, segs=1); rivrow(B, (-17, 104.8, 65.0), (17, 104.8, 65.0), 8, N, m, 0.55); plate(B, W(-26.4, 26.4, 67.2, 70.4), 0.9, 0.5, m, OCHRE)
    slab(B, (0, 103.0, 21.8), (50, 2.6, 2.6), m, RUST_DK, bev=0.4, segs=1)
    for k in range(5):                                                # spare track links, pinned to the roof
        y = 64.6 + k * 3.9; T = lambda x, d, z: [(-x, y - d, z), (x, y - d, z), (x, y + d, z), (-x, y + d, z)]; plate(B, T(11, 1.75, 72.3), 1.9, 0.35, m, mul(IRON_DK, 1.05 + 0.25 * (k % 2))); plate(B, T(9.5, 0.6, 74.1), 0.9, 0.2, m, IRON)
    for x in (-11.4, 11.4): tubes(B, [(x, 62.8, 73.4), (x, 82.0, 73.4)], 0.55, m, IRON_LT, seg=5, caps=True)
    for x in (-39, -19.5, 0, 19.5, 39): tubes(B, [(x, 99, 70.8), (x, 99, 80.0)], 0.42, m, IRON_LT, seg=4)
    for z in (75.6, 80.0): tubes(B, [(-39.4, 99, z), (39.4, 99, z)], 0.42, m, IRON_LT, seg=5, caps=True)
    drift(B, ((-36, 97, 72.2), (-6, 97, 72.2)), (0, -6, 0), 1.6, m, SAND, 6.0, n=7)
    fit(B, (-42, 20.5, -105.6), (42, 80.4, -62.5)); B.finish("lib_cr_hull_stern", ao=0.4, reach=6.0, rays=0.6, ground=False)

@model
def lib_cr_bridge():
    B = Builder(); m = B.mat(mk3("hull")); GL = (0.24, 0.50, 0.62, 1)
    slab(B, (0, 0, 0.9), (67.0, 47.5, 1.8), m, IRON_DK, bev=0.4, segs=1)                              # the walkway deck
    R = [([(-31, -20, 1.8), (31, -20, 1.8), (31, -20, 27), (-31, -20, 27)], 5), ([(31, -20, 1.8), (31, 20, 1.8), (31, 20, 27), (31, -20, 27)], 3), ([(-31, 20, 1.8), (-31, -20, 1.8), (-31, -20, 27), (-31, 20, 27)], 3), ([(31, 20, 1.8), (-31, 20, 1.8), (-31, 20, 27), (31, 20, 27)], 3)]
    for w, (q, n) in enumerate(R):
        back(B, q, m, mul(RUST_DK, 0.55)); nn = (V3(q[1]) - V3(q[0])).cross(Vector((0, 0, 1))).normalized()
        for k in range(n):
            cx = 0.5 * (k + k + 1) / n; door = w in (1, 2) and k == 1
            if door:                                                  # the side doors: a frame, a shut leaf with a round light, a grip
                p = sub(q, k / n + 0.02, (k + 1) / n - 0.02, 0.02, 0.88); plate(B, p, 1.5, 1.2, m, IRON); plate(B, sub(p, 0.12, 0.88, 0.05, 0.94), 1.9, 0.5, m, OCHRE_LT)
                c = V3(sub(p, 0.5, 1, 0.70, 1)[0]) + nn * 1.8; lathe(B, [(2.4, 0), (2.3, 0.6), (1.7, 0.6)], 10, m, IRON_LT, frame(c, nn), caps=(False, False)); lathe(B, [(1.75, 0.4), (0.02, 0.7)], 10, m, GL, frame(c, nn), caps=(False, False)); g = V3(sub(p, 0.76, 1, 0.42, 1)[0]) + nn * 2.2; tubes(B, [g + Vector((0, 0, -1.6)), g + nn * 0.6, g + Vector((0, 0, 1.6))], 0.3, m, IRON_LT, seg=4)
            elif w == 3: plate(B, sub(q, k / n + 0.008, (k + 1) / n - 0.008, 0.03, 0.95), 1.0, 0.8, m, mul(OCHRE, 0.90 + 0.14 * (k % 2)))
            else:
                plate(B, sub(q, k / n + 0.008, (k + 1) / n - 0.008, 0.03, 0.56), 1.0, 0.8, m, mul(OCHRE, 0.90 + 0.14 * ((k + w) % 2))); plate(B, sub(q, k / n + 0.008, (k + 1) / n - 0.008, 0.60, 0.95), 1.0, 0.8, m, mul(OCHRE_DK, 1.0 + 0.12 * ((k + w) % 2)))
        a = sub(q, 0.02, 0.98, 0.58, 0.58)
        if w == 0: rivrow(B, a[0] + nn * 0.6, a[1] + nn * 0.6, 8, nn, m, 0.55)
    G = [([(-31, -20, 27), (31, -20, 27), (27, -16, 40), (-27, -16, 40)], 5), ([(31, -20, 27), (31, 20, 27), (27, 16, 40), (27, -16, 40)], 3), ([(-31, 20, 27), (-31, -20, 27), (-27, -16, 40), (-27, 16, 40)], 3), ([(31, 20, 27), (-31, 20, 27), (-27, 16, 40), (27, 16, 40)], 3)]
    for w, (q, n) in enumerate(G):                                    # the window band: panes leaning in, each with its own streak of sky, set between posts
        nn = (V3(q[1]) - V3(q[0])).cross(V3(q[3]) - V3(q[0])).normalized(); back(B, q, m, IRON_DK)
        for k in range(n):
            p = sub(q, k / n + 0.022, (k + 1) / n - 0.022, 0.16, 0.86); p = [x + nn * 0.35 for x in p]; vs = [B.bm.verts.new(x) for x in p]; f = B.bm.faces.new(vs); f.material_index = m; B.facecol[f] = GL if w != 3 else mul(GL, 0.7)
            for l in f.loops: l[B.uv].uv = (0.10, 0.10)
            for v, t in zip(vs, ((0.5, 0.5, 0.55), (0.7, 0.72, 0.75), (2.0, 1.75, 1.55), (1.2, 1.15, 1.1)) if k % 2 else ((0.7, 0.7, 0.75), (0.5, 0.5, 0.55), (1.2, 1.15, 1.1), (1.9, 1.7, 1.5))): tint(B, v, t)
        for k in (range(n + 1) if w != 3 else (0, n)): u = min(0.985, max(0.0, k / n - 0.012)); plate(B, sub(q, u, u + 0.024 if n == 5 else u + 0.03, 0.02, 0.98), 1.1, 0.3, m, OCHRE_DK)
        plate(B, sub(q, 0, 1, 0.0, 0.13), 1.0, 0.4, m, OCHRE); plate(B, sub(q, 0, 1, 0.88, 1.0), 1.0, 0.4, m, OCHRE)
    slab(B, (0, 0, 41.0), (58.5, 37, 2.2), m, RUST, bev=0.6, segs=1); B.box((0, 2, 42.6), (44, 26, 1.4), RUST_DK, m); B.quad([(-28.5, -21.4, 39.6), (28.5, -21.4, 39.6), (28.5, -17, 41.4), (-28.5, -17, 41.4)], IRON_DK, m)          # roof, sun visor
    for s in (-1, 1):
        lathe(B, [(2.6, 0), (2.4, 0.9), (1.2, 1.1), (1.2, 2.6)], 6, m, IRON_DK, Matrix.Translation(Vector((s * 20, -12, 41.8))), caps=(False, False)); tubes(B, [(s * 20 - 5.0, -12, 47.6), (s * 20 - 4.8, -12, 44.4), (s * 20 + 4.8, -12, 44.4), (s * 20 + 5.0, -12, 47.6)], 0.55, m, IRON, seg=4); lampbell(B, (s * 20, -15.4, 47.6), (s * 0.05, -1, -0.12), 4.5, m)
        B.box((s * 15, 7, 44.3), (8, 7, 2.6), OCHRE_DK, m); [plate(B, [(s * 15 - 3.2, 4.4 + 2.1 * k, 45.6), (s * 15 + 3.2, 4.4 + 2.1 * k, 45.6), (s * 15 + 3.2, 5.4 + 2.1 * k, 45.6), (s * 15 - 3.2, 5.4 + 2.1 * k, 45.6)], 0.45, 0.2, m, IRON_DK) for k in range(3)]                       # vent boxes
    lathe(B, [(2.6, 0), (2.6, 1.0), (1.7, 1.4), (1.5, 22), (1.8, 22.2), (1.8, 23.2), (1.0, 23.4), (0.7, 36)], 7, m, IRON_DK, Matrix.Translation(Vector((6, 8, 43.0))), caps=(False, False))                      # the mast
    for z, L in ((58, 9), (66, 18)): tubes(B, [(6 - L / 2, 8, z), (6 + L / 2, 8, z)], 0.6, m, IRON_LT, seg=5, caps=True)
    for x in (-2.6, 14.6): lathe(B, [(0.9, 0), (1.0, 1.4), (0.02, 2.0)], 7, m, REDL, Matrix.Translation(Vector((x, 8, 66.4))), caps=(True, False))
    dish = [[(6 + 7.2 * u, 5.2 - 1.6 * math.cos(u * 1.35) - 0.5 * (1 - (2 * v) ** 2), 70.2 + 3.4 * v) for u in [k / 4 - 1 for k in range(9)]] for v in (-0.5, 0, 0.5)]; sheet(B, dish, m, OCHRE_LT, lambda i, j, p: (p.x / 32, p.z / 32)); tubes(B, [(6, 8, 70.2), (6, 3.6, 70.2)], 0.45, m, IRON, seg=4); tubes(B, [(6, 4.0, 71.6), (6, 0.6, 71.2)], 0.22, m, IRON_LT, seg=3); riv(B, (6, 0.9, 71.2), (0, -1, 0), m, 0.9, REDL)      # a curved radar scanner with its feed
    for dx, z, h in ((-3.2, 66, 27), (3.2, 66, 21), (0, 78, 25)): tube(B, [(6 + dx, 8, z), (6 + dx, 8, z + h * 0.5), (6 + dx + 0.35, 8, z + h)], [0.34, 0.24, 0.12], m, IRON_LT, seg=4, caps=False)
    tube(B, [(-14, 12, 42), (-14, 12, 56), (-14.8, 12.4, 68)], [0.42, 0.3, 0.14], m, IRON_LT, seg=4, caps=False)
    for x, y in ((-24, 14), (26, 14)): tubes(B, [(6, 8, 65.6), (x, y, 42.2)], 0.16, m, IRON_DK, seg=3)      # stays
    rail = [(-33.6, 24, 0), (-33.6, -23.8, 0), (33.6, -23.8, 0), (33.6, 24, 0)]
    for z in (5.4, 9.4): tubes(B, [(x, y, z) for x, y, _ in rail], 0.42, m, IRON_LT, seg=4)
    for x, y in [(-33.6, 24), (-33.6, 0), (33.6, 24), (33.6, 0)] + [(-33.6 + 16.8 * k, -23.8) for k in range(5)]: tubes(B, [(x, y, 1.4), (x, y, 9.4)], 0.38, m, IRON, seg=4)
    slab(B, (0, 26.0, 2.4), (14, 10, 4.4), m, IRON_DK, bev=0.6, segs=1); lathe(B, [(4.4, 0), (4.4, 0.7), (3.8, 1.1), (0.02, 1.4)], 10, m, OCHRE_DK, Matrix.Translation(Vector((0, 26, 4.6))), caps=(False, False)); lathe(B, [(1.5, 0), (1.7, 0.3), (1.5, 0.6)], 8, m, IRON_LT, Matrix.Translation(Vector((0, 26, 5.9))), caps=(False, True))
    badge(B, (0, -20.9, 15.8), (0, -1, 0), 4.9, m)
    fit(B, (-34.35, 0, -31.0), (34.35, 103.0, 24.35)); B.finish("lib_cr_bridge", ao=0.36, reach=5.0, rays=0.55)

# ---- the Glasslands ------------------------------------------------------------------------------------------------------------------
GA, GB, GC, GD = (0.66, 0.90, 0.95, 1), (0.50, 0.78, 0.86, 1), (0.40, 0.62, 0.72, 1), (0.84, 1.0, 1.02, 1)
def shard(B, p, yaw, w, t, h, lean, mg, col, seed, cut=0.6):
    """a broken sheet standing in the ground: thick, wedge-shaped, its top snapped at a slant, one long chip out of an edge, the breaks bright"""
    r = random.Random(seed); d, n = Vector((math.cos(yaw), math.sin(yaw), 0)), Vector((-math.sin(yaw), math.cos(yaw), 0)); L = d * lean[0] + n * lean[1] + Vector((0, 0, 1)); c = V3(p)
    out = [(-0.5, 0), (-0.42, 0.55), (-0.30 + r.uniform(-0.1, 0.1), 1.0), (0.12, 0.80), (0.24, cut + 0.10), (0.44, cut), (0.5, 0)]; F, K = [], []
    for x, z in out: th = t * (1 - 0.55 * z); q = c + d * (x * w) + L * (z * h); F.append(B.bm.verts.new(q - n * th * 0.5)); K.append(B.bm.verts.new(q + n * th * 0.5))
    ks = [0.55, 0.92, 1.35, 1.2, 1.0, 1.15, 0.62]
    for a, vs in ((F, 1), (K, 0)):
        for i, v in enumerate(a): tint(B, v, (ks[i],) * 3)
        ix = [(0, 6, 5, 4), (0, 4, 3, 1), (1, 3, 2)]
        for g, t2 in zip(ix, (0.95, 1.08, 1.2)):
            f = B.bm.faces.new([a[i] for i in (g if vs else g[::-1])]); f.material_index = mg; B.facecol[f] = mul(col, t2 * (1 if vs else 0.86))
            for l in f.loops: q = l.vert.co - c; l[B.uv].uv = (q.dot(d) / 26 + seed * 0.37, q.z / 26)
    for i in range(6): f = B.bm.faces.new((K[i], K[i + 1], F[i + 1], F[i])); f.normal_update(); f.material_index = mg; B.facecol[f] = mul(GD, 1.25 if i in (1, 2, 3, 4) else 0.9)
def fused(B, c, rx, ry, h, mi, seed, seg=18, col=(1.02, 0.92, 0.76, 1)):
    """sand melted into a low rippled skirt: tongues of flow running out unevenly, pale like the ground round it"""
    G = []; rx0, ry0 = rx, ry; reach = [1 + 0.42 * noise.noise(Vector((math.cos(k / seg * TAU) * 2.3 + seed, math.sin(k / seg * TAU) * 2.3, 5))) + 0.10 * math.sin(k * 2.6 + seed) for k in range(seg)]
    for i, (q, z) in enumerate(((0.05, 1.0), (0.42, 0.86), (0.62, 0.42), (0.74, 0.52), (0.90, 0.16), (1.02, 0.0))):
        G.append([(c[0] + math.cos(k / seg * TAU) * rx0 * q * (1 + (reach[k] - 1) * q), c[1] + math.sin(k / seg * TAU) * ry0 * q * (1 + (reach[k] - 1) * q), c[2] + h * z * (1 + 0.35 * noise.noise(Vector((math.cos(k / seg * TAU) * 2 + seed, math.sin(k / seg * TAU) * 2, i)))) * (0 if i == 5 else 1)) for k in range(seg)])
    vs, fs = sheet(B, G, mi, col, lambda i, j, p: (p.x / 32, p.y / 32), closed=True, flip=True)
    for i, r in enumerate(vs):
        for v in r: k = (1.02, 1.0, 0.86, 1.12, 1.0, 1.08)[i]; tint(B, v, (k, k, k * 0.98))

@model
def lib_gl_shards():
    B = Builder(); ms = B.mat(mk2("menhir")); mg = B.mat(mk3("flow")); r = random.Random(SEED3 + 30); fused(B, (0.5, -0.5, 0), 11.5, 9.0, 1.5, ms, 3.0)
    for k, (x, y, w, h, yaw, ln) in enumerate(((-2.5, 2.5, 8.4, 12.9, 0.35, -0.16), (4.6, 3.6, 6.8, 10.2, -0.35, 0.22), (-7.8, -1.8, 6.2, 8.6, 0.9, -0.34), (1.6, -3.8, 6.0, 7.2, -0.15, 0.10), (9.6, -1.6, 5.4, 7.6, -0.75, 0.38), (-3.8, -7.6, 4.4, 4.6, 0.5, -0.3), (6.2, -7.8, 4.0, 4.2, -0.6, 0.35), (-10.5, 4.8, 4.2, 5.2, 1.3, -0.42), (12.0, 5.4, 3.8, 4.8, -1.2, 0.4))):
        shard(B, (x, y, 0.1), yaw, w * 1.12, 1.7, h, (ln, 0.16 * (-1) ** k), mg, (GD, GA, mul(GB, 1.15))[k % 3], 40 + k, cut=0.5 + 0.12 * (k % 3))
    for k in range(9):                                                # splinters lying about
        a = k / 9 * TAU + 0.3; q = 0.80 + 0.22 * (k % 2); x, y = 1 + math.cos(a) * 14 * q, math.sin(a) * 11.5 * q; s = r.uniform(1.2, 2.2); b = r.uniform(0, TAU); P = [Vector((x + math.cos(b + t) * s * e, y + math.sin(b + t) * s * e, 0.15 + z)) for t, e, z in ((0, 1.5, 0.1), (2.2, 0.8, 0.0), (4.0, 1.0, 0.2))]; ap = Vector((x, y, 0.9))
        for i in range(3): tri_fan(B, [P[i], P[(i + 1) % 3], ap], mg, mul(GD, (0.75, 1.0, 1.25)[i]))
    for x, y, q in ((-5.5, 6.6, 1.5), (7.0, 8.0, 1.2), (-9.6, -5.4, 1.3)): pebble(B, (x, y, 0.0), (q * 1.4, q), q, ms, FUSED_DK, r, sub=1, amp=0.3)
    fit(B, (-13.7, 0, -15.05), (17.31, 12.89, 12.28)); B.finish("lib_gl_shards", ao=0.28, reach=4.0, rays=0.45, bounce=0.10)

@model
def lib_gl_spire():
    B = Builder(); ms = B.mat(mk2("menhir")); mg = B.mat(mk3("flow")); r = random.Random(SEED3 + 31); fused(B, (0, 0, 0), 17.5, 15.5, 3.4, ms, 8.0, seg=16)
    def tall(c, d, L, R, col, seg, tw, sh=0.80):                      # a tall crystal with stepped shoulders: broad and narrow faces in turn, frosted low down, a bright cut head
        M = frame(c, d); rf = lambda k, i: (1.0 if k % 2 else 0.86) * (1 + 0.05 * math.sin(k * 2.4 + i)); prof = [(R * 0.80, 0), (R * 1.0, L * 0.10), (R * 0.93, L * 0.44), (R * 0.97, L * 0.46), (R * 0.84, L * sh), (R * 0.36, L * (0.90 + 0.02 * (seg % 3))), (0.02, L)]
        fs, rg = lathe(B, prof, seg, mg, col, M, smooth=False, caps=(False, False), rf=rf, a0=tw, tile=26)
        for i, f in enumerate(fs): B.facecol[f] = mul(col, 0.70 + 0.10 * ((i * 3 + i // seg) % 7))
        for i, k in enumerate((0.46, 0.74, 0.96, 1.10, 1.08, 1.45, 1.7)):
            for v in rg[i]: tint(B, v, (k, k, k))
    tall((0, 0, 0.5), (0.03, 0.02, 1), 78, 7.0, GA, 8, 0.2)
    for x, y, L, R, col, tw in ((5.6, 2.6, 57, 4.3, GB, 0.9), (-5.0, 3.6, 47, 3.8, GC, 0.3), (-1.6, -5.8, 39, 3.9, GD, 1.4)): tall((x, y, 0.4), (x * 0.011, y * 0.011, 1), L, R, col, 6, tw, 0.76)      # grown against the main one
    for k in range(6): a = k * TAU / 6 + r.uniform(-0.25, 0.25); q = r.uniform(8.5, 12.5); t = r.uniform(0.28, 0.62); gem(B, (math.cos(a) * q, math.sin(a) * q, 0.6), (math.cos(a) * t, math.sin(a) * t, 1), r.uniform(12, 29) * (1.15 - t * 0.6), r.uniform(1.7, 3.0), mg, (GD, GA, GB, GC)[k % 4], a0=r.uniform(0, 1))
    for k in range(6): a = k * TAU / 6 + 0.5; spike(B, (math.cos(a) * 15.5, math.sin(a) * 14.0, 0.4), (math.cos(a) * 0.9, math.sin(a) * 0.9, 1), r.uniform(4, 7), 0.9, mg, GD)
    for x, y, q in ((-14, 9, 3.0), (13, -9.5, 2.6), (-9, -13.5, 2.2)): pebble(B, (x, y, -0.3), (q * 1.3, q), q * 0.9, ms, FUSED_DK, r, sub=1, amp=0.32)
    fit(B, (-22.96, -1.05, -23.28), (19.73, 78.9, 17.83)); B.finish("lib_gl_spire", ao=0.26, reach=6.0, rays=0.42, bounce=0.10)

@model
def lib_gl_wall():
    """48 long: fused columns grown shoulder to shoulder in two rows, a broken crest, light in the seams, a melted sand foot"""
    B = Builder(); ms = B.mat(mk2("menhir")); mg = B.mat(mk3("flow")); r = random.Random(SEED3 + 32); N = 10
    for row, (y, n) in enumerate(((-1.7, N), (1.7, N - 1))):
        for k in range(n):
            x = -21.9 + 43.8 * (k + 0.5 * row) / (N - 1); h = 45.5 + 5.0 * math.sin(k * 1.9 + row * 2.0) + r.uniform(-2.5, 2.5) - 3.5 * row; R = 2.95 + 0.25 * (k % 3); col = (GB, GA, GC, GA)[(k + row) % 4]
            fs, rg = lathe(B, [(R * 1.02, 1.5), (R * 1.02, h * 0.42), (R * 0.95, h * 0.88), (0.05, h)], 6, mg, col, Matrix.Translation(Vector((x, y, 0))), smooth=False, caps=(False, False), a0=r.uniform(-0.12, 0.12) + math.pi / 6, tile=26, rf=lambda q, i: 1 + 0.07 * math.sin(q * 2.2 + i + k))
            top = Vector((r.uniform(-1.7, 1.7), r.uniform(-0.6, 0.6), 0))
            for v in rg[3]: v.co += top
            for v in rg[2]: v.co.z += (v.co.x - x) * 0.55 * (-1) ** k   # the heads are snapped at a slant
            for i, f in enumerate(fs): B.facecol[f] = mul(col, 0.70 + 0.11 * ((i * 5 + i // 6) % 5))
            for i, q in enumerate((0.42, 0.95, 1.12, 1.6)):
                for v in rg[i]: tint(B, v, (q, q, q))
            for f in fs[:12]:                                         # faces turned to the other row are never seen
                f.normal_update()
                if f.normal.y * (-1 if row == 0 else 1) < -0.35: B.facecol.pop(f, None); B.bm.faces.remove(f)
    for x, h, y in ((-18, 7.0, -0.3), (-6.5, 11.5, 0.4), (6, 6.5, -0.2), (15.5, 9, 0.3)): gem(B, (x, y, 40), (0.16 * math.sin(x), 0, 1), h + 5, 2.0, mg, GD, seg=4)
    for s in (-1, 1):                                                 # the melted foot, both sides, the same height at both ends
        X = [-25 + 50 * k / 12 for k in range(13)]; w = [math.sin(math.pi * k / 12) for k in range(13)]
        G = [[(x, s * (5.0 - 0.6 * abs(noise.noise(Vector((x * 0.2, s, 1)))) * w[k]), 0) for k, x in enumerate(X)], [(x, s * (4.2 + 0.7 * noise.noise(Vector((x * 0.23, s, 4))) * w[k]), 2.2 + 1.2 * noise.noise(Vector((x * 0.31, s, 7))) * w[k]) for k, x in enumerate(X)], [(x, s * 2.6, 4.2 + 1.8 * noise.noise(Vector((x * 0.27, s, 9))) * w[k]) for k, x in enumerate(X)]]
        vs, fs = sheet(B, G, ms, FUSED, lambda i, j, p: (p.x / 32, (p.z + abs(p.y)) / 32), flip=s > 0); [tint(B, v, (0.78, 0.76, 0.74)) for v in vs[0]]; [tint(B, v, (1.15, 1.14, 1.10)) for v in vs[2]]
    for x in (-25, 25): B.quad([(x, -5.0, 0), (x, 5.0, 0), (x, 2.6, 4.2), (x, -2.6, 4.2)][:: (1 if x > 0 else -1)], FUSED_DK, ms)
    for x, s, q in ((-14, -1, 1.6), (9, -1, 1.9), (3, 1, 1.7)): pebble(B, (x, s * 3.4, 0.6), (q * 1.4, q * 0.8), q, ms, FUSED_LT, r, sub=1, amp=0.3)
    fit(B, (-25.0, 0, -5.0), (25.51, 57.18, 5.0)); B.finish("lib_gl_wall", ao=0.24, reach=4.5, rays=0.42, bounce=0.10)

@model
def lib_gl_dais():
    B = Builder(); ms = B.mat(mk2("menhir")); mg = B.mat(mk3("flow")); A0 = math.pi / 6; C = lambda k: Vector((math.cos(A0 + k * TAU / 6), math.sin(A0 + k * TAU / 6), 0)); up = Vector((0, 0, 1))
    def step(r0, r1, z0, z1, col):
        fs, rg = lathe(B, [(r0, z0), (r0 * 0.995, z1 - 0.9), (r0 * 0.978, z1), (r1, z1)], 6, ms, col, a0=A0, smooth=False, caps=(False, False))
        for v in rg[0]: tint(B, v, (0.62, 0.60, 0.58))
        for v in rg[2]: tint(B, v, (1.15, 1.13, 1.08))
    step(42, 32, 0, 4.0, FUSED); step(33, 0.02, 4.0, 8.0, FUSED_LT)
    for k in range(6):
        a, b = C(k), C(k + 1); n = (a + b).normalized()
        for j in range(3): u0, u1 = j / 3 + 0.02, (j + 1) / 3 - 0.02; plate(B, [a.lerp(b, u0) * 40.3 + up * 4.0, a.lerp(b, u1) * 40.3 + up * 4.0, a.lerp(b, u1) * 33.8 + up * 4.0, a.lerp(b, u0) * 33.8 + up * 4.0], 0.35, 0.35, ms, mul(FUSED_LT, 0.90 + 0.12 * ((j + k) % 2)))       # paving on the lower step
        for r0, r1, col, g in ((30.8, 21.2, GA, 0.96), (20.0, 9.6, GB, 0.90)): plate(B, [a * r0 * 0.97 + b * r0 * 0.03 + up * 8.0, b * r0 * 0.97 + a * r0 * 0.03 + up * 8.0, b * r1 * 0.95 + a * r1 * 0.05 + up * 8.0, a * r1 * 0.95 + b * r1 * 0.05 + up * 8.0], 0.30, 0.5, mg, mul(col, g + 0.16 * (k % 2)))   # inlaid glass, two rings
        plate(B, [a * 7.9 + up * 8.0, b * 7.9 + up * 8.0, b * 0.6 + up * 8.3, a * 0.6 + up * 8.3], 0.55, 0.4, mg, mul(GD, 0.95 + 0.3 * (k % 2)))                                       # the star at the heart
        for u in (() if FAR[0] else (0.5,)): p = a.lerp(b, u) * 32.95 + up * 6.0; M = frame(p, n); vs = [B.bm.verts.new(M @ Vector(q)) for q in ((0, 1.3, 0.1), (-1.3, 0, 0.1), (0, -1.3, 0.1), (1.3, 0, 0.1), (0, 0, 0.8))]; [B.facecol.__setitem__(f, mul(GD, 0.8 + 0.25 * i)) or setattr(f, "material_index", mg) or setattr(f, "smooth", True) for i, f in enumerate([B.bm.faces.new((vs[i], vs[(i + 1) % 4], vs[4])) for i in range(4)])]      # studs on the riser
        c = a * 37.6; lathe(B, [(3.3, 3.8), (3.2, 5.0), (1.6, 5.5)], 6, ms, FUSED_DK, Matrix.Translation(c), caps=(False, False), a0=A0); gem(B, c + up * 4.8, tuple(up + a * 0.10), 8.4, 1.75, mg, GD, seg=5)
        for s in ((1,) if FAR[0] else (-1, 1)): t = Vector((-a.y, a.x, 0)) * s; spike(B, c + t * 1.2 + up * 4.8, tuple(up + t * 0.45 - a * 0.1), 4.6, 0.95, mg, GA)
    fit(B, (-36.37, 0, -42.0), (36.37, 13.3, 42.0)); B.finish("lib_gl_dais", ao=0.28, reach=5.0, rays=0.5, bounce=0.08)

# ---- camp, road, village ---------------------------------------------------------------------------------------------------------------
@model
def lib_canvas_awning():
    B = Builder(); mt = B.mat(mk3("awning")); m = B.mat(mk2("steel")); mr = B.mat(mk2("rope")); WD, BR = (0.62, 0.48, 0.36, 1), (0.84, 0.64, 0.34, 1); N, K = 24, 5; ribs = 4
    def top(u, t):                                                    # hung from the wall rail to the front bar, bellied between, tight over the ribs
        rib = 0.5 - 0.5 * math.cos(u * ribs * TAU); bag = math.sin(math.pi * t); return Vector((-15.6 + 31.2 * u, -0.5 - 11.2 * t, 20.0 - 4.7 * t - 0.75 * bag * (0.35 + 0.65 * rib) + 0.12 * noise.noise(Vector((u * 9, t * 3, 2)))))
    G = [[top(j / N, i / K) for j in range(N + 1)] for i in range(K + 1)]; vs, fs = sheet(B, G, mt, WHITE, lambda i, j, p: (j / N * 4, 1 - i / K * 0.80), flip=True)
    for i, r in enumerate(vs):
        for j, v in enumerate(r): q = 1.08 - 0.22 * math.sin(math.pi * i / K) * (0.5 - 0.5 * math.cos(j / N * ribs * TAU)); tint(B, v, (q, q, q))
    H = []                                                            # the valance: eight scallops with a bound hem, swinging a little
    for i, t in enumerate((0.0, 0.55, 1.0)): H.append([Vector((-15.6 + 31.2 * j / 32, -11.85 - 0.55 * t * (0.4 + 0.6 * math.sin(j * 0.55)), 15.25 - t * (0.95 + 1.3 * math.sin(math.pi * ((j % 4) / 4 if j % 4 else 0.0)) ** 0.8))) for j in range(33)])
    vs, fs = sheet(B, H, mt, WHITE, lambda i, j, p: (j / 32 * 4, 0.20 - 0.19 * i / 2), flip=True); [tint(B, v, (0.80, 0.78, 0.76)) for v in vs[2]]
    tubes(B, [(-15.9, -0.3, 20.1), (15.9, -0.3, 20.1)], 0.42, m, WD, seg=6, caps=True); tubes(B, [(-15.9, -11.75, 15.25), (15.9, -11.75, 15.25)], 0.38, m, WD, seg=6, caps=True)
    for s in (-1, 1):
        x = s * 14.9; slab(B, (x, 0.1, 17.4), (1.5, 0.6, 6.2), m, IRON_DK, bev=0.15, segs=1); [riv(B, (x, -0.2, z), (0, -1, 0), m, 0.3) for z in (15.2, 18.6)]
        tubes(B, [(x, -0.2, 15.6), (x, -5.0, 15.7), (x, -9.4, 15.0), (x, -11.6, 15.1)], 0.30, m, IRON, seg=5); tubes(B, [(x, -0.2, 17.6), (x, -3.0, 17.0), (x, -5.0, 15.8)], 0.22, m, IRON, seg=4)      # wrought brackets
        for y, z in ((-0.3, 20.1), (-11.75, 15.25)): ball(B, (s * 15.75, y, z), 0.52, m, BR)
        tubes(B, [(s * 13.6, -0.6, 19.6), (s * 13.9, -0.9, 16.6), (s * 13.5, -0.8, 14.2)], 0.14, mr, WHITE, seg=4); lathe(B, [(0.12, 0), (0.42, -0.2), (0.30, -1.1)], 6, mr, (1.1, 0.9, 0.7, 1), Matrix.Translation(Vector((s * 13.5, -0.8, 14.3))))      # the pull cord
    for k in range(9): x = -14.4 + 28.8 * k / 8; tubes(B, [(x - 0.25, -0.9, 19.75), (x, -0.45, 20.55), (x + 0.25, 0.1, 20.2)], 0.13, mr, WHITE, seg=3)            # lacing
    fit(B, (-16, 13.0, -0.4), (16, 20.63, 12.51)); B.finish("lib_canvas_awning", ao=0.2, reach=4.0, rays=0.45, ground=False, bounce=0.10)

@model
def lib_or1_snow_rock():
    from mathutils.bvhtree import BVHTree
    B = Builder(); mk = B.mat(mk2("crag")); ms = B.mat(mk3("snow")); r = random.Random(SEED3 + 33); ST = (0.80, 0.84, 0.92, 1)
    RK = [((0, 0, -1.2), (16.5, 12.5), 21.0, 2), ((15, 7, -1.0), (8.6, 7.6), 12.0, 2), ((-14.5, 5, -1.0), (9.0, 7.4), 10.0, 1), ((6, -10.5, -1.0), (6.6, 5.2), 7.2, 1), ((-10, -7.5, -1), (4.4, 3.6), 4.4, 1)]
    for n_, (c, rr, h, sb) in enumerate(RK):
        fs = rock_mass(B, c, rr, h * 0.80, mk, ST, r, sub=sb, amp=0.42, flat=0.22)
        for f in fs: B.facecol[f] = mul(ST, 0.86 + 0.22 * noise.noise(f.calc_center_median() * 0.35 + Vector((n_, 0, 0))))
        B.bm.verts.index_update(); V = list({v for f in fs for v in f.verts}); ix = {v: i for i, v in enumerate(V)}; T = BVHTree.FromPolygons([v.co.copy() for v in V], [[ix[v] for v in f.verts] for f in fs])
        zt = max(v.co.z for v in V); S = 12 if sb == 2 else 9; G = []                      # its cap: laid on the stone it covers, thick and round at the lip, thinner to windward
        for i, q in enumerate((0.03, 0.34, 0.60, 0.76, 0.84)):
            row = []
            for k in range(S):
                a = k / S * TAU; e = q * (1 + 0.20 * math.sin(k * 2.3 + n_) * (i > 1)); x, y = c[0] + math.cos(a) * rr[0] * e * 0.92, c[1] + math.sin(a) * rr[1] * e * 0.92; hit = T.ray_cast(Vector((x, y, zt + 5)), Vector((0, 0, -1)))
                z = hit[0].z if hit[0] else zt * 0.5; row.append(Vector((x, y, z + (1.35, 1.30, 1.15, 0.75, -0.5)[i] * (0.8 if sb == 1 else 1.1) * (1 + 0.25 * math.cos(a + 1)))))
            G.append(row)
        vs, sf = sheet(B, G, ms, WHITE, lambda i, j, p: (p.x / 30, p.y / 30), closed=True, flip=True); [tint(B, v, (0.74, 0.80, 0.90)) for v in vs[4]]; [tint(B, v, (0.92, 0.95, 1.0)) for v in vs[3]]
    G = []                                                            # one drift round the foot, banked high on the windward side
    for i, (q, h) in enumerate(((0.55, 5.2), (0.78, 3.6), (0.94, 1.4), (1.05, -1.5))): G.append([(-2 + math.cos(a) * 25.5 * q * (1 + 0.09 * math.sin(3 * a + 1)), -3.6 + math.sin(a) * 19.0 * q * (1 + 0.08 * math.sin(4 * a)), h * (0.62 - 0.55 * math.sin(a - 0.3)) + 0.5 * noise.noise(Vector((math.cos(a) * 3, math.sin(a) * 3, i))) if i < 3 else -1.5) for a in [k / 22 * TAU for k in range(22)]])
    vs, sf = sheet(B, G, ms, WHITE, lambda i, j, p: (p.x / 30, p.y / 30), closed=True, flip=True); [tint(B, v, (0.88, 0.92, 0.98)) for v in vs[3]]
    fit(B, (-27.31, -1.5, -14.23), (23.36, 21.17, 22.71)); B.finish("lib_or1_snow_rock", ao=0.32, reach=6.0, rays=0.5, bounce=0.12)

@model
def lib_village_sign():
    B = Builder(); m = B.mat(mk2("wood")); mn = B.mat(mk3("notice")); mr = B.mat(mk2("rope")); r = random.Random(SEED3 + 34); DK, MD, LT = (0.56, 0.50, 0.46, 1), (0.78, 0.72, 0.66, 1), (0.98, 0.92, 0.84, 1)
    for s in (-1, 1):                                                 # posts: whole trunks, axe-flattened, a little out of true
        x = s * 9.0; rf = lambda k, i: 1 + 0.10 * math.sin(k * 2.7 + i * 0.8 + s); lathe(B, [(1.25, -0.0), (1.02, 1.6), (0.94, 8), (0.90, 14), (0.86, 18.0), (0.55, 18.9), (0.05, 19.2)], 8, m, DK, Matrix.Translation(Vector((x, 0.35, 0))) @ Matrix.Rotation(0.012 * s, 4, "Y"), rf=rf, caps=(False, False), tile=8)
        for k, (dx, dy, q) in enumerate(((-1.2, -1.1, 1.25), (1.1, 0.5, 1.15))): pebble(B, (x + dx * s, dy, -0.2), (q * 1.05, q * 0.95), q * 1.1, m, (0.66, 0.66, 0.68, 1), r, sub=1, amp=0.3)
        tubes(B, [(x, -0.2, 5.6), (x - s * 3.4, -0.1, 8.7)], 0.42, m, DK, seg=5)                    # knee brace
        for z in (9.4, 16.2): lathe(B, [(1.18, -0.55), (1.30, -0.18), (1.18, 0.0), (1.30, 0.18), (1.18, 0.55)], 8, mr, WHITE, Matrix.Translation(Vector((x, 0.32, z))), caps=(False, False), tile=8)      # rope lashings
    for z, d in ((8.75, 1.25), (16.85, 1.15)): slab(B, (0, 0.1, z), (20.4, 1.1, d), m, MD, bev=0.22, segs=1, jit=0.08, rnd=r)
    for k in range(3):                                                # three planks, each carrying its third of the painted board
        z0, z1 = 9.5 + k * 2.27, 9.5 + k * 2.27 + 2.16; w = 8.35 + 0.25 * math.sin(k * 2 + 1); slab(B, (0.1 * (k - 1), -0.15, (z0 + z1) / 2), (w * 2, 0.7, z1 - z0), m, LT, bev=0.14, segs=1)
        B.quad([(-w + 0.25, -0.53, z0 + 0.1), (w - 0.25, -0.53, z0 + 0.1), (w - 0.25, -0.53, z1 - 0.1), (-w + 0.25, -0.53, z1 - 0.1)], (1.12, 1.12, 1.12, 1), mn, uvs=[(0.01, k / 3 + 0.01), (0.99, k / 3 + 0.01), (0.99, k / 3 + 0.323), (0.01, k / 3 + 0.323)])
        for x in (-w + 0.7, w - 0.7): riv(B, (x, -0.55, (z0 + z1) / 2), (0, -1, 0), m, 0.24, (0.26, 0.25, 0.26, 1))
    for x in (-4.6, 4.6): B.box((x, 0.55, 12.8), (1.1, 0.5, 7.4), DK, m)
    for sy in (-1, 1):                                                # a shingled cap: two courses a side, every shingle its own length and shade
        for row in range(2):
            n = 8 - row % 2 * 0
            for k in range(n):
                x = -10.9 + 21.8 * (k + 0.5) / n; w = 21.8 / n * 0.95; y0, y1 = 0.15 + row * 1.45, 1.95 + row * 1.35 + r.uniform(-0.12, 0.22); z0, z1 = 20.15 - row * 0.85, 18.95 - row * 0.95; th = 0.34
                q = [Vector((x - w / 2, sy * y1, z1)), Vector((x + w / 2, sy * y1, z1)), Vector((x + w / 2, sy * y0, z0)), Vector((x - w / 2, sy * y0, z0))]; q = q if sy < 0 else [q[1], q[0], q[3], q[2]]
                plate(B, q, th, 0.10, m, mul((0.74, 0.60, 0.50, 1), r.uniform(0.80, 1.22)))
    tubes(B, [(-11.1, 0, 20.1), (11.1, 0, 20.1)], 0.42, m, DK, seg=6, caps=True)
    fit(B, (-11.2, 0, -3.53), (11.2, 20.4, 3.53)); B.finish("lib_village_sign", ao=0.38, reach=4.0, rays=0.6)

@model
def lib_road_gate_post():
    B = Builder(); m = B.mat(mk3("hull")); mc = B.mat(mk2("menhir")); CO, DK, YE = (0.80, 0.78, 0.76, 1), (0.30, 0.31, 0.34, 1), (0.96, 0.74, 0.22, 1)
    slab(B, (0, 0, 0.9), (7, 7, 1.8), mc, CO, bev=0.45, segs=2); slab(B, (0, 0, 2.1), (5.6, 5.6, 0.7), m, DK, bev=0.15, segs=1)
    for sx in (-1, 1):
        for sy in (-1, 1): bolt(B, (sx * 2.25, sy * 2.25, 2.4), (0, 0, 1), m, 0.42, IRON_LT)
    C = [(-1.9, -1.9), (1.9, -1.9), (1.9, 1.9), (-1.9, 1.9)]
    for k in range(4):                                                # the post: four flanged plates, the lower third in hazard stripes
        (x0, y0), (x1, y1) = C[k], C[(k + 1) % 4]; q = [(x0, y0, 2.3), (x1, y1, 2.3), (x1, y1, 20.2), (x0, y0, 20.2)]; back(B, q, m, mul(DK, 0.6)); plate(B, sub(q, 0.03, 0.97, 0.40, 0.985), 0.30, 0.30, m, mul(RUST_LT, 1.05 if k % 2 else 0.95))
        for j in range(4): plate(B, sub(q, 0.03, 0.97, 0.02 + j * 0.092, 0.02 + j * 0.092 + 0.088), 0.30, 0.12, m, YE if j % 2 == 0 else DK)
    slab(B, (0, 0, 20.6), (5.0, 5.0, 0.9), m, IRON, bev=0.2, segs=1); lathe(B, [(1.5, 21.0), (1.5, 21.35), (1.15, 21.4)], 8, m, DK, caps=(False, False)); lathe(B, [(1.15, 21.3), (1.10, 22.1), (0.7, 22.5), (0.02, 22.6)], 8, m, (1.9, 1.05, 0.40, 1), caps=(False, False))
    for a in (0.4, 0.4 + math.pi / 2): o = Vector((math.cos(a), math.sin(a), 0)) * 1.35; tubes(B, [o + Vector((0, 0, 21.2)), o + Vector((0, 0, 22.2)), Vector((0, 0, 22.7)), -o + Vector((0, 0, 22.2)), -o + Vector((0, 0, 21.2))], 0.12, m, DK, seg=3)
    lathe(B, [(2.5, -2.75), (2.5, -2.45), (1.7, -2.3), (1.7, 2.3), (2.5, 2.45), (2.5, 2.75)], 10, m, IRON, frame((0, 0, 15), (0, 1, 0))); bolt(B, (0, -2.75, 15), (0, -1, 0), m, 0.8, IRON_LT)                       # the hinge drum
    slab(B, (-2.75, 0, 14.6), (1.3, 2.6, 3.6), m, DK, bev=0.25, segs=1)
    X = [2.0, 5.6, 9.2, 12.8, 16.4, 20.0, 23.6, 27.2]                                                                                                                                                       # the boom: an eight-sided pole in red-white-worn bands, reflectors, a stay
    for k in range(7): lathe(B, [(0.86 - 0.035 * k, X[k]), (0.86 - 0.035 * (k + 1), X[k + 1])], 8, m, (0.94, 0.90, 0.84, 1) if k % 2 else (0.82, 0.30, 0.20, 1), frame((0, 0, 15), (1, 0, 0)), caps=(False, False))
    lathe(B, [(0.72, 27.2), (0.95, 27.3), (0.95, 28.0), (0.5, 28.2)], 8, m, DK, frame((0, 0, 15), (1, 0, 0)), caps=(False, True))
    for x in (7.4, 14.6, 21.8): lathe(B, [(0.62, 0), (0.55, 0.18), (0.02, 0.22)], 7, m, (1.7, 0.55, 0.30, 1), frame((x, -0.70, 15), (0, -1, 0)), caps=(False, False))
    tubes(B, [(1.6, 0, 20.4), (18.2, 0, 15.8)], 0.16, m, IRON_LT, seg=3); lathe(B, [(0.95, -0.3), (0.95, 0.3)], 8, m, DK, frame((18.2, 0, 15), (1, 0, 0)))
    fit(B, (-3.5, 0, -3.5), (28.2, 22.7, 3.5)); B.finish("lib_road_gate_post", ao=0.34, reach=4.0, rays=0.55)

@model
def lib_nest_ob1():
    B = Builder(); m = B.mat(mk2("rope")); ms = B.mat(mk2("straw")); mc = B.mat(mk2("canvas")); r = random.Random(SEED3 + 35); S = 20      # (players build many: at most 700 triangles)
    for c in range(3):                                                # the rim: three thick fibre strands plaited round
        P = []
        for k in range(S + 1): a = k / S * TAU; w = a * 4 + c * TAU / 3; q = 6.75 + 0.85 * math.cos(w); P.append((math.cos(a) * q, math.sin(a) * q, 2.45 + 1.05 * math.sin(w) + 0.12 * math.sin(3 * a)))
        P[S] = P[0]; tube(B, P, 0.98, m, ((1.02, 0.90, 0.70, 1), (0.84, 0.70, 0.50, 1), (1.12, 1.0, 0.80, 1))[c], seg=4, ulen=9, caps=False)
    lathe(B, [(7.5, 0), (7.4, 1.7)], 12, m, (0.62, 0.50, 0.36, 1), caps=(False, False), tile=9)
    lathe(B, [(6.6, 2.5), (4.4, 1.95), (0.02, 1.6)], 12, ms, (1.0, 0.96, 0.86, 1), caps=(False, False), rf=lambda k, i: 1 + 0.05 * math.sin(k * 2.7 + i), tile=14)                                       # a dished straw bed
    N = 6; G = []                                                     # a folded blanket slept into the hollow, one corner over the rim
    for i in range(N + 1):
        row = []
        for j in range(N + 1):
            u, v = i / N - 0.5, j / N - 0.5; x, y = 0.9 + u * 7.6 * 0.92 - v * 7.0 * 0.38, 0.8 + u * 7.6 * 0.38 + v * 7.0 * 0.92; q = math.hypot(x, y); z = 2.15 + 0.32 * (q / 5) ** 2 + 0.28 * noise.noise(Vector((x * 0.55, y * 0.55, 3))) + 0.16 * math.sin(x * 1.6 + y * 0.6)
            if q > 5.4: z += min(1.75, (q - 5.4) * 1.15)
            row.append((x, y, z))
        G.append(row)
    sheet(B, G, mc, lambda i, j: (0.42, 0.66, 0.74, 1) if j not in (1, 4) else (1.05, 0.86, 0.50, 1), lambda i, j, p: (p.x / 18, p.y / 18), flip=True)
    for k in range(16):                                               # stalks poking out of the plait
        a = r.uniform(0, TAU); q = r.uniform(6.2, 7.6); p = Vector((math.cos(a) * q, math.sin(a) * q, r.uniform(2.9, 3.5))); d = Vector((math.cos(a + r.uniform(-1.2, 1.2)), math.sin(a + r.uniform(-1.2, 1.2)), r.uniform(0.1, 0.6))) * r.uniform(0.8, 1.6); t = Vector((-d.y, d.x, 0)).normalized() * 0.10; tri_fan(B, [p - t, p + t, p + d], ms, (1.1, 1.0, 0.8, 1))
    fit(B, (-8.58, 0, -8.58), (8.58, 4.5, 8.58)); B.finish("lib_nest_ob1", ao=0.36, reach=3.0, rays=0.6)

# ---- machines -------------------------------------------------------------------------------------------------------------------------
@model
def lib_i9_cradle():
    B = Builder(); m = B.mat(mk3("hull")); mc = B.mat(mk2("canvas")); mg = B.mat(material("cpm3_glass_canopy", alpha=0.40)); BL, BD, PU, VI = (0.42, 0.44, 0.58, 1), (0.25, 0.25, 0.35, 1), (0.50, 0.44, 0.64, 1), (1.25, 0.62, 1.9, 1)
    slab(B, (0, 0, 1.6), (14, 26.0, 2.4), m, BD, bev=0.5, segs=1); slab(B, (0, -0.4, 4.2), (12.4, 23.2, 3.2), m, BL, bev=0.55, segs=1)
    for s in (-1, 1):
        for y in (-10, 10): B.box((s * 5.8, y, 0.4), (2.2, 3.0, 0.9), IRON_DK, m)
        for k in range(3): y = -7.4 + k * 7.0; q = [(s * 6.2, y - s * 3.0, 3.1), (s * 6.2, y + s * 3.0, 3.1), (s * 6.2, y + s * 3.0, 5.4), (s * 6.2, y - s * 3.0, 5.4)]; plate(B, q, 0.35, 0.3, m, PU if k != 1 else IRON)
        for k in range(4): B.box((s * 6.62, -2.2 + k * 1.0, 4.25), (0.2, 0.5, 1.5), IRON_DK, m)
        tubes(B, [(s * 5.7, -10.8, 6.0), (s * 5.7, 11.0, 6.0)], 0.42, m, IRON_LT, seg=5)
    bed = [[(x, -9.4 + 18.8 * i / 6, 6.1 + 0.55 * math.cos(x / 5 * 1.4) + (0.9 if i >= 5 else 0.0) + (0.12 if i % 2 else -0.05)) for x in (-4.8, -4.2, -1.8, 1.8, 4.2, 4.8)] for i in range(7)]; sheet(B, bed, mc, (0.44, 0.42, 0.58, 1), lambda i, j, p: (p.x / 14, p.y / 14))      # a quilted pad with a raised head
    for y in (-5.2, 1.6): tubes(B, [(-5.2, y, 6.3), (-2.6, y, 7.3), (2.6, y, 7.3), (5.2, y, 6.3)], 0.34, mc, (0.80, 0.66, 0.44, 1), seg=4); slab(B, (0, y, 7.55), (1.7, 1.2, 0.5), m, IRON_LT, bev=0.1, segs=1)       # straps and buckles
    arc = lambda y, r=5.6, h=6.2, n=8: [(math.cos(math.pi * k / n) * r, y, 6.6 + math.sin(math.pi * k / n) * h) for k in range(n + 1)]
    vs, fs = sheet(B, [arc(y) for y in (-10.0, -3.0, 4.0, 11.0)], mg, (0.72, 0.60, 1.0, 1), lambda i, j, p: (0, 0))
    for r_ in vs:
        for k, v in enumerate(r_): q = (0.7, 0.8, 1.7, 1.2, 0.8, 0.9, 1.4, 0.8, 0.6)[k]; tint(B, v, (q, q, q))
    for y in (-10.0, 0.5, 11.0): tubes(B, arc(y, 5.75, 6.35), 0.42, m, IRON_LT, seg=4)
    tri_fan(B, [Vector(p) for p in arc(-10.0)], mg, (0.60, 0.50, 0.90, 1)); tubes(B, [(0, -10.3, 12.9), (0, 11, 12.9)], 0.30, m, IRON, seg=4); tubes(B, [(-1.6, -10.4, 10.6), (-1.4, -11.1, 10.6), (1.4, -11.1, 10.6), (1.6, -10.4, 10.6)], 0.26, m, IRON_LT, seg=4)
    slab(B, (0, 12.9, 9.4), (9.0, 3.0, 17.2), m, BL, bev=0.5, segs=1); plate(B, [(-3.9, 11.4, 10.2), (3.9, 11.4, 10.2), (3.9, 11.4, 16.4), (-3.9, 11.4, 16.4)], 0.45, 0.35, m, BD)                                       # the head: screen, trace, keys, vials
    B.quad([(-3.2, 10.9, 11.0), (0.6, 10.9, 11.0), (0.6, 10.9, 15.6), (-3.2, 10.9, 15.6)], (0.14, 0.36, 0.40, 1), m); tube(B, [(-3.0, 10.8, 13.0), (-2.2, 10.8, 13.1), (-1.9, 10.8, 14.6), (-1.5, 10.8, 11.9), (-1.2, 10.8, 13.2), (0.4, 10.8, 13.1)], 0.13, m, (0.7, 1.9, 1.5, 1), seg=3, caps=False)
    for k in range(3): B.box((1.6 + k * 0.9, 10.85, 11.6), (0.6, 0.3, 0.6), ((1.7, 0.5, 0.3, 1), (1.6, 1.3, 0.4, 1), (0.5, 1.5, 0.8, 1))[k], m)
    for x in (1.7, 3.1): lathe(B, [(0.5, 13.0), (0.55, 13.2), (0.55, 15.6), (0.3, 16.0)], 7, m, VI, Matrix.Translation(Vector((x, 10.7, 0))))
    tube(B, [(2.4, 11.0, 16.2), (2.6, 9.0, 16.6), (2.2, 6.4, 14.4), (1.6, 5.4, 12.4)], 0.42, m, VI, seg=5, caps=False); tube(B, [(-3.6, 11.6, 17.4), (-3.4, 8.4, 15.6), (-2.4, 7.4, 12.0)], 0.32, m, IRON_DK, seg=5, caps=False)
    lathe(B, [(1.3, 17.9), (1.3, 18.3), (0.95, 18.4)], 8, m, IRON_DK, Matrix.Translation(Vector((-2.6, 12.9, 0))), caps=(False, False)); lathe(B, [(0.95, 18.3), (0.9, 19.0), (0.02, 19.4)], 8, m, (1.9, 0.75, 0.32, 1), Matrix.Translation(Vector((-2.6, 12.9, 0))), caps=(False, False))
    fit(B, (-7, 0, -14.5), (7, 19.4, 13.0)); B.finish("lib_i9_cradle", ao=0.32, reach=4.0, rays=0.55, bounce=0.10)

@model
def lib_shadow_lamp():
    B = Builder(); m = B.mat(mk3("hull")); mg = B.mat(material("cpm3_glass_violet", alpha=0.62)); R, H, cz = 32.0, 69.0, 40.0; BL, VI, CO = (0.46, 0.48, 0.54, 1), (0.62, 0.34, 1.0, 1), (1.5, 1.0, 1.95, 1)
    P = [Vector((math.cos(math.pi / 4 + k * TAU / 4), math.sin(math.pi / 4 + k * TAU / 4), 0)) for k in range(4)]
    for k in range(4):                                                # four box-girder legs on bolted shoes, braced to each other
        p, q = P[k], P[(k + 1) % 4]; Mz = Matrix.Translation(p * R) @ Matrix.Rotation(math.pi / 4 + k * TAU / 4, 4, "Z")
        slab(B, (2.4, 0, 0.7), (10.5, 9.0, 1.4), m, IRON_DK, bev=0.3, segs=1, M=Mz); [riv(B, Mz @ Vector((2.4 + a * 4.2, b * 3.5, 1.4)), (0, 0, 1), m, 0.7) for a in (-1, 1) for b in (-1, 1)]
        for s in (-1, 1): tri_fan(B, [Mz @ Vector((1.6, s * 1.1, 1.4)), Mz @ Vector((6.4, s * 1.1, 1.4)), Mz @ Vector((1.6, s * 1.1, 11))], m, BL)
        lathe(B, [(2.5, 1.2), (2.3, 3.0), (1.75, 3.6), (1.6, 30.0), (2.2, 30.4), (2.2, 33.4), (1.6, 33.8), (1.45, H - 1)], 6, m, BL, Matrix.Translation(p * R), caps=(False, False))
        a, b = p * R, q * R
        for z in (30.6, 33.4): tubes(B, [a + Vector((0, 0, z)), b + Vector((0, 0, z))], 0.55, m, IRON, seg=4)
        tube(B, [a.lerp(b, 0.03 + 0.94 * j / 8) + Vector((0, 0, 30.6 if j % 2 else 33.4)) for j in range(9)], 0.34, m, IRON_LT, seg=3, caps=False)
        tubes(B, [a + Vector((0, 0, H)), Vector((0, 0, H + 0.6))], 1.0, m, IRON_DK, seg=4); tubes(B, [a + Vector((0, 0, H - 9)), a * 0.62 + Vector((0, 0, H - 0.4))], 0.6, m, IRON, seg=4)
    lathe(B, [(R + 1.5, H - 1.4), (R + 1.5, H + 1.4), (R - 1.5, H + 1.4), (R - 1.5, H - 1.4), (R + 1.5, H - 1.4)], 18, m, IRON_DK, caps=(False, False)); lathe(B, [(5.6, H - 1.6), (5.6, H + 1.8), (3.6, H + 2.3), (0.02, H + 2.3)], 10, m, IRON, caps=(True, False))
    for k in range(3): a = k * TAU / 3 + 0.5; o = Vector((math.cos(a), math.sin(a), 0)); tube(B, [o * 4.4 + Vector((0, 0, H - 1.4 - 15.2 * j / 8)) for j in range(9)], [0.80 if j % 2 else 0.36 for j in range(9)], m, IRON_LT, seg=4, caps=False)       # chains
    lathe(B, [(9.4, cz + 9.4), (9.2, cz + 10.8), (4.4, cz + 14.6), (1.6, cz + 16.5)], 10, m, IRON_DK, caps=(True, False)); lathe(B, [(1.8, cz - 17.2), (2.6, cz - 15.0), (9.2, cz - 10.8), (9.4, cz - 9.4)], 10, m, IRON_DK, caps=(False, True))
    fs, rg = lathe(B, [(8.4, cz - 9.6), (11.2, cz - 4.4), (11.6, cz + 0.6), (10.6, cz + 5.6), (8.4, cz + 9.6)], 12, mg, VI, caps=(False, False), smooth=False)                                                                    # the cage's glass: cut in facets, brightest at the heart
    for i, f in enumerate(fs): B.facecol[f] = mul(VI, 0.80 + 0.14 * ((i * 5 + i // 12) % 5))
    for i, q in enumerate((0.6, 1.15, 1.5, 1.1, 0.6)): [tint(B, v, (q, q, q)) for v in rg[i]]
    for d, L in ((1, 8.6), (-1, 8.6)): spike(B, (0, 0, cz), (0, 0, d), L, 4.9, m, CO, seg=6, foot=1.3)                                                                                                                    # the shadow stone in it
    for k in range(6): a = k * TAU / 6; o = Vector((math.cos(a), math.sin(a), 0)); tube(B, [o * 9.3 + Vector((0, 0, cz + 10)), o * 11.9 + Vector((0, 0, cz + 5.4)), o * 12.6 + Vector((0, 0, cz + 0.4)), o * 12.2 + Vector((0, 0, cz - 4.6)), o * 9.3 + Vector((0, 0, cz - 10))], 0.5, m, IRON, seg=4, caps=False)
    lathe(B, [(12.4, cz - 0.5), (13.0, cz - 0.5), (13.0, cz + 1.0), (12.4, cz + 1.0)], 12, m, GOLD, caps=(False, False))
    for k in range(3):                                                # cables: from the foot of the cage, sagging to the floor, away between the legs
        a = k * TAU / 3 + 0.4; o = Vector((math.cos(a), math.sin(a), 0)); t = Vector((-o.y, o.x, 0)); tube(B, [o * 1.8 + Vector((0, 0, cz - 16)), o * 5 + Vector((0, 0, cz - 24)), o * 10 + Vector((0, 0, 7)), o * 16 + Vector((0, 0, 1.2)) + t * 1.4, o * 24 + Vector((0, 0, 0.7)) - t * 1.6, o * 32 + Vector((0, 0, 0.7)) + t * 1.0, o * 38.5 + Vector((0, 0, 0.7))], 0.8, m, (0.20, 0.19, 0.24, 1), seg=5); lathe(B, [(1.5, 0), (1.5, 2.4), (0.1, 2.7)], 6, m, IRON, frame(o * 37.4 + Vector((0, 0, 1.0)), o), caps=(False, False))
    fit(B, (-33.44, 0, -33.44), (36.66, 71.3, 39.77)); B.finish("lib_shadow_lamp", ao=0.32, reach=6.0, rays=0.5, bounce=0.06)

@model
def lib_egg_shells():
    B = Builder(); m = B.mat(mk2("steel")); me = B.mat(mk3("egg")); mc = B.mat(mk2("straw")); r = random.Random(SEED3 + 36); IN = (0.86, 0.78, 0.64, 1)
    slab(B, (0, 0, 0.8), (22, 10, 1.6), m, (0.70, 0.76, 0.80, 1), bev=0.3, segs=1)
    for c, s in (((0, -4.7, 1.8), (22, 0.6, 1.4)), ((0, 4.7, 1.8), (22, 0.6, 1.4)), ((-10.7, 0, 1.8), (0.6, 8.8, 1.4)), ((10.7, 0, 1.8), (0.6, 8.8, 1.4))): slab(B, c, s, m, (0.86, 0.92, 0.95, 1), bev=0.14, segs=1)
    B.quad([(-10.4, -4.4, 1.9), (10.4, -4.4, 1.9), (10.4, 4.4, 1.9), (-10.4, 4.4, 1.9)], (0.95, 0.92, 0.80, 1), mc, uvs=[(0, 0), (1.4, 0), (1.4, 0.6), (0, 0.6)])
    for x in (-10.2, 10.2): tubes(B, [(x, -2, 2.4), (x, -1.6, 3.3), (x, 1.6, 3.3), (x, 2, 2.4)], 0.25, m, IRON_DK, seg=4)
    for e in range(3):                                                # three hatched eggs: the lower cup with a broken rim, dark inside, its cap beside it
        x0, y0 = -6.4 + 6.4 * e, 0.6 * math.sin(e * 2.1) - 0.4; tl = Matrix.Translation(Vector((x0, y0, 2.0))) @ Matrix.Rotation(0.16 * math.sin(e * 1.7 + 1), 4, "X") @ Matrix.Rotation(0.22 * math.cos(e * 2.2), 4, "Y"); S = 13
        lathe(B, [(3.1, 1.8), (3.3, 2.4), (2.7, 2.9), (2.2, 2.4)], 11, mc, (1.05, 0.98, 0.80, 1), Matrix.Translation(Vector((x0, y0, 0))), caps=(False, False), tile=10, rf=lambda k, i: 1 + 0.05 * math.sin(k * 2.9 + e))      # a straw ring round it
        jag = [r.uniform(-0.55, 0.75) + (0.65 if k % 2 else -0.45) for k in range(S)]; rows = []
        for q, z in ((0.35, 0.05), (1.45, 0.5), (2.25, 1.6), (2.52, 3.0), (2.42, 4.1)): rows.append([tl @ Vector((math.cos(k / S * TAU) * q, math.sin(k / S * TAU) * q, z + (jag[k] * (z / 4.1) ** 3))) for k in range(S)])
        sheet(B, rows, me, WHITE, lambda i, j, p, e=e: (j / S + e * 0.3, i * 0.2 + e * 0.4), closed=True)
        inn = [[tl @ (tl.inverted() @ V3(p) * 1.0 - Vector((math.cos(k / S * TAU), math.sin(k / S * TAU), 0)) * 0.22) for k, p in enumerate(rw)] for rw in rows[::-1]]; vs, fs = sheet(B, [rows[-1]] + inn, me, lambda i, j: (1.12, 1.08, 1.0, 1) if i == 0 else IN, lambda i, j, p: (0.02, 0.02), closed=True)
        for i, q in ((3, 0.8), (4, 0.62), (5, 0.5)): [tint(B, v, (q, q, q * 0.95)) for v in vs[i]]
        cx, cy = x0 + (2.9, -2.6, 2.4)[e], (2.7, -3.0, 2.6)[e]; T = Matrix.Translation(Vector((cx, cy, 2.05))) @ Matrix.Rotation((0.5, 2.7, -0.6)[e], 4, "Y"); lathe(B, [(1.55, 0), (1.35, 0.75), (0.8, 1.25), (0.02, 1.45)], 9, me, WHITE, T, caps=(False, False), rf=lambda k, i: 1 + (0.14 * (-1) ** k if i == 0 else 0), tile=12)
    for k in range(12): x, y, s, a = r.uniform(-9.6, 9.6), r.choice((-1, 1)) * r.uniform(3.0, 4.1), r.uniform(0.35, 0.8), r.uniform(0, TAU); tri_fan(B, [(x + math.cos(a + t) * s, y + math.sin(a + t) * s, 2.05 + 0.25 * j) for j, t in enumerate((0, 2.0, 4.2))], me, (1.08, 1.05, 1.0, 1))
    fit(B, (-11, 0, -5), (11, 7.4, 5)); B.finish("lib_egg_shells", ao=0.36, reach=3.0, rays=0.6)

# ---- steel signs with their own wording ---------------------------------------------------------------------------------------------------
def steelsign(kind):
    """MODELS-2's steel board, its picture replaced: 22 wide, 20 high, two posts, a strip lamp"""
    B = Builder(); m = B.mat(mk2("steel")); ms = B.mat(mk3(kind)); ST, DK, AC = (0.72, 0.76, 0.80, 1), (0.28, 0.31, 0.35, 1), tuple(0.25 + 0.9 * c for c in SIGNS[kind][1]) + (1,)
    for x in (-8.6, 8.6):
        lathe(B, [(1.7, 0), (1.7, 0.6), (0.85, 1.0), (0.8, 18.6), (0.95, 18.8), (0.6, 19.4)], 9, m, ST, Matrix.Translation(Vector((x, 0.7, 0)))); lathe(B, [(0.92, 3.0), (0.92, 5.4)], 9, m, AC, Matrix.Translation(Vector((x, 0.7, 0))), caps=(False, False))
        for k in range(4): a = k / 4 * TAU + 0.78; bolt(B, (x + math.cos(a) * 1.3, 0.7 + math.sin(a) * 1.3, 0.6), (0, 0, 1), m, 0.26)
        for z in (9.4, 16.4): B.box((x, 0.5, z), (2.4, 2.2, 0.8), DK, m)
    slab(B, (0, 0, 12.9), (22, 1.0, 10.6), m, DK, bev=0.35, segs=1); B.quad([(-10.2, -0.62, 8.4), (10.2, -0.62, 8.4), (10.2, -0.62, 17.4), (-10.2, -0.62, 17.4)], (1.12, 1.12, 1.12, 1), ms, uvs=[(0, 0), (1, 0), (1, 1), (0, 1)])
    for c, s in (((0, -0.6, 17.8), (21.6, 0.7, 0.7)), ((0, -0.6, 8.0), (21.6, 0.7, 0.7)), ((-10.5, -0.6, 12.9), (0.7, 0.7, 10.0)), ((10.5, -0.6, 12.9), (0.7, 0.7, 10.0))): slab(B, c, s, m, ST, bev=0.18, segs=1)
    for x in (-10.5, 10.5):
        for z in (8.0, 17.8): bolt(B, (x, -0.95, z), (0, -1, 0), m, 0.34)
    tube(B, [(0, 0.4, 18.2), (0, 0.4, 19.6), (0, -1.6, 20.0)], 0.22, m, DK, seg=5); B.box((0, -1.9, 19.8), (13, 1.2, 0.7), DK, m); B.box((0, -1.9, 19.4), (12.2, 0.8, 0.2), (2.0, 2.0, 1.8, 1), m)
    B.finish("lib_sign_" + kind, ao=0.28, reach=3.0)
for _k in SIGNS: MODELS["lib_sign_" + _k] = (lambda k=_k: steelsign(k))

# ---- run -------------------------------------------------------------------------------------------------------------------------------
LOD3 = {"lib_cr_hull_section": 1.0, "lib_cr_hull_bow": 0.78, "lib_cr_hull_stern": 0.70, "lib_cr_bridge": 0.62, "lib_gl_shards": 0.55, "lib_gl_spire": 0.58, "lib_gl_wall": 0.62, "lib_gl_dais": 1.0, "lib_or1_snow_rock": 0.36, "lib_village_sign": 0.62,
        "lib_road_gate_post": 0.70, "lib_shadow_lamp": 0.46, "lib_canvas_awning": 0.45}
TRIM3 = {"lib_cr_hull_bow": 0.86, "lib_cr_hull_stern": 0.80, "lib_cr_bridge": 0.65, "lib_i9_cradle": 0.90, "lib_shadow_lamp": 0.64, "lib_gl_dais": 0.94}
def thin(ratio):
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]: d = o.modifiers.new("thin", "DECIMATE"); d.ratio = ratio; d.use_collapse_triangulate = True; o.modifiers.move(len(o.modifiers) - 1, 0)
for name, fn in MODELS.items():
    if ONLY and name not in ONLY: continue
    print("  for", name); FAR[0] = False; reset(); TEX.clear(); fn(); thin(TRIM3.get(name, 1.0)); export(name + "_cpm3")
    if name in LOD3: FAR[0] = True; reset(); TEX.clear(); fn(); FAR[0] = False; thin(LOD3[name]); export(name + "_lod_cpm3")      # its far version: built again in the plain way (same pictures, same bytes: no texture memory), then thinned a little

# far versions of MODELS-1's twenty: its own generator runs again (same seeds, so the same pictures byte for byte), the mesh thinned by edge collapse
LOD1 = {"lib_rope_coil": 0.40, "lib_gym_emblem": 0.45, "lib_ruin_column": 0.40, "lib_scope_small": 0.42, "lib_stone_bench": 0.45, "lib_standing_stone": 0.38, "lib_campfire": 0.42, "lib_bones": 0.40, "lib_net_rack": 0.45, "lib_barnacle_rock": 0.35,
        "lib_cr_gauge_panel": 0.40, "lib_coral_rock": 0.40, "lib_fallen_log": 0.40, "lib_cactus_barrel": 0.40, "lib_rowboat": 0.45, "lib_produce_crates": 0.42, "lib_fish_crates": 0.42, "lib_vent_valve": 0.38, "lib_gym_sign": 0.42, "lib_badge_plinth": 0.40}
if not ONLY or any(n in LOD1 for n in ONLY):
    _p1 = os.path.join(_here3, "make_library_models_cpmodel1.py"); _s1 = open(_p1, encoding="utf-8").read(); M1 = {"__file__": _p1, "__name__": "cpm1"}; exec(_s1[:_s1.index("for name, fn in MODELS.items():")], M1)
    for name, k in LOD1.items():
        if ONLY and name not in ONLY: continue
        print("  far", name); M1["reset"](); M1["TEX"].clear(); M1["MODELS"][name](); thin(k); M1["export"](name + "_lod_cpm3"); print("EXPORTED", name + "_lod_cpm3", os.path.getsize(os.path.join(OUT, name + "_lod_cpm3.glb")), _strip_uv(os.path.join(OUT, name + "_lod_cpm3.glb")), "tris")
print("DONE")
